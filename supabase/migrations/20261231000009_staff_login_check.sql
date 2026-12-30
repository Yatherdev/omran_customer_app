-- ---------------------------------------------------------------------------
-- فحص الدخول على السيرفر قبل أي جلسة.
--
-- ليه: سيرفر المصادقة بيرفض الحساب المحظور قبل ما يقارن كلمة السر أصلًا،
-- فالرد واحد لكل من كتب اسم موقوف — صح باسورده أو غلط. يعني مفيش طريقة
-- نقول لصاحب الحساب «حسابك متوقف» من غير ما نقولها لأي حد عارف الاسم.
--
-- الدالة دي بتقارن كلمة السر بنفسها (bcrypt) وبعد كده بس تقرر:
--   invalid   — الاسم مش موجود، أو كلمة السر غلط (رد واحد للحالتين)
--   suspended — كلمة السر صح والحساب موقوف
--   ok        — كلمة السر صح والحساب شغّال، والتطبيق يكمّل الدخول
--   unverified— الهاش مش bcrypt (مش بيحصل على سوبابيز): القرار لسيرفر المصادقة
--
-- مفيش إيميل بيرجع منها، والاسم المش موجود وكلمة السر الغلط بيمشوا في نفس
-- المسار بالظبط. الحد بيرجع يتطبق جواها (staff_login_guard).
-- ---------------------------------------------------------------------------

create or replace function public.staff_login_check(p_username text, p_password text)
returns text
language plpgsql
security definer
set search_path = public
as $function$
declare
  v_user constant text := lower(btrim(coalesce(p_username, '')));
  v_id uuid;
  v_hash text;
  v_active boolean;
begin
  perform public.staff_login_guard(v_user);

  if v_user = '' or coalesce(p_password, '') = '' then
    return 'invalid';
  end if;

  select u.id, u.encrypted_password, sm.is_active
    into v_id, v_hash, v_active
    from public.staff_members sm
    join auth.users u on u.id = sm.profile_id
   where lower(sm.username) = v_user
   limit 1;

  if v_id is null then
    return 'invalid';
  end if;

  if v_hash is null or v_hash !~ '^\$2[aby]\$' then
    return 'unverified';
  end if;

  if extensions.crypt(p_password, v_hash) <> v_hash then
    return 'invalid';
  end if;

  if not v_active then
    return 'suspended';
  end if;

  return 'ok';
end;
$function$;

comment on function public.staff_login_check(text, text) is
  'فحص الدخول قبل الجلسة: invalid / suspended / ok / unverified. مفيش إيميل بيرجع، والحد بيتطبق جواها.';

revoke execute on function public.staff_login_check(text, text) from public;
grant execute on function public.staff_login_check(text, text) to anon, authenticated, service_role;
