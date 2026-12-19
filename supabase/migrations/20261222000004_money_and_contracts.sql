-- ---------------------------------------------------------------------------
-- الفلوس والعقود: مدة الضمان، صلاحية العرض، موافقة الشروط، تقريب الدفعات،
-- وجملة الضريبة.
--
-- الجداول اللي بتتأثر فاضية في الإنتاج (مفيش عروض ولا عقود ولا تسليمات)،
-- فالتغيير مش بيلمس أي بيانات موجودة.
-- ---------------------------------------------------------------------------

begin;

-- ===========================================================================
-- صلاحية العرض ١٥ يوم + النص بيقول ١٥، والضريبة بتتشال من العرض
-- ===========================================================================
update public.app_config
   set value = '"15"'::jsonb
 where key = 'quote_valid_days';

update public.app_config
   set value = replace(value::text, 'العرض ساري ٧ أيام', 'العرض ساري ١٥ يومًا')::jsonb
 where key = 'quote_terms_six_ar';

update public.app_config
   set value = '""'::jsonb
 where key = 'quote_vat_note_ar';

-- ===========================================================================
-- موافقة الشروط بتتسجل على نسخة العرض
-- ===========================================================================
alter table public.quote_versions
  add column if not exists terms_accepted_at timestamptz,
  add column if not exists terms_accepted_text text;

-- ===========================================================================
-- submit_order: تسجيل الموافقة + آخر دفعة بالباقي
-- ===========================================================================
CREATE OR REPLACE FUNCTION public.submit_order(p_version_id uuid, p_method text, p_terms boolean)
 RETURNS json
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_version public.quote_versions;
  v_quote public.quotes;
  v_request public.requests;
  v_existing public.order_payments;
  v_payment public.order_payments;
  v_first numeric;
  v_making numeric;
  v_delivery numeric;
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
  if v_version.status not in ('sent', 'accepted') then
    raise exception 'offer_not_open';
  end if;
  if v_version.valid_until is not null and v_version.valid_until < current_date then
    raise exception 'offer_expired';
  end if;

  if v_version.pay_first_percent is null
     or v_version.pay_making_percent is null
     or v_version.pay_delivery_percent is null then
    raise exception 'pay_split_missing';
  end if;
  if v_version.pay_first_percent + v_version.pay_making_percent
     + v_version.pay_delivery_percent <> 100 then
    raise exception 'pay_split_not_100';
  end if;
  -- A 0% stage is not a payment: it would create a 0 EGP obligation and leave
  -- the customer with a stage that can never be paid. Refused, not skipped,
  -- so the employee fixes the split instead of shipping a hole.
  if v_version.pay_first_percent = 0
     or v_version.pay_making_percent = 0
     or v_version.pay_delivery_percent = 0 then
    raise exception 'pay_split_zero_stage';
  end if;

  -- موافقة العميل على الشروط بتتسجل بالنص اللي وافق عليه وقتها.
  update public.quote_versions
     set terms_accepted_at = coalesce(terms_accepted_at, now()),
         terms_accepted_text = coalesce(
           terms_accepted_text, public._config_text('quote_terms_ar'))
   where id = p_version_id;

  select * into v_existing from public.order_payments
  where request_id = v_request.id and kind = 'deposit';
  if found then
    return jsonb_build_object(
      'order_id', v_request.id,
      'payment_id', v_existing.id,
      'deposit', v_existing.amount_egp,
      'balance', v_version.total - v_existing.amount_egp,
      'method', v_existing.method,
      'idempotent', true
    );
  end if;

  v_first := coalesce(
    v_version.pay_first_egp,
    round(v_version.total * v_version.pay_first_percent / 100.0));
  v_making := coalesce(
    v_version.pay_making_egp,
    round(v_version.total * v_version.pay_making_percent / 100.0));
  -- آخر دفعة بالباقي مش بنسبة: تقريب كل دفعة لوحدها بيخلي المجموع
  -- يختلف عن الإجمالي بجنيه أو اتنين.
  v_delivery := coalesce(
    v_version.pay_delivery_egp,
    v_version.total - v_first - v_making);

  perform public._accept_quote_and_cancel_siblings(p_version_id);

  update public.quote_versions
     set deposit_percent = v_version.pay_first_percent,
         deposit_egp = v_first,
         balance_egp = v_making + v_delivery
   where id = p_version_id;

  -- Three obligations, one row per stage, all created now and each one due
  -- only when the order reaches its stage. The zero-stage check above means
  -- every one of the three always exists, so payment_id below is never null.
  insert into public.order_payments
    (request_id, quote_version_id, kind, amount_egp, method,
     deposit_percent, state)
  values
    (v_request.id, p_version_id, 'deposit', v_first, p_method,
     v_version.pay_first_percent, 'due'),
    (v_request.id, p_version_id, 'making', v_making, null,
     v_version.pay_making_percent, 'due'),
    (v_request.id, p_version_id, 'delivery', v_delivery, null,
     v_version.pay_delivery_percent, 'due');

  select * into v_payment from public.order_payments
  where request_id = v_request.id and kind = 'deposit';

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
    'deposit', v_first,
    'balance', v_making + v_delivery,
    'method', p_method,
    'idempotent', false
  );
end;
$function$;

revoke execute on function public.submit_order(uuid, text, boolean) from public, anon;
grant execute on function public.submit_order(uuid, text, boolean) to authenticated;

-- ===========================================================================
-- staff_record_delivery: مدة الضمان بين ٦ و٦٠ شهر
-- ===========================================================================
CREATE OR REPLACE FUNCTION public.staff_record_delivery(p_request_id uuid, p_signature_path text DEFAULT NULL::text, p_warranty_months integer DEFAULT NULL::integer)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_req public.requests;
  v_id uuid;
  v_status public.request_status;
  v_product text;
  v_months int;
  v_start date := current_date;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  select * into v_req from public.requests where id = p_request_id;
  if not found then raise exception 'not_found'; end if;
  if exists (select 1 from public.deliveries where request_id = p_request_id) then
    raise exception 'already_recorded';
  end if;

  v_months := coalesce(
    p_warranty_months,
    (select warranty_months from public.order_contracts
      where request_id = p_request_id),
    nullif(public._config_text('contract_warranty_months'), '')::int,
    12
  );

  -- المدة بقت بتتختار لكل طلب: من ٦ شهور لـ٥ سنين.
  if v_months is null or v_months < 6 or v_months > 60 then
    raise exception 'warranty_months_out_of_range';
  end if;

  insert into public.deliveries
    (request_id, customer_id, signature_path, warranty_months,
     warranty_start, warranty_end)
  values (
    p_request_id, v_req.customer_id, p_signature_path, v_months,
    v_start, (v_start + make_interval(months => v_months))::date
  )
  returning id into v_id;

  insert into public.order_warranties
    (request_id, customer_id, room_id, title_ar, months, starts_on, ends_on, source)
  select p_request_id,
         v_req.customer_id,
         rr.id,
         coalesce(nullif(btrim(c.name_ar), ''), 'قسم'),
         v_months,
         v_start,
         (v_start + make_interval(months => v_months))::date,
         'delivery'
    from public.request_rooms rr
    left join public.categories c on c.id = rr.category_id
   where rr.request_id = p_request_id
     and not exists (
       select 1 from public.order_warranties w
        where w.request_id = p_request_id
          and coalesce(w.room_id, '00000000-0000-0000-0000-000000000000'::uuid)
              = coalesce(rr.id, '00000000-0000-0000-0000-000000000000'::uuid)
     );

  -- طلب قديم من غير أوض: صف واحد باسم الطلب.
  if not exists (select 1 from public.order_warranties where request_id = p_request_id) then
    select string_agg(qi.title, ' + ' order by qi.sort) into v_product
      from public.quotes q
      join public.quote_versions v on v.id = q.current_version_id
      join public.quote_items qi on qi.version_id = v.id
     where q.request_id = p_request_id;
    insert into public.order_warranties
      (request_id, customer_id, room_id, title_ar, months, starts_on, ends_on, source)
    values (
      p_request_id, v_req.customer_id, null,
      coalesce(v_product, 'طلب مخصص'), v_months, v_start,
      (v_start + make_interval(months => v_months))::date, 'delivery'
    );
  end if;

  -- الصف القديم في warranties بيفضل زي ما هو للتوافق مع أي تقرير قديم.
  insert into public.warranties
    (customer_id, product_name, order_ref, purchased_at, expires_at)
  values (
    v_req.customer_id,
    coalesce((select string_agg(title_ar, ' + ') from public.order_warranties
               where request_id = p_request_id), 'طلب مخصص'),
    v_req.order_number,
    v_start,
    (v_start + make_interval(months => v_months))::date
  );

  select status into v_status from public.requests
   where id = p_request_id for update;
  if v_status = 'ready_for_delivery' then
    perform public.transition_request_status(p_request_id, 'delivered', 'تسليم');
  end if;

  return v_id;
end;
$function$;

revoke all on function public.staff_record_delivery(uuid, text, int) from public, anon;
grant execute on function public.staff_record_delivery(uuid, text, int) to authenticated;

commit;
