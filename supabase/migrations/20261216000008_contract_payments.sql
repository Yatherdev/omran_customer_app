-- ---------------------------------------------------------------------------
-- The contract shows the real payment rows, not «المقدم» and «الباقي».
--
-- Base: get_order_contract as it stands in
-- 20261207000014_review_complaints_deliveries.sql (that is the newest
-- definition: it returns order_number and uses v.order_number as the contract
-- number). Everything it returned before is still returned, unchanged, so
-- nothing that reads deposit_egp / balance_egp from this RPC breaks.
--
-- Added: a `payments` array with the same row shape get_order_payments()
-- returns, so the app has one model for a payment everywhere.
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
  v_payments jsonb;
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

  -- The payment rows of this contract's quote version. Same shape as
  -- get_order_payments(): amount, percent, state and due_now all come from
  -- order_payments + the request status, never from the client.
  select coalesce(jsonb_agg(jsonb_build_object(
           'id', p.id,
           'kind', p.kind,
           'amount_egp', p.amount_egp,
           'percent', p.deposit_percent,
           'state', p.state,
           'reject_reason', p.reject_reason,
           'due_at', p.due_at,
           'paid_at', p.paid_at,
           'state_changed_at', p.state_changed_at,
           'due_now',
             p.state = 'due'
             and public.payment_stage_reached(p.kind, v.status::text)
         ) order by case p.kind
                      when 'deposit' then 1
                      when 'making' then 2
                      when 'delivery' then 3
                      else 4
                    end), '[]'::jsonb)
    into v_payments
  from public.order_payments p
  where p.request_id = p_request_id
    and (v_c.quote_version_id is null
         or p.quote_version_id = v_c.quote_version_id);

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
      'offer_id', v_c.quote_version_id,
      'payments', v_payments
    ),
    'order_number', v.order_number,
    'customer_name', coalesce(v_prof.full_name, ''),
    'customer_phone', coalesce(v_prof.phone, '')
  );
end $$;
revoke execute on function public.get_order_contract(uuid) from public, anon;
grant execute on function public.get_order_contract(uuid) to authenticated;
