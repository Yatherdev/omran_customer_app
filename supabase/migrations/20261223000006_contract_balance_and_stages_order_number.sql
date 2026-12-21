-- مفتاحين كان التطبيق بيقراهم ومش موجودين في ردّ الدوال.
--
--   * get_order_stages: الواجهة بتقرا order_number لعنوان شاشة التنفيذ،
--     والدالة مكانتش بترجّعه، فالعنوان كان بيطلع من غير رقم الطلب.
--   * get_order_contract: العقد القديم اللي مالوش صفوف دفعات بيقرا
--     deposit_egp و balance_egp من أرقام العقد نفسه، والدالة مكانتش
--     بترجّعهم، فكان المقدم بيظهر صفر والرصيد بيطلع بفرق الإجمالي.
--
-- إضافة مفاتيح بس: مفيش أي تغيير في قيمة أو منطق موجود.

CREATE OR REPLACE FUNCTION public.get_order_stages(p_request_id uuid)
 RETURNS json
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v public.requests;
  v_defs jsonb;
  v_records jsonb;
  v_current text;
  v_idx int;
  v_count int;
  v_done int;
  v_lead int;
  v_delivery date;
  v_engineer text;
  v_hours text;
  v_staff boolean;
  v_hidden text[] := '{}';
begin
  v := public._assert_owns_request(p_request_id);
  v_staff := public.is_staff();
  if not v_staff then
    v_hidden := array['in_workshop', 'assembly'];
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
      'key', d.key, 'position', d.position) order by d.position), '[]'::jsonb)
    into v_defs
    from public.production_stage_defs d
   where d.key <> all (v_hidden);

  select count(*) into v_count
    from public.production_stage_defs d
   where d.key <> all (v_hidden);

  if v_staff then
    select d.position into v_idx
      from public.order_stages s
      join public.production_stage_defs d on d.key = s.stage_key
     where s.request_id = p_request_id
     order by d.position desc limit 1;
    select coalesce(max(d.position), 0) into v_done
      from public.order_stages s
      join public.production_stage_defs d on d.key = s.stage_key
     where s.request_id = p_request_id;
  else
    -- للعميل العدّادات بتتحسب على المراحل الظاهرة بس.
    select count(*) into v_done
      from public.order_stages s
     where s.request_id = p_request_id
       and s.stage_key <> all (v_hidden);
    select count(*) into v_idx
      from public.production_stage_defs d
     where d.key <> all (v_hidden)
       and d.position <= coalesce((
         select max(dd.position)
           from public.order_stages s
           join public.production_stage_defs dd on dd.key = s.stage_key
          where s.request_id = p_request_id
            and s.stage_key <> all (v_hidden)), 0);
  end if;

  v_current := null;
  select s.stage_key into v_current
    from public.order_stages s
   where s.request_id = p_request_id
     and s.stage_key <> all (v_hidden)
   order by (select d.position from public.production_stage_defs d
             where d.key = s.stage_key) desc limit 1;

  select coalesce(jsonb_agg(jsonb_build_object(
      'stage_key', s.stage_key, 'happened_on', s.happened_on,
      'expected_on', s.expected_on, 'delay_reason', s.delay_reason,
      'note', s.note_ar,
      'photos', coalesce((
        select jsonb_agg(jsonb_build_object(
          'id', ph.id, 'path', ph.storage_path, 'position', ph.position
        ) order by ph.position)
        from public.order_stage_photos ph where ph.stage_id = s.id
      ), '[]'::jsonb)
    ) order by (select d.position from public.production_stage_defs d
                where d.key = s.stage_key) desc), '[]'::jsonb)
    into v_records
    from public.order_stages s
   where s.request_id = p_request_id
     and s.stage_key <> all (v_hidden);

  select coalesce(c.lead_days, 0), c.delivery_date
    into v_lead, v_delivery
    from public.order_contracts c where c.request_id = p_request_id;

  select coalesce(p.full_name, '') into v_engineer
    from public.profiles p where p.id = v.assigned_staff_id;

  v_hours := public._config_text('quote_turnaround_hours');

  return json_build_object(
    'order_number', v.order_number,
    'defs', v_defs,
    'records', v_records,
    'current_key', v_current,
    'current_index', coalesce(v_idx, 0),
    'stage_count', v_count,
    'progress_percent', case when v_count > 0
      then round(v_done::numeric / v_count * 100) else 0 end,
    'elapsed_days', case when v_delivery is not null
      then greatest(0, (current_date - (v_delivery - v_lead))::int) else 0 end,
    'lead_days', v_lead,
    'delivery_date', v_delivery,
    'next_key', null,
    'next_date', null,
    'engineer_name', v_engineer,
    'engineer_hours', v_hours
  );
end $function$;
CREATE OR REPLACE FUNCTION public.get_order_contract(p_request_id uuid)
 RETURNS json
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v public.requests;
  v_c public.order_contracts;
  v_prof public.profiles;
  v_offer public.quote_versions;
  v_payments jsonb;
  v_lead int;
  v_warranty int;
  v_replacement int;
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
    'order_number', v.order_number,
    'customer_name', coalesce(v_prof.full_name, ''),
    'customer_phone', coalesce(v_prof.phone, ''),
    'expected_hours', public._config_text('quote_turnaround_hours')
  );
end $function$;