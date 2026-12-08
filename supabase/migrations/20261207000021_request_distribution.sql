-- Migration 0021 (staff spec M5): automatic order distribution +
-- staff_first_action_at.
--
-- A new request is assigned on creation to the active staff member with the
-- fewest untouched orders (deterministic tie-break: employee_code), written
-- into assigned_staff_id AND assigned_expert_id. There is no pool and no
-- claim: staff_claim_request stays unused by the staff app.
--
-- staff_first_action_at is stamped by the first staff write on the order;
-- the employee's home list is assigned_staff_id = uid AND
-- staff_first_action_at IS NULL. staff_release_untouched_orders clears the
-- assignee on untouched orders when a staff member is deactivated or an
-- order is reassigned, so orders are never lost.

alter table public.requests
  add column if not exists staff_first_action_at timestamptz;

create index if not exists requests_home_idx
  on public.requests (assigned_staff_id)
  where staff_first_action_at is null;

-- ---------------------------------------------------------------------------
-- Assignment trigger: least-loaded active staff member, employee_code
-- tie-break. Drafts are not assigned; a draft that is submitted later is
-- picked up by the UPDATE branch.
-- ---------------------------------------------------------------------------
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

  select sm.profile_id into v_staff
  from public.staff_members sm
  left join public.requests r
    on r.assigned_staff_id = sm.profile_id
   and r.staff_first_action_at is null
  where sm.is_active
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

drop trigger if exists trg_assign_request_staff on public.requests;
create trigger trg_assign_request_staff
  before insert or update of draft, assigned_staff_id on public.requests
  for each row execute function public.assign_request_staff();

-- ---------------------------------------------------------------------------
-- First-action stamp: any staff write that changes the order moves it off
-- the employee's home list into «المنتهى». Opening the order is a SELECT,
-- never an UPDATE, so reads do not stamp it.
-- ---------------------------------------------------------------------------
create or replace function public.stamp_staff_first_action()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.staff_first_action_at is null
     and old.staff_first_action_at is null
     and public.is_staff() then
    new.staff_first_action_at := now();
  end if;
  return new;
end;
$$;

drop trigger if exists trg_staff_first_action on public.requests;
create trigger trg_staff_first_action
  before update on public.requests
  for each row execute function public.stamp_staff_first_action();

-- ---------------------------------------------------------------------------
-- Release: clears assignee on the employee's untouched orders. Called by
-- the deactivate path and before a manual reassign.
-- ---------------------------------------------------------------------------
create or replace function public.staff_release_untouched_orders(
  p_staff_id uuid
) returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  v_count int;
begin
  if not public.has_permission('manage_staff') then
    raise exception 'forbidden';
  end if;
  update public.requests
     set assigned_staff_id = null,
         assigned_expert_id = null
   where assigned_staff_id = p_staff_id
     and staff_first_action_at is null;
  get diagnostics v_count = row_count;
  return v_count;
end;
$$;
revoke all on function public.staff_release_untouched_orders(uuid)
  from public, anon;
grant execute on function public.staff_release_untouched_orders(uuid)
  to authenticated;
