-- Synthetic legacy conflict: neither token may be changed by a failed upgrade.
insert into auth.users(id, email, raw_user_meta_data) values
  ('90000000-0000-0000-0000-000000000005', 'legacy-second@example.test',
   '{"full_name":"Legacy Second","phone":"456","role":"attendee"}');
update public.profiles set fcm_token = 'synthetic-legacy-shared-token-123456789'
  where id in ('90000000-0000-0000-0000-000000000001', '90000000-0000-0000-0000-000000000005');
