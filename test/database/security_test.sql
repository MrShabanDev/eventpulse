-- Sequential behavior/security checks on an isolated PostgreSQL fixture.
-- No claim is made that this replaces hosted Supabase or concurrency tests.
\set ON_ERROR_STOP on
insert into auth.users(id, email, raw_user_meta_data) values
 ('00000000-0000-0000-0000-000000000001','organizer@example.test','{"full_name":"Organizer","phone":"1","role":"organizer"}'),
 ('00000000-0000-0000-0000-000000000002','attendee@example.test','{"full_name":"Attendee","phone":"2","role":"admin"}'),
 ('00000000-0000-0000-0000-000000000003','volunteer@example.test','{"full_name":"Volunteer","phone":"3","role":"attendee"}'),
 ('00000000-0000-0000-0000-000000000004','admin@example.test','{"full_name":"Admin","phone":"4"}'),
 ('00000000-0000-0000-0000-000000000005','second@example.test','{"full_name":"Second","phone":"5"}');
update public.profiles set role = 'admin' where id = '00000000-0000-0000-0000-000000000004';
do $$ begin
  if (select role from public.profiles where id = '00000000-0000-0000-0000-000000000002') <> 'attendee' then
    raise exception 'public signup created an elevated role';
  end if;
  if (select phone from public.profiles where id = '00000000-0000-0000-0000-000000000001') <> '1' then
    raise exception 'signup metadata missing from profile';
  end if;
end $$;

set role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',false);
do $$ begin
  begin
    update public.profiles set fcm_token = 'synthetic-shared-token-123456789' where id = auth.uid();
    raise exception 'direct push token update succeeded';
  exception when insufficient_privilege then null; end;
  begin
    perform public.bind_push_token('00000000-0000-0000-0000-000000000003', 'synthetic-shared-token-123456789');
    raise exception 'push token bound to another account';
  exception when raise_exception then
    if sqlerrm = 'push token bound to another account' then raise; end if;
  end;
  perform public.bind_push_token(auth.uid(), 'synthetic-shared-token-123456789');
end $$;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000003',false);
select public.bind_push_token(auth.uid(), 'synthetic-shared-token-123456789');
reset role;
do $$ begin
  if (select fcm_token from public.profiles where id = '00000000-0000-0000-0000-000000000002') is not null
     or (select fcm_token from public.profiles where id = '00000000-0000-0000-0000-000000000003')
        <> 'synthetic-shared-token-123456789' then
    raise exception 'push token transfer did not remove the previous owner';
  end if;
end $$;
set role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000003',false);
select public.clear_push_token(auth.uid());
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',false);
do $$ begin
  begin
    update public.profiles set role = 'admin' where id = auth.uid();
    raise exception 'self-promotion succeeded';
  exception when insufficient_privilege then null; end;
  begin
    insert into public.registrations(event_id, attendee_id) values ('10000000-0000-0000-0000-000000000001', auth.uid());
    raise exception 'direct registration succeeded';
  exception when insufficient_privilege then null; end;
  begin
    perform public.set_account_status(auth.uid(), 'active');
    raise exception 'non-admin changed account status';
  exception when raise_exception then
    if sqlerrm = 'non-admin changed account status' then raise; end if;
  end;
end $$;

select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',false);
insert into public.events(id, organizer_id, title, description, category_id, event_date, start_time, end_time, venue, capacity)
values ('10000000-0000-0000-0000-000000000001', auth.uid(), 'Test Event', 'A sufficient description',
  (select id from public.categories limit 1), current_date + 2, now() + interval '2 days', now() + interval '2 days 2 hours', 'A venue', 1);
do $$ begin
  begin
    update public.events set status = 'approved' where id = '10000000-0000-0000-0000-000000000001';
    raise exception 'organizer modified status directly';
  exception when insufficient_privilege then null; end;
  begin
    update public.events set registration_count = 0 where id = '10000000-0000-0000-0000-000000000001';
    raise exception 'organizer modified counter directly';
  exception when insufficient_privilege then null; end;
end $$;
-- Draft posters must be owner-only even when the object name is known.
insert into storage.objects(bucket_id, name) values ('posters', '10000000-0000-0000-0000-000000000001/poster.jpg');
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',false);
do $$ begin
  if (select count(*) from storage.objects where bucket_id = 'posters') <> 0 then raise exception 'draft poster leaked'; end if;
  begin
    insert into storage.objects(bucket_id, name) values ('posters', '10000000-0000-0000-0000-000000000001/other.jpg');
    raise exception 'non-owner uploaded poster';
  exception when insufficient_privilege then null; end;
end $$;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',false);
select public.submit_event_for_review('10000000-0000-0000-0000-000000000001');
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000004',false);
select public.approve_event('10000000-0000-0000-0000-000000000001');
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',false);
do $$ begin
  if (select count(*) from storage.objects where bucket_id = 'posters') <> 1 then raise exception 'approved poster not visible'; end if;
end $$;
select public.register_for_event('10000000-0000-0000-0000-000000000001');
select public.register_for_event('10000000-0000-0000-0000-000000000001');
do $$ begin
  if (select registration_count from public.events where id = '10000000-0000-0000-0000-000000000001') <> 1 then
    raise exception 'duplicate registration incremented count';
  end if;
  begin
    insert into public.feedback(event_id, attendee_id, rating) values ('10000000-0000-0000-0000-000000000001', auth.uid(), 5);
    raise exception 'pre-event feedback succeeded';
  exception when insufficient_privilege then null; end;
end $$;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000005',false);
do $$ begin
  begin
    perform public.register_for_event('10000000-0000-0000-0000-000000000001');
    raise exception 'registration exceeded capacity';
  exception when raise_exception then
    if sqlerrm = 'registration exceeded capacity' then raise; end if;
  end;
end $$;

select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000004',false);
update public.platform_settings set value = '2' where key = 'max_seats_per_request';
update public.platform_settings set value = '72' where key = 'reminder_hours_before';
do $$ begin
  begin
    update public.platform_settings set value = 'not-a-number' where key = 'reminder_hours_before';
    raise exception 'invalid setting accepted';
  exception when raise_exception then
    if sqlerrm = 'invalid setting accepted' then raise; end if;
  end;
  if (select count(*) from public.audit_records where action = 'platform_settings_update') < 2 then
    raise exception 'settings changes not audited';
  end if;
end $$;
reset role;
do $$ declare first_count integer; second_count integer; begin
  first_count := public.enqueue_event_reminders();
  second_count := public.enqueue_event_reminders();
  if first_count <> 1 or second_count <> 0 then raise exception 'reminder enqueue was not idempotent: %, %', first_count, second_count; end if;
end $$;
set role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',false);
do $$ begin
  if (select count(*) from public.lookup_volunteer('10000000-0000-0000-0000-000000000001', 'volunteer@example.test')) <> 1 then
    raise exception 'authorized volunteer lookup failed';
  end if;
end $$;
insert into public.volunteer_assignments(event_id, volunteer_id) values
  ('10000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000003');
do $$ begin
  begin
    insert into public.seat_requests(event_id, organizer_id, quantity, reason)
      values ('10000000-0000-0000-0000-000000000001', auth.uid(), 3, 'More seats are needed');
    raise exception 'seat request exceeded configured maximum';
  exception when insufficient_privilege then null; end;
end $$;
insert into public.seat_requests(id, event_id, organizer_id, quantity, reason) values
  ('20000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001', auth.uid(), 2, 'More seats are needed');
do $$ begin
  if (select count(*) from public.event_registration_list('10000000-0000-0000-0000-000000000001')) <> 1 then
    raise exception 'organizer registration list is missing a confirmed attendee';
  end if;
end $$;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000004',false);
do $$ begin
  begin
    delete from public.events where id = '10000000-0000-0000-0000-000000000001';
    raise exception 'administrator deleted an event directly';
  exception when insufficient_privilege then null; end;
  if (select count(*) from public.tickets where event_id = '10000000-0000-0000-0000-000000000001') <> 1 then
    raise exception 'direct deletion damaged ticket history';
  end if;
end $$;
select public.decide_seat_request('20000000-0000-0000-0000-000000000001',true);
do $$ begin
  begin
    perform public.decide_seat_request('20000000-0000-0000-0000-000000000001',true);
    raise exception 'seat request applied twice';
  exception when raise_exception then
    if sqlerrm = 'seat request applied twice' then raise; end if;
  end;
  if (select capacity from public.events where id = '10000000-0000-0000-0000-000000000001') <> 3 then
    raise exception 'incorrect approved seat capacity';
  end if;
end $$;

-- Use the real issued code through the postgres test owner; volunteers cannot
-- rely on direct ticket reads in this fixture.
reset role;
create temporary table test_code as select ticket_code from public.tickets
  where event_id = '10000000-0000-0000-0000-000000000001' limit 1;
grant select on test_code to authenticated;
-- A second assigned event lets the fixture exercise wrong-event without
-- granting the volunteer access to enumerate ticket codes.
insert into public.events(id, organizer_id, title, description, category_id, event_date, start_time, end_time, venue, capacity, status)
values ('10000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-000000000001',
  'Other Event', 'A second synthetic event', (select id from public.categories limit 1),
  current_date + 3, now() + interval '3 days', now() + interval '3 days 2 hours', 'A venue', 10, 'approved');
insert into public.volunteer_assignments(event_id, volunteer_id) values
  ('10000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-000000000003');
set role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000005',false);
do $$ declare outcome jsonb; begin
  outcome := public.verify_ticket((select ticket_code from test_code), '10000000-0000-0000-0000-000000000001');
  if outcome->>'outcome' is distinct from 'notAssigned' or outcome ? 'attendee_name' or outcome ? 'checked_in_at' then
    raise exception 'unassigned scan was not rejected privately: %', outcome;
  end if;
end $$;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000003',false);
do $$ begin
  if (select count(*) from public.tickets) <> 0 then raise exception 'volunteer can enumerate ticket codes'; end if;
end $$;
do $$ declare outcome jsonb; first_time text; begin
  outcome := public.verify_ticket('invalid-code', '10000000-0000-0000-0000-000000000001');
  if outcome->>'outcome' is distinct from 'invalid' or outcome ? 'attendee_name' then
    raise exception 'invalid code was not rejected privately: %', outcome;
  end if;
  outcome := public.verify_ticket((select ticket_code from test_code), '10000000-0000-0000-0000-000000000002');
  if outcome->>'outcome' is distinct from 'wrongEvent' or outcome ? 'attendee_name' or outcome ? 'checked_in_at' then
    raise exception 'wrong-event scan was not rejected privately: %', outcome;
  end if;
  outcome := public.verify_ticket((select ticket_code from test_code), '10000000-0000-0000-0000-000000000001');
  if outcome->>'outcome' is distinct from 'success' or outcome->>'attendee_name' is distinct from 'Attendee' or outcome->>'checked_in_at' is null then
    raise exception 'assigned verification receipt was incomplete: %', outcome;
  end if;
  first_time := outcome->>'checked_in_at';
  outcome := public.verify_ticket((select ticket_code from test_code), '10000000-0000-0000-0000-000000000001');
  if outcome->>'outcome' is distinct from 'alreadyUsed' or outcome->>'attendee_name' is distinct from 'Attendee'
     or outcome->>'checked_in_at' is distinct from first_time then
    raise exception 'repeated scan did not return the original check-in receipt: %', outcome;
  end if;
end $$;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',false);
do $$ begin
  if (select checked_in_count from public.events where id = '10000000-0000-0000-0000-000000000001') <> 1 then
    raise exception 'incorrect check-in count';
  end if;
  if not (select (x.item->>'checked_in')::boolean from public.event_registration_list('10000000-0000-0000-0000-000000000001') as x(item) limit 1) then
    raise exception 'organizer report does not reflect check-in';
  end if;
end $$;
-- A suspended account's previously issued JWT cannot read protected events,
-- and its old push token is removed before any later reactivation.
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',false);
select public.bind_push_token(auth.uid(), 'synthetic-suspension-token-123456789');
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000004',false);
select public.set_account_status('00000000-0000-0000-0000-000000000002','suspended');
do $$ begin
  if (select fcm_token from public.profiles where id = '00000000-0000-0000-0000-000000000002') is not null then
    raise exception 'suspension retained the old push token';
  end if;
end $$;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',false);
do $$ begin
  if (select count(*) from public.events) <> 0 then raise exception 'suspended user can read events'; end if;
  begin
    perform public.register_for_event('10000000-0000-0000-0000-000000000001');
    raise exception 'suspended registration succeeded';
  exception when raise_exception then
    if sqlerrm = 'suspended registration succeeded' then raise; end if;
  end;
end $$;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000004',false);
select public.set_account_status('00000000-0000-0000-0000-000000000002','active');
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',false);
select public.cancel_event('10000000-0000-0000-0000-000000000001');
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000003',false);
do $$ declare outcome jsonb; begin
  outcome := public.verify_ticket((select ticket_code from test_code), '10000000-0000-0000-0000-000000000001');
  if outcome->>'outcome' is distinct from 'cancelledEvent' then raise exception 'cancelled-event scan was not rejected: %', outcome; end if;
end $$;
reset role;
set role anon;
select set_config('request.jwt.claim.sub','',false);
do $$ begin
  begin
    perform public.cancel_event('10000000-0000-0000-0000-000000000001');
    raise exception 'anonymous cancellation succeeded';
  exception when insufficient_privilege then null; end;
  begin
    perform public.bind_push_token('00000000-0000-0000-0000-000000000002', 'synthetic-anonymous-token-123456789');
    raise exception 'anonymous token binding succeeded';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
do $$ begin
  if (select public from storage.buckets where id = 'posters') then raise exception 'poster bucket is public'; end if;
  if has_column_privilege('authenticated', 'public.profiles', 'fcm_token', 'UPDATE') then
    raise exception 'direct token update privilege remains';
  end if;
  if has_table_privilege('authenticated', 'public.events', 'DELETE') then
    raise exception 'direct event deletion privilege remains';
  end if;
end $$;
select 'database fixture checks passed' as result;
