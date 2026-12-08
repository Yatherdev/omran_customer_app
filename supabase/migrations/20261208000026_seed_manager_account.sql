-- Seed the fixed manager (owner) account so the staff app has an owner
-- login out of the box: yather.dev@gmail.com / Ahmed1230##
--
-- Creates the Supabase Auth user directly (confirmed email), the identity
-- row GoTrue needs for password login, then links profile + staff_members
-- + staff_roles(owner). Idempotent: safe to re-run; if the auth user
-- already exists it is reused and only the staff links are upserted.
--
-- Apply with: supabase db push   (or paste into the SQL Editor).

do $$
declare
  uid uuid;
begin
  select id into uid
  from auth.users
  where email = 'yather.dev@gmail.com';

  if uid is null then
    insert into auth.users (
      instance_id, id, aud, role, email, encrypted_password,
      email_confirmed_at,
      raw_app_meta_data, raw_user_meta_data,
      created_at, updated_at,
      confirmation_token, email_change, email_change_token_new,
      recovery_token
    ) values (
      '00000000-0000-0000-0000-000000000000',
      gen_random_uuid(),
      'authenticated',
      'authenticated',
      'yather.dev@gmail.com',
      crypt('Ahmed1230##', gen_salt('bf')),
      now(),
      '{"provider":"email","providers":["email"]}'::jsonb,
      '{"full_name":"Yather","kind":"staff"}'::jsonb,
      now(), now(),
      '', '', '', ''
    )
    returning id into uid;

    -- GoTrue resolves email/password logins through auth.identities.
    insert into auth.identities (
      user_id, provider_id, identity_data, provider,
      last_sign_in_at, created_at, updated_at
    ) values (
      uid,
      uid::text,
      jsonb_build_object(
        'sub', uid::text,
        'email', 'yather.dev@gmail.com',
        'email_verified', true
      ),
      'email',
      now(), now(), now()
    );
  end if;

  insert into public.profiles (id, full_name, kind)
  values (uid, 'Yather', 'staff')
  on conflict (id) do update set kind = 'staff';

  insert into public.staff_members (profile_id, is_active)
  values (uid, true)
  on conflict (profile_id) do update set is_active = true;

  insert into public.staff_roles (staff_id, role)
  values (uid, 'owner')
  on conflict do nothing;
end $$;
