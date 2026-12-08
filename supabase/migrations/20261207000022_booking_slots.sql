-- Migration 0022 (staff spec M6): workshop booking slots.
--
-- The manager sets working days, opening/closing hours, slot length and
-- customers-per-slot (M-40); closed days and exceptions override a date.
-- Only visits and measurements are booked into slots; delivery and
-- installation are set by the employee directly and never consume a slot.
-- bookings already carries kind, scheduled_at and code — no second table.

-- ---------------------------------------------------------------------------
-- Working hours: one row per weekday (0 = Sunday .. 6 = Saturday).
-- ---------------------------------------------------------------------------
create table if not exists public.workshop_working_hours (
  weekday smallint primary key check (weekday between 0 and 6),
  opens_at time not null,
  closes_at time not null,
  slot_minutes int not null check (slot_minutes > 0),
  capacity_per_slot int not null check (capacity_per_slot > 0)
);

alter table public.workshop_working_hours enable row level security;

drop policy if exists working_hours_select on public.workshop_working_hours;
create policy working_hours_select on public.workshop_working_hours
  for select to authenticated using (true);

drop policy if exists working_hours_write on public.workshop_working_hours;
create policy working_hours_write on public.workshop_working_hours
  for all to authenticated
  using (public.has_permission('manage_pricing_policies'))
  with check (public.has_permission('manage_pricing_policies'));

-- Seed: Sat–Thu 09:00–18:00, 45-minute slots, 2 customers per slot,
-- Friday closed (no row = closed day).
insert into public.workshop_working_hours
  (weekday, opens_at, closes_at, slot_minutes, capacity_per_slot)
values
  (0, '09:00', '18:00', 45, 2),
  (1, '09:00', '18:00', 45, 2),
  (2, '09:00', '18:00', 45, 2),
  (3, '09:00', '18:00', 45, 2),
  (4, '09:00', '18:00', 45, 2),
  (6, '09:00', '18:00', 45, 2)
on conflict (weekday) do nothing;

-- ---------------------------------------------------------------------------
-- Day exceptions: a closed day, or different hours for one date.
-- ---------------------------------------------------------------------------
create table if not exists public.workshop_day_exceptions (
  id uuid primary key default gen_random_uuid(),
  day date not null unique,
  reason text,
  is_closed boolean not null default true,
  opens_at time,
  closes_at time,
  slot_minutes int,
  capacity_per_slot int
);

alter table public.workshop_day_exceptions enable row level security;

drop policy if exists day_exceptions_select on public.workshop_day_exceptions;
create policy day_exceptions_select on public.workshop_day_exceptions
  for select to authenticated using (true);

drop policy if exists day_exceptions_write on public.workshop_day_exceptions;
create policy day_exceptions_write on public.workshop_day_exceptions
  for all to authenticated
  using (public.has_permission('manage_pricing_policies'))
  with check (public.has_permission('manage_pricing_policies'));

-- ---------------------------------------------------------------------------
-- Free slots of a day for kind visit|measurement: settings minus the
-- bookings already taken (requested + confirmed) in that slot.
-- ---------------------------------------------------------------------------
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
    v_open := v_exc.opens_at; v_close := v_exc.closes_at;
    v_slot := v_exc.slot_minutes; v_cap := v_exc.capacity_per_slot;
  else
    -- extract(dow) : Sunday = 0, matching weekday numbering.
    select * into v_hours from public.workshop_working_hours
      where weekday = extract(dow from p_date)::smallint;
    if not found then return; end if;
    v_open := v_hours.opens_at; v_close := v_hours.closes_at;
    v_slot := v_hours.slot_minutes; v_cap := v_hours.capacity_per_slot;
  end if;

  v_t := v_open;
  while v_t + make_interval(mins => v_slot) <= v_close loop
    return query
    select (p_date + v_t)::timestamptz,
           (select count(*)::int from public.bookings b
             where b.kind = p_kind
               and b.status in ('requested', 'confirmed')
               and b.scheduled_at = (p_date + v_t)::timestamptz),
           v_cap;
    v_t := v_t + make_interval(mins => v_slot);
  end loop;
end;
$$;
revoke all on function public.get_free_booking_slots(date, text)
  from public, anon;
grant execute on function public.get_free_booking_slots(date, text)
  to authenticated;

-- ---------------------------------------------------------------------------
-- Book a visit/measurement inside a free slot. Advisory lock on the slot so
-- two customers cannot take the last place; fails when the slot is full.
-- ---------------------------------------------------------------------------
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
  v_date date := p_starts_at::date;
  v_time time := p_starts_at::time;
begin
  select * into v_req from public.requests where id = p_request_id;
  if not found then raise exception 'not_found'; end if;
  if v_req.customer_id <> auth.uid() then raise exception 'not_owner'; end if;
  if p_kind not in ('visit', 'measurement') then raise exception 'bad_kind'; end if;

  -- the start must be one of the day's generated slots
  select * into v_slot
    from public.get_free_booking_slots(v_date, p_kind) s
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
    p_request_id, auth.uid(), p_kind, p_starts_at, v_date, v_time,
    'requested'
  )
  returning id into v_id;
  return v_id;
end;
$$;
revoke all on function public.book_slot(uuid, text, timestamptz)
  from public, anon;
grant execute on function public.book_slot(uuid, text, timestamptz)
  to authenticated;
