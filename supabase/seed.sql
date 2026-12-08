-- ============================================================================
-- EventPulse — seed data (development / demo only)
-- ============================================================================
-- Admin accounts are NEVER created through public registration (FR-ACC-03).
-- Create the admin auth user first in Supabase Dashboard → Authentication →
-- Users → Add user, then run the UPDATE below with that user's email.
--
-- Demo categories are already inserted by schema.sql. This file only shows
-- how to promote an existing user to admin.
-- ============================================================================

-- Promote an existing user to administrator (replace the email):
-- update public.profiles
--    set role = 'admin'
--  where email = 'admin@eventpulse.app';

-- Example: suspend a user (also available in the Admin → Users screen):
-- update public.profiles
--    set account_status = 'suspended'
--  where email = 'user@example.com';
