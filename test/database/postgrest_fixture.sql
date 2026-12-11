-- Synthetic PostgREST/RLS integration data. Never apply this to a real project.
\set ON_ERROR_STOP on

do $$ begin
  if current_database() <> 'eventpulse_rest_fixture' then
    raise exception 'PostgREST fixture requires the isolated eventpulse_rest_fixture database';
  end if;
end $$;

-- Modern PostgREST exposes JWT claims as one JSON setting. This is a minimal
-- replacement for Supabase Auth's auth.uid(), not an Auth implementation.
create or replace function auth.uid() returns uuid language sql stable as $$
  select (nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'sub')::uuid;
$$;

insert into auth.users(id, email, raw_user_meta_data) values
  ('00000000-0000-0000-0000-000000000001', 'organizer@fixture.test', '{"full_name":"Fixture Organizer","phone":"1","role":"organizer"}'),
  ('00000000-0000-0000-0000-000000000002', 'first@fixture.test', '{"full_name":"First Attendee","phone":"2"}'),
  ('00000000-0000-0000-0000-000000000003', 'second@fixture.test', '{"full_name":"Second Attendee","phone":"3"}'),
  ('00000000-0000-0000-0000-000000000004', 'volunteer@fixture.test', '{"full_name":"Fixture Volunteer","phone":"4"}');
update public.profiles set role = 'volunteer' where id = '00000000-0000-0000-0000-000000000004';

set standard_conforming_strings = on;
insert into public.events(id, organizer_id, title, description, category_id, event_date, start_time, end_time, venue, capacity, status) values
  ('10000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000001',
   'Tech, (AI) "Forum" \ North', 'Special search fixture', (select id from public.categories where name = 'Conference'),
   current_date + 2, now() + interval '2 days', now() + interval '2 days 2 hours', 'North Hall', 20, 'approved'),
  ('10000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-000000000001',
   'Tech General', 'Ordinary search fixture', (select id from public.categories where name = 'Conference'),
   current_date + 2, now() + interval '2 days', now() + interval '2 days 2 hours', 'South Hall', 20, 'approved'),
  ('10000000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-000000000001',
   'Tech Hidden Draft', 'Private search fixture', (select id from public.categories where name = 'Conference'),
   current_date + 2, now() + interval '2 days', now() + interval '2 days 2 hours', 'Private Hall', 20, 'draft'),
  ('10000000-0000-0000-0000-000000000004', '00000000-0000-0000-0000-000000000001',
   'One Seat Fixture', 'Registration and scan fixture', (select id from public.categories where name = 'Workshop'),
   current_date + 2, now() + interval '2 days', now() + interval '2 days 2 hours', 'Entry Hall', 1, 'approved');

insert into public.volunteer_assignments(event_id, volunteer_id) values
  ('10000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000004'),
  ('10000000-0000-0000-0000-000000000004', '00000000-0000-0000-0000-000000000004');

-- Give one attendee 101 older tickets. The ordinary ticket list is capped at
-- 100, so a direct lookup must still retrieve the oldest one.
insert into public.events(id, organizer_id, title, description, category_id, event_date, start_time, end_time, venue, capacity, registration_count, status)
select ('10000000-0000-0000-0001-' || lpad(i::text, 12, '0'))::uuid,
       '00000000-0000-0000-0000-000000000001'::uuid,
       'Archive Fixture ' || i, 'Synthetic historical ticket',
       (select id from public.categories where name = 'Workshop'),
       current_date + 10, now() + interval '10 days', now() + interval '10 days 2 hours',
       'Archive Hall', 5, 1, 'approved'
from generate_series(1, 101) as i;

insert into public.registrations(id, event_id, attendee_id, status)
select ('20000000-0000-0000-0001-' || lpad(i::text, 12, '0'))::uuid,
       ('10000000-0000-0000-0001-' || lpad(i::text, 12, '0'))::uuid,
       '00000000-0000-0000-0000-000000000002'::uuid, 'confirmed'
from generate_series(1, 101) as i;

insert into public.tickets(id, registration_id, event_id, ticket_code, status, created_at)
select ('30000000-0000-0000-0001-' || lpad(i::text, 12, '0'))::uuid,
       ('20000000-0000-0000-0001-' || lpad(i::text, 12, '0'))::uuid,
       ('10000000-0000-0000-0001-' || lpad(i::text, 12, '0'))::uuid,
       'EP-FIXTURE-' || i, 'valid', timestamptz '2020-01-01 00:00:00+00' + i * interval '1 second'
from generate_series(1, 101) as i;
