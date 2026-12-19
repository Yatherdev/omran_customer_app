-- ---------------------------------------------------------------------------
-- رد العميل على ملاحظة المراجعة بيوصل للموظف.
--
-- ١. جدول order_review_note_replies بينضم لـsupabase_realtime، عشان قايمة
--    الموظف تتحدث من غير ما يعمل refresh.
-- ٢. Trigger على الجدول: لما الرد يبقى state='sent' (مش مسودة)، بيعمل task
--    للموظف صاحب المراجعة، وبيرسل إشعار للموظف ده نفسه.
--
-- الفرق عن الطلب الأصلي: مفيش دالة اسمها _notify_staff؛ اللي موجود
-- _notify(p_user, p_type, p_payload) للإشعار الفردي، و
-- _notify_request_staff(p_request_id, p_type, p_title, p_body) لكل الستاف.
-- فبنستخدم _notify للمراجع صاحب الملاحظة + _staff_task، وبنفس نمط
-- _notify_staff_quote_accepted في 20261222000008.
-- ---------------------------------------------------------------------------

begin;

-- ١. الريلتايم على جدول الردود (مرة واحدة بس).
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'order_review_note_replies'
  ) then
    alter publication supabase_realtime add table public.order_review_note_replies;
  end if;
end $$;

-- ٢. الإشعار والتاسك لما الرد يتبعت.
create or replace function public._notify_staff_review_reply()
returns trigger
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_request uuid;
  v_reviewer uuid;
  v_no text;
begin
  if new.state <> 'sent' then
    return new;
  end if;
  if tg_op = 'UPDATE' and coalesce(old.state, '') = 'sent' then
    return new;
  end if;

  select rv.request_id, rv.reviewer_id
    into v_request, v_reviewer
    from public.order_review_notes n
    join public.order_reviews rv on rv.id = n.review_id
   where n.id = new.note_id;

  if v_request is null then
    return new;
  end if;

  select r.order_number into v_no
    from public.requests r
   where r.id = v_request;

  perform public._staff_task('review_reply',
    'رد العميل على ملاحظتك', v_request, 'high', 24);

  if v_reviewer is not null then
    perform public._notify(v_reviewer, 'review_reply',
      jsonb_build_object(
        'request_id', v_request,
        'order_number', v_no,
        'note_id', new.note_id,
        'title_ar', 'رد العميل على ملاحظتك',
        'body_ar', 'افتح المراجعة واقرا الرد.'));
  end if;

  return new;
end;
$function$;

drop trigger if exists review_reply_notify on public.order_review_note_replies;
create trigger review_reply_notify
  after insert or update of state on public.order_review_note_replies
  for each row execute function public._notify_staff_review_reply();

commit;
