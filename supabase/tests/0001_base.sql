-- pgTAP tests for base schema RLS and helpers.
-- Run against a database with the migrations applied:
--   supabase test db   (needs local stack) or psql -f this file on dev project.

begin;
select plan(14);

-- helpers exist
select has_function('public', 'has_permission', array['text'], 'has_permission exists');
select has_function('public', 'is_staff', array[]::text[], 'is_staff exists');
select has_function('public', 'has_role', array['text'], 'has_role exists');

-- RLS enabled on every base table
select ok((select relrowsecurity from pg_class where oid = 'public.profiles'::regclass), 'profiles RLS');
select ok((select relrowsecurity from pg_class where oid = 'public.staff_members'::regclass), 'staff_members RLS');
select ok((select relrowsecurity from pg_class where oid = 'public.staff_roles'::regclass), 'staff_roles RLS');
select ok((select relrowsecurity from pg_class where oid = 'public.role_permissions'::regclass), 'role_permissions RLS');
select ok((select relrowsecurity from pg_class where oid = 'public.user_permissions'::regclass), 'user_permissions RLS');
select ok((select relrowsecurity from pg_class where oid = 'public.audit_logs'::regclass), 'audit_logs RLS');
select ok((select relrowsecurity from pg_class where oid = 'public.app_config'::regclass), 'app_config RLS');
select ok((select relrowsecurity from pg_class where oid = 'public.feature_flags'::regclass), 'feature_flags RLS');
select ok((select relrowsecurity from pg_class where oid = 'public.devices'::regclass), 'devices RLS');
select ok((select relrowsecurity from pg_class where oid = 'public.facilities'::regclass), 'facilities RLS');

-- audit_logs is append-only: no insert/update/delete policies for authenticated
select is_empty(
  $$select policyname from pg_policies
    where schemaname = 'public' and tablename = 'audit_logs'
      and cmd in ('INSERT','UPDATE','DELETE')$$,
  'audit_logs has no write policies'
);

-- seeds present
select isnt_empty('select 1 from public.feature_flags', 'feature_flags seeded');
select isnt_empty('select 1 from public.facilities', 'facilities seeded');

select * from finish();
rollback;
