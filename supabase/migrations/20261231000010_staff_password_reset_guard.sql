-- ---------------------------------------------------------------------------
-- طلب إعادة تعيين الرقم السري: الموظفين بس، وطلب واحد في الساعة.
--
-- الدالة كانت بتعمل طلب لأي إيميل موجود في profiles — يعني إيميل عميل
-- بيدخل طابور المدير — ومن غير أي حد، فأي حد يقدر يغرق الطابور بمئات
-- الطلبات في دقيقة ويغطي على الطلب الحقيقي.
--
-- اللي اتغير:
--   ١) الطلب بيتعمل بس لو الإيميل بتاع بروفايل عنده صف في staff_members.
--      إيميل عميل أو إيميل مش موجود: مفيش أي صف.
--   ٢) طلب واحد لكل إيميل في الساعة. أي محاولة تانية جوه الساعة: مفيش صف.
--   ٣) الرد زي ما هو بالحرف في كل الحالات: {"ok": true}. الشكل اللي
--      التطبيق بيقراه ماتغيرش، فمفيش أي تعديل مطلوب في التطبيق.
--
-- القفل بالاسم (advisory lock) عشان محاولتين في نفس اللحظة ماتعدّوش الاتنين.
-- ---------------------------------------------------------------------------
create or replace function public.request_password_reset(p_email text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $function$
declare
  v_email constant text := lower(btrim(coalesce(p_email, '')));
  v_profile uuid;
begin
  -- نفس الرد في كل الحالات: فاضي، مش موجود، عميل، موظف، أو داخل الساعة.
  if v_email = '' then
    return jsonb_build_object('ok', true);
  end if;

  perform pg_advisory_xact_lock(hashtext('staff_password_reset:' || v_email));

  select p.id into v_profile
    from public.profiles p
    join public.staff_members sm on sm.profile_id = p.id
   where lower(btrim(coalesce(p.email, ''))) = v_email
   limit 1;

  if v_profile is not null then
    insert into public.staff_password_reset_requests
      (profile_id, requested_by, reason)
    select v_profile, v_profile, 'طلب من شاشة الدخول'
     where not exists (
       select 1 from public.staff_password_reset_requests r
        where r.profile_id = v_profile
          and r.created_at > now() - interval '1 hour'
     )
    on conflict do nothing;
  end if;

  return jsonb_build_object('ok', true);
end $function$;

comment on function public.request_password_reset(text) is
  'طلب إعادة تعيين قبل الدخول: الموظفين بس، طلب واحد في الساعة، والرد {"ok": true} في كل الحالات.';

revoke all on function public.request_password_reset(text) from public;
grant execute on function public.request_password_reset(text) to anon, authenticated;

-- الحراسة: الدالة لسه متاحة لـanon، والرد لسه نفس الشكل.
do $$
declare
  v_ret jsonb;
begin
  if not has_function_privilege('anon', 'public.request_password_reset(text)', 'execute') then
    raise exception 'request_password_reset مش متاحة لـanon';
  end if;

  v_ret := public.request_password_reset(
    'nobody-' || replace(gen_random_uuid()::text, '-', '') || '@example.invalid');

  if v_ret is distinct from jsonb_build_object('ok', true) then
    raise exception 'الرد اتغير: %', v_ret;
  end if;
end $$;
