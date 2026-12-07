-- Decision pass 2: bookings become visit / measurement / delivery /
-- installation, each with its own date and time. The workshop-visit slot
-- RPCs are removed; customers request a booking, staff confirm it.

-- ---------------------------------------------------------------------------
-- 1. Columns: scheduled_date + scheduled_time (scheduled_at kept in sync).
-- ---------------------------------------------------------------------------
alter table public.bookings
  add column if not exists scheduled_date date,
  add column if not exists scheduled_time time;

update public.bookings
set scheduled_date = scheduled_at::date,
    scheduled_time = scheduled_at::time
where scheduled_date is null;

alter table public.bookings drop constraint if exists bookings_kind_check;
alter table public.bookings
  add constraint bookings_kind_check
  check (kind in ('visit', 'measurement', 'delivery', 'installation'));

-- ---------------------------------------------------------------------------
-- 2. Customer RPC: request a booking slot. Staff confirm via
--    staff_confirm_booking (unchanged signature).
-- ---------------------------------------------------------------------------
create or replace function public.request_booking(
  p_request_id uuid,
  p_kind text,
  p_date date,
  p_time time,
  p_note text default null
) returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.requests;
  v_id uuid;
begin
  select * into v_req from public.requests where id = p_request_id;
  if not found then raise exception 'not_found'; end if;
  if v_req.customer_id <> auth.uid() then raise exception 'not_owner'; end if;
  if p_kind not in ('visit', 'measurement', 'delivery', 'installation') then
    raise exception 'bad_kind';
  end if;
  if p_date is null or p_date < current_date then
    raise exception 'bad_date';
  end if;
  if exists (
    select 1 from public.bookings
    where request_id = p_request_id
      and kind = p_kind
      and status in ('requested', 'confirmed')
  ) then
    raise exception 'booking_exists';
  end if;

  insert into public.bookings
    (request_id, customer_id, kind, scheduled_at, scheduled_date,
     scheduled_time, note, status)
  values (
    p_request_id, auth.uid(), p_kind,
    (p_date + p_time)::timestamptz, p_date, p_time, p_note, 'requested'
  )
  returning id into v_id;
  return v_id;
end;
$$;
revoke all on function public.request_booking(uuid, text, date, time, text)
  from public, anon;
grant execute on function public.request_booking(uuid, text, date, time, text)
  to authenticated;

-- Customer cancels own pending booking.
create or replace function public.cancel_booking(p_booking_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare v_b public.bookings;
begin
  select * into v_b from public.bookings where id = p_booking_id;
  if not found then raise exception 'not_found'; end if;
  if v_b.customer_id <> auth.uid() then raise exception 'not_owner'; end if;
  if v_b.status not in ('requested', 'confirmed') then
    raise exception 'bad_status';
  end if;
  update public.bookings set status = 'cancelled' where id = p_booking_id;
end;
$$;
revoke all on function public.cancel_booking(uuid) from public, anon;
grant execute on function public.cancel_booking(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 3. Remove the visit-slot RPCs (functions only; bookings rows untouched).
-- ---------------------------------------------------------------------------
drop function if exists public.get_visit_slots(date);
drop function if exists public.book_workshop_visit(uuid, timestamptz);
drop function if exists public.cancel_workshop_visit(uuid);

-- staff_confirm_booking: notify with date + time instead of raw timestamp.
create or replace function public.staff_confirm_booking(
  p_booking_id uuid, p_confirm boolean
) returns void language plpgsql security definer set search_path = public as $$
declare v_b public.bookings;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  update public.bookings set status = case when p_confirm then 'confirmed' else 'cancelled' end
   where id = p_booking_id returning * into v_b;
  if v_b.id is null then raise exception 'not_found'; end if;
  perform public._notify(v_b.customer_id, 'booking_' || v_b.status,
    jsonb_build_object('booking_id', v_b.id, 'request_id', v_b.request_id,
      'title_ar', case when p_confirm then 'تم تأكيد موعدك' else 'تم إلغاء الموعد' end,
      'body_ar', 'الموعد: ' || coalesce(v_b.scheduled_date::text, '')
        || ' ' || coalesce(v_b.scheduled_time::text, '')));
end;
$$;
revoke all on function public.staff_confirm_booking(uuid, boolean) from public, anon;
grant execute on function public.staff_confirm_booking(uuid, boolean) to authenticated;
