-- ردود العميل على المراجعة الفنية: الفني يشوف الردود اللي على مراجعاته بس،
-- ويعرف إنه قرأها.
--
-- القراءة متغطية بالفعل بسياسة reply_technician_read (الفني بيقرا ردود
-- المراجعات اللي هو كاتبها). الناقص كان علامة «شفت الرد»، فبقى فيه عمود
-- staff_seen_at ودالة صغيرة بتختمه.

alter table public.order_review_note_replies
  add column if not exists staff_seen_at timestamptz;

create or replace function public.staff_ack_review_reply(p_note_id uuid)
returns public.order_review_note_replies
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_row public.order_review_note_replies;
  v_reviewer uuid;
begin
  if v_uid is null then raise exception 'not_signed_in'; end if;
  if not public.is_staff() then raise exception 'forbidden'; end if;

  select * into v_row from public.order_review_note_replies where id = p_note_id;
  if not found then raise exception 'not_found'; end if;

  -- الفني المسؤول هو اللي كتب المراجعة الأصلية اللي الرد عليها.
  select rv.reviewer_id into v_reviewer
    from public.order_review_notes n
    join public.order_reviews rv on rv.id = n.review_id
   where n.id = v_row.note_id;
  if v_reviewer is null then raise exception 'not_found'; end if;
  if v_reviewer <> v_uid then raise exception 'forbidden'; end if;

  update public.order_review_note_replies
     set staff_seen_at = now()
   where id = p_note_id
     and staff_seen_at is null
  returning * into v_row;

  if v_row.id is null then
    select * into v_row from public.order_review_note_replies where id = p_note_id;
  end if;
  return v_row;
end;
$$;
revoke all on function public.staff_ack_review_reply(uuid) from public, anon;
grant execute on function public.staff_ack_review_reply(uuid) to authenticated;
