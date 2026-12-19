-- Phase 0, migration 3 of 4 — rewrite the two functions that still read the
-- legacy tables, so migration 4 can drop them safely.
--
-- Each body is copied verbatim from its newest existing definition; only the
-- lines touching the dead tables are removed.
--
--   has_permission(text)         — only definition: 20261205000001:160-182
--     Removed the `or exists (... user_permissions ...)` branch. Role-based
--     permissions and the owner bypass are unchanged.
--
--   get_free_booking_slots()     — newest definition: 20261214000015:13-66
--     Removed the workshop_day_exceptions lookup and override branch; the
--     function now always uses workshop_working_hours. book_slot and
--     request_booking call this function but never touch the table
--     themselves, so they need no rewrite.

-- ---------------------------------------------------------------------------
-- has_permission: role_permissions + owner bypass (user_permissions branch
-- removed — the table is dropped in migration 4).
-- ---------------------------------------------------------------------------
create or replace function public.has_permission(p_permission text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.staff_roles sr
    join public.staff_members sm on sm.profile_id = sr.staff_id,
         public.role_permissions rp
    where sr.staff_id = auth.uid()
      and sm.is_active
      and rp.role = sr.role
      and rp.permission = p_permission
  )
  or public.has_role('owner');
$$;

-- ---------------------------------------------------------------------------
-- get_free_booking_slots: working hours only (day-exception override
-- removed — the table is dropped in migration 4).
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
  v_open time;
  v_close time;
  v_slot int;
  v_cap int;
  v_t time;
begin
  if p_kind not in ('visit', 'measurement') then
    raise exception 'bad_kind';
  end if;

  select * into v_hours from public.workshop_working_hours
    where weekday = extract(dow from p_date)::smallint;
  if not found then return; end if;
  v_open := v_hours.opens_at;
  v_close := v_hours.closes_at;
  v_slot := v_hours.slot_minutes;
  v_cap := v_hours.capacity_per_slot;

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
