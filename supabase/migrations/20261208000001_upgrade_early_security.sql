-- Upgrade deployments that already recorded an earlier revision of
-- 20261208000000. This is intentionally a new version: migration runners do
-- not re-run an edited, already-applied migration. Review the preflight errors
-- and resolve existing data explicitly; this migration never deletes rows.
begin;

do $$
begin
  if exists (
    select 1 from public.notifications
    where type = 'event_reminder' and related_event_id is not null
    group by user_id, related_event_id, type having count(*) > 1
  ) then
    raise exception 'duplicate event reminders exist; review and reconcile them before this upgrade';
  end if;
  if exists (
    select 1 from public.platform_settings where
      (key in ('registration_open', 'feedback_enabled') and value not in ('true', 'false'))
      or (key = 'max_seats_per_request' and value not in ('2', '3'))
      or (key = 'reminder_hours_before' and not case
        when value ~ '^[0-9]+$' and length(value) <= 3 then value::integer between 1 and 720
        else false end)
  ) then
    raise exception 'invalid platform settings exist; review and correct them before this upgrade';
  end if;
end;
$$;

-- Notification preferences persist across sessions and are checked by the
-- server-side senders. They never contain service credentials.
alter table public.profiles add column if not exists push_enabled boolean not null default true;
alter table public.profiles add column if not exists email_enabled boolean not null default true;

create table if not exists public.delivery_attempts (
  id uuid primary key default gen_random_uuid(),
  channel text not null check (channel in ('push','email')),
  source_id uuid not null,
  outcome text not null check (outcome in ('sent','skipped','failed')),
  provider_status integer,
  reason text,
  created_at timestamptz not null default now()
);
create index if not exists idx_delivery_attempts_source on public.delivery_attempts(channel, source_id, created_at desc);
alter table public.delivery_attempts enable row level security;
drop policy if exists delivery_attempts_admin_select on public.delivery_attempts;
create policy delivery_attempts_admin_select on public.delivery_attempts for select using (public.is_admin());
revoke insert, update, delete on public.delivery_attempts from public, anon, authenticated;
grant select, insert on public.delivery_attempts to service_role;

-- Earlier installs granted update only on the original profile fields.
grant update (full_name, phone, university, department, organization_name,
  avatar_url, fcm_token, push_enabled, email_enabled) on public.profiles to authenticated;

create or replace function public.max_seats_allowed()
returns integer language sql stable security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
  select case when (select value from public.platform_settings where key = 'max_seats_per_request') = '2' then 2 else 3 end;
$$;

drop policy if exists seat_requests_insert on public.seat_requests;
create policy seat_requests_insert on public.seat_requests for insert with check (
  public.is_active_user() and organizer_id = auth.uid() and status = 'pending'
  and decided_by is null and decided_at is null and quantity <= public.max_seats_allowed()
  and exists (select 1 from public.events e where e.id = event_id
              and e.organizer_id = auth.uid() and e.status = 'approved'
              and e.registration_count >= e.capacity)
);

-- Private poster bucket: only callers who can see the event may sign or
-- download its object. Migrate legacy public URLs to bucket-relative paths.
update storage.buckets set public = false, file_size_limit = 5242880,
  allowed_mime_types = array['image/jpeg','image/png','image/webp'] where id = 'posters';
update public.events set poster_url = substring(poster_url from '/storage/v1/object/public/posters/(.*)$')
  where poster_url like '%/storage/v1/object/public/posters/%';
drop policy if exists posters_select on storage.objects;
create policy posters_select on storage.objects for select to public using (
  bucket_id = 'posters' and exists (
    select 1 from public.events e where e.id::text = (storage.foldername(name))[1]
  )
);
-- Poster mutations are scoped to the owning organizer's editable event.
drop policy if exists posters_insert on storage.objects;
drop policy if exists posters_update on storage.objects;
create policy posters_insert on storage.objects for insert to authenticated with check (
  bucket_id = 'posters' and public.is_active_user() and exists (
    select 1 from public.events e where e.id::text = (storage.foldername(name))[1]
    and e.organizer_id = auth.uid() and e.status in ('draft','rejected'))
);
create policy posters_update on storage.objects for update to authenticated
  using (bucket_id = 'posters' and public.is_active_user() and exists (
    select 1 from public.events e where e.id::text = (storage.foldername(name))[1]
    and e.organizer_id = auth.uid() and e.status in ('draft','rejected')))
  with check (bucket_id = 'posters' and public.is_active_user() and exists (
    select 1 from public.events e where e.id::text = (storage.foldername(name))[1]
    and e.organizer_id = auth.uid() and e.status in ('draft','rejected')));

-- Event-level assignment users can be any active account, not just a global
-- volunteer role. Lookup is exact-email and returns only the fields needed to
-- confirm the selection; it is restricted to the owning organizer/admin.
create or replace function public.lookup_volunteer(p_event_id uuid, p_email text)
returns table(id uuid, full_name text, email text, role text)
language plpgsql stable security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
begin
  if not public.is_active_user() or not exists (
    select 1 from public.events e where e.id = p_event_id and (e.organizer_id = auth.uid() or public.is_admin())
  ) then raise exception 'permission denied'; end if;
  if p_email is null or length(trim(p_email)) < 5 then raise exception 'email is required'; end if;
  return query select p.id, p.full_name, p.email, p.role from public.profiles p
    where lower(p.email) = lower(trim(p_email)) and p.account_status = 'active' and p.id <> auth.uid() limit 1;
end;
$$;

create or replace function public.event_volunteer_list(p_event_id uuid)
returns setof jsonb language plpgsql stable security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
begin
  if not public.is_active_user() or not exists (
    select 1 from public.events e where e.id = p_event_id and (e.organizer_id = auth.uid() or public.is_admin())
  ) then raise exception 'permission denied'; end if;
  return query select jsonb_build_object(
    'id', va.id, 'event_id', va.event_id, 'volunteer_id', va.volunteer_id, 'assigned_at', va.assigned_at,
    'profiles', jsonb_build_object('full_name', p.full_name, 'email', p.email)
  ) from public.volunteer_assignments va join public.profiles p on p.id = va.volunteer_id
    where va.event_id = p_event_id order by va.assigned_at;
end;
$$;

create or replace function public.event_feedback_list(p_event_id uuid)
returns setof jsonb language plpgsql stable security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
begin
  if not public.is_active_user() or not exists (
    select 1 from public.events e where e.id = p_event_id and (e.organizer_id = auth.uid() or public.is_admin())
  ) then raise exception 'permission denied'; end if;
  return query select jsonb_build_object(
    'id', f.id, 'event_id', f.event_id, 'attendee_id', f.attendee_id, 'rating', f.rating,
    'comment', f.comment, 'created_at', f.created_at, 'profiles', jsonb_build_object('full_name', p.full_name)
  ) from public.feedback f join public.profiles p on p.id = f.attendee_id
    where f.event_id = p_event_id order by f.created_at desc;
end;
$$;

-- The safe public display name avoids exposing the organizer's private profile.
create or replace function public.event_organizer_name(p_event_id uuid)
returns text language sql stable security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
  select p.full_name from public.events e join public.profiles p on p.id = e.organizer_id
   where e.id = p_event_id and (auth.uid() is null or public.is_active_user())
     and (e.status = 'approved' or e.organizer_id = auth.uid() or public.is_admin()
          or public.has_event_registration(e.id) or public.has_event_assignment(e.id));
$$;

create or replace function public.profile_is_active(p_user_id uuid)
returns boolean language sql stable security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
  select exists(select 1 from public.profiles p where p.id = p_user_id and p.account_status = 'active');
$$;
drop policy if exists volunteer_assignments_write on public.volunteer_assignments;
create policy volunteer_assignments_write on public.volunteer_assignments for all
  using (public.is_active_user() and exists (select 1 from public.events e where e.id = event_id
    and (e.organizer_id = auth.uid() or public.is_admin())))
  with check (public.is_active_user() and public.profile_is_active(volunteer_id) and exists (
    select 1 from public.events e where e.id = event_id and (e.organizer_id = auth.uid() or public.is_admin())));

-- Scanners verify a supplied code through the RPC; they cannot enumerate all
-- ticket codes simply because they are assigned to an event.
drop policy if exists tickets_select on public.tickets;
create policy tickets_select on public.tickets for select using (
  exists (select 1 from public.registrations r where r.id = tickets.registration_id and r.attendee_id = auth.uid())
  or exists (select 1 from public.events e where e.id = tickets.event_id and (e.organizer_id = auth.uid() or public.is_admin()))
);

revoke all on function public.lookup_volunteer(uuid,text), public.event_volunteer_list(uuid), public.event_feedback_list(uuid)
  from public, anon;
grant execute on function public.lookup_volunteer(uuid,text), public.event_volunteer_list(uuid), public.event_feedback_list(uuid)
  to authenticated;

-- Reject invalid platform settings regardless of client-side validation.
create or replace function public.validate_platform_setting()
returns trigger language plpgsql set search_path = pg_catalog, public, extensions, pg_temp as $$
begin
  if new.key in ('registration_open','feedback_enabled') then
    if new.value not in ('true','false') then raise exception 'setting must be true or false'; end if;
  elsif new.key = 'max_seats_per_request' then
    if new.value not in ('2','3') then raise exception 'maximum seats must be 2 or 3'; end if;
  elsif new.key = 'reminder_hours_before' then
    if new.value !~ '^[0-9]+$' or length(new.value) > 3 then raise exception 'reminder hours must be between 1 and 720'; end if;
    if new.value::integer < 1 or new.value::integer > 720 then raise exception 'reminder hours must be between 1 and 720'; end if;
  else raise exception 'unknown platform setting';
  end if;
  return new;
end;
$$;
drop trigger if exists eventpulse_validate_setting on public.platform_settings;
create trigger eventpulse_validate_setting before insert or update on public.platform_settings
  for each row execute function public.validate_platform_setting();

-- Audit administrative changes which do not already use audited decision RPCs.
create or replace function public.audit_admin_change()
returns trigger language plpgsql security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
declare v_id uuid; v_details text;
begin
  if auth.uid() is null or not public.is_admin() then return coalesce(new, old); end if;
  if tg_table_name = 'platform_settings' then
    v_details := coalesce(new.key, old.key);
  else
    v_id := coalesce(new.id, old.id);
  end if;
  insert into public.audit_records(admin_id, action, affected_table, affected_id, details)
    values (auth.uid(), tg_table_name || '_' || lower(tg_op), tg_table_name, v_id, v_details);
  return coalesce(new, old);
end;
$$;
drop trigger if exists eventpulse_audit_categories on public.categories;
create trigger eventpulse_audit_categories after insert or update or delete on public.categories
  for each row execute function public.audit_admin_change();
drop trigger if exists eventpulse_audit_settings on public.platform_settings;
create trigger eventpulse_audit_settings after insert or update or delete on public.platform_settings
  for each row execute function public.audit_admin_change();
drop trigger if exists eventpulse_audit_reports on public.event_reports;
create trigger eventpulse_audit_reports after update on public.event_reports
  for each row execute function public.audit_admin_change();
revoke update on public.event_reports from public, anon, authenticated;
grant update (status) on public.event_reports to authenticated;

-- Call from pg_cron (or a trusted scheduler); repeated runs enqueue at most
-- one in-app reminder per user/event. Delivery webhooks act on inserted rows.
create unique index if not exists uq_event_reminder_per_user
  on public.notifications(user_id, related_event_id, type) where type = 'event_reminder';
create or replace function public.enqueue_event_reminders()
returns integer language plpgsql security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
declare v_hours integer; v_count integer;
begin
  select coalesce((select value::integer from public.platform_settings where key = 'reminder_hours_before'), 24) into v_hours;
  insert into public.notifications(user_id, type, title, body, related_event_id)
    select r.attendee_id, 'event_reminder', 'Event reminder',
      'Your event "' || e.title || '" is coming up. Open EventPulse for your ticket.', e.id
    from public.registrations r join public.events e on e.id = r.event_id
    join public.profiles p on p.id = r.attendee_id
    where r.status = 'confirmed' and p.account_status = 'active' and e.status = 'approved'
      and e.start_time > now() and e.start_time <= now() + make_interval(hours => v_hours)
    on conflict do nothing;
  get diagnostics v_count = row_count;
  return v_count;
end;
$$;
revoke all on function public.enqueue_event_reminders() from public, anon, authenticated;
grant execute on function public.enqueue_event_reminders() to service_role;
revoke all on function public.audit_admin_change(), public.validate_platform_setting() from public, anon, authenticated;

commit;
