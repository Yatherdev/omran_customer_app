-- ============================================================================
-- المعاينة: الشركة تقترح ميعاد، والعميل يوافق أو يرفض — والقرار بيقفل الحلقة.
--
-- إضافي بالكامل: أعمدة جديدة على bookings، ودوال جديدة. مفيش عمود اتشال،
-- ومفيش صف اتغيّر، ومفيش دالة قديمة اتلمست.
-- ============================================================================

alter table public.bookings
  add column if not exists proposed_date date,
  add column if not exists proposed_time time without time zone,
  add column if not exists proposed_at timestamptz,
  add column if not exists proposed_by text;

-- الشركة تقترح ميعاد على حجز معاينة قايم.
create or replace function public.staff_propose_inspection_time(
  p_booking_id uuid, p_date date, p_time time without time zone default null
) returns void
language plpgsql security definer set search_path = public as $$
declare
  v_b public.bookings;
  v_when text;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  select * into v_b from public.bookings where id = p_booking_id for update;
  if not found then raise exception 'not_found'; end if;
  if v_b.kind <> 'inspection' then raise exception 'not_inspection'; end if;
  if v_b.status not in ('requested', 'confirmed') then
    raise exception 'inspection_not_open';
  end if;
  if p_date is null or p_date < current_date then raise exception 'bad_date'; end if;

  update public.bookings
     set proposed_date = p_date,
         proposed_time = coalesce(p_time, v_b.scheduled_time, time '10:00'),
         proposed_at = now(),
         proposed_by = 'staff'
   where id = p_booking_id;

  v_when := nullif(btrim(
    coalesce(public._ar_date(p_date), '') || ' ' ||
    coalesce(public._ar_time(coalesce(p_time, v_b.scheduled_time, time '10:00')), '')), '');

  perform public._notify(v_b.customer_id, 'inspection_time_proposed',
    jsonb_build_object(
      'booking_id', v_b.id, 'request_id', v_b.request_id,
      'title_ar', 'الشركة اقترحت ميعاد جديد',
      'body_ar', case when v_when is not null
                     then 'الميعاد المقترح: ' || v_when || '. افتح الطلب ووافق عليه أو اقترح ميعاد تاني.'
                     else 'افتح الطلب ووافق على الميعاد المقترح أو اقترح ميعاد تاني.' end));
end;
$$;

-- قرار العميل على الميعاد المقترح: موافقة بتنقله للميعاد، ورفض بيلغي الحجز.
create or replace function public.customer_answer_inspection_proposal(
  p_booking_id uuid, p_accept boolean
) returns void
language plpgsql security definer set search_path = public as $$
declare
  v_b public.bookings;
begin
  select * into v_b from public.bookings where id = p_booking_id for update;
  if not found then raise exception 'not_found'; end if;
  if v_b.customer_id <> auth.uid() then raise exception 'not_owner'; end if;
  if v_b.kind <> 'inspection' then raise exception 'not_inspection'; end if;
  if v_b.proposed_date is null then raise exception 'no_proposal'; end if;

  if p_accept then
    update public.bookings
       set scheduled_date = proposed_date,
           scheduled_time = proposed_time,
           scheduled_at = (proposed_date + coalesce(proposed_time, time '10:00'))::timestamptz,
           status = 'requested',
           proposed_date = null, proposed_time = null,
           proposed_at = null, proposed_by = null
     where id = p_booking_id;

    perform public._staff_task('inspection_rescheduled',
      'العميل وافق على الميعاد المقترح', v_b.request_id, 'high', 24);
  else
    update public.bookings
       set status = 'cancelled',
           proposed_date = null, proposed_time = null,
           proposed_at = null, proposed_by = null
     where id = p_booking_id;

    perform public._staff_task('inspection_cancelled',
      'العميل رفض الميعاد المقترح', v_b.request_id, 'normal', 24);
  end if;
end;
$$;

-- نسخة من حالة المعاينة ومعاها المقترح — الدالة القديمة زي ما هي.
create or replace function public.customer_inspection_state_v2(p_request_id uuid)
returns table(id uuid, status text, scheduled_date date, scheduled_time time without time zone,
              scheduled_at timestamptz, address_ar text, note text, staff_note text,
              outcome_note text, completed_at timestamptz, can_change boolean,
              can_cancel boolean, proposed_date date, proposed_time time without time zone,
              proposed_by text)
language sql stable security definer set search_path = public as $$
  select b.id,
         case
           when b.status in ('requested', 'confirmed')
                and b.scheduled_at is not null
                and b.scheduled_at < now() then 'missed'
           else b.status
         end as status,
         b.scheduled_date, b.scheduled_time, b.scheduled_at, b.address_ar,
         b.note, b.staff_note, b.outcome_note, b.completed_at,
         (b.status in ('requested', 'confirmed')
          and (b.scheduled_at is null
               or b.scheduled_at - now() >= interval '24 hours')) as can_change,
         (b.status in ('requested', 'confirmed')
          and (b.scheduled_at is null
               or b.scheduled_at - now() >= interval '24 hours')) as can_cancel,
         b.proposed_date, b.proposed_time, b.proposed_by
    from public.bookings b
   where b.request_id = p_request_id
     and b.kind = 'inspection'
     and b.customer_id = auth.uid()
   order by b.created_at desc
   limit 1;
$$;

revoke all on function public.staff_propose_inspection_time(uuid, date, time) from public, anon;
grant execute on function public.staff_propose_inspection_time(uuid, date, time) to authenticated;
revoke all on function public.customer_answer_inspection_proposal(uuid, boolean) from public, anon;
grant execute on function public.customer_answer_inspection_proposal(uuid, boolean) to authenticated;
revoke all on function public.customer_inspection_state_v2(uuid) from public, anon;
grant execute on function public.customer_inspection_state_v2(uuid) to authenticated;
