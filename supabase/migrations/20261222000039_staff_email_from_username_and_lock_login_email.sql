-- إغلاق ثغرة تصيّد + إيميل الموظف من اسم المستخدم.
--
-- ١) staff_login_email كانت مفتوحة لـanon وبترجّع إيميل أي موظف من اسم
--    المستخدم: وقود تصيّد (اسم موظف معروف → إيميله الرسمي → رسالة مقنعة).
--    التطبيق الحالي بيحسب الإيميل بنفسه (username@staff.omran.app) ومش
--    بينادي الدالة، فسحبها من anon وpublic وauthenticated مش بيأثر على الدخول.
--    بتفضل متاحة لـservice_role بس، ومحدش بيناديها.
--
-- ٢) admin_create_staff: لو الإيميل مش متبعت والموظف ليه username، الإيميل
--    بيتبني في القاعدة: username@staff.omran.app — نفس القاعدة اللي التطبيق
--    بيمشي عليها، فالدخول باسم المستخدم بيشتغل من غير أي نداء إضافي.
--
-- ٣) admin_update_staff: نفس القاعدة، بس بشرط واحد زيادة: ما بنغيّرش إيميل
--    حقيقي. الإيميل بيتولّد من الاسم الجديد بس لو الحساب ملوش إيميل، أو كان
--    إيميله مولّد من الاسم القديم. الحسابات القديمة بإيميلها الحقيقي زي ما هي.
--
-- كلمة السر والصلاحيات وشكل الحساب زي ما هم بالحرف.

revoke execute on function public.staff_login_email(text) from public;
revoke execute on function public.staff_login_email(text) from anon;
revoke execute on function public.staff_login_email(text) from authenticated;
grant execute on function public.staff_login_email(text) to service_role;

create or replace function public.admin_create_staff(
  p_email text,
  p_password text,
  p_full_name text,
  p_role text,
  p_employee_code text default null,
  p_username text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $function$
declare
  caller uuid := auth.uid();
  uid uuid;
  v_username text := nullif(lower(btrim(coalesce(p_username, ''))), '');
  v_email text := nullif(lower(btrim(coalesce(p_email, ''))), '');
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

  -- الموظف بيتعرّف بالإيميل أو باسم المستخدم. الاسم لوحده كفاية: الإيميل
  -- بيتولّد منه على نطاق الموظفين.
  if v_email is null and v_username is not null then
    v_email := v_username || '@staff.omran.app';
  end if;

  if v_email is null
     or p_password is null or length(p_password) < 8
     or p_role is null or not (p_role = any (valid_roles)) then
    raise exception 'email or username, password (min 8) and valid role required'
      using errcode = '22023';
  end if;

  if exists (select 1 from auth.users where lower(email) = v_email) then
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
    v_email,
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
      'email', v_email,
      'email_verified', true
    ),
    'email',
    now(), now(), now()
  );

  -- 2. Profile (handle_new_user trigger may already have made one).
  insert into public.profiles (id, full_name, kind, email)
  values (uid, coalesce(p_full_name, ''), 'staff', v_email)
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

  return jsonb_build_object(
    'ok', true, 'user_id', uid, 'role', p_role,
    'username', v_username, 'email', v_email
  );
end;
$function$;

create or replace function public.admin_update_staff(
  p_profile_id uuid,
  p_full_name text default null,
  p_email text default null,
  p_password text default null,
  p_employee_code text default null,
  p_phone text default null,
  p_roles text[] default null,
  p_username text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $function$
declare
  caller uuid := auth.uid();
  valid_roles constant text[] := array[
    'owner', 'management', 'expert', 'customer_service',
    'carpenter', 'workshop_worker', 'resources'
  ];
  v_email text := nullif(lower(btrim(coalesce(p_email, ''))), '');
  v_pass text := nullif(p_password, '');
  -- p_username = null معناها «ما تغيّرش»، و'' معناها «شيل الاسم».
  v_set_username boolean := p_username is not null;
  v_username text := nullif(lower(btrim(coalesce(p_username, ''))), '');
  v_current_email text;
  v_current_username text;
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

  -- إيميل الموظف من اسمه — بس ما بنلمسش إيميل حقيقي:
  -- بنولّد بس لو الحساب ملوش إيميل، أو إيميله الحالي مولّد من الاسم القديم.
  if v_email is null and v_username is not null then
    select lower(coalesce(u.email, '')), coalesce(sm.username, '')
      into v_current_email, v_current_username
      from auth.users u
      left join public.staff_members sm on sm.profile_id = u.id
     where u.id = p_profile_id;

    if v_current_email = ''
       or v_current_email = v_current_username || '@staff.omran.app' then
      v_email := v_username || '@staff.omran.app';
    end if;
  end if;

  -- Email change: must be unique across auth.users (excluding self).
  if v_email is not null and exists (
    select 1 from auth.users
    where lower(email) = v_email and id <> p_profile_id
  ) then
    raise exception 'email already registered' using errcode = '23505';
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
    'email', (select email from auth.users where id = p_profile_id),
    'username', (select username from public.staff_members
                 where profile_id = p_profile_id)
  );
end;
$function$;
