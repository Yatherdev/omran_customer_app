-- ============================================================================
-- قواعد تغيير ميعاد المعاينة
--
-- ١) العميل يغيّر أو يلغي قبل ٢٤ ساعة من الميعاد. بعد كده القرار للخبير
--    (الموظف يقدر يعدّل من تطبيق الموظفين، والعميل بيشوف إن الميعاد مقفول).
-- ٢) الميعاد اللي عدّى من غير تنفيذ بيظهر «فات» (missed) بدل ما يفضل معلّق،
--    والعميل بيطلب ميعاد جديد.
-- ============================================================================

-- ١) الإلغاء: قفل ٢٤ ساعة قبل الميعاد.
create or replace function public.customer_cancel_inspection(p_booking_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $function$
declare
  v_b public.bookings;
begin
  select * into v_b from public.bookings where id = p_booking_id for update;
  if not found then raise exception 'not_found'; end if;
  if v_b.customer_id <> auth.uid() then raise exception 'not_owner'; end if;
  if v_b.kind <> 'inspection' then raise exception 'not_inspection'; end if;
  if v_b.status not in ('requested', 'confirmed') then
    raise exception 'inspection_not_cancellable';
  end if;
  -- أقل من ٢٤ ساعة: العميل مش بيلغي، الخبير هو اللي يعيد الجدولة.
  -- القفل على المواعيد الجاية بس؛ الميعاد اللي عدّى بيتقفل عادي عشان
  -- العميل يطلب ميعاد جديد.
  if v_b.scheduled_at is not null
     and v_b.scheduled_at > now()
     and v_b.scheduled_at - now() < interval '24 hours'
     and not public.is_staff() then
    raise exception 'inspection_locked';
  end if;

  update public.bookings set status = 'cancelled' where id = p_booking_id;

  perform public._staff_task('inspection_cancelled',
    'العميل لغى المعاينة', v_b.request_id, 'normal', 24);
end;
$function$;

revoke all on function public.customer_cancel_inspection(uuid) from public, anon;
grant execute on function public.customer_cancel_inspection(uuid) to authenticated;

-- ٢) تغيير الميعاد: نفس قفل الـ٢٤ ساعة، والطلب يرجع «مطلوب» لحد ما يتأكد.
create or replace function public.customer_reschedule_inspection(
  p_booking_id uuid,
  p_date date,
  p_time time default null
) returns void
language plpgsql
security definer
set search_path = public
as $function$
declare
  v_b public.bookings;
begin
  select * into v_b from public.bookings where id = p_booking_id for update;
  if not found then raise exception 'not_found'; end if;
  if v_b.customer_id <> auth.uid() then raise exception 'not_owner'; end if;
  if v_b.kind <> 'inspection' then raise exception 'not_inspection'; end if;
  if v_b.status not in ('requested', 'confirmed') then
    raise exception 'inspection_not_cancellable';
  end if;
  -- القفل على المواعيد الجاية بس؛ الميعاد اللي عدّى بيتقفل عادي عشان
  -- العميل يطلب ميعاد جديد.
  if v_b.scheduled_at is not null
     and v_b.scheduled_at > now()
     and v_b.scheduled_at - now() < interval '24 hours'
     and not public.is_staff() then
    raise exception 'inspection_locked';
  end if;
  if p_date is null or p_date < current_date then raise exception 'bad_date'; end if;

  update public.bookings
     set scheduled_date = p_date,
         scheduled_time = coalesce(p_time, v_b.scheduled_time, time '10:00'),
         scheduled_at = (p_date + coalesce(p_time, v_b.scheduled_time, time '10:00'))::timestamptz,
         status = 'requested'
   where id = p_booking_id;

  perform public._staff_task('inspection_rescheduled',
    'العميل غيّر ميعاد المعاينة', v_b.request_id, 'high', 24);
end;
$function$;

revoke all on function public.customer_reschedule_inspection(uuid, date, time)
  from public, anon;
grant execute on function public.customer_reschedule_inspection(uuid, date, time)
  to authenticated;

-- ٣) حالة المعاينة كما يشوفها العميل: «فات» لو الميعاد عدّى والطلب لسه معلّق.
create or replace function public.customer_inspection_state(p_request_id uuid)
returns table (
  id uuid,
  status text,
  scheduled_date date,
  scheduled_time time,
  scheduled_at timestamptz,
  address_ar text,
  note text,
  staff_note text,
  outcome_note text,
  completed_at timestamptz,
  can_change boolean,
  can_cancel boolean
)
language sql
stable
security definer
set search_path = public
as $function$
  select b.id,
         case
           when b.status in ('requested', 'confirmed')
                and b.scheduled_at is not null
                and b.scheduled_at < now() then 'missed'
           else b.status
         end as status,
         b.scheduled_date,
         b.scheduled_time,
         b.scheduled_at,
         b.address_ar,
         b.note,
         b.staff_note,
         b.outcome_note,
         b.completed_at,
         (b.status in ('requested', 'confirmed')
          and (b.scheduled_at is null
               or b.scheduled_at - now() >= interval '24 hours')) as can_change,
         (b.status in ('requested', 'confirmed')
          and (b.scheduled_at is null
               or b.scheduled_at - now() >= interval '24 hours')) as can_cancel
    from public.bookings b
   where b.request_id = p_request_id
     and b.kind = 'inspection'
     and b.customer_id = auth.uid()
   order by b.created_at desc
   limit 1;
$function$;

revoke all on function public.customer_inspection_state(uuid) from public, anon;
grant execute on function public.customer_inspection_state(uuid) to authenticated;
