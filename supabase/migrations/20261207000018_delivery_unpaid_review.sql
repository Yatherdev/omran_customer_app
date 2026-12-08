-- Migration 0018 (staff spec M2): two-step unpaid-balance delivery review.
-- The employee records a delivery; when a balance is unpaid he must name
-- the authoriser and the reason, then the manager reviews (notes only,
-- never records), then the employee's approve/refuse is final. Both
-- actors are stored on the row. Additive only.

alter table public.deliveries
  add column if not exists recorded_by uuid references public.profiles (id),
  add column if not exists outstanding_amount_egp numeric(12, 2),
  add column if not exists unpaid_authoriser uuid references public.profiles (id),
  add column if not exists unpaid_reason text,
  add column if not exists manager_flag boolean not null default false,
  add column if not exists review_requested_at timestamptz,
  add column if not exists review_requested_by uuid references public.profiles (id),
  add column if not exists reviewed_by uuid references public.profiles (id),
  add column if not exists review_notes text,
  add column if not exists decided_by uuid references public.profiles (id),
  add column if not exists decision text,
  add column if not exists decided_at timestamptz;

do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'deliveries_decision_check'
  ) then
    alter table public.deliveries
      add constraint deliveries_decision_check
      check (decision in ('approved', 'refused'));
  end if;
  if not exists (
    select 1 from pg_constraint where conname = 'deliveries_unpaid_check'
  ) then
    -- authoriser + reason are mandatory whenever a balance is unpaid
    alter table public.deliveries
      add constraint deliveries_unpaid_check
      check (
        outstanding_amount_egp is null
        or outstanding_amount_egp <= 0
        or (unpaid_authoriser is not null and unpaid_reason is not null)
      );
  end if;
end $$;

-- ---------------------------------------------------------------------------
-- Employee asks for the manager's review on an unpaid balance. Writes the
-- outstanding terms and flags the row; the manager only reads and notes.
-- ---------------------------------------------------------------------------
create or replace function public.staff_request_delivery_review(
  p_delivery_id uuid,
  p_outstanding_amount_egp numeric,
  p_unpaid_authoriser uuid,
  p_unpaid_reason text
) returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_d public.deliveries;
begin
  if not public.has_permission('record_payment') then
    raise exception 'forbidden';
  end if;
  select * into v_d from public.deliveries where id = p_delivery_id;
  if not found then raise exception 'not_found'; end if;
  if coalesce(p_outstanding_amount_egp, 0) <= 0 then
    raise exception 'no_outstanding';
  end if;
  if p_unpaid_authoriser is null or p_unpaid_reason is null then
    raise exception 'authoriser_and_reason_required';
  end if;
  update public.deliveries set
    outstanding_amount_egp = p_outstanding_amount_egp,
    unpaid_authoriser = p_unpaid_authoriser,
    unpaid_reason = p_unpaid_reason,
    review_requested_at = now(),
    review_requested_by = auth.uid(),
    manager_flag = true
  where id = p_delivery_id;
end;
$$;
revoke all on function public.staff_request_delivery_review(uuid, numeric, uuid, text)
  from public, anon;
grant execute on function public.staff_request_delivery_review(uuid, numeric, uuid, text)
  to authenticated;

-- ---------------------------------------------------------------------------
-- Manager reviews: notes only, then the row goes back to the employee.
-- The manager never records or decides the delivery.
-- ---------------------------------------------------------------------------
create or replace function public.staff_review_unpaid_delivery(
  p_delivery_id uuid,
  p_notes text
) returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_d public.deliveries;
begin
  if not public.has_permission('view_financials') then
    raise exception 'forbidden';
  end if;
  select * into v_d from public.deliveries where id = p_delivery_id;
  if not found then raise exception 'not_found'; end if;
  if not v_d.manager_flag then raise exception 'not_pending_review'; end if;
  update public.deliveries set
    reviewed_by = auth.uid(),
    review_notes = p_notes,
    manager_flag = false
  where id = p_delivery_id;
end;
$$;
revoke all on function public.staff_review_unpaid_delivery(uuid, text)
  from public, anon;
grant execute on function public.staff_review_unpaid_delivery(uuid, text)
  to authenticated;

-- ---------------------------------------------------------------------------
-- Employee's approve/refuse is final. Both actors stay on the row.
-- ---------------------------------------------------------------------------
create or replace function public.staff_decide_unpaid_delivery(
  p_delivery_id uuid,
  p_decision text,
  p_reason text default null
) returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_d public.deliveries;
begin
  if not public.has_permission('record_payment') then
    raise exception 'forbidden';
  end if;
  if p_decision not in ('approved', 'refused') then
    raise exception 'bad_decision';
  end if;
  select * into v_d from public.deliveries where id = p_delivery_id;
  if not found then raise exception 'not_found'; end if;
  if v_d.reviewed_by is null then raise exception 'no_manager_review'; end if;
  if v_d.decided_by is not null then raise exception 'already_decided'; end if;
  update public.deliveries set
    decided_by = auth.uid(),
    decision = p_decision,
    decided_at = now(),
    unpaid_reason = coalesce(p_reason, unpaid_reason)
  where id = p_delivery_id;
end;
$$;
revoke all on function public.staff_decide_unpaid_delivery(uuid, text, text)
  from public, anon;
grant execute on function public.staff_decide_unpaid_delivery(uuid, text, text)
  to authenticated;
