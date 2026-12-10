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
