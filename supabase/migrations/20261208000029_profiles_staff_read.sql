-- Manager-only read access to OTHER profiles.
--
-- profiles_select_own limits every user to their own row, so the team
-- screen (names/emails/phones) and the customers screen returned blanks
-- for the manager. This policy opens profiles to owner/management roles
-- ONLY — regular staff keep seeing just their own profile.
--
-- Apply with: supabase db push   (or paste into the SQL Editor).

drop policy if exists profiles_select_staff on public.profiles;
create policy profiles_select_manager on public.profiles
  for select to authenticated
  using (
    public.has_role('owner')
    or public.has_role('management')
  );
