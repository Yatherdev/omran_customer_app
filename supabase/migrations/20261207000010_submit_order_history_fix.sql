-- Fix: submit_order wrote request_status_history twice — once via the
-- guard_request_status trigger and once manually. The guard already records
-- history using app.status_change_reason, so drop the manual insert and put
-- the payment method into the reason instead.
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

  -- guard_request_status writes the history row with this reason
  perform public.allow_status_change('submit_order:' || p_method);
  update public.requests
  set status = 'awaiting_contract', updated_at = now()
  where id = v_request.id;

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
