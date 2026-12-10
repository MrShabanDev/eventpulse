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
