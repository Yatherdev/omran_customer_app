-- Fix order distribution: customer orders must go to EMPLOYEE-area roles
-- only (expert / customer_service). The previous trigger picked the
-- least-loaded ACTIVE staff member of ANY role, so orders were landing
-- on the owner, carpenters and the resources account — the expert never
-- saw them.
--
-- If no expert/customer_service is active the order stays unassigned
-- (visible to the manager, never silently lost).
--
-- Apply with: supabase db push   (or paste into the SQL Editor).

create or replace function public.assign_request_staff()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_staff uuid;
begin
  if tg_op = 'UPDATE' then
    if old.draft = false or new.draft = true then
      return new;
    end if;
    if new.assigned_staff_id is not null then
      return new;
    end if;
  elsif new.draft = true then
    return new;
  end if;

  -- Least-loaded active staff member who can actually work customer
  -- orders: expert or customer_service. employee_code tie-break.
  select sm.profile_id into v_staff
  from public.staff_members sm
  left join public.requests r
    on r.assigned_staff_id = sm.profile_id
   and r.staff_first_action_at is null
  where sm.is_active
    and exists (
      select 1 from public.staff_roles sr
      where sr.staff_id = sm.profile_id
        and sr.role in ('expert', 'customer_service')
    )
  group by sm.profile_id, sm.employee_code
  order by count(r.id), sm.employee_code
  limit 1;

  if v_staff is not null then
    new.assigned_staff_id := v_staff;
    new.assigned_expert_id := v_staff;
  end if;
  return new;
end;
$$;
