-- الشكاوى: الإغلاق كحالة رابعة، وقاعدة أحمد للإغلاق من غير تأكيد.
--
-- قبل كده `staff_update_complaint` كانت بتقبل open / in_progress / resolved بس،
-- فمفيش طريقة تقفل شكوى، و«اتقفلت من غير تأكيد» مكانش ليه مكان.
--
-- القاعدة: الشكوى تتقفل لما العميل يأكد الحل (حالتها resolved)، أو بعد ٣ أيام
-- من آخر رد للفريق من غير رد من العميل — وفي الحالة دي بتتسجل بالملاحظة
-- «اتقفلت من غير تأكيد» مهما كانت الملاحظة اللي اتبعتت.

create or replace function public.staff_update_complaint(
  p_complaint_id uuid, p_status text, p_note text default null
) returns void language plpgsql security definer set search_path = public as $$
declare
  v_note text := nullif(btrim(coalesce(p_note, '')), '');
  v_c public.complaints;
begin
  if not (public.is_staff() and public.has_permission('handle_complaints')) then
    raise exception 'forbidden';
  end if;
  if p_status not in ('open', 'in_progress', 'resolved', 'closed') then
    raise exception 'bad_status';
  end if;
  if p_status = 'resolved' and v_note is null then
    raise exception 'note_required';
  end if;

  select * into v_c from public.complaints where id = p_complaint_id;
  if not found then raise exception 'not_found'; end if;

  if p_status = 'closed' then
    if v_c.status = 'resolved' then
      -- العميل أكد الحل قبل كده: إغلاق عادي.
      v_note := coalesce(v_note, 'اتقفلت بعد تأكيد العميل');
    else
      -- من غير تأكيد: مسموح بعد ٣ أيام من آخر رد للفريق (أو من إنشاء الشكوى).
      if now() < coalesce(v_c.staff_note_at, v_c.created_at) + interval '3 days' then
        raise exception 'close_too_early';
      end if;
      v_note := 'اتقفلت من غير تأكيد';
    end if;
  end if;

  update public.complaints
     set status = p_status,
         staff_note = coalesce(v_note, staff_note),
         staff_note_at = case when v_note is not null then now()
                              else staff_note_at end,
         resolved_at = case when p_status in ('resolved', 'closed') then now()
                            else resolved_at end,
         resolved_by = case when p_status in ('resolved', 'closed') then auth.uid()
                            else resolved_by end
   where id = p_complaint_id;
end;
$$;

revoke all on function public.staff_update_complaint(uuid, text, text) from public, anon;
grant execute on function public.staff_update_complaint(uuid, text, text) to authenticated;
