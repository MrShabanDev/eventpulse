-- Representative pre-upgrade records: the migration must preserve them.
insert into auth.users(id, email, raw_user_meta_data) values
  ('90000000-0000-0000-0000-000000000001', 'legacy-organizer@example.test',
   '{"full_name":"Legacy Organizer","phone":"123","role":"organizer"}');
insert into public.events(id, organizer_id, title, description, category_id, event_date, start_time, end_time, venue, capacity, poster_url)
values ('90000000-0000-0000-0000-000000000002', '90000000-0000-0000-0000-000000000001',
  'Legacy draft', 'A preserved draft', (select id from public.categories limit 1),
  current_date + 5, now() + interval '5 days', now() + interval '5 days 2 hours', 'Old hall', 20,
  'https://example.invalid/storage/v1/object/public/posters/90000000-0000-0000-0000-000000000002/poster.jpg');
update storage.buckets set public = true where id = 'posters';
insert into storage.objects(bucket_id, name) values
  ('posters', '90000000-0000-0000-0000-000000000002/poster.jpg');
-- Intentionally conflicting reminders: upgrade should fail without deleting either.
insert into public.notifications(id, user_id, type, title, body, related_event_id) values
  ('90000000-0000-0000-0000-000000000003', '90000000-0000-0000-0000-000000000001', 'event_reminder', 'Reminder', 'Old message', '90000000-0000-0000-0000-000000000002'),
  ('90000000-0000-0000-0000-000000000004', '90000000-0000-0000-0000-000000000001', 'event_reminder', 'Reminder', 'Old message', '90000000-0000-0000-0000-000000000002');
