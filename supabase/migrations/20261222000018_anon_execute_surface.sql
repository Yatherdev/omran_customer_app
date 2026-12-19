-- سطح anon: الدوال اللي مش بتتشاف قبل الدخول بتفقد EXECUTE.
--
-- المشكلة: كل دوال public كانت شايلة EXECUTE لـPUBLIC (ده الافتراضي في
-- Postgres)، وسوبابيز بتضيف grant صريح لـanon كمان. النتيجة إن أي حد معاه
-- المفتاح العام كان يقدر ينادي ٥٨ دالة، منهم اللي بيكتب بيانات أو بيبعت
-- إشعارات أو بيولّد محادثة.
--
-- اللي بيفضل مفتوح قبل الدخول:
--   * request_password_reset — شاشة «نسيت كلمة السر» بتشتغل قبل الدخول،
--     ومفيش حساب أصلًا ساعتها.
--
-- اللي مش بيتلمس هنا: دوال التريجر والـevent trigger. مش ممكن تتنادى
-- مباشرة أصلًا (Postgres بيرفض: trigger functions can only be called as
-- triggers)، وفيها handle_new_user اللي مسار التسجيل بيعتمد على صلاحية
-- PUBLIC بتاعتها.
--
-- اللي بيحتفظ بحق التنفيذ: authenticated وservice_role وpostgres — كلهم
-- عندهم grant صريح، فسحب PUBLIC مش بيأثر عليهم.
revoke execute on function public._notify(p_user uuid, p_type text, p_payload jsonb) from public, anon;
revoke execute on function public._notify_request_staff(p_request_id uuid, p_type text, p_title text, p_body text) from public, anon;
revoke execute on function public._quote_line_total(p_qty numeric, p_unit_price numeric, p_storeys integer) from public, anon;
revoke execute on function public._request_customer(p_request_id uuid) from public, anon;
revoke execute on function public._room_key(p_name text) from public, anon;
revoke execute on function public._staff_task(p_type text, p_title text, p_request_id uuid, p_priority text, p_hours integer) from public, anon;
revoke execute on function public.add_photo_annotation(p_photo_id uuid, p_x double precision, p_y double precision, p_text text) from public, anon;
revoke execute on function public.can_view_request(p_request_id uuid) from public, anon;
revoke execute on function public.ensure_request_conversation(p_request_id uuid) from public, anon;
revoke execute on function public.has_permission(p_permission text) from public, anon;
revoke execute on function public.has_role(p_role text) from public, anon;
revoke execute on function public.is_request_assignee(p_request_id uuid) from public, anon;
revoke execute on function public.is_staff() from public, anon;
revoke execute on function public.owns_quote_version(p_version_id uuid) from public, anon;
revoke execute on function public.owns_request(p_request_id uuid) from public, anon;
revoke execute on function public.payment_stage_reached(p_kind text, p_status text) from public, anon;
revoke execute on function public.reject_request(p_request_id uuid, p_reason text) from public, anon;
revoke execute on function public.reply_photo_annotation(p_photo_id uuid, p_note_id text, p_reply text) from public, anon;
revoke execute on function public.request_verification(p_version_id uuid) from public, anon;
revoke execute on function public.send_photo_annotations(p_photo_id uuid) from public, anon;
revoke execute on function public.submit_request(p_request_id uuid) from public, anon;

-- الحراسة: أي دالة عادية (مش تريجر) لسه عليها anon بعد الميجريشن دي = فشل.
-- request_password_reset هي الاستثناء الوحيد المسموح.
do $$
declare
  v_left text;
begin
  select string_agg(p.proname, ', ' order by p.proname) into v_left
  from pg_proc p
  join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'public'
    and p.prokind = 'f'
    and p.prorettype not in ('trigger'::regtype, 'event_trigger'::regtype)
    and p.proname <> 'request_password_reset'
    and array_to_string(p.proacl, ',') like '%anon=X%';

  if v_left is not null then
    raise exception 'anon still has execute on: %', v_left;
  end if;
end $$;
