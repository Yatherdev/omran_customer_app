-- admin_update_staff: owner-only edit of a staff account.
--
-- Companion to admin_create_staff (migration ...027). Lets the owner fix
-- a staff member's name, email, password, phone, employee code and roles
-- without touching the dashboard. Security definer — the caller must hold
-- the owner role; everything else is validated here.
--
-- Apply with: supabase db push   (or paste into the SQL Editor).

create or replace function public.admin_update_staff(
  p_profile_id uuid,
  p_full_name text default null,
  p_email text default null,
  p_password text default null,
  p_employee_code text default null,
  p_phone text default null,
  p_roles text[] default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  caller uuid := auth.uid();
  valid_roles constant text[] := array[
    'owner', 'management', 'expert', 'customer_service',
    'carpenter', 'workshop_worker', 'resources'
  ];
  v_email text := nullif(btrim(coalesce(p_email, '')), '');
  v_pass text := nullif(p_password, '');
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
  update public.staff_members
     set employee_code = case
           when p_employee_code is null then employee_code
           else nullif(btrim(p_employee_code), '')
         end,
         updated_at = now()
   where profile_id = p_profile_id;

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

  return jsonb_build_object('ok', true, 'user_id', p_profile_id);
end;
$$;

revoke all on function public.admin_update_staff(uuid, text, text, text, text, text, text[])
  from public, anon;
grant execute on function public.admin_update_staff(uuid, text, text, text, text, text, text[])
  to authenticated;
