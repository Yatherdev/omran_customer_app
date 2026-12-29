-- English contract terms reach the contract page.
--
-- The contract rows carry their own terms_en, and issue_order_contract copies the
-- Arabic terms but no English, so a contract's terms_en is null. get_order_contract
-- then falls back only to the quote version's payment_terms_en, which is also null
-- unless the workshop wrote English for that quote. The result: an English customer
-- opening any contract, the eight already signed included, still reads the Arabic.
--
-- This adds the app_config English terms as the last link in the chain, in both
-- branches. Nothing is written to any row, the eight signed contracts are not
-- touched, and the Arabic field keeps its exact expression. When the workshop writes
-- English for a specific quote, that still wins over the config text.
--
-- NOT RUN. Needs the owner's approval of this exact file.
--
-- Undo: re-run 20261229000004_contract_terms_english_signature_fix.sql, which is the
-- current definition.

CREATE OR REPLACE FUNCTION public.get_order_contract(p_request_id uuid, p_contract_id uuid DEFAULT NULL::uuid)
 RETURNS json
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v public.requests;
  v_c public.order_contracts;
  v_n int;
  v_prof public.profiles;
  v_offer public.quote_versions;
  v_payments jsonb;
  v_lead int;
  v_warranty int;
  v_replacement int;
begin
  v := public._assert_owns_request(p_request_id);
  -- عقد لكل وحدة: العقد المطلوب بيتحدد بالمعرّف، أو لوحده لو الطلب فيه عقد واحد.
  if p_contract_id is not null then
    select * into v_c from public.order_contracts
     where id = p_contract_id and request_id = p_request_id;
  else
    select count(*) into v_n from public.order_contracts where request_id = p_request_id;
    if v_n = 1 then
      select * into v_c from public.order_contracts where request_id = p_request_id;
    end if;
  end if;
  select * into v_prof from public.profiles where id = v.customer_id;

  -- طلب فيه أكتر من عقد: مفيش «عقد الطلب» واحد يتعرض. بنرجّع القايمة،
  -- والتطبيق بيطلب العقد المطلوب بـp_contract_id.
  if v_c.id is null and v_n > 1 then
    return json_build_object(
      'contract', null,
      'multiple', true,
    'contracts', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'id', c.id,
        'number', c.contract_number,
        'room_name', coalesce(nullif(btrim(qq.room_name), ''),
                              nullif(btrim(c.product_line_ar), '')),
        'total_egp', c.total_egp,
        'signed_at', c.signed_at) order by c.issued_at nulls last, c.id), '[]'::jsonb)
      from public.order_contracts c
      left join public.quotes qq on qq.id = c.quote_id
      where c.request_id = p_request_id
    ),
      'order_number', v.order_number,
      'customer_name', coalesce(v_prof.full_name, ''),
      'customer_phone', coalesce(v_prof.phone, ''),
      'expected_hours', public._config_text('quote_turnaround_hours')
    );
  end if;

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
    'contracts', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'id', c.id,
        'number', c.contract_number,
        'room_name', coalesce(nullif(btrim(qq.room_name), ''),
                              nullif(btrim(c.product_line_ar), '')),
        'total_egp', c.total_egp,
        'signed_at', c.signed_at) order by c.issued_at nulls last, c.id), '[]'::jsonb)
      from public.order_contracts c
      left join public.quotes qq on qq.id = c.quote_id
      where c.request_id = p_request_id
    ),
        'order_number', v.order_number,
        'customer_name', coalesce(v_prof.full_name, ''),
        'customer_phone', coalesce(v_prof.phone, ''),
        'expected_hours', public._config_text('quote_turnaround_hours')
      );
    end if;

    -- مدة التنفيذ مكتوبة بأرقام عربي في العرض — بنحوّلها لرقم.
    v_lead := coalesce(
      v_offer.lead_days,
      nullif(regexp_replace(
        translate(coalesce(v_offer.execution_period, ''),
                  '٠١٢٣٤٥٦٧٨٩', '0123456789'),
        '[^0-9]', '', 'g'), '')::int,
      nullif(public._config_text('contract_lead_days'), '')::int,
      25);

    v_warranty := coalesce(
      v_offer.warranty_months,
      public._warranty_months_from_text(v_offer.warranty_terms),
      public._warranty_months_for(p_request_id));

    v_replacement := coalesce(
      v_offer.replacement_days,
      nullif(public._config_text('contract_replacement_days'), '')::int,
      14);

    return json_build_object(
      'contract', jsonb_build_object(
        'id', v_offer.id,
        'issued', false,
        'number', v.order_number,
        'issued_at', v_offer.issued_at,
        'total_egp', v_offer.total,
        'deposit_egp', v_offer.deposit_egp,
        'balance_egp', v_offer.balance_egp,
        'product_line', (
          select qi.title from public.quote_items qi
          where qi.version_id = v_offer.id
          order by qi.sort limit 1
        ),
        'lead_days', v_lead,
        'delivery_date', current_date + v_lead,
        'warranty_months', v_warranty,
        'warranty_text', v_offer.warranty_terms,
        'replacement_days', v_replacement,
        'terms', v_offer.terms_accepted_text,
        'terms_en', coalesce(nullif(v_offer.payment_terms_en, ''), public._config_text('quote_terms_en')),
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
      'issued', true,
      'number', coalesce(v_c.contract_number, v.order_number),
      'issued_at', v_c.issued_at,
      'total_egp', coalesce(v_c.total_egp, v_offer.total),
      'deposit_egp', v_offer.deposit_egp,
      'balance_egp', v_offer.balance_egp,
      'product_line', v_c.product_line_ar,
      'lead_days', v_c.lead_days,
      'delivery_date', v_c.delivery_date,
      'warranty_months', v_c.warranty_months,
      'warranty_text', v_offer.warranty_terms,
      'replacement_days', v_c.replacement_days,
      'terms', v_c.terms_ar,
      'terms_en', coalesce(nullif(v_c.terms_en, ''), nullif(v_offer.payment_terms_en, ''), public._config_text('quote_terms_en')),
      'signed_at', v_c.signed_at,
      'signature_name', v_c.signature_name_ar,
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
    'contracts', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'id', c.id,
        'number', c.contract_number,
        'room_name', coalesce(nullif(btrim(qq.room_name), ''),
                              nullif(btrim(c.product_line_ar), '')),
        'total_egp', c.total_egp,
        'signed_at', c.signed_at) order by c.issued_at nulls last, c.id), '[]'::jsonb)
      from public.order_contracts c
      left join public.quotes qq on qq.id = c.quote_id
      where c.request_id = p_request_id
    ),
    'order_number', v.order_number,
    'customer_name', coalesce(v_prof.full_name, ''),
    'customer_phone', coalesce(v_prof.phone, ''),
    'expected_hours', public._config_text('quote_turnaround_hours')
  );
end $function$

