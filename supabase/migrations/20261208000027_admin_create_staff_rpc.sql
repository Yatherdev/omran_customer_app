-- RPC replacement for the create-staff edge function.
--
-- The edge function was never deployed, so staff provisioning failed with
-- 404. This security-definer RPC does the same work inside Postgres:
-- creates the confirmed auth user (+ identity row), profile,
-- staff_members row and staff_roles row — owner-only, same rules as
-- supabase/functions/create-staff/index.ts.
--
-- Apply with: supabase db push   (or paste into the SQL Editor).

create or replace function public.admin_create_staff(
  p_email text,
  p_password text,
  p_full_name text,
  p_role text,
  p_employee_code text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  caller uuid := auth.uid();
  uid uuid;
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
  insert into public.staff_members (profile_id, employee_code, is_active)
  values (uid, nullif(btrim(coalesce(p_employee_code, '')), ''), true)
  on conflict (profile_id) do update
    set employee_code = excluded.employee_code,
        is_active = true;

  insert into public.staff_roles (staff_id, role)
  values (uid, p_role)
  on conflict do nothing;

  return jsonb_build_object('ok', true, 'user_id', uid, 'role', p_role);
end;
$$;

revoke all on function public.admin_create_staff(text, text, text, text, text)
  from public, anon;
grant execute on function public.admin_create_staff(text, text, text, text, text)
  to authenticated;

-- ---------------------------------------------------------------------------
-- staff_mark_payment_paid: lets staff record a payment received outside the
-- proof flow (e.g. cash at the workshop). Marks the order_payments row paid,
-- stamps verified_by/paid_at and optionally sets the method. Same guard as
-- staff_review_payment_proof: active staff + record_payment permission.
-- ---------------------------------------------------------------------------
create or replace function public.staff_mark_payment_paid(
  p_payment_id uuid,
  p_method text default null
) returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_pay public.order_payments;
begin
  if not (public.is_staff() and public.has_permission('record_payment')) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if p_method is not null
     and p_method not in ('vodafone_cash', 'instapay', 'cash_at_workshop') then
    raise exception 'invalid method' using errcode = '22023';
  end if;
  update public.order_payments
     set state = 'paid',
         paid_at = now(),
         verified_by = auth.uid(),
         method = coalesce(p_method, method)
   where id = p_payment_id
     and state in ('due', 'under_review', 'rejected')
   returning * into v_pay;
  if v_pay.id is null then
    raise exception 'payment not found or already paid'
      using errcode = 'P0002';
  end if;
end;
$$;

revoke all on function public.staff_mark_payment_paid(uuid, text)
  from public, anon;
grant execute on function public.staff_mark_payment_paid(uuid, text)
  to authenticated;
