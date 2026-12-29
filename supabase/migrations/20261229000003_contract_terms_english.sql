-- English contract terms, part three: the app can only print English terms if
-- the contract payload carries them. This migration adds one field to the
-- payload of get_order_contract and changes nothing else.
--
-- NOT RUN. Needs the owner's approval of this exact file first.
--
-- Depends on 20261229000001_quote_terms_english.sql, which adds
-- order_contracts.terms_en and quote_versions.payment_terms_en.
--
-- Shape of the change:
--   get_order_contract same parameters, same return type, same fields in the
--                    same order, plus one new field 'terms_en' right after
--                    'terms'. 'terms' keeps its exact expression.
--   The value is the contract's own English terms when the workshop wrote
--   them, otherwise the English payment terms of the quote version it was
--   built from, otherwise null. Null means "nothing written yet" and the app
--   keeps showing the Arabic, so an Arabic reader sees no difference at all.
-- Privileges are untouched: create or replace keeps the existing grants.
--
-- Undo: re-run the previous definition, which is
-- 20261222000046_contract_lines.sql. It is a plain create or replace, so
-- re-applying it removes 'terms_en' without touching any data.

create or replace function public.get_order_contract(p_request_id uuid)
returns json
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v public.requests;
  v_c public.order_contracts;
  v_prof public.profiles;
  v_offer public.quote_versions;
  v_payments jsonb;
  v_lead int;
begin
  v := public._assert_owns_request(p_request_id);
  select * into v_c from public.order_contracts where request_id = p_request_id;
  select * into v_prof from public.profiles where id = v.customer_id;

  if v_c.request_id is null then
    -- مفيش عقد موقّع: بنقرا العرض الأخير.
    select qv.* into v_offer
    from public.quote_versions qv
    join public.quotes q on q.id = qv.quote_id
    where q.request_id = p_request_id
      and qv.status not in ('cancelled', 'rejected')
    order by qv.created_at desc
    limit 1;

    if v_offer.id is null then
      return json_build_object(
        'contract', null,
        'order_number', v.order_number,
        'customer_name', coalesce(v_prof.full_name, ''),
        'customer_phone', coalesce(v_prof.phone, ''),
        'expected_hours', public._config_text('quote_turnaround_hours')
      );
    end if;

    -- مدة التنفيذ مكتوبة بأرقام عربي في العرض — بنحوّلها لرقم.
    v_lead := nullif(regexp_replace(
      translate(coalesce(v_offer.execution_period, ''),
                '٠١٢٣٤٥٦٧٨٩', '0123456789'),
      '[^0-9]', '', 'g'), '')::int;

    return json_build_object(
      'contract', jsonb_build_object(
        'id', v_offer.id,
        'number', v.order_number,
        'issued_at', v_offer.issued_at,
        'total_egp', v_offer.total,
        'product_line', (
          select qi.title from public.quote_items qi
          where qi.version_id = v_offer.id
          order by qi.sort limit 1
        ),
        'lead_days', v_lead,
        'delivery_date', null,
        'warranty_months', null,
        'warranty_text', v_offer.warranty_terms,
        'replacement_days', null,
        'terms', v_offer.terms_accepted_text,
        'signed_at', null,
        'signature_name', null,
        'signature_device', null,
        'offer_number', v_offer.offer_number,
        'lines', (
          select coalesce(jsonb_agg(jsonb_build_object(
            'title', qi.title,
            'qty', qi.qty,
            'amount', qi.line_total
          ) order by qi.sort), '[]'::jsonb)
          from public.quote_items qi where qi.version_id = v_offer.id
        ),
        -- بنود الدفع: المبالغ من النسب اللي الموظف كتبها، ومفيش حالة دفع
        -- لسه (الحالة بتيجي من order_payments لما العقد يتعمل).
        'payments', (
          select coalesce(jsonb_agg(jsonb_build_object(
            'kind', t.kind,
            'amount_egp', round(v_offer.total * t.pct / 100.0),
            'percent', t.pct,
            'state', null,
            'due_now', false
          ) order by t.ord), '[]'::jsonb)
          from (values
            ('deposit', 1, coalesce(v_offer.pay_first_percent, v_offer.deposit_percent)),
            ('making', 2, v_offer.pay_making_percent),
            ('delivery', 3, v_offer.pay_delivery_percent)
          ) as t(kind, ord, pct)
          where t.pct is not null and t.pct > 0
        )
      ),
      'order_number', v.order_number,
      'customer_name', coalesce(v_prof.full_name, ''),
      'customer_phone', coalesce(v_prof.phone, ''),
      'expected_hours', public._config_text('quote_turnaround_hours')
    );
  end if;

  if v_c.quote_version_id is not null then
    select * into v_offer from public.quote_versions where id = v_c.quote_version_id;
  end if;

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
    'contract', jsonb_build_object(
      'id', v_c.id,
      'number', coalesce(v_c.number, v.order_number),
      'issued_at', v_c.issued_at,
      'total_egp', coalesce(v_c.total_egp, v_offer.total),
      'product_line', v_c.product_line,
      'lead_days', v_c.lead_days,
      'delivery_date', v_c.delivery_date,
      'warranty_months', v_c.warranty_months,
      'warranty_text', v_offer.warranty_terms,
      'replacement_days', v_c.replacement_days,
      'terms', v_c.terms,
      -- نفس الشروط بالإنجليزي لو الورشة كتبتها؛ وإلا null فالتطبيق
      -- بيفضل يعرض العربي زي ما هو.
      'terms_en', coalesce(v_c.terms_en, v_offer.payment_terms_en),
      'signed_at', v_c.signed_at,
      'signature_name', v_c.signature_name,
      'signature_device', v_c.signature_device,
      'payments', v_payments,
      'lines', (
        select coalesce(jsonb_agg(jsonb_build_object(
          'title', qi.title,
          'qty', qi.qty,
          'amount', qi.line_total
        ) order by qi.sort), '[]'::jsonb)
        from public.quote_items qi
        where qi.version_id = coalesce(v_c.quote_version_id, v_offer.id)
      )
    ),
    'order_number', v.order_number,
    'customer_name', coalesce(v_prof.full_name, ''),
    'customer_phone', coalesce(v_prof.phone, ''),
    'expected_hours', public._config_text('quote_turnaround_hours')
  );
end $function$;
