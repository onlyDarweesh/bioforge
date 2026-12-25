-- BioForge REQUIRED grants fix (run once in Supabase SQL Editor)
-- Schema created RLS policies but no table privileges, so anon/authenticated
-- API calls fail with 42501 "permission denied for table profiles" (verified
-- 2026-12-25 via REST). RLS still restricts rows; these grants only allow the
-- API roles to reach the tables.
grant usage on schema public to anon, authenticated;

grant select on public.profiles, public.aliases, public.reserved_usernames
  to anon, authenticated;
grant insert, update, delete on public.profiles to authenticated;
grant insert, update, delete on public.aliases to authenticated;

grant insert on public.events, public.reports to anon, authenticated;
grant select on public.events to authenticated;
grant usage, select on all sequences in schema public to anon, authenticated;
