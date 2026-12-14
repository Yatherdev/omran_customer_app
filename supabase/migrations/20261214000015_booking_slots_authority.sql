-- Two problems with booking, one fix:
--
-- 1. request_booking (what the customer app calls) validated no slot and no
--    capacity, so a customer could book 3 AM on a closed day and two
--    customers could take the same slot. book_slot already does it right;
--    request_booking now delegates to it for visit/measurement.
-- 2. get_free_booking_slots built slot times without `at time zone
--    'Africa/Cairo'`, so slots were generated in the server timezone (UTC).
--    Slots and scheduled_time are now Cairo wall-clock times.
-- NOTE: numbered ...015 in this repo (the phases doc called it ...012;
-- ...010-...012 were already taken).

create or replace function public.get_free_booking_slots(
  p_date date,
  p_kind text default 'visit'
) returns table (starts_at timestamptz, booked int, capacity int)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_hours public.workshop_working_hours;
  v_exc public.workshop_day_exceptions;
  v_open time;
  v_close time;
  v_slot int;
  v_cap int;
  v_t time;
begin
  if p_kind not in ('visit', 'measurement') then
    raise exception 'bad_kind';
  end if;

  select * into v_exc from public.workshop_day_exceptions where day = p_date;
  if found and v_exc.is_closed then
    return;
  end if;

  if found then
    v_open := v_exc.opens_at;
    v_close := v_exc.closes_at;
    v_slot := v_exc.slot_minutes;
    v_cap := v_exc.capacity_per_slot;
  else
    select * into v_hours from public.workshop_working_hours
      where weekday = extract(dow from p_date)::smallint;
    if not found then return; end if;
    v_open := v_hours.opens_at;
    v_close := v_hours.closes_at;
    v_slot := v_hours.slot_minutes;
    v_cap := v_hours.capacity_per_slot;
  end if;

  v_t := v_open;
  while v_t + make_interval(mins => v_slot) <= v_close loop
    return query
    select ((p_date + v_t) at time zone 'Africa/Cairo'),
           (select count(*)::int from public.bookings b
             where b.kind = p_kind
               and b.status in ('requested', 'confirmed')
               and b.scheduled_at = ((p_date + v_t) at time zone 'Africa/Cairo')),
           v_cap;
    v_t := v_t + make_interval(mins => v_slot);
  end loop;
end;
$$;
revoke all on function public.get_free_booking_slots(date, text)
  from public, anon;
grant execute on function public.get_free_booking_slots(date, text)
  to authenticated;

create or replace function public.book_slot(
  p_request_id uuid,
  p_kind text,
  p_starts_at timestamptz
) returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.requests;
  v_slot record;
  v_taken int;
  v_id uuid;
  v_local timestamp := p_starts_at at time zone 'Africa/Cairo';
begin
  select * into v_req from public.requests where id = p_request_id;
  if not found then raise exception 'not_found'; end if;
  if v_req.customer_id <> auth.uid() then raise exception 'not_owner'; end if;
  if p_kind not in ('visit', 'measurement') then raise exception 'bad_kind'; end if;

  -- the start must be one of the day's generated slots
  select * into v_slot
    from public.get_free_booking_slots(v_local::date, p_kind) s
   where s.starts_at = p_starts_at;
  if not found then raise exception 'slot_not_free'; end if;

  perform pg_advisory_xact_lock(
    hashtext('book_slot:' || p_kind || ':' || p_starts_at::text));

  select count(*)::int into v_taken
    from public.bookings b
   where b.kind = p_kind
     and b.status in ('requested', 'confirmed')
     and b.scheduled_at = p_starts_at;
  if v_taken >= v_slot.capacity then raise exception 'slot_full'; end if;

  if exists (
    select 1 from public.bookings
    where request_id = p_request_id and kind = p_kind
      and status in ('requested', 'confirmed')
  ) then
    raise exception 'booking_exists';
  end if;

  insert into public.bookings
    (request_id, customer_id, kind, scheduled_at, scheduled_date,
     scheduled_time, status)
  values (
    p_request_id, auth.uid(), p_kind, p_starts_at, v_local::date,
    v_local::time, 'requested'
  )
  returning id into v_id;
  return v_id;
end;
$$;
revoke all on function public.book_slot(uuid, text, timestamptz)
  from public, anon;
grant execute on function public.book_slot(uuid, text, timestamptz)
  to authenticated;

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

  -- Visits and measurements consume a workshop slot: book_slot checks the
  -- slot exists, locks it and enforces capacity_per_slot.
  if p_kind in ('visit', 'measurement') then
    v_id := public.book_slot(
      p_request_id, p_kind, (p_date + p_time) at time zone 'Africa/Cairo');
    if p_note is not null and btrim(p_note) <> '' then
      update public.bookings set note = p_note where id = v_id;
    end if;
    return v_id;
  end if;

  -- Delivery and installation are set with the employee and never take a slot.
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
    (p_date + p_time) at time zone 'Africa/Cairo',
    p_date, p_time, p_note, 'requested'
  )
  returning id into v_id;
  return v_id;
end;
$$;
revoke all on function public.request_booking(uuid, text, date, time, text)
  from public, anon;
grant execute on function public.request_booking(uuid, text, date, time, text)
  to authenticated;

-- ---------------------------------------------------------------------------
-- Working hours: the owner confirmed 09:00 to 20:00.
--
-- Only rows that still carry the seeded closing time are touched, so a closing
-- time the manager already changed in the settings screen is left alone.
-- Friday has no row (closed) and stays that way.
-- With 45-minute slots this makes the day 09:00 .. 19:15 (15 slots).
-- ---------------------------------------------------------------------------
update public.workshop_working_hours
   set closes_at = time '20:00'
 where closes_at = time '18:00';
