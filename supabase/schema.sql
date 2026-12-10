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

-- Security and confirmation-flow hardening for new installations. This block
-- mirrors supabase/migrations/20261208000000_security_and_signup.sql.
-- EventPulse security and sign-up hardening. Apply once to an existing schema;
-- schema.sql includes this same migration for new installations.
begin;

-- A disabled account's existing JWT must not retain protected access.
create or replace function public.is_active_user()
returns boolean language sql stable security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
  select exists(select 1 from public.profiles where id = auth.uid() and account_status = 'active');
$$;

create or replace function public.current_role()
returns text language sql stable security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
  select role from public.profiles where id = auth.uid() and account_status = 'active';
$$;

-- Auth creates the profile in the same transaction even when email confirmation
-- means the newly created user does not yet have an authenticated session.
-- Public metadata can choose only attendee or organizer, never elevated roles.
create or replace function public.create_profile_for_new_user()
returns trigger language plpgsql security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
begin
  insert into public.profiles (id, email, full_name, phone, role, university, department, organization_name)
  values (
    new.id, coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data->>'full_name', ''),
    coalesce(new.raw_user_meta_data->>'phone', ''),
    case when new.raw_user_meta_data->>'role' = 'organizer' then 'organizer' else 'attendee' end,
    nullif(new.raw_user_meta_data->>'university', ''),
    nullif(new.raw_user_meta_data->>'department', ''),
    nullif(new.raw_user_meta_data->>'organization_name', '')
  ) on conflict (id) do nothing;
  return new;
end;
$$;
drop trigger if exists eventpulse_create_profile on auth.users;
create trigger eventpulse_create_profile after insert on auth.users
  for each row execute function public.create_profile_for_new_user();
revoke all on function public.create_profile_for_new_user() from public, anon, authenticated;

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

-- A user cannot change their own role/status or create a privileged profile.
drop policy if exists profiles_insert on public.profiles;
drop policy if exists profiles_update on public.profiles;
create policy profiles_update on public.profiles for update
  using (id = auth.uid() and public.is_active_user())
  with check (id = auth.uid() and public.is_active_user());
revoke insert, update, delete on public.profiles from public, anon, authenticated;
grant update (full_name, phone, university, department, organization_name, avatar_url, fcm_token, push_enabled, email_enabled)
  on public.profiles to authenticated;

create or replace function public.request_account_deletion()
returns void language plpgsql security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
begin
  if auth.uid() is null or not public.is_active_user() then raise exception 'permission denied'; end if;
  update public.profiles set account_status = 'deletion_requested', fcm_token = null where id = auth.uid();
end;
$$;

create or replace function public.set_account_status(p_user_id uuid, p_status text)
returns void language plpgsql security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
declare v_target public.profiles%rowtype;
begin
  if not public.is_admin() then raise exception 'permission denied'; end if;
  if p_status not in ('active', 'suspended') then raise exception 'invalid account status'; end if;
  select * into v_target from public.profiles where id = p_user_id for update;
  if not found then raise exception 'account not found'; end if;
  if v_target.role = 'admin' then raise exception 'administrator status cannot be changed here'; end if;
  if v_target.account_status not in ('active', 'suspended') then
    raise exception 'account deletion requests require separate handling';
  end if;
  update public.profiles set account_status = p_status where id = p_user_id;
  insert into public.audit_records(admin_id, action, affected_table, affected_id, details)
  values (auth.uid(), 'account_' || p_status, 'profiles', p_user_id, null);
end;
$$;

-- Narrow, non-recursive helpers for event visibility.
create or replace function public.has_event_registration(p_event_id uuid)
returns boolean language sql stable security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
  select exists(select 1 from public.registrations where event_id = p_event_id and attendee_id = auth.uid() and status = 'confirmed');
$$;
create or replace function public.has_event_assignment(p_event_id uuid)
returns boolean language sql stable security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
  select exists(select 1 from public.volunteer_assignments where event_id = p_event_id and volunteer_id = auth.uid());
$$;

drop policy if exists events_select on public.events;
create policy events_select on public.events for select using (
  (auth.uid() is null or public.is_active_user()) and (
    status = 'approved' or organizer_id = auth.uid() or public.is_admin()
    or public.has_event_registration(id) or public.has_event_assignment(id)
  )
);
drop policy if exists events_insert on public.events;
create policy events_insert on public.events for insert with check (
  public.is_active_user() and public.current_role() in ('organizer','admin')
  and organizer_id = auth.uid() and status = 'draft' and registration_count = 0
  and checked_in_count = 0 and rejection_reason is null
);
drop policy if exists events_update on public.events;
create policy events_update on public.events for update
  using (public.is_active_user() and (organizer_id = auth.uid() or public.is_admin()) and status in ('draft','rejected'))
  with check (public.is_active_user() and (organizer_id = auth.uid() or public.is_admin()) and status in ('draft','rejected'));
revoke update on public.events from public, anon, authenticated;
grant update (title, description, category_id, event_date, start_time, end_time, venue, capacity, poster_url, contact_email, contact_phone)
  on public.events to authenticated;

-- Registration and review state changes must pass through transactional RPCs.
drop policy if exists registrations_insert on public.registrations;
drop policy if exists registrations_update on public.registrations;
revoke insert, update, delete on public.registrations from public, anon, authenticated;
revoke insert, update, delete on public.event_reviews from public, anon, authenticated;

-- Ordinary clients can only mark notifications as read, not forge their content.
revoke update on public.notifications from public, anon, authenticated;
grant update (is_read) on public.notifications to authenticated;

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

-- Settings are not directly readable by attendees; use a narrow boolean helper.
create or replace function public.feedback_is_enabled()
returns boolean language sql stable security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
  select coalesce((select value = 'true' from public.platform_settings where key = 'feedback_enabled'), true);
$$;

drop policy if exists feedback_insert on public.feedback;
create policy feedback_insert on public.feedback for insert with check (
  public.is_active_user() and attendee_id = auth.uid()
  and public.feedback_is_enabled()
  and exists (select 1 from public.registrations r join public.events e on e.id = r.event_id
              where r.event_id = feedback.event_id and r.attendee_id = auth.uid()
                and r.status = 'confirmed' and e.status = 'approved' and e.end_time <= now())
);

drop policy if exists event_reports_insert on public.event_reports;
create policy event_reports_insert on public.event_reports for insert with check (
  public.is_active_user() and reported_by = auth.uid() and status = 'open'
  and length(trim(reason)) > 0
  and exists (select 1 from public.events e where e.id = event_id and e.status = 'approved')
);

-- Any permissive policy is additionally constrained for a suspended/deleted
-- authenticated principal. Anonymous public event/category reads remain possible.
do $$
declare tbl text;
begin
  foreach tbl in array array['categories','events','event_reviews','registrations','tickets','check_ins',
    'volunteer_assignments','seat_requests','notifications','feedback','event_reports','audit_records','platform_settings'] loop
    execute format('drop policy if exists active_account_access on public.%I', tbl);
    execute format('create policy active_account_access on public.%I as restrictive for all using (auth.uid() is null or public.is_active_user()) with check (auth.uid() is null or public.is_active_user())', tbl);
  end loop;
end;
$$;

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

-- Registration is serialized on the event row, closes at start, and issues
-- one opaque, high-entropy code. A repeated request returns its real status.
create or replace function public.register_for_event(p_event_id uuid)
returns jsonb language plpgsql security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
declare
  v_user uuid := auth.uid(); v_event public.events%rowtype; v_ticket public.tickets%rowtype;
  v_registration_id uuid;
begin
  if v_user is null or not public.is_active_user() then raise exception 'permission denied'; end if;
  select * into v_event from public.events where id = p_event_id for update;
  if not found then raise exception 'event not found'; end if;
  select t.* into v_ticket from public.registrations r join public.tickets t on t.registration_id = r.id
    where r.event_id = p_event_id and r.attendee_id = v_user and r.status = 'confirmed';
  if found then
    return jsonb_build_object('id', v_ticket.id, 'registration_id', v_ticket.registration_id,
      'event_id', p_event_id, 'ticket_code', v_ticket.ticket_code, 'status', v_ticket.status);
  end if;
  if v_event.status <> 'approved' then raise exception 'event is not open for registration'; end if;
  if v_event.start_time <= now() then raise exception 'registration is closed for this event'; end if;
  if not coalesce((select value = 'true' from public.platform_settings where key = 'registration_open'), true) then
    raise exception 'registration is temporarily closed';
  end if;
  if v_event.registration_count >= v_event.capacity then raise exception 'event is full'; end if;
  insert into public.registrations(event_id, attendee_id) values (p_event_id, v_user) returning id into v_registration_id;
  insert into public.tickets(registration_id, event_id, ticket_code)
    values (v_registration_id, p_event_id, 'EP-' || upper(encode(gen_random_bytes(16), 'hex')))
    returning * into v_ticket;
  update public.events set registration_count = registration_count + 1 where id = p_event_id;
  insert into public.notifications(user_id, type, title, body, related_event_id)
    values (v_user, 'registration_confirmed', 'Registration confirmed',
      'You are registered for "' || v_event.title || '". Your QR ticket is ready.', p_event_id);
  return jsonb_build_object('id', v_ticket.id, 'registration_id', v_registration_id,
    'event_id', p_event_id, 'ticket_code', v_ticket.ticket_code, 'status', v_ticket.status);
end;
$$;

-- Serialize verification with cancellation and other scans on the event row.
create or replace function public.verify_ticket(p_ticket_code text, p_event_id uuid)
returns jsonb language plpgsql security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
declare v_user uuid := auth.uid(); v_ticket public.tickets%rowtype; v_event public.events%rowtype;
begin
  if v_user is null or not public.is_active_user() then raise exception 'permission denied'; end if;
  select * into v_event from public.events where id = p_event_id for update;
  if not found then return jsonb_build_object('outcome','invalid'); end if;
  if not public.has_event_assignment(p_event_id) and v_event.organizer_id <> v_user and not public.is_admin() then
    return jsonb_build_object('outcome','notAssigned');
  end if;
  if v_event.status = 'cancelled' then return jsonb_build_object('outcome','cancelledEvent'); end if;
  if v_event.status <> 'approved' then return jsonb_build_object('outcome','invalid'); end if;
  select * into v_ticket from public.tickets where ticket_code = p_ticket_code for update;
  if not found then return jsonb_build_object('outcome','invalid'); end if;
  if v_ticket.event_id <> p_event_id then return jsonb_build_object('outcome','wrongEvent'); end if;
  if v_ticket.status = 'used' then return jsonb_build_object('outcome','alreadyUsed'); end if;
  if v_ticket.status <> 'valid' then return jsonb_build_object('outcome','invalid'); end if;
  begin
    insert into public.check_ins(ticket_id, volunteer_id) values (v_ticket.id, v_user);
  exception when unique_violation then
    return jsonb_build_object('outcome','alreadyUsed');
  end;
  update public.tickets set status = 'used' where id = v_ticket.id;
  update public.events set checked_in_count = checked_in_count + 1 where id = p_event_id;
  return jsonb_build_object('outcome','success');
end;
$$;

-- Require authenticated active callers and lock the affected rows for decisions.
-- This closes NULL-auth bypasses and duplicate simultaneous admin decisions.
create or replace function public.submit_event_for_review(p_event_id uuid)
returns void language plpgsql security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
declare v_user uuid := auth.uid(); v_event public.events%rowtype;
begin
  if v_user is null or not public.is_active_user() then raise exception 'permission denied'; end if;
  select * into v_event from public.events where id = p_event_id for update;
  if not found then raise exception 'event not found'; end if;
  if v_event.organizer_id <> v_user and not public.is_admin() then raise exception 'permission denied'; end if;
  if v_event.status not in ('draft','rejected') then raise exception 'only draft or rejected events can be submitted'; end if;
  if length(trim(v_event.title)) < 3 or length(trim(v_event.description)) < 10
    or length(trim(v_event.venue)) < 3 or v_event.capacity <= 0 or v_event.start_time <= now() then
    raise exception 'event information is incomplete or the event has already started';
  end if;
  update public.events set status = 'pending_review', rejection_reason = null where id = p_event_id;
end;
$$;

create or replace function public.approve_event(p_event_id uuid)
returns void language plpgsql security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
declare v_admin uuid := auth.uid(); v_event public.events%rowtype;
begin
  if not public.is_admin() then raise exception 'permission denied'; end if;
  select * into v_event from public.events where id = p_event_id for update;
  if not found then raise exception 'event not found'; end if;
  if v_event.status <> 'pending_review' then raise exception 'event is not awaiting review'; end if;
  update public.events set status = 'approved', rejection_reason = null where id = p_event_id;
  insert into public.event_reviews(event_id, admin_id, decision) values (p_event_id, v_admin, 'approved');
  insert into public.audit_records(admin_id, action, affected_table, affected_id, details)
    values (v_admin, 'event_approved', 'events', p_event_id, v_event.title);
  insert into public.notifications(user_id, type, title, body, related_event_id)
    values (v_event.organizer_id, 'review_decision', 'Event approved',
      'Your event "' || v_event.title || '" has been approved and is now public.', p_event_id);
end;
$$;

create or replace function public.reject_event(p_event_id uuid, p_reason text)
returns void language plpgsql security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
declare v_admin uuid := auth.uid(); v_event public.events%rowtype;
begin
  if not public.is_admin() then raise exception 'permission denied'; end if;
  if p_reason is null or length(trim(p_reason)) < 10 then raise exception 'a rejection reason of at least 10 characters is required'; end if;
  select * into v_event from public.events where id = p_event_id for update;
  if not found then raise exception 'event not found'; end if;
  if v_event.status <> 'pending_review' then raise exception 'event is not awaiting review'; end if;
  update public.events set status = 'rejected', rejection_reason = trim(p_reason) where id = p_event_id;
  insert into public.event_reviews(event_id, admin_id, decision, reason) values (p_event_id, v_admin, 'rejected', trim(p_reason));
  insert into public.audit_records(admin_id, action, affected_table, affected_id, details)
    values (v_admin, 'event_rejected', 'events', p_event_id, v_event.title);
  insert into public.notifications(user_id, type, title, body, related_event_id)
    values (v_event.organizer_id, 'review_decision', 'Event rejected',
      'Your event "' || v_event.title || '" was rejected: ' || trim(p_reason), p_event_id);
end;
$$;

create or replace function public.decide_seat_request(p_request_id uuid, p_approved boolean)
returns void language plpgsql security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
declare v_admin uuid := auth.uid(); v_req public.seat_requests%rowtype; v_event public.events%rowtype;
begin
  if not public.is_admin() then raise exception 'permission denied'; end if;
  if p_approved is null then raise exception 'decision required'; end if;
  select * into v_req from public.seat_requests where id = p_request_id for update;
  if not found then raise exception 'request not found'; end if;
  if v_req.status <> 'pending' then raise exception 'request already decided'; end if;
  select * into v_event from public.events where id = v_req.event_id for update;
  if v_event.status <> 'approved' then raise exception 'event is not active'; end if;
  update public.seat_requests set status = case when p_approved then 'approved' else 'rejected' end,
    decided_by = v_admin, decided_at = now() where id = p_request_id;
  if p_approved then update public.events set capacity = capacity + v_req.quantity where id = v_req.event_id; end if;
  insert into public.audit_records(admin_id, action, affected_table, affected_id, details)
    values (v_admin, case when p_approved then 'seat_request_approved' else 'seat_request_rejected' end,
      'seat_requests', p_request_id, 'Event: ' || v_event.title || ' (+' || v_req.quantity || ' seats)');
  insert into public.notifications(user_id, type, title, body, related_event_id)
    values (v_req.organizer_id, 'seat_request_decision',
      case when p_approved then 'Seat request approved' else 'Seat request rejected' end,
      case when p_approved then 'Your request for +' || v_req.quantity || ' seats on "' || v_event.title || '" was approved.'
        else 'Your seat request for "' || v_event.title || '" was rejected. Capacity is unchanged.' end, v_req.event_id);
end;
$$;

create or replace function public.cancel_event(p_event_id uuid)
returns void language plpgsql security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
declare v_user uuid := auth.uid(); v_event public.events%rowtype;
begin
  if v_user is null or not public.is_active_user() then raise exception 'permission denied'; end if;
  select * into v_event from public.events where id = p_event_id for update;
  if not found then raise exception 'event not found'; end if;
  if v_event.organizer_id <> v_user and not public.is_admin() then raise exception 'permission denied'; end if;
  if v_event.status = 'cancelled' then return; end if;
  update public.events set status = 'cancelled' where id = p_event_id;
  update public.tickets set status = 'invalidated' where event_id = p_event_id and status = 'valid';
  insert into public.notifications(user_id, type, title, body, related_event_id)
    select attendee_id, 'event_cancelled', 'Event cancelled',
      'The event "' || v_event.title || '" has been cancelled. Your ticket is no longer valid.', p_event_id
    from public.registrations where event_id = p_event_id and status = 'confirmed';
  if public.is_admin() then
    insert into public.audit_records(admin_id, action, affected_table, affected_id, details)
      values (v_user, 'event_cancelled', 'events', p_event_id, v_event.title);
  end if;
end;
$$;

-- Organizer report: expose only the event's attendee fields, not whole profiles.
create or replace function public.event_registration_list(p_event_id uuid)
returns setof jsonb language plpgsql stable security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
begin
  if not public.is_active_user() or not exists (
    select 1 from public.events e where e.id = p_event_id and (e.organizer_id = auth.uid() or public.is_admin())
  ) then raise exception 'permission denied'; end if;
  return query select jsonb_build_object(
    'id', r.id, 'event_id', r.event_id, 'attendee_id', r.attendee_id, 'status', r.status,
    'created_at', r.created_at, 'profiles', jsonb_build_object('full_name', p.full_name, 'email', p.email),
    'tickets', jsonb_build_object('ticket_code', t.ticket_code), 'checked_in', coalesce(t.status = 'used', false)
  ) from public.registrations r join public.profiles p on p.id = r.attendee_id
    left join public.tickets t on t.registration_id = r.id
    where r.event_id = p_event_id and r.status = 'confirmed' order by r.created_at;
end;
$$;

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

-- Privileged business operations are callable by authenticated users only;
-- each function still performs its own authorization check.
revoke all on function public.register_for_event(uuid), public.verify_ticket(text,uuid),
  public.submit_event_for_review(uuid), public.approve_event(uuid), public.reject_event(uuid,text),
  public.decide_seat_request(uuid,boolean), public.cancel_event(uuid),
  public.request_account_deletion(), public.set_account_status(uuid,text), public.event_registration_list(uuid)
  from public, anon;
grant execute on function public.register_for_event(uuid), public.verify_ticket(text,uuid),
  public.submit_event_for_review(uuid), public.approve_event(uuid), public.reject_event(uuid,text),
  public.decide_seat_request(uuid,boolean), public.cancel_event(uuid),
  public.request_account_deletion(), public.set_account_status(uuid,text), public.event_registration_list(uuid)
  to authenticated;

alter function public.is_admin() set search_path = pg_catalog, public, extensions, pg_temp;
commit;

-- Event integrity and push-token privacy for new installations.
-- Protect event history and bind one FCM token to at most one account.
-- Apply after 20261208000001. This is a new version for databases that have
-- already recorded earlier migrations. No existing rows are deleted here.
begin;

-- Do not silently choose an owner for tokens already shared by old clients.
-- Review/reconcile duplicates on a restored copy before retrying the upgrade.
do $$
begin
  if exists (
    select 1 from public.profiles where fcm_token is not null
    group by fcm_token having count(*) > 1
  ) then
    raise exception 'duplicate push tokens exist; review and reconcile them before this upgrade';
  end if;
  if exists (select 1 from public.profiles where octet_length(fcm_token) > 2048) then
    raise exception 'an oversized push token exists; review it before this upgrade';
  end if;
end;
$$;

-- Client-side event deletion bypassed cancellation, notification and ticket
-- invalidation, and cascaded through registration/check-in history. All app
-- roles must use cancel_event instead. Trusted maintenance is separate.
drop policy if exists events_delete on public.events;
revoke delete on public.events from public, anon, authenticated;

-- A shared Android device must not retain the same push target on two accounts.
-- The token itself is never returned to callers or included in errors. This
-- remains a one-device-per-profile design; it does not provide multi-device
-- notification delivery.
create unique index if not exists uq_profiles_fcm_token
  on public.profiles(fcm_token) where fcm_token is not null;
revoke update (fcm_token) on public.profiles from public, anon, authenticated;

create or replace function public.bind_push_token(p_user_id uuid, p_token text)
returns void language plpgsql security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
begin
  if auth.uid() is distinct from p_user_id or not public.is_active_user() then
    raise exception 'permission denied';
  end if;
  if p_token is null or length(p_token) < 16 or octet_length(p_token) > 2048
     or length(trim(p_token)) <> length(p_token) then
    raise exception 'invalid push token';
  end if;
  -- Concurrent claims for the same token must serialize, including the first
  -- claim when no profile currently owns it. Hash collisions only serialize.
  perform pg_advisory_xact_lock(hashtextextended('eventpulse-push:' || p_token, 0));
  update public.profiles set fcm_token = null
    where fcm_token = p_token and id <> p_user_id;
  update public.profiles set fcm_token = p_token
    where id = p_user_id and account_status = 'active';
  if not found then raise exception 'permission denied'; end if;
end;
$$;

create or replace function public.clear_push_token(p_user_id uuid)
returns void language plpgsql security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
begin
  if auth.uid() is distinct from p_user_id or not public.is_active_user() then
    raise exception 'permission denied';
  end if;
  update public.profiles set fcm_token = null where id = p_user_id;
end;
$$;
revoke all on function public.bind_push_token(uuid,text), public.clear_push_token(uuid)
  from public, anon, authenticated;
grant execute on function public.bind_push_token(uuid,text), public.clear_push_token(uuid)
  to authenticated;

-- Webhook attempts must not both send while a prior attempt is in flight.
-- Claims are server-only and expire to permit recovery from a crashed worker.
-- This reduces simultaneous duplicates; it cannot guarantee exactly-once
-- delivery when a provider accepts a message but its response/record is lost.
create table if not exists public.delivery_claims (
  channel text not null check (channel in ('push','email')),
  source_id uuid not null,
  claim_id uuid not null,
  state text not null check (state in ('processing','sent')),
  lease_until timestamptz not null,
  primary key (channel, source_id)
);
alter table public.delivery_claims enable row level security;
revoke all on public.delivery_claims from public, anon, authenticated;

create or replace function public.claim_delivery(p_channel text, p_source_id uuid, p_claim_id uuid)
returns text language plpgsql security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
declare v_claim public.delivery_claims%rowtype;
begin
  if p_channel is null or p_channel not in ('push','email') or p_source_id is null or p_claim_id is null then
    raise exception 'invalid delivery claim';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('eventpulse-delivery:' || p_channel || ':' || p_source_id::text, 0));
  -- Honor successful deliveries recorded before this migration as well.
  if exists (select 1 from public.delivery_attempts where channel = p_channel
      and source_id = p_source_id and outcome = 'sent') then return 'sent'; end if;
  select * into v_claim from public.delivery_claims where channel = p_channel and source_id = p_source_id;
  if found then
    if v_claim.state = 'sent' then return 'sent'; end if;
    if v_claim.lease_until > clock_timestamp() then return 'busy'; end if;
  end if;
  insert into public.delivery_claims(channel, source_id, claim_id, state, lease_until)
    values (p_channel, p_source_id, p_claim_id, 'processing', clock_timestamp() + interval '5 minutes')
    on conflict (channel, source_id) do update set claim_id = excluded.claim_id,
      state = excluded.state, lease_until = excluded.lease_until;
  return 'claimed';
end;
$$;

create or replace function public.finish_delivery(
  p_channel text, p_source_id uuid, p_claim_id uuid, p_outcome text,
  p_reason text default null, p_provider_status integer default null
)
returns boolean language plpgsql security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
begin
  if p_channel is null or p_channel not in ('push','email') or p_source_id is null or p_claim_id is null
     or p_outcome is null or p_outcome not in ('sent','failed','skipped')
     or (p_reason is not null and length(p_reason) > 100)
     or (p_provider_status is not null and (p_provider_status < 100 or p_provider_status > 599)) then
    raise exception 'invalid delivery result';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('eventpulse-delivery:' || p_channel || ':' || p_source_id::text, 0));
  if p_outcome = 'sent' then
    update public.delivery_claims set state = 'sent'
      where channel = p_channel and source_id = p_source_id and claim_id = p_claim_id and state = 'processing';
  else
    delete from public.delivery_claims
      where channel = p_channel and source_id = p_source_id and claim_id = p_claim_id and state = 'processing';
  end if;
  if not found then return false; end if;
  insert into public.delivery_attempts(channel, source_id, outcome, reason, provider_status)
    values (p_channel, p_source_id, p_outcome, p_reason, p_provider_status);
  return true;
end;
$$;
revoke all on function public.claim_delivery(text,uuid,uuid), public.finish_delivery(text,uuid,uuid,text,text,integer)
  from public, anon, authenticated;
grant execute on function public.claim_delivery(text,uuid,uuid), public.finish_delivery(text,uuid,uuid,text,text,integer)
  to service_role;

-- A suspended account must not resume delivery to an old device if an admin
-- later reactivates it. The user can bind their current token after signing in.
create or replace function public.set_account_status(p_user_id uuid, p_status text)
returns void language plpgsql security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
declare v_target public.profiles%rowtype;
begin
  if not public.is_admin() then raise exception 'permission denied'; end if;
  if p_status not in ('active', 'suspended') then raise exception 'invalid account status'; end if;
  select * into v_target from public.profiles where id = p_user_id for update;
  if not found then raise exception 'account not found'; end if;
  if v_target.role = 'admin' then raise exception 'administrator status cannot be changed here'; end if;
  if v_target.account_status not in ('active', 'suspended') then
    raise exception 'account deletion requests require separate handling';
  end if;
  update public.profiles set account_status = p_status,
    fcm_token = case when p_status = 'suspended' then null else fcm_token end
    where id = p_user_id;
  insert into public.audit_records(admin_id, action, affected_table, affected_id, details)
  values (auth.uid(), 'account_' || p_status, 'profiles', p_user_id, null);
end;
$$;

commit;

-- Minimal authorized scanner receipts for new installations.
-- Return a minimal check-in receipt only after event authorization and a
-- matching ticket. No email, ticket list or unrelated attendee data is exposed.
begin;

create or replace function public.verify_ticket(p_ticket_code text, p_event_id uuid)
returns jsonb language plpgsql security definer
set search_path = pg_catalog, public, extensions, pg_temp as $$
declare
  v_user uuid := auth.uid();
  v_ticket public.tickets%rowtype;
  v_event public.events%rowtype;
  v_attendee_name text;
  v_checked_in_at timestamptz;
begin
  if v_user is null or not public.is_active_user() then raise exception 'permission denied'; end if;
  -- Locking the event first serializes scans with cancellation and each other.
  select * into v_event from public.events where id = p_event_id for update;
  if not found then return jsonb_build_object('outcome','invalid'); end if;
  if not public.has_event_assignment(p_event_id) and v_event.organizer_id <> v_user and not public.is_admin() then
    return jsonb_build_object('outcome','notAssigned');
  end if;
  if v_event.status = 'cancelled' then return jsonb_build_object('outcome','cancelledEvent'); end if;
  if v_event.status <> 'approved' then return jsonb_build_object('outcome','invalid'); end if;
  select * into v_ticket from public.tickets where ticket_code = p_ticket_code for update;
  if not found then return jsonb_build_object('outcome','invalid'); end if;
  if v_ticket.event_id <> p_event_id then return jsonb_build_object('outcome','wrongEvent'); end if;
  if v_ticket.status not in ('valid','used') then return jsonb_build_object('outcome','invalid'); end if;

  select p.full_name into v_attendee_name from public.registrations r
    join public.profiles p on p.id = r.attendee_id where r.id = v_ticket.registration_id;
  if v_ticket.status = 'used' then
    select checked_in_at into v_checked_in_at from public.check_ins where ticket_id = v_ticket.id;
    return jsonb_build_object('outcome','alreadyUsed', 'attendee_name',v_attendee_name, 'checked_in_at',v_checked_in_at);
  end if;
  begin
    insert into public.check_ins(ticket_id, volunteer_id) values (v_ticket.id, v_user)
      returning checked_in_at into v_checked_in_at;
  exception when unique_violation then
    select checked_in_at into v_checked_in_at from public.check_ins where ticket_id = v_ticket.id;
    return jsonb_build_object('outcome','alreadyUsed', 'attendee_name',v_attendee_name, 'checked_in_at',v_checked_in_at);
  end;
  update public.tickets set status = 'used' where id = v_ticket.id;
  update public.events set checked_in_count = checked_in_count + 1 where id = p_event_id;
  return jsonb_build_object('outcome','success', 'attendee_name',v_attendee_name, 'checked_in_at',v_checked_in_at);
end;
$$;
revoke all on function public.verify_ticket(text,uuid) from public, anon;
grant execute on function public.verify_ticket(text,uuid) to authenticated;

commit;
