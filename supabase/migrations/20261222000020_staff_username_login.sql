-- دخول الموظف بالـusername بدل الإيميل.
--
-- المدير بيعمل حساب الموظف وييديله username يخش بيه. الـusername عمود جديد
-- على staff_members، مستقل عن employee_code (اللي فيه تكرار فعلي: eslam777
-- وyasser777 لكل واحد صفّين)، فمفيش backfill منه.
--
-- الاختيارية على مستوى القاعدة مقصودة: الحسابات القديمة تفضل username = null
-- وتدخل بالإيميل زي ما هي، والنسخ القديمة من تطبيق الموظفين تفضل تشتغل. الشرط
-- إن كل حساب جديد له username مكانه الواجهة، مش القاعدة.
--
-- الدالة اللي قبل الجلسة (staff_login_email) بترجّع الإيميل بس، وnull في
-- حالتين بنفس الرد: الاسم مش موجود، أو الحساب موقوف.

alter table public.staff_members add column if not exists username text;

do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'staff_members_username_format'
  ) then
    alter table public.staff_members
      add constraint staff_members_username_format
      check (
        username is null
        or (username = lower(username) and username ~ '^[a-z0-9._-]{3,32}$')
      );
  end if;
end $$;

create unique index if not exists staff_members_username_key
  on public.staff_members (lower(username))
  where username is not null;

-- الدالة القديمة (٥ أرغيومنت) لازم تتشال: وجود نسختين بنفس الاسم واحدة منهم
-- بمعامل افتراضي بيخلي PostgREST مش عارف يختار.
drop function if exists public.admin_create_staff(text, text, text, text, text);

CREATE OR REPLACE FUNCTION public.admin_create_staff(p_email text, p_password text, p_full_name text, p_role text, p_employee_code text DEFAULT NULL::text, p_username text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth'
AS $function$
declare
  caller uuid := auth.uid();
  uid uuid;
  v_username text := nullif(lower(btrim(coalesce(p_username, ''))), '');
  valid_roles constant text[] := array[
    'owner', 'management', 'expert', 'customer_service',
    'carpenter', 'workshop_worker', 'resources'
  ];
begin
  -- Caller must be an ACTIVE staff member with the owner role.
  if caller is null or not exists (
    select 1
    from public.staff_roles sr
    join public.staff_members sm on sm.profile_id = sr.staff_id
    where sr.staff_id = caller
      and sr.role = 'owner'
      and sm.is_active
  ) then
    raise exception 'forbidden: owner only' using errcode = '42501';
  end if;

  if p_email is null or btrim(p_email) = ''
     or p_password is null or length(p_password) < 8
     or p_role is null or not (p_role = any (valid_roles)) then
    raise exception 'email, password (min 8) and valid role required'
      using errcode = '22023';
  end if;

  if exists (select 1 from auth.users where email = p_email) then
    raise exception 'email already registered' using errcode = '23505';
  end if;

  if v_username is not null then
    if v_username !~ '^[a-z0-9._-]{3,32}$' then
      raise exception 'username must be 3-32 characters of a-z, 0-9, dot, dash or underscore'
        using errcode = '22023';
    end if;
    if exists (
      select 1 from public.staff_members where username = v_username
    ) then
      raise exception 'username already taken' using errcode = '23505';
    end if;
  end if;

  -- 1. Auth user, email pre-confirmed (provisioned, not self-registered).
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
    p_email,
    extensions.crypt(p_password, extensions.gen_salt('bf')),
    now(),
    '{"provider":"email","providers":["email"]}'::jsonb,
    jsonb_build_object('full_name', coalesce(p_full_name, ''), 'kind', 'staff'),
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
      'email', p_email,
      'email_verified', true
    ),
    'email',
    now(), now(), now()
  );

  -- 2. Profile (handle_new_user trigger may already have made one).
  insert into public.profiles (id, full_name, kind, email)
  values (uid, coalesce(p_full_name, ''), 'staff', p_email)
  on conflict (id) do update
    set full_name = excluded.full_name, kind = 'staff',
        email = excluded.email;

  -- 3. Staff membership + role.
  begin
    insert into public.staff_members (profile_id, employee_code, is_active, username)
    values (uid, nullif(btrim(coalesce(p_employee_code, '')), ''), true, v_username)
    on conflict (profile_id) do update
      set employee_code = excluded.employee_code,
          username = coalesce(excluded.username, public.staff_members.username),
          is_active = true;
  exception when unique_violation then
    raise exception 'username already taken' using errcode = '23505';
  end;

  insert into public.staff_roles (staff_id, role)
  values (uid, p_role)
  on conflict do nothing;

  return jsonb_build_object('ok', true, 'user_id', uid, 'role', p_role, 'username', v_username);
end;
$function$;

-- النسخة القديمة (٧ أرغيومنت) لازم تتشال كمان: وجود نسختين بمعامل افتراضي
-- بيخلي PostgREST يرجّع 300 (ambiguous) لأي نداء بالمعاملات القديمة.
drop function if exists public.admin_update_staff(uuid, text, text, text, text, text, text[]);

CREATE OR REPLACE FUNCTION public.admin_update_staff(p_profile_id uuid, p_full_name text DEFAULT NULL::text, p_email text DEFAULT NULL::text, p_password text DEFAULT NULL::text, p_employee_code text DEFAULT NULL::text, p_phone text DEFAULT NULL::text, p_roles text[] DEFAULT NULL::text[], p_username text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth'
AS $function$
declare
  caller uuid := auth.uid();
  valid_roles constant text[] := array[
    'owner', 'management', 'expert', 'customer_service',
    'carpenter', 'workshop_worker', 'resources'
  ];
  v_email text := nullif(btrim(coalesce(p_email, '')), '');
  v_pass text := nullif(p_password, '');
  -- p_username = null معناها «ما تغيّرش»، و'' معناها «شيل الاسم».
  v_set_username boolean := p_username is not null;
  v_username text := nullif(lower(btrim(coalesce(p_username, ''))), '');
begin
  -- Caller must be an ACTIVE staff member with the owner role.
  if caller is null or not exists (
    select 1
    from public.staff_roles sr
    join public.staff_members sm on sm.profile_id = sr.staff_id
    where sr.staff_id = caller
      and sr.role = 'owner'
      and sm.is_active
  ) then
    raise exception 'forbidden: owner only' using errcode = '42501';
  end if;

  if not exists (
    select 1 from public.staff_members where profile_id = p_profile_id
  ) then
    raise exception 'staff member not found' using errcode = 'P0002';
  end if;

  if v_pass is not null and length(v_pass) < 8 then
    raise exception 'password must be at least 8 characters'
      using errcode = '22023';
  end if;

  if p_roles is not null then
    if exists (
      select 1 from unnest(p_roles) r where not (r = any (valid_roles))
    ) then
      raise exception 'invalid role' using errcode = '22023';
    end if;
  end if;

  -- Email change: must be unique across auth.users (excluding self).
  if v_email is not null and exists (
    select 1 from auth.users
    where lower(email) = lower(v_email) and id <> p_profile_id
  ) then
    raise exception 'email already registered' using errcode = '23505';
  end if;

  if v_username is not null then
    if v_username !~ '^[a-z0-9._-]{3,32}$' then
      raise exception 'username must be 3-32 characters of a-z, 0-9, dot, dash or underscore'
        using errcode = '22023';
    end if;
    if exists (
      select 1 from public.staff_members
      where username = v_username and profile_id <> p_profile_id
    ) then
      raise exception 'username already taken' using errcode = '23505';
    end if;
  end if;

  -- 1. Profile fields.
  update public.profiles
     set full_name = coalesce(nullif(btrim(coalesce(p_full_name, '')), ''), full_name),
         email = coalesce(
           v_email, email,
           (select u.email from auth.users u where u.id = p_profile_id)),
         phone = coalesce(nullif(btrim(coalesce(p_phone, '')), ''), phone),
         updated_at = now()
   where id = p_profile_id;

  -- 2. Staff membership fields.
  begin
    update public.staff_members
       set employee_code = case
             when p_employee_code is null then employee_code
             else nullif(btrim(p_employee_code), '')
           end,
           username = case
             when not v_set_username then username
             else v_username
           end,
           updated_at = now()
     where profile_id = p_profile_id;
  exception when unique_violation then
    raise exception 'username already taken' using errcode = '23505';
  end;

  -- 3. Roles: replace the whole set when provided.
  if p_roles is not null then
    delete from public.staff_roles where staff_id = p_profile_id;
    insert into public.staff_roles (staff_id, role)
    select p_profile_id, r from unnest(p_roles) r
    on conflict do nothing;
  end if;

  -- 4. Auth account: email and/or password.
  if v_email is not null or v_pass is not null then
    update auth.users
       set email = coalesce(v_email, email),
           encrypted_password = case
             when v_pass is not null
               then extensions.crypt(v_pass, extensions.gen_salt('bf'))
             else encrypted_password
           end,
           updated_at = now()
     where id = p_profile_id;

    if v_email is not null then
      update auth.identities
         set identity_data = jsonb_set(
               coalesce(identity_data, '{}'::jsonb),
               '{email}', to_jsonb(v_email), true),
             updated_at = now()
       where user_id = p_profile_id and provider = 'email';
    end if;
  end if;

  return jsonb_build_object(
    'ok', true,
    'user_id', p_profile_id,
    'username', (select username from public.staff_members
                 where profile_id = p_profile_id)
  );
end;
$function$;



-- الدالة بتتنادى قبل وجود جلسة، فمسموحة لـanon، وبترجّع الإيميل بس.
create or replace function public.staff_login_email(p_username text)
returns text
language sql
stable
security definer
set search_path = public, auth
as $function$
  select coalesce(p.email, u.email)
    from public.staff_members sm
    join public.profiles p on p.id = sm.profile_id
    left join auth.users u on u.id = sm.profile_id
   where sm.username = lower(btrim(coalesce(p_username, '')))
     and sm.is_active
   limit 1;
$function$;

-- الصلاحيات: الدوال الإدارية للموظفين بس، ودالة الدخول للكل (قبل الجلسة).
revoke execute on function public.admin_create_staff(text, text, text, text, text, text) from public, anon;
revoke execute on function public.admin_update_staff(uuid, text, text, text, text, text, text[], text) from public, anon;
grant execute on function public.admin_create_staff(text, text, text, text, text, text) to authenticated, service_role;
grant execute on function public.admin_update_staff(uuid, text, text, text, text, text, text[], text) to authenticated, service_role;

revoke execute on function public.staff_login_email(text) from public;
grant execute on function public.staff_login_email(text) to anon, authenticated, service_role;
