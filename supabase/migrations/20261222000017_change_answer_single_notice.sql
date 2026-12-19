-- ---------------------------------------------------------------------------
-- إشعار واحد لكل قرار على طلب التعديل.
--
-- عند الرفض كان بيوصل للستاف إشعارين على نفس القرار:
--   • change_answered من التريجر trg_notify_staff_change_answered
--     (_notify_staff_change_answered) — لكل ستاف الطلب.
--   • change_declined من جوه respond_to_change — لنفس الستاف بالظبط.
--
-- الإصلاح: التريجر هو اللي بيبلّغ الستاف (للقبول والرفض)، وبنشيل البلاغ
-- اللي جوه الدالة. ملاحظة الرفض كانت بتتبعت في change_declined بس، فبنضمّها
-- لنص التريجر عشان ما تضيعش.
-- إشعار العميل change_decision جوه respond_to_change زي ما هو.
-- ---------------------------------------------------------------------------

begin;

create or replace function public._notify_staff_change_answered()
returns trigger
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_note text := nullif(btrim(coalesce(new.decided_note, '')), '');
begin
  if new.state in ('accepted', 'declined') and old.state = 'pending' then
    perform public._notify_request_staff(new.request_id, 'change_answered',
      'رد العميل على التعديل',
      case when new.state = 'accepted' then 'وافق على التعديل.'
           else 'رفض التعديل.' || coalesce(' ملاحظته: ' || v_note, '')
      end);
  end if;
  return new;
end;
$function$;

create or replace function public.respond_to_change(
  p_change_id uuid,
  p_accept boolean,
  p_note text default null
) returns json
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v public.order_change_requests;
  v_note text := nullif(btrim(coalesce(p_note, '')), '');
begin
  select * into v from public.order_change_requests
    where id = p_change_id for update;
  if not found then raise exception 'not_found'; end if;
  perform public._assert_owns_request(v.request_id);
  if v.state <> 'pending' then
    return json_build_object('state', v.state);
  end if;

  update public.order_change_requests
    set state = case when p_accept then 'accepted' else 'declined' end,
        decided_at = now(),
        decided_by = auth.uid(),
        decided_note = case when p_accept then null else v_note end
    where id = p_change_id;

  insert into public.notifications (user_id, type, payload)
  values (
    (select customer_id from public.requests where id = v.request_id),
    'change_decision',
    jsonb_build_object(
      'request_id', v.request_id, 'change_id', p_change_id,
      'accepted', p_accept,
      'title', case when p_accept then 'تم قبول التعديل'
                    else 'تم رفض التعديل' end,
      'body', case when p_accept
        then 'الورشة هتبعتلك عرض سعر جديد.'
        else 'الطلب هيفضل على المقاس الأصلي.' end)
  );

  perform public._close_review_step(v.request_id);

  return json_build_object(
    'state', case when p_accept then 'accepted' else 'declined' end);
end $function$;

commit;
