-- ============================================================================
-- EventPulse — Supabase PostgreSQL schema (Release 1.0)
-- ============================================================================
-- Run this file in: Supabase Dashboard → SQL Editor → New query → Run.
-- It creates all tables, constraints, RPC functions, RLS policies and
-- storage buckets required by the Flutter app.
--
-- Design notes (SRS Section 7):
--   * Relational model with FK relationships (Section 7.3).
--   * Data-integrity rules enforced by constraints + transactions (7.4).
--   * Sensitive operations are transactional RPCs (Section 3.3, NFR-REL).
--   * RLS is deny-by-default; policies mirror role/ownership rules (11.3).
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Extensions
-- ----------------------------------------------------------------------------
create extension if not exists pgcrypto;

-- ----------------------------------------------------------------------------
-- Helper: updated_at trigger
-- ----------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- ----------------------------------------------------------------------------
-- 1. profiles — public user profile (1 row per auth.users row)
-- ----------------------------------------------------------------------------
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null unique,
  full_name text not null,
  phone text not null,
  role text not null default 'attendee'
    check (role in ('attendee','organizer','volunteer','admin')),
  account_status text not null default 'active'
    check (account_status in ('active','suspended','deletion_requested','deleted')),
  university text,
  department text,
  organization_name text,
  avatar_url text,
  fcm_token text,
  created_at timestamptz not null default now()
);

-- ----------------------------------------------------------------------------
-- 2. categories — admin-managed (FR-ADM-04, BR-17)
-- ----------------------------------------------------------------------------
create table public.categories (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

-- ----------------------------------------------------------------------------
-- 3. events
-- ----------------------------------------------------------------------------
create table public.events (
  id uuid primary key default gen_random_uuid(),
  organizer_id uuid not null references public.profiles(id) on delete restrict,
  title text not null,
  description text not null,
  category_id uuid not null references public.categories(id) on delete restrict,
  event_date date not null,
  start_time timestamptz not null,
  end_time timestamptz not null,
  venue text not null,
  capacity integer not null check (capacity > 0),          -- rule 7.4-01
  status text not null default 'draft'
    check (status in ('draft','pending_review','approved','rejected','cancelled')),
  poster_url text,
  contact_email text,
  contact_phone text,
  rejection_reason text,
  registration_count integer not null default 0 check (registration_count >= 0),
  checked_in_count integer not null default 0 check (checked_in_count >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (end_time > start_time)                              -- rule 7.4-02
);

create index idx_events_status_date on public.events(status, event_date);
create index idx_events_organizer on public.events(organizer_id);
create index idx_events_category on public.events(category_id);

create trigger trg_events_updated_at
  before update on public.events
  for each row execute function public.set_updated_at();

-- ----------------------------------------------------------------------------
-- 4. event_reviews — approval/rejection history (FR-EVT-11)
-- ----------------------------------------------------------------------------
create table public.event_reviews (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events(id) on delete cascade,
  admin_id uuid not null references public.profiles(id) on delete restrict,
  decision text not null check (decision in ('approved','rejected')),
  reason text,
  created_at timestamptz not null default now(),
  check (decision <> 'rejected' or (reason is not null and length(trim(reason)) >= 10))
);

-- ----------------------------------------------------------------------------
-- 5. registrations — unique per attendee+event (rule 7.4-03)
-- ----------------------------------------------------------------------------
create table public.registrations (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events(id) on delete cascade,
  attendee_id uuid not null references public.profiles(id) on delete cascade,
  status text not null default 'confirmed'
    check (status in ('confirmed','cancelled')),
  created_at timestamptz not null default now(),
  unique (event_id, attendee_id)
);

create index idx_registrations_event on public.registrations(event_id);
create index idx_registrations_attendee on public.registrations(attendee_id);

-- ----------------------------------------------------------------------------
-- 6. tickets — one per registration, unique opaque code (FR-TKT-01/02)
-- ----------------------------------------------------------------------------
create table public.tickets (
  id uuid primary key default gen_random_uuid(),
  registration_id uuid not null unique references public.registrations(id) on delete cascade,
  event_id uuid not null references public.events(id) on delete cascade,
  ticket_code text not null unique,                          -- rule 7.4-06
  status text not null default 'valid'
    check (status in ('valid','used','invalidated')),
  created_at timestamptz not null default now()
);

create index idx_tickets_event on public.tickets(event_id);

-- ----------------------------------------------------------------------------
-- 7. check_ins — at most one per ticket (rule 7.4-07, FR-TKT-10)
-- ----------------------------------------------------------------------------
create table public.check_ins (
  id uuid primary key default gen_random_uuid(),
  ticket_id uuid not null unique references public.tickets(id) on delete cascade,
  volunteer_id uuid not null references public.profiles(id) on delete restrict,
  checked_in_at timestamptz not null default now()
);

-- ----------------------------------------------------------------------------
-- 8. volunteer_assignments (FR-VOL-01/02)
-- ----------------------------------------------------------------------------
create table public.volunteer_assignments (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events(id) on delete cascade,
  volunteer_id uuid not null references public.profiles(id) on delete cascade,
  assigned_at timestamptz not null default now(),
  unique (event_id, volunteer_id)
);

create index idx_volunteer_assignments_volunteer
  on public.volunteer_assignments(volunteer_id);

-- ----------------------------------------------------------------------------
-- 9. seat_requests (FR-SEA-01..08)
-- ----------------------------------------------------------------------------
create table public.seat_requests (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events(id) on delete cascade,
  organizer_id uuid not null references public.profiles(id) on delete restrict,
  quantity integer not null check (quantity in (2, 3)),      -- FR-SEA-02
  reason text not null check (length(trim(reason)) >= 10),
  status text not null default 'pending'
    check (status in ('pending','approved','rejected')),
  decided_by uuid references public.profiles(id) on delete restrict,
  decided_at timestamptz,
  created_at timestamptz not null default now()
);

-- Only one pending request per event (FR-SEA-04).
create unique index uq_seat_requests_one_pending
  on public.seat_requests(event_id) where status = 'pending';

-- ----------------------------------------------------------------------------
-- 10. notifications (FR-NTF-07)
-- ----------------------------------------------------------------------------
create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  type text not null default 'general',
  title text not null,
  body text not null,
  related_event_id uuid references public.events(id) on delete set null,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create index idx_notifications_user on public.notifications(user_id, created_at desc);

-- ----------------------------------------------------------------------------
-- 11. feedback — one per attendee+event (FR-FBK-03)
-- ----------------------------------------------------------------------------
create table public.feedback (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events(id) on delete cascade,
  attendee_id uuid not null references public.profiles(id) on delete cascade,
  rating integer not null check (rating between 1 and 5),
  comment text,
  created_at timestamptz not null default now(),
  unique (event_id, attendee_id)
);

-- ----------------------------------------------------------------------------
-- 12. event_reports (FR-REG-12, FR-ADM-05)
-- ----------------------------------------------------------------------------
create table public.event_reports (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events(id) on delete cascade,
  reported_by uuid not null references public.profiles(id) on delete cascade,
  reason text not null,
  comment text,
  status text not null default 'open'
    check (status in ('open','resolved','dismissed')),
  created_at timestamptz not null default now()
);

-- ----------------------------------------------------------------------------
-- 13. audit_records (FR-ADM-07, Section 11.6)
-- ----------------------------------------------------------------------------
create table public.audit_records (
  id uuid primary key default gen_random_uuid(),
  admin_id uuid not null references public.profiles(id) on delete restrict,
  action text not null,
  affected_table text,
  affected_id uuid,
  details text,
  created_at timestamptz not null default now()
);

create index idx_audit_created on public.audit_records(created_at desc);

-- ----------------------------------------------------------------------------
-- 14. platform_settings (FR-ADM-06)
-- ----------------------------------------------------------------------------
create table public.platform_settings (
  key text primary key,
  value text not null,
  description text,
  updated_at timestamptz not null default now()
);

create trigger trg_platform_settings_updated_at
  before update on public.platform_settings
  for each row execute function public.set_updated_at();

-- ============================================================================
-- RPC FUNCTIONS — sensitive server-side operations (Section 3.3)
-- All are SECURITY DEFINER with explicit authorization checks.
-- ============================================================================

-- Helper: current user's role (null when anonymous).
create or replace function public.current_role()
returns text
language sql stable security definer
as $$
  select role from public.profiles where id = auth.uid();
$$;

-- Helper: is the caller an admin?
create or replace function public.is_admin()
returns boolean
language sql stable security definer
as $$
  select coalesce(public.current_role() = 'admin', false);
$$;

-- ----------------------------------------------------------------------------
-- register_for_event — atomic registration + ticket issuance (UC-03)
-- ----------------------------------------------------------------------------
create or replace function public.register_for_event(p_event_id uuid)
returns jsonb
language plpgsql security definer
as $$
declare
  v_user uuid := auth.uid();
  v_event public.events%rowtype;
  v_ticket_code text;
  v_ticket_id uuid;
  v_registration_id uuid;
begin
  if v_user is null then
    raise exception 'not authenticated';
  end if;

  select * into v_event from public.events where id = p_event_id for update;
  if not found then
    raise exception 'event not found';
  end if;

  if v_event.status <> 'approved' then
    raise exception 'event is not open for registration';
  end if;

  if v_event.event_date < current_date then
    raise exception 'registration is closed for this event';
  end if;

  -- Duplicate prevention (BR-06) — idempotent retry returns existing ticket.
  select id into v_registration_id
    from public.registrations
   where event_id = p_event_id and attendee_id = v_user and status = 'confirmed';

  if v_registration_id is not null then
    select t.id, t.ticket_code into v_ticket_id, v_ticket_code
      from public.tickets t where t.registration_id = v_registration_id;
    return jsonb_build_object(
      'id', v_ticket_id,
      'registration_id', v_registration_id,
      'event_id', p_event_id,
      'ticket_code', v_ticket_code,
      'status', 'valid'
    );
  end if;

  -- Atomic capacity check (NFR-REL-01, BR-07).
  if v_event.registration_count >= v_event.capacity then
    raise exception 'event is full';
  end if;

  insert into public.registrations (event_id, attendee_id)
  values (p_event_id, v_user)
  returning id into v_registration_id;

  v_ticket_code := 'EP-' || upper(encode(gen_random_bytes(6), 'hex'));

  insert into public.tickets (registration_id, event_id, ticket_code)
  values (v_registration_id, p_event_id, v_ticket_code)
  returning id into v_ticket_id;

  update public.events
     set registration_count = registration_count + 1
   where id = p_event_id;

  insert into public.notifications (user_id, type, title, body, related_event_id)
  values (
    v_user,
    'registration_confirmed',
    'Registration confirmed',
    'You are registered for "' || v_event.title || '". Your QR ticket is ready.',
    p_event_id
  );

  return jsonb_build_object(
    'id', v_ticket_id,
    'registration_id', v_registration_id,
    'event_id', p_event_id,
    'ticket_code', v_ticket_code,
    'status', 'valid'
  );
end;
$$;

-- ----------------------------------------------------------------------------
-- verify_ticket — online verification + single check-in (UC-05, FR-TKT-06..10)
-- ----------------------------------------------------------------------------
create or replace function public.verify_ticket(
  p_ticket_code text,
  p_event_id uuid
)
returns jsonb
language plpgsql security definer
as $$
declare
  v_user uuid := auth.uid();
  v_ticket public.tickets%rowtype;
  v_event public.events%rowtype;
  v_assigned boolean;
  v_existing uuid;
begin
  if v_user is null then
    raise exception 'not authenticated';
  end if;

  select * into v_ticket from public.tickets where ticket_code = p_ticket_code;
  if not found then
    return jsonb_build_object('outcome', 'invalid');
  end if;

  select * into v_event from public.events where id = v_ticket.event_id;
  if v_event.status = 'cancelled' then
    return jsonb_build_object('outcome', 'cancelledEvent');
  end if;

  if v_ticket.event_id <> p_event_id then
    return jsonb_build_object('outcome', 'wrongEvent');
  end if;

  -- Volunteer must be assigned (BR-13). Organizers/admins of the event may scan.
  select exists (
    select 1 from public.volunteer_assignments
     where event_id = p_event_id and volunteer_id = v_user
  ) into v_assigned;

  if not v_assigned
     and v_event.organizer_id <> v_user
     and not public.is_admin() then
    return jsonb_build_object('outcome', 'notAssigned');
  end if;

  if v_ticket.status = 'used' then
    return jsonb_build_object('outcome', 'alreadyUsed');
  end if;

  if v_ticket.status <> 'valid' then
    return jsonb_build_object('outcome', 'invalid');
  end if;

  -- Atomic single check-in: unique constraint guarantees one winner (FR-TKT-10).
  begin
    insert into public.check_ins (ticket_id, volunteer_id)
    values (v_ticket.id, v_user);
  exception when unique_violation then
    return jsonb_build_object('outcome', 'alreadyUsed');
  end;

  update public.tickets set status = 'used' where id = v_ticket.id;
  update public.events
     set checked_in_count = checked_in_count + 1
   where id = v_ticket.event_id;

  return jsonb_build_object('outcome', 'success');
end;
$$;

-- ----------------------------------------------------------------------------
-- submit_event_for_review — validates completeness, then pending (UC-01)
-- ----------------------------------------------------------------------------
create or replace function public.submit_event_for_review(p_event_id uuid)
returns void
language plpgsql security definer
as $$
declare
  v_user uuid := auth.uid();
  v_event public.events%rowtype;
begin
  select * into v_event from public.events where id = p_event_id;
  if not found then
    raise exception 'event not found';
  end if;

  if v_event.organizer_id <> v_user and not public.is_admin() then
    raise exception 'permission denied';
  end if;

  if v_event.status not in ('draft', 'rejected') then
    raise exception 'only draft or rejected events can be submitted';
  end if;

  if v_event.title is null or length(trim(v_event.title)) < 3
     or v_event.description is null or length(trim(v_event.description)) < 10
     or v_event.venue is null or length(trim(v_event.venue)) < 3
     or v_event.capacity <= 0 then
    raise exception 'event information is incomplete';
  end if;

  update public.events set status = 'pending_review' where id = p_event_id;
end;
$$;

-- ----------------------------------------------------------------------------
-- approve_event / reject_event — admin decisions + audit + notify (UC-02)
-- ----------------------------------------------------------------------------
create or replace function public.approve_event(p_event_id uuid)
returns void
language plpgsql security definer
as $$
declare
  v_admin uuid := auth.uid();
  v_event public.events%rowtype;
begin
  if not public.is_admin() then
    raise exception 'permission denied';
  end if;

  select * into v_event from public.events where id = p_event_id;
  if not found then
    raise exception 'event not found';
  end if;

  if v_event.status <> 'pending_review' then
    raise exception 'event is not awaiting review';
  end if;

  update public.events set status = 'approved' where id = p_event_id;

  insert into public.event_reviews (event_id, admin_id, decision)
  values (p_event_id, v_admin, 'approved');

  insert into public.audit_records (admin_id, action, affected_table, affected_id, details)
  values (v_admin, 'event_approved', 'events', p_event_id, v_event.title);

  insert into public.notifications (user_id, type, title, body, related_event_id)
  values (
    v_event.organizer_id,
    'review_decision',
    'Event approved',
    'Your event "' || v_event.title || '" has been approved and is now public.',
    p_event_id
  );
end;
$$;

create or replace function public.reject_event(p_event_id uuid, p_reason text)
returns void
language plpgsql security definer
as $$
declare
  v_admin uuid := auth.uid();
  v_event public.events%rowtype;
begin
  if not public.is_admin() then
    raise exception 'permission denied';
  end if;

  if p_reason is null or length(trim(p_reason)) < 10 then
    raise exception 'a rejection reason of at least 10 characters is required';
  end if;

  select * into v_event from public.events where id = p_event_id;
  if not found then
    raise exception 'event not found';
  end if;

  if v_event.status <> 'pending_review' then
    raise exception 'event is not awaiting review';
  end if;

  update public.events
     set status = 'rejected', rejection_reason = trim(p_reason)
   where id = p_event_id;

  insert into public.event_reviews (event_id, admin_id, decision, reason)
  values (p_event_id, v_admin, 'rejected', trim(p_reason));

  insert into public.audit_records (admin_id, action, affected_table, affected_id, details)
  values (v_admin, 'event_rejected', 'events', p_event_id, v_event.title);

  insert into public.notifications (user_id, type, title, body, related_event_id)
  values (
    v_event.organizer_id,
    'review_decision',
    'Event rejected',
    'Your event "' || v_event.title || '" was rejected: ' || trim(p_reason),
    p_event_id
  );
end;
$$;

-- ----------------------------------------------------------------------------
-- decide_seat_request — capacity changes only on approval (FR-SEA-06/07)
-- ----------------------------------------------------------------------------
create or replace function public.decide_seat_request(
  p_request_id uuid,
  p_approved boolean
)
returns void
language plpgsql security definer
as $$
declare
  v_admin uuid := auth.uid();
  v_req public.seat_requests%rowtype;
  v_event public.events%rowtype;
begin
  if not public.is_admin() then
    raise exception 'permission denied';
  end if;

  select * into v_req from public.seat_requests where id = p_request_id;
  if not found then
    raise exception 'request not found';
  end if;

  if v_req.status <> 'pending' then
    raise exception 'request already decided';
  end if;

  select * into v_event from public.events where id = v_req.event_id;

  update public.seat_requests
     set status = case when p_approved then 'approved' else 'rejected' end,
         decided_by = v_admin,
         decided_at = now()
   where id = p_request_id;

  if p_approved then
    update public.events
       set capacity = capacity + v_req.quantity
     where id = v_req.event_id;
  end if;

  insert into public.audit_records (admin_id, action, affected_table, affected_id, details)
  values (
    v_admin,
    case when p_approved then 'seat_request_approved' else 'seat_request_rejected' end,
    'seat_requests',
    p_request_id,
    'Event: ' || v_event.title || ' (+' || v_req.quantity || ' seats)'
  );

  insert into public.notifications (user_id, type, title, body, related_event_id)
  values (
    v_req.organizer_id,
    'seat_request_decision',
    case when p_approved then 'Seat request approved' else 'Seat request rejected' end,
    case when p_approved
      then 'Your request for +' || v_req.quantity || ' seats on "' || v_event.title || '" was approved.'
      else 'Your seat request for "' || v_event.title || '" was rejected. Capacity is unchanged.'
    end,
    v_req.event_id
  );
end;
$$;

-- ----------------------------------------------------------------------------
-- cancel_event — invalidates tickets + notifies (FR-EVT-13/14, UC-06)
-- ----------------------------------------------------------------------------
create or replace function public.cancel_event(p_event_id uuid)
returns void
language plpgsql security definer
as $$
declare
  v_user uuid := auth.uid();
  v_event public.events%rowtype;
  v_reg record;
begin
  select * into v_event from public.events where id = p_event_id;
  if not found then
    raise exception 'event not found';
  end if;

  if v_event.organizer_id <> v_user and not public.is_admin() then
    raise exception 'permission denied';
  end if;

  if v_event.status = 'cancelled' then
    return; -- idempotent
  end if;

  update public.events set status = 'cancelled' where id = p_event_id;

  update public.tickets
     set status = 'invalidated'
   where event_id = p_event_id and status = 'valid';

  for v_reg in
    select attendee_id from public.registrations
     where event_id = p_event_id and status = 'confirmed'
  loop
    insert into public.notifications (user_id, type, title, body, related_event_id)
    values (
      v_reg.attendee_id,
      'event_cancelled',
      'Event cancelled',
      'The event "' || v_event.title || '" has been cancelled. Your ticket is no longer valid.',
      p_event_id
    );
  end loop;

  if public.is_admin() then
    insert into public.audit_records (admin_id, action, affected_table, affected_id, details)
    values (v_user, 'event_cancelled', 'events', p_event_id, v_event.title);
  end if;
end;
$$;

-- ============================================================================
-- ROW LEVEL SECURITY (Section 11.3) — deny by default
-- ============================================================================
alter table public.profiles enable row level security;
alter table public.categories enable row level security;
alter table public.events enable row level security;
alter table public.event_reviews enable row level security;
alter table public.registrations enable row level security;
alter table public.tickets enable row level security;
alter table public.check_ins enable row level security;
alter table public.volunteer_assignments enable row level security;
alter table public.seat_requests enable row level security;
alter table public.notifications enable row level security;
alter table public.feedback enable row level security;
alter table public.event_reports enable row level security;
alter table public.audit_records enable row level security;
alter table public.platform_settings enable row level security;

-- profiles: own row + admin read; own insert (sign-up); own update.
create policy profiles_select on public.profiles
  for select using (id = auth.uid() or public.is_admin());

create policy profiles_insert on public.profiles
  for insert with check (id = auth.uid());

create policy profiles_update on public.profiles
  for update using (id = auth.uid() or public.is_admin())
  with check (id = auth.uid() or public.is_admin());

-- categories: public read (active), admin write.
create policy categories_select on public.categories
  for select using (is_active = true or public.is_admin());

create policy categories_write on public.categories
  for all using (public.is_admin()) with check (public.is_admin());

-- events: approved are public; owners + admins see all; owners insert/update own.
create policy events_select on public.events
  for select using (
    status = 'approved'
    or organizer_id = auth.uid()
    or public.is_admin()
  );

create policy events_insert on public.events
  for insert with check (organizer_id = auth.uid());

create policy events_update on public.events
  for update using (organizer_id = auth.uid() or public.is_admin())
  with check (organizer_id = auth.uid() or public.is_admin());

create policy events_delete on public.events
  for delete using (public.is_admin());

-- event_reviews: admin only.
create policy event_reviews_all on public.event_reviews
  for all using (public.is_admin()) with check (public.is_admin());

-- registrations: own rows; event owners + admins for their events.
create policy registrations_select on public.registrations
  for select using (
    attendee_id = auth.uid()
    or exists (
      select 1 from public.events e
       where e.id = registrations.event_id
         and (e.organizer_id = auth.uid() or public.is_admin())
    )
  );

create policy registrations_insert on public.registrations
  for insert with check (attendee_id = auth.uid());

create policy registrations_update on public.registrations
  for update using (
    attendee_id = auth.uid()
    or exists (
      select 1 from public.events e
       where e.id = registrations.event_id
         and (e.organizer_id = auth.uid() or public.is_admin())
    )
  );

-- tickets: own tickets; event owners + assigned volunteers + admins.
create policy tickets_select on public.tickets
  for select using (
    exists (
      select 1 from public.registrations r
       where r.id = tickets.registration_id and r.attendee_id = auth.uid()
    )
    or exists (
      select 1 from public.events e
       where e.id = tickets.event_id
         and (e.organizer_id = auth.uid() or public.is_admin())
    )
    or exists (
      select 1 from public.volunteer_assignments va
       where va.event_id = tickets.event_id and va.volunteer_id = auth.uid()
    )
  );

-- check_ins: event owners + volunteers of the event + admins.
create policy check_ins_select on public.check_ins
  for select using (
    exists (
      select 1 from public.tickets t
      join public.events e on e.id = t.event_id
       where t.id = check_ins.ticket_id
         and (e.organizer_id = auth.uid() or public.is_admin())
    )
    or volunteer_id = auth.uid()
  );

-- volunteer_assignments: own assignments; event owners + admins.
create policy volunteer_assignments_select on public.volunteer_assignments
  for select using (
    volunteer_id = auth.uid()
    or exists (
      select 1 from public.events e
       where e.id = volunteer_assignments.event_id
         and (e.organizer_id = auth.uid() or public.is_admin())
    )
  );

create policy volunteer_assignments_write on public.volunteer_assignments
  for all using (
    exists (
      select 1 from public.events e
       where e.id = volunteer_assignments.event_id
         and (e.organizer_id = auth.uid() or public.is_admin())
    )
  ) with check (
    exists (
      select 1 from public.events e
       where e.id = volunteer_assignments.event_id
         and (e.organizer_id = auth.uid() or public.is_admin())
    )
  );

-- seat_requests: own requests; admins.
create policy seat_requests_select on public.seat_requests
  for select using (organizer_id = auth.uid() or public.is_admin());

create policy seat_requests_insert on public.seat_requests
  for insert with check (organizer_id = auth.uid());

-- notifications: own only (writes happen via RPCs / service role).
create policy notifications_select on public.notifications
  for select using (user_id = auth.uid());

create policy notifications_update on public.notifications
  for update using (user_id = auth.uid()) with check (user_id = auth.uid());

-- feedback: own submissions; event owners + admins view.
create policy feedback_select on public.feedback
  for select using (
    attendee_id = auth.uid()
    or exists (
      select 1 from public.events e
       where e.id = feedback.event_id
         and (e.organizer_id = auth.uid() or public.is_admin())
    )
  );

create policy feedback_insert on public.feedback
  for insert with check (attendee_id = auth.uid());

-- event_reports: own reports; admins.
create policy event_reports_select on public.event_reports
  for select using (reported_by = auth.uid() or public.is_admin());

create policy event_reports_insert on public.event_reports
  for insert with check (reported_by = auth.uid());

create policy event_reports_update on public.event_reports
  for update using (public.is_admin()) with check (public.is_admin());

-- audit_records: admin read-only.
create policy audit_records_select on public.audit_records
  for select using (public.is_admin());

-- platform_settings: admin read/write.
create policy platform_settings_all on public.platform_settings
  for all using (public.is_admin()) with check (public.is_admin());

-- ============================================================================
-- STORAGE — posters bucket (FR-EVT-03, IF-SW-03)
-- ============================================================================
insert into storage.buckets (id, name, public)
values ('posters', 'posters', true)
on conflict (id) do nothing;

-- Anyone authenticated can upload (organizers only in practice via RLS on events).
create policy posters_insert on storage.objects
  for insert to authenticated
  with check (bucket_id = 'posters');

create policy posters_update on storage.objects
  for update to authenticated
  using (bucket_id = 'posters')
  with check (bucket_id = 'posters');

create policy posters_select on storage.objects
  for select to public
  using (bucket_id = 'posters');

-- ============================================================================
-- REALTIME — notifications for the signed-in user (FR-NTF-07)
-- ============================================================================
alter publication supabase_realtime add table public.notifications;

-- ============================================================================
-- DEFAULT PLATFORM SETTINGS (FR-ADM-06)
-- ============================================================================
insert into public.platform_settings (key, value, description) values
  ('registration_open', 'true', 'Master switch for new registrations'),
  ('max_seats_per_request', '3', 'Maximum additional seats per request'),
  ('reminder_hours_before', '24', 'Hours before event to send reminders'),
  ('feedback_enabled', 'true', 'Whether attendee feedback is open')
on conflict (key) do nothing;

-- ============================================================================
-- DEFAULT CATEGORIES
-- ============================================================================
insert into public.categories (name) values
  ('Conference'),
  ('Workshop'),
  ('Seminar'),
  ('Competition'),
  ('Social'),
  ('Sports'),
  ('Cultural'),
  ('Other')
on conflict (name) do nothing;
