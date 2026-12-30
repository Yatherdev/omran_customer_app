-- ---------------------------------------------------------------------------
-- اختبارات دخول الموظفين: مفيش إيميل بيتسرّب، حد المحاولات، والحساب الموقوف.
--
-- بتتشغل على داتابيز محلية أو فرع تجريبي (مش على الإنتاج):
--   psql "$DB_URL" -f supabase/tests/staff_login.sql
-- محتاجة الهيكل المصغّر في supabase/tests/support/login_harness.sql على
-- داتابيز فاضية، أو أي داتابيز فيها الميجريشنز الحقيقية.
--
-- كل حاجة جوه transaction وبتترجع في الآخر (rollback).
-- ---------------------------------------------------------------------------
\set ON_ERROR_STOP on
\pset pager off

begin;

-- ---------------------------------------------------------------------------
-- ١. بيانات الاختبار: خمسة موظفين بأدوارهم + واحد موقوف + عميل
-- ---------------------------------------------------------------------------
insert into auth.users (id, email, encrypted_password, email_confirmed_at, raw_user_meta_data) values
  ('a0000000-0000-0000-0000-000000000001', 'owner1@staff.omran.app',
   extensions.crypt('Staff#2026', extensions.gen_salt('bf')), now(), '{"kind":"staff"}'),
  ('a0000000-0000-0000-0000-000000000002', 'manager1@staff.omran.app',
   extensions.crypt('Staff#2026', extensions.gen_salt('bf')), now(), '{"kind":"staff"}'),
  ('a0000000-0000-0000-0000-000000000003', 'expert1@staff.omran.app',
   extensions.crypt('Staff#2026', extensions.gen_salt('bf')), now(), '{"kind":"staff"}'),
  ('a0000000-0000-0000-0000-000000000004', 'carpenter1@staff.omran.app',
   extensions.crypt('Staff#2026', extensions.gen_salt('bf')), now(), '{"kind":"staff"}'),
  ('a0000000-0000-0000-0000-000000000005', 'resources1@staff.omran.app',
   extensions.crypt('Staff#2026', extensions.gen_salt('bf')), now(), '{"kind":"staff"}'),
  ('a0000000-0000-0000-0000-000000000006', 'suspended1@staff.omran.app',
   extensions.crypt('Staff#2026', extensions.gen_salt('bf')), now(), '{"kind":"staff"}'),
  ('b0000000-0000-0000-0000-000000000001', 'customer1@example.invalid',
   extensions.crypt('Staff#2026', extensions.gen_salt('bf')), now(), '{"kind":"customer"}')
on conflict (id) do nothing;

insert into public.profiles (id, kind, full_name, email)
select u.id, coalesce(u.raw_user_meta_data ->> 'kind', 'customer'), 'Test', u.email
  from auth.users u
 where u.id::text like 'a0000000%' or u.id::text like 'b0000000%'
on conflict (id) do nothing;

insert into public.staff_members (profile_id, employee_code, is_active, username) values
  ('a0000000-0000-0000-0000-000000000001', 'E-OWN', true,  'owner1'),
  ('a0000000-0000-0000-0000-000000000002', 'E-MGR', true,  'manager1'),
  ('a0000000-0000-0000-0000-000000000003', 'E-EXP', true,  'expert1'),
  ('a0000000-0000-0000-0000-000000000004', 'E-CRP', true,  'carpenter1'),
  ('a0000000-0000-0000-0000-000000000005', 'E-RES', true,  'resources1'),
  ('a0000000-0000-0000-0000-000000000006', 'E-SUS', true,  'suspended1')
on conflict (profile_id) do nothing;

insert into public.staff_roles (staff_id, role) values
  ('a0000000-0000-0000-0000-000000000001', 'owner'),
  ('a0000000-0000-0000-0000-000000000002', 'management'),
  ('a0000000-0000-0000-0000-000000000003', 'expert'),
  ('a0000000-0000-0000-0000-000000000004', 'carpenter'),
  ('a0000000-0000-0000-0000-000000000005', 'resources'),
  ('a0000000-0000-0000-0000-000000000006', 'carpenter')
on conflict do nothing;

-- ---------------------------------------------------------------------------
-- ٢. staff_login_email: مفيش نداء من anon، ومفيش إيميل حقيقي بيرجع
-- ---------------------------------------------------------------------------
set local role anon;
do $$
declare
  v_blocked boolean := false;
begin
  begin
    perform public.staff_login_email('owner1');
  exception when insufficient_privilege then
    v_blocked := true;
  end;
  if not v_blocked then
    raise exception 'FAIL: anon قدر ينادي staff_login_email';
  end if;
end $$;
reset role;

set local role service_role;
do $$
declare
  v_known text := public.staff_login_email('owner1');
  v_unknown text := public.staff_login_email('nobody-here');
  v_email text := public.staff_login_email('owner@omran.com');
  v_empty text := public.staff_login_email('   ');
begin
  if v_known <> 'owner1@staff.omran.app' then
    raise exception 'FAIL: القاعدة المعلنة اتغيرت (%).', v_known;
  end if;
  if v_unknown <> 'nobody-here@staff.omran.app' then
    raise exception 'FAIL: الاسم المش موجود بيرجع رد مختلف (%).', v_unknown;
  end if;
  if v_email <> 'owner@omran.com' then
    raise exception 'FAIL: الإيميل الحقيقي ما رجعش زي ما هو.';
  end if;
  if v_empty is not null then
    raise exception 'FAIL: الفاضي المفروض null.';
  end if;
end $$;
reset role;

-- ---------------------------------------------------------------------------
-- ٣. حد المحاولات: ٨ للاسم في ربع ساعة، والاسم التاني مش متأثر
-- ---------------------------------------------------------------------------
set local role anon;
do $$
declare
  i int;
  v_blocked boolean := false;
begin
  for i in 1..8 loop
    perform public.staff_login_guard('owner1');
  end loop;

  begin
    perform public.staff_login_guard('owner1');
  exception when others then
    v_blocked := (sqlerrm = 'too_many_attempts');
  end;
  if not v_blocked then
    raise exception 'FAIL: المحاولة التاسعة عدّت.';
  end if;

  -- اسم تاني من نفس الجهاز لسه بيدخل: الحد بالاسم مش بالجهاز بس.
  perform public.staff_login_guard('manager1');
end $$;

-- حد الـIP: ٣٠ محاولة من نفس الـIP، بأسماء مختلفة.
select set_config('request.headers', '{"x-forwarded-for":"203.0.113.9"}', true);
do $$
declare
  i int;
  v_blocked boolean := false;
begin
  for i in 1..30 loop
    perform public.staff_login_guard('ipuser' || i);
  end loop;
  begin
    perform public.staff_login_guard('ipuser31');
  exception when others then
    v_blocked := (sqlerrm = 'too_many_attempts');
  end;
  if not v_blocked then
    raise exception 'FAIL: حد الـIP ماشتغلش.';
  end if;

  -- IP تاني لسه بيدخل.
  perform set_config('request.headers', '{"x-forwarded-for":"198.51.100.4"}', true);
  perform public.staff_login_guard('ipuser-other');
end $$;
reset request.headers;
reset role;

-- ---------------------------------------------------------------------------
-- ٤. staff_login_reset: بيمسح محاولات صاحب الجلسة بس
-- ---------------------------------------------------------------------------
do $$
declare
  v_before int;
  v_after int;
  v_other_before int;
  v_other_after int;
begin
  select count(*) into v_before from public.staff_login_attempts where username = 'owner1';
  select count(*) into v_other_before from public.staff_login_attempts where username = 'manager1';
  if v_before = 0 then
    raise exception 'FAIL: مفيش محاولات مسجلة أصلًا.';
  end if;

  perform set_config('request.jwt.claim.sub', 'a0000000-0000-0000-0000-000000000001', true);
  perform public.staff_login_reset();

  select count(*) into v_after from public.staff_login_attempts where username = 'owner1';
  select count(*) into v_other_after from public.staff_login_attempts where username = 'manager1';
  if v_after <> 0 then
    raise exception 'FAIL: العدّاد ماتمسحش (%).', v_after;
  end if;
  if v_other_after <> v_other_before then
    raise exception 'FAIL: مسح محاولات حساب تاني.';
  end if;

  -- من غير جلسة: مفيش حاجة بتتمسح.
  perform set_config('request.jwt.claim.sub', '', true);
  perform public.staff_login_reset();
end $$;

-- ---------------------------------------------------------------------------
-- ٥. الحساب الموقوف: مفيش جلسة بتطلع له
-- ---------------------------------------------------------------------------
do $$
declare
  v_banned timestamptz;
begin
  -- إيقاف: الحظر بيتحط على حساب المصادقة نفسه.
  update public.staff_members set is_active = false
   where profile_id = 'a0000000-0000-0000-0000-000000000006';
  select banned_until into v_banned from auth.users
   where id = 'a0000000-0000-0000-0000-000000000006';
  if v_banned is null or v_banned < now() then
    raise exception 'FAIL: الحساب الموقوف مش محظور (%).', v_banned;
  end if;

  -- التفعيل: الحظر بيتشال.
  update public.staff_members set is_active = true
   where profile_id = 'a0000000-0000-0000-0000-000000000006';
  select banned_until into v_banned from auth.users
   where id = 'a0000000-0000-0000-0000-000000000006';
  if v_banned is not null then
    raise exception 'FAIL: الحظر فضل بعد التفعيل.';
  end if;

  -- الموظف النشط التاني ماتلمسش.
  if (select banned_until from auth.users
       where id = 'a0000000-0000-0000-0000-000000000001') is not null then
    raise exception 'FAIL: اتلمس حساب مش موقوف.';
  end if;
end $$;

-- ---------------------------------------------------------------------------
-- ٦. الدخول نفسه لكل دور من الخمسة
--
-- المسار الحقيقي: التطبيق بيحسب الإيميل من الاسم → سيرفر المصادقة بيقارن الباسورد
-- ويرفض المحظور → التطبيق بيقرا الدور. الدالة دي بتعمل نفس الخطوات على
-- الداتابيز عشان الاختبار يغطي القرار اللي القاعدة بتشارك فيه.
-- ---------------------------------------------------------------------------
create function pg_temp.staff_login_check(p_username text, p_password text)
returns jsonb
language plpgsql
as $$
declare
  v_uid uuid;
  v_hash text;
  v_banned timestamptz;
  v_active boolean;
  v_roles text[];
begin
  select u.id, u.encrypted_password, u.banned_until, sm.is_active
    into v_uid, v_hash, v_banned, v_active
    from public.staff_members sm
    join auth.users u on u.id = sm.profile_id
   where lower(sm.username) = lower(btrim(p_username));

  if v_uid is null then
    return jsonb_build_object('result', 'invalid');
  end if;
  -- سيرفر المصادقة: المحظور بيترفض قبل أي جلسة، وبنفس الرد العام.
  if v_banned is not null and v_banned > now() then
    return jsonb_build_object('result', 'invalid');
  end if;
  if v_hash is null or extensions.crypt(p_password, v_hash) <> v_hash then
    return jsonb_build_object('result', 'invalid');
  end if;
  if not v_active then
    return jsonb_build_object('result', 'invalid');
  end if;

  select array_agg(role) into v_roles from public.staff_roles where staff_id = v_uid;
  if v_roles is null then
    return jsonb_build_object('result', 'invalid');
  end if;

  return jsonb_build_object('result', 'ok', 'user_id', v_uid, 'roles', to_jsonb(v_roles));
end $$;

do $$
declare
  r record;
  v jsonb;
begin
  for r in
    select * from (values
      ('owner1',     'owner'),
      ('manager1',   'management'),
      ('expert1',    'expert'),
      ('carpenter1', 'carpenter'),
      ('resources1', 'resources')
    ) as t(username, role)
  loop
    v := pg_temp.staff_login_check(r.username, 'Staff#2026');
    if v ->> 'result' <> 'ok' then
      raise exception 'FAIL: % مش قادر يدخل (%).', r.username, v;
    end if;
    if not (v -> 'roles') @> to_jsonb(array[r.role]) then
      raise exception 'FAIL: % دخل بدور غلط (%).', r.username, v;
    end if;
  end loop;
end $$;

-- ---------------------------------------------------------------------------
-- ٧. رفض موحّد: كلمة سر غلط، اسم مش موجود، حساب موقوف — نفس الرد
-- ---------------------------------------------------------------------------
do $$
declare
  v_wrong text := pg_temp.staff_login_check('owner1', 'wrong-password') ->> 'result';
  v_unknown text := pg_temp.staff_login_check('nobody-here', 'Staff#2026') ->> 'result';
  v_suspended text;
  v_customer text := pg_temp.staff_login_check('customer1', 'Staff#2026') ->> 'result';
begin
  update public.staff_members set is_active = false
   where profile_id = 'a0000000-0000-0000-0000-000000000006';
  v_suspended := pg_temp.staff_login_check('suspended1', 'Staff#2026') ->> 'result';

  if v_wrong <> 'invalid' or v_unknown <> 'invalid'
     or v_suspended <> 'invalid' or v_customer <> 'invalid' then
    raise exception 'FAIL: الردود مختلفة: غلط=% مش موجود=% موقوف=% عميل=%',
      v_wrong, v_unknown, v_suspended, v_customer;
  end if;

  update public.staff_members set is_active = true
   where profile_id = 'a0000000-0000-0000-0000-000000000006';
end $$;

-- ---------------------------------------------------------------------------
-- ٨. staff_login_check: كلمة السر هي اللي بتفرّق بين «موقوف» و«غلط»
-- ---------------------------------------------------------------------------
do $$
declare
  v_ok text;
  v_susp text;
  v_wrong_on_suspended text;
  v_unknown text;
  v_empty text;
begin
  delete from public.staff_login_attempts;

  v_ok := public.staff_login_check('owner1', 'Staff#2026');

  update public.staff_members set is_active = false
   where profile_id = 'a0000000-0000-0000-0000-000000000006';
  v_susp := public.staff_login_check('suspended1', 'Staff#2026');
  v_wrong_on_suspended := public.staff_login_check('suspended1', 'wrong-password');
  update public.staff_members set is_active = true
   where profile_id = 'a0000000-0000-0000-0000-000000000006';

  v_unknown := public.staff_login_check('nobody-here', 'Staff#2026');
  v_empty := public.staff_login_check('', '');

  if v_ok <> 'ok' then
    raise exception 'FAIL: الموظف النشط مردش ok (%).', v_ok;
  end if;
  if v_susp <> 'suspended' then
    raise exception 'FAIL: الموقوف بكلمة السر الصح مردش suspended (%).', v_susp;
  end if;
  if v_wrong_on_suspended <> 'invalid' then
    raise exception 'FAIL: الموقوف بكلمة سر غلط مردش invalid (%).', v_wrong_on_suspended;
  end if;
  if v_unknown <> 'invalid' or v_empty <> 'invalid' then
    raise exception 'FAIL: اسم مش موجود أو فاضي مردش invalid (%, %).', v_unknown, v_empty;
  end if;
end $$;

rollback;

\echo 'كل اختبارات دخول الموظفين عدّت.'
