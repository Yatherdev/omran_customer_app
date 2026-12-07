-- Auth v2 flags + public flag reader.
-- phone_auth_enabled defaults OFF: the phone tab is drawn and dead.
-- The four flags live in feature_flags (boolean, owner-editable) but that
-- table is authenticated-only, and the login screen renders before a session
-- exists. get_auth_flags() is the anon-safe reader for exactly these keys.

insert into public.feature_flags (key, value) values
  ('phone_auth_enabled', false),
  ('email_auth_enabled', true),
  ('google_auth_enabled', true),
  ('facebook_auth_enabled', true)
on conflict (key) do nothing;

create or replace function public.get_auth_flags()
returns json
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(jsonb_object_agg(key, value), '{}'::jsonb)
  from public.feature_flags
  where key in (
    'phone_auth_enabled',
    'email_auth_enabled',
    'google_auth_enabled',
    'facebook_auth_enabled'
  );
$$;

revoke execute on function public.get_auth_flags() from public;
grant execute on function public.get_auth_flags() to anon, authenticated;
