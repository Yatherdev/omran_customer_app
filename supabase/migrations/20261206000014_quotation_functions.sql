-- ---------------------------------------------------------------------------
-- Quotation & payment flow — Stage 2: RPC functions.
--
-- All functions are security definer, set search_path = public, assert
-- ownership via auth.uid(), and raise stable message codes the app maps to
-- strings. The customer app never writes a status or computes money.
--
-- Schema mapping: orders -> requests, workshop_offers -> quote_versions,
-- order_payments -> order_payments, workshop_visits -> bookings.
--
-- Status mapping note: the spec's offerAccepted has no enum value here.
-- submit_order leaves the request at 'awaiting_contract' (accepted quote,
-- deposit chosen); verify_payment_proof approval advances it to 'contracted'.
-- ---------------------------------------------------------------------------

-- Helper: read one app_config key as text (jsonb string or number).
create or replace function public._config_text(p_key text)
returns text
language sql
stable
security definer
set search_path = public
as $$
  select case jsonb_typeof(value)
           when 'string' then value #>> '{}'
           else value::text
         end
  from public.app_config
  where key = p_key;
$$;

revoke execute on function public._config_text(text) from public, anon;
grant execute on function public._config_text(text) to authenticated;

-- ---------------------------------------------------------------------------
-- 1. get_quote: the whole document snapshot for one quote version.
-- ---------------------------------------------------------------------------
create or replace function public.get_quote(p_version_id uuid)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_version public.quote_versions;
  v_quote public.quotes;
  v_request public.requests;
  v_profile public.profiles;
  v_category text;
  v_items jsonb;
  v_offer_no text;
  v_pct int;
  v_deposit numeric;
  v_balance numeric;
begin
  select * into v_version from public.quote_versions where id = p_version_id;
  if not found then
    raise exception 'not_found';
  end if;
  select * into v_quote from public.quotes where id = v_version.quote_id;
  select * into v_request from public.requests where id = v_quote.request_id;
  if v_request.customer_id <> auth.uid() then
    raise exception 'not_owner';
  end if;

  select * into v_profile from public.profiles where id = v_request.customer_id;
  select name_ar into v_category from public.categories where id = v_request.category_id;

  select coalesce(jsonb_agg(jsonb_build_object(
           'title', qi.title,
           'spec', coalesce(qi.spec ->> 'summary', qi.spec ->> 'label', ''),
           'quantity', qi.qty,
           'unit', qi.unit,
           'line_total', qi.line_total
         ) order by qi.sort, qi.created_at), '[]'::jsonb)
  into v_items
  from public.quote_items qi
  where qi.version_id = p_version_id;

  v_offer_no := coalesce(
    v_version.offer_number,
    'OM-' || v_version.version_no || '-' || upper(substr(v_quote.id::text, 1, 4))
  );

  -- Deposit figures: frozen columns win; otherwise derive for display only
  -- from the config percent. The app never computes either.
  v_pct := coalesce(v_version.deposit_percent,
                    nullif(public._config_text('payment_deposit_percent'), '')::int,
                    40);
  if v_version.deposit_egp is null then
    v_deposit := round(v_version.total * v_pct / 100.0);
    v_balance := v_version.total - v_deposit;
  else
    v_deposit := v_version.deposit_egp;
    v_balance := v_version.balance_egp;
  end if;

  return jsonb_build_object(
    'offer_id', p_version_id,
    'request_id', v_request.id,
    'offer_number', v_offer_no,
    'issued_at', coalesce(v_version.issued_at, v_version.created_at),
    'valid_until', v_version.valid_until,
    'expired', v_version.valid_until is not null
               and v_version.valid_until < current_date,
    'client_name', v_profile.full_name,
    'client_phone', v_profile.phone,
    'category', v_category,
    'subtotal', v_version.subtotal,
    'transport', v_version.transport,
    'installation', v_version.installation,
    'total', v_version.total,
    'items', v_items,
    'deposit_percent', v_pct,
    'deposit_egp', v_deposit,
    'balance_egp', v_balance,
    'terms_ar', coalesce(v_version.payment_terms,
                         public._config_text('quote_terms_ar')),
    'status', v_request.status::text,
    'version_status', v_version.status
  );
end;
$$;

revoke execute on function public.get_quote(uuid) from public, anon;
grant execute on function public.get_quote(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 2. submit_order: accept the quote, choose a method, create the deposit.
--    Idempotent: a repeat call returns the existing obligation.
-- ---------------------------------------------------------------------------
create or replace function public.submit_order(
  p_version_id uuid,
  p_method text,
  p_terms boolean
)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_version public.quote_versions;
  v_quote public.quotes;
  v_request public.requests;
  v_existing public.order_payments;
  v_pct int;
  v_deposit numeric;
  v_balance numeric;
  v_payment public.order_payments;
begin
  if p_terms is not true then
    raise exception 'terms_required';
  end if;
  if p_method not in ('vodafone_cash', 'instapay', 'cash_at_workshop') then
    raise exception 'bad_method';
  end if;

  select * into v_version from public.quote_versions where id = p_version_id;
  if not found then
    raise exception 'not_found';
  end if;
  select * into v_quote from public.quotes where id = v_version.quote_id;
  select * into v_request from public.requests where id = v_quote.request_id
    for update;

  if v_request.customer_id <> auth.uid() then
    raise exception 'not_owner';
  end if;
  if v_quote.current_version_id <> p_version_id then
    raise exception 'not_current_offer';
  end if;
  if v_version.status <> 'sent' then
    raise exception 'offer_not_open';
  end if;
  if v_version.valid_until is not null and v_version.valid_until < current_date then
    raise exception 'offer_expired';
  end if;

  -- Idempotent: deposit obligation already exists -> return it.
  select * into v_existing from public.order_payments
  where request_id = v_request.id and kind = 'deposit';
  if found then
    return jsonb_build_object(
      'order_id', v_request.id,
      'payment_id', v_existing.id,
      'deposit', v_existing.amount_egp,
      'balance', v_version.balance_egp,
      'method', v_existing.method,
      'idempotent', true
    );
  end if;

  v_pct := coalesce(nullif(public._config_text('payment_deposit_percent'), '')::int, 40);
  v_deposit := round(v_version.total * v_pct / 100.0);
  v_balance := v_version.total - v_deposit;

  update public.quote_versions
  set customer_response = 'accepted',
      responded_at = now(),
      deposit_percent = v_pct,
      deposit_egp = v_deposit,
      balance_egp = v_balance,
      issued_at = coalesce(issued_at, now()),
      offer_number = coalesce(offer_number,
        'OM-' || version_no || '-' || upper(substr(v_quote.id::text, 1, 4)))
  where id = p_version_id;

  insert into public.order_payments
    (request_id, quote_version_id, kind, amount_egp, method,
     deposit_percent, state)
  values
    (v_request.id, p_version_id, 'deposit', v_deposit, p_method,
     v_pct, 'due')
  returning * into v_payment;

  perform public.allow_status_change('submit_order');
  update public.requests
  set status = 'awaiting_contract', updated_at = now()
  where id = v_request.id;

  insert into public.request_status_history
    (request_id, from_status, to_status, changed_by, reason)
  values
    (v_request.id, v_request.status, 'awaiting_contract', auth.uid(),
     'deposit_method:' || p_method);

  return jsonb_build_object(
    'order_id', v_request.id,
    'payment_id', v_payment.id,
    'deposit', v_deposit,
    'balance', v_balance,
    'method', p_method,
    'idempotent', false
  );
end;
$$;

revoke execute on function public.submit_order(uuid, text, boolean) from public, anon;
grant execute on function public.submit_order(uuid, text, boolean) to authenticated;

-- ---------------------------------------------------------------------------
-- 3. submit_payment_proof: attach a transfer screenshot to a payment.
-- ---------------------------------------------------------------------------
create or replace function public.submit_payment_proof(
  p_payment_id uuid,
  p_storage_path text,
  p_reference text
)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_payment public.order_payments;
  v_request public.requests;
  v_proof public.payment_proofs;
begin
  select * into v_payment from public.order_payments where id = p_payment_id;
  if not found then
    raise exception 'not_found';
  end if;
  select * into v_request from public.requests where id = v_payment.request_id;
  if v_request.customer_id <> auth.uid() then
    raise exception 'not_owner';
  end if;
  if v_payment.state not in ('due', 'rejected') then
    raise exception 'payment_not_payable';
  end if;
  -- Path convention: {auth_uid}/{request_id}/{file}
  if p_storage_path is null
     or split_part(p_storage_path, '/', 1) <> auth.uid()::text then
    raise exception 'bad_storage_path';
  end if;

  insert into public.payment_proofs (payment_id, storage_path, reference, state)
  values (p_payment_id, p_storage_path, p_reference, 'under_review')
  returning * into v_proof;

  update public.order_payments
  set state = 'under_review', reject_reason = null
  where id = p_payment_id;

  return jsonb_build_object('proof_id', v_proof.id, 'state', 'under_review');
end;
$$;

revoke execute on function public.submit_payment_proof(uuid, text, text) from public, anon;
grant execute on function public.submit_payment_proof(uuid, text, text) to authenticated;

-- ---------------------------------------------------------------------------
-- 4. book_workshop_visit: take a slot for a cash_at_workshop payment.
--    The partial unique index on bookings.scheduled_at prevents doubles.
-- ---------------------------------------------------------------------------
create or replace function public.book_workshop_visit(
  p_payment_id uuid,
  p_slot_start timestamptz
)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_payment public.order_payments;
  v_request public.requests;
  v_slot_minutes int;
  v_booking public.bookings;
begin
  select * into v_payment from public.order_payments where id = p_payment_id;
  if not found then
    raise exception 'not_found';
  end if;
  select * into v_request from public.requests where id = v_payment.request_id;
  if v_request.customer_id <> auth.uid() then
    raise exception 'not_owner';
  end if;
  if v_payment.method <> 'cash_at_workshop' then
    raise exception 'not_cash_payment';
  end if;
  if p_slot_start <= now() then
    raise exception 'slot_in_past';
  end if;

  v_slot_minutes := coalesce(
    nullif(public._config_text('payment_visit_slot_minutes'), '')::int, 30);

  begin
    insert into public.bookings
      (request_id, customer_id, kind, scheduled_at, status,
       payment_id, code, note)
    values
      (v_request.id, auth.uid(), 'workshop_visit', p_slot_start, 'requested',
       p_payment_id,
       'VS-' || upper(substr(gen_random_uuid()::text, 1, 6)),
       'cash deposit visit')
    returning * into v_booking;
  exception
    when unique_violation then
      raise exception 'slot_taken';
  end;

  return jsonb_build_object(
    'visit_id', v_booking.id,
    'code', v_booking.code,
    'slot_start', v_booking.scheduled_at,
    'slot_end', v_booking.scheduled_at + make_interval(mins => v_slot_minutes)
  );
end;
$$;

revoke execute on function public.book_workshop_visit(uuid, timestamptz) from public, anon;
grant execute on function public.book_workshop_visit(uuid, timestamptz) to authenticated;

-- ---------------------------------------------------------------------------
-- 5. cancel_workshop_visit: free the slot.
-- ---------------------------------------------------------------------------
create or replace function public.cancel_workshop_visit(p_booking_id uuid)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_booking public.bookings;
begin
  select * into v_booking from public.bookings where id = p_booking_id;
  if not found then
    raise exception 'not_found';
  end if;
  if v_booking.customer_id <> auth.uid() then
    raise exception 'not_owner';
  end if;
  if v_booking.status not in ('requested', 'confirmed') then
    raise exception 'visit_not_cancellable';
  end if;
  if v_booking.scheduled_at <= now() then
    raise exception 'visit_in_past';
  end if;

  update public.bookings set status = 'cancelled' where id = p_booking_id;
  return jsonb_build_object('visit_id', p_booking_id, 'state', 'cancelled');
end;
$$;

revoke execute on function public.cancel_workshop_visit(uuid) from public, anon;
grant execute on function public.cancel_workshop_visit(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 6. verify_payment_proof: staff approves or rejects a proof.
--    Never callable by the customer app.
-- ---------------------------------------------------------------------------
create or replace function public.verify_payment_proof(
  p_proof_id uuid,
  p_approve boolean,
  p_reason text
)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_proof public.payment_proofs;
  v_payment public.order_payments;
  v_request public.requests;
  v_from public.request_status;
begin
  if not public.is_staff() then
    raise exception 'not_allowed';
  end if;

  select * into v_proof from public.payment_proofs
  where id = p_proof_id for update;
  if not found then
    raise exception 'not_found';
  end if;
  select * into v_payment from public.order_payments
  where id = v_proof.payment_id for update;
  select * into v_request from public.requests
  where id = v_payment.request_id for update;

  if p_approve then
    update public.payment_proofs
    set state = 'approved', reviewed_by = auth.uid(), reviewed_at = now()
    where id = p_proof_id;
    -- Reject any sibling proofs still under review.
    update public.payment_proofs
    set state = 'rejected', reviewed_by = auth.uid(), reviewed_at = now(),
        reject_reason = 'superseded'
    where payment_id = v_payment.id and state = 'under_review';

    update public.order_payments
    set state = 'paid', paid_at = now(), verified_by = auth.uid(),
        reject_reason = null
    where id = v_payment.id;

    -- Deposit verified -> the order can move to contracted.
    if v_payment.kind = 'deposit'
       and v_request.status in ('awaiting_contract', 'quoted',
                                'negotiating', 'awaiting_customer') then
      v_from := v_request.status;
      perform public.allow_status_change('payment_verified');
      update public.requests
      set status = 'contracted', updated_at = now()
      where id = v_request.id;
      insert into public.request_status_history
        (request_id, from_status, to_status, changed_by, reason)
      values
        (v_request.id, v_from, 'contracted', auth.uid(),
         'deposit_verified');
    end if;
  else
    update public.payment_proofs
    set state = 'rejected', reject_reason = p_reason,
        reviewed_by = auth.uid(), reviewed_at = now()
    where id = p_proof_id;
    update public.order_payments
    set state = 'rejected', reject_reason = p_reason
    where id = v_payment.id;
  end if;

  return jsonb_build_object('proof_id', p_proof_id, 'approved', p_approve);
end;
$$;

revoke execute on function public.verify_payment_proof(uuid, boolean, text) from public, anon;
grant execute on function public.verify_payment_proof(uuid, boolean, text) to authenticated;

-- ---------------------------------------------------------------------------
-- 7. get_public_config: allowlisted app_config keys as one json object.
-- ---------------------------------------------------------------------------
create or replace function public.get_public_config()
returns json
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(jsonb_object_agg(key, value), '{}'::jsonb)
  from public.app_config
  where key in (
    'payment_vodafone_number',
    'payment_instapay_address',
    'payment_workshop_address_ar',
    'payment_workshop_hours_ar',
    'payment_deposit_percent',
    'payment_proof_hold_hours',
    'payment_visit_slot_minutes',
    'quote_terms_ar',
    'payment_support_whatsapp',
    'quote_valid_days'
  );
$$;

revoke execute on function public.get_public_config() from public, anon;
grant execute on function public.get_public_config() to authenticated;

-- ---------------------------------------------------------------------------
-- 8. get_visit_slots: bookable slots for one day.
--    Needed because bookings RLS only exposes the caller's own rows, so the
--    customer cannot see which slots other customers already took.
--    Slots run 10:00-20:00 local every payment_visit_slot_minutes.
-- ---------------------------------------------------------------------------
create or replace function public.get_visit_slots(p_date date)
returns json
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_slot_minutes int;
  v_slots jsonb;
begin
  v_slot_minutes := coalesce(
    nullif(public._config_text('payment_visit_slot_minutes'), '')::int, 30);

  with bounds as (
    select (p_date + time '10:00') at time zone 'Africa/Cairo' as day_start
  ),
  slots as (
    select generate_series(
      (select day_start from bounds),
      (select day_start from bounds) + interval '10 hours',
      make_interval(mins => v_slot_minutes)
    ) as slot_start
  ),
  taken as (
    select scheduled_at from public.bookings
    where kind = 'workshop_visit'
      and status in ('requested', 'confirmed')
      and scheduled_at >= (select day_start from bounds)
      and scheduled_at <  (select day_start from bounds) + interval '11 hours'
  )
  select coalesce(jsonb_agg(jsonb_build_object(
           'start', s.slot_start,
           'end', s.slot_start + make_interval(mins => v_slot_minutes),
           'available', not exists (
             select 1 from taken t where t.scheduled_at = s.slot_start
           )
         ) order by s.slot_start), '[]'::jsonb)
  into v_slots
  from slots s
  where s.slot_start > now();

  return v_slots;
end;
$$;

revoke execute on function public.get_visit_slots(date) from public, anon;
grant execute on function public.get_visit_slots(date) to authenticated;
