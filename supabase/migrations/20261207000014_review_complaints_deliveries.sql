-- Decision pass 4: review notes stay internal (customer sees only change
-- requests), complaint customer-confirmed closure + 3-day auto-close,
-- deliveries recorded by staff (customer only rates), order_number as the
-- single customer-facing reference.

-- ---------------------------------------------------------------------------
-- 1. Review notes are internal: drop the customer read policy on
--    order_review_notes and rewrite get_order_review so the customer payload
--    contains ONLY the change requests (each answered on its own).
-- ---------------------------------------------------------------------------
drop policy if exists review_notes_select_own on public.order_review_notes;

create or replace function public.get_order_review(p_request_id uuid)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_review public.order_reviews;
  v_reviewer public.profiles;
  v_changes jsonb;
begin
  perform public._assert_owns_request(p_request_id);

  select * into v_review from public.order_reviews
    where request_id = p_request_id
    order by round desc limit 1;

  if not found then
    return json_build_object('review', null, 'changes', '[]'::jsonb);
  end if;

  select * into v_reviewer from public.profiles where id = v_review.reviewer_id;

  select coalesce(jsonb_agg(jsonb_build_object(
      'id', c.id, 'from', c.from_ar, 'to', c.to_ar,
      'saving_egp', c.saving_egp, 'state', c.state,
      'decided_at', c.decided_at, 'created_at', c.created_at
    ) order by c.created_at), '[]'::jsonb)
    into v_changes
  from public.order_change_requests c
  where c.request_id = p_request_id;

  return json_build_object(
    'review', jsonb_build_object(
      'id', v_review.id, 'round', v_review.round,
      'reviewed_at', v_review.reviewed_at,
      'reviewer_name', coalesce(v_reviewer.full_name, ''),
      'reviewer_role', coalesce(v_reviewer.kind::text, 'staff')
    ),
    'changes', v_changes,
    'turnaround_hours', public._config_text('quote_turnaround_hours')
  );
end $$;
revoke execute on function public.get_order_review(uuid) from public, anon;
grant execute on function public.get_order_review(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 2. Complaints: staff marks 'resolved'; the customer confirms closure.
--    A complaint left 'resolved' for 3+ days reads as 'closed' (lazy
--    auto-close inside my_complaints — no scheduler needed).
-- ---------------------------------------------------------------------------
alter table public.complaints
  add column if not exists resolved_at timestamptz,
  add column if not exists resolved_by uuid;

create or replace function public.staff_update_complaint(
  p_complaint_id uuid, p_status text, p_note text default null
) returns void language plpgsql security definer set search_path = public as $$
begin
  if not (public.is_staff() and public.has_permission('handle_complaints')) then
    raise exception 'forbidden';
  end if;
  if p_status not in ('open','in_progress','resolved') then
    raise exception 'bad_status';
  end if;
  update public.complaints
     set status = p_status,
         resolved_at = case when p_status = 'resolved' then now() else resolved_at end,
         resolved_by = case when p_status = 'resolved' then auth.uid() else resolved_by end
   where id = p_complaint_id;
end;
$$;
revoke all on function public.staff_update_complaint(uuid, text, text) from public, anon;
grant execute on function public.staff_update_complaint(uuid, text, text) to authenticated;

-- Customer confirms (or disputes stays open) a resolved complaint.
create or replace function public.respond_to_complaint(
  p_complaint_id uuid, p_confirm boolean
) returns void
language plpgsql
security definer
set search_path = public
as $$
declare v_c public.complaints;
begin
  select * into v_c from public.complaints where id = p_complaint_id;
  if not found then raise exception 'not_found'; end if;
  if v_c.customer_id <> auth.uid() then raise exception 'not_owner'; end if;
  if v_c.status <> 'resolved' then raise exception 'bad_status'; end if;
  if p_confirm then
    update public.complaints set status = 'closed' where id = p_complaint_id;
  else
    update public.complaints set status = 'in_progress',
           resolved_at = null, resolved_by = null
     where id = p_complaint_id;
  end if;
end;
$$;
revoke all on function public.respond_to_complaint(uuid, boolean) from public, anon;
grant execute on function public.respond_to_complaint(uuid, boolean) to authenticated;

-- Customer's complaints with effective status (3-day auto-close applied).
create or replace function public.my_complaints()
returns json
language plpgsql
security definer
set search_path = public
as $$
begin
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', c.id, 'ticket_no', c.ticket_no, 'kind', c.kind,
      'order_number', c.order_number, 'request_id', c.request_id,
      'description', c.description, 'status',
        case when c.status = 'resolved'
                  and c.resolved_at < now() - interval '3 days'
             then 'closed' else c.status end,
      'created_at', c.created_at, 'resolved_at', c.resolved_at
    ) order by c.created_at desc)
    from public.complaints c where c.customer_id = auth.uid()
  ), '[]'::jsonb);
end;
$$;
revoke all on function public.my_complaints() from public, anon;
grant execute on function public.my_complaints() to authenticated;

-- Old 2-arg staff_update_complaint signature must not linger.
drop function if exists public.staff_update_complaint(uuid, text);

-- ---------------------------------------------------------------------------
-- 3. Deliveries: staff records the delivery; the customer only rates/reviews.
-- ---------------------------------------------------------------------------
create or replace function public.staff_record_delivery(
  p_request_id uuid,
  p_signature_path text default null,
  p_warranty_months int default null
) returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.requests;
  v_id uuid;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  select * into v_req from public.requests where id = p_request_id;
  if not found then raise exception 'not_found'; end if;
  if exists (select 1 from public.deliveries where request_id = p_request_id) then
    raise exception 'already_recorded';
  end if;
  insert into public.deliveries
    (request_id, customer_id, signature_path, warranty_months,
     warranty_start, warranty_end)
  values (
    p_request_id, v_req.customer_id, p_signature_path, p_warranty_months,
    case when p_warranty_months is not null then current_date end,
    case when p_warranty_months is not null
         then (current_date + make_interval(months => p_warranty_months))::date end
  )
  returning id into v_id;
  return v_id;
end;
$$;
revoke all on function public.staff_record_delivery(uuid, text, int)
  from public, anon;
grant execute on function public.staff_record_delivery(uuid, text, int)
  to authenticated;

-- Customer may no longer insert deliveries; update is limited to
-- rating/review/signature_path by the guard trigger below.
drop policy if exists deliveries_insert_own on public.deliveries;

create or replace function public.guard_delivery_customer_update()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  -- staff writes are unrestricted
  if public.is_staff() then return new; end if;
  -- customers may only touch rating/review/signature_path
  if (new.request_id is distinct from old.request_id)
     or (new.customer_id is distinct from old.customer_id)
     or (new.delivered_at is distinct from old.delivered_at)
     or (new.warranty_months is distinct from old.warranty_months)
     or (new.warranty_start is distinct from old.warranty_start)
     or (new.warranty_end is distinct from old.warranty_end) then
    raise exception 'forbidden_columns';
  end if;
  return new;
end;
$$;
drop trigger if exists trg_guard_delivery_update on public.deliveries;
create trigger trg_guard_delivery_update
  before update on public.deliveries
  for each row execute function public.guard_delivery_customer_update();

-- ---------------------------------------------------------------------------
-- 4. One order number: customer-facing contract payload exposes order_number;
--    contract_number stays staff/internal.
-- ---------------------------------------------------------------------------
create or replace function public.get_order_contract(p_request_id uuid)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v public.requests;
  v_c public.order_contracts;
  v_prof public.profiles;
  v_offer public.quote_versions;
begin
  v := public._assert_owns_request(p_request_id);
  select * into v_c from public.order_contracts where request_id = p_request_id;
  select * into v_prof from public.profiles where id = v.customer_id;

  if not found then
    return json_build_object(
      'contract', null,
      'order_number', v.order_number,
      'customer_name', coalesce(v_prof.full_name, ''),
      'customer_phone', coalesce(v_prof.phone, ''),
      'expected_hours', public._config_text('quote_turnaround_hours')
    );
  end if;

  if v_c.quote_version_id is not null then
    select * into v_offer from public.quote_versions where id = v_c.quote_version_id;
  end if;

  return json_build_object(
    'contract', json_build_object(
      'id', v_c.id, 'number', v.order_number, 'issued_at', v_c.issued_at,
      'total_egp', v_c.total_egp, 'deposit_egp', v_c.deposit_egp,
      'balance_egp', v_c.balance_egp, 'product_line', v_c.product_line_ar,
      'lead_days', v_c.lead_days, 'delivery_date', v_c.delivery_date,
      'warranty_months', v_c.warranty_months,
      'replacement_days', v_c.replacement_days, 'terms', v_c.terms_ar,
      'signed_at', v_c.signed_at, 'signature_name', v_c.signature_name_ar,
      'signature_device', v_c.signature_device,
      'offer_id', v_c.quote_version_id
    ),
    'order_number', v.order_number,
    'customer_name', coalesce(v_prof.full_name, ''),
    'customer_phone', coalesce(v_prof.phone, '')
  );
end $$;
revoke execute on function public.get_order_contract(uuid) from public, anon;
grant execute on function public.get_order_contract(uuid) to authenticated;
