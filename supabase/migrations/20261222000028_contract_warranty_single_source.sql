-- إصلاح ١: مدة الضمان في العقد = المدة اللي اختارها الموظف للطلب.
--
-- المشكلة: issue_order_contract كانت بتاخد دايمًا قيمة الإعداد العام
-- (contract_warranty_months = ١٢) وطالعة مش واخدة بالها من اختيار الموظف،
-- بينما staff_record_delivery بيسجّل المدة اللي الموظف اختارها (مثال ٢٤) ويكتب
-- كروت الضمان بيها. النتيجة: العميل شايف عقد ١٢ وكارت ٢٤ في نفس الطلب.
--
-- الإصلاح: مصدر واحد لكل طلب — requests.warranty_months:
--   * issue_order_contract بتقرا: requests.warranty_months ←
--     order_contracts.warranty_months ← الإعداد العام ← ١٢، وبتكتب الناتج في
--     الاتنين (الطلب والعقد) عشان أي قارئ يلاقي نفس الرقم.
--   * staff_record_delivery لما الموظف يبعت مدة، بتتكتب في
--     requests.warranty_months وorder_contracts.warranty_months كمان، فالعقد
--     وكروت الضمان بيمشوا على رقم واحد.
--
-- المقابل: لو المدة اتغيّرت وقت التسليم، سطر العقد بيتحدّث معاها (يعني العقد
-- بيعكس المدة النهائية المتفق عليها، مش لحظة التوقيع).

create or replace function public._warranty_months_for(p_request_id uuid)
returns integer
language sql
stable
security definer
set search_path = public
as $function$
  select coalesce(
    (select nullif(r.warranty_months, 0) from public.requests r
      where r.id = p_request_id),
    (select nullif(oc.warranty_months, 0) from public.order_contracts oc
      where oc.request_id = p_request_id),
    nullif(public._config_text('contract_warranty_months'), '')::int,
    12
  );
$function$;

revoke execute on function public._warranty_months_for(uuid) from public, anon;

-- العقد: يقرا المصدر المشترك ويكتبه في الطلب والعقد.

create or replace function public.issue_order_contract(p_request_id uuid)
returns json
language plpgsql
security definer
set search_path = public
as $function$
declare
  v_req public.requests;
  v_offer public.quote_versions;
  v_existing public.order_contracts;
  v_deposit numeric;
  v_total int;
  v_product text;
  v_num text;
  v_warranty int;
begin
  if not public.has_permission('issue_contract') then
    raise exception 'forbidden';
  end if;
  select * into v_req from public.requests where id = p_request_id;
  if not found then raise exception 'not_found'; end if;

  select * into v_existing from public.order_contracts
    where request_id = p_request_id;
  if found then
    return json_build_object('id', v_existing.id, 'existing', true);
  end if;

  v_offer := public._latest_offer(p_request_id);
  if v_offer.id is null then raise exception 'no_offer'; end if;

  select coalesce(sum(amount_egp) filter (where kind = 'deposit'), 0)
    into v_deposit from public.order_payments
    where request_id = p_request_id and state = 'paid';
  if v_deposit <= 0 then raise exception 'deposit_missing'; end if;

  v_total := round(v_offer.total)::int;

  select string_agg(qi.title, ' + ' order by qi.sort)
    into v_product from public.quote_items qi where qi.version_id = v_offer.id;

  v_num := 'CT-' || coalesce(v_req.order_number, upper(substr(
    replace(p_request_id::text, '-', ''), 1, 6)));

  -- مدة الضمان: نفس المصدر اللي التسليم بيقرا منه.
  v_warranty := public._warranty_months_for(p_request_id);

  insert into public.order_contracts (
    request_id, quote_version_id, contract_number, total_egp,
    deposit_egp, balance_egp, product_line_ar, lead_days, delivery_date,
    warranty_months, replacement_days, terms_ar)
  values (
    p_request_id, v_offer.id, v_num, v_total,
    round(v_deposit)::int, greatest(0, v_total - round(v_deposit)::int),
    coalesce(v_product, 'طلب مخصص'),
    coalesce(nullif(public._config_text('contract_lead_days'), '')::int, 25),
    current_date + coalesce(nullif(public._config_text('contract_lead_days'), '')::int, 25),
    v_warranty,
    coalesce(nullif(public._config_text('contract_replacement_days'), '')::int, 14),
    public._config_text('quote_terms_ar')
  ) returning id into v_existing.id;

  -- الرقم نفسه على الطلب، عشان أي قارئ تاني (والتسليم) يلاقيه.
  update public.requests
     set warranty_months = v_warranty
   where id = p_request_id
     and coalesce(warranty_months, 0) <> v_warranty;

  return json_build_object('id', v_existing.id, 'existing', false);
end;
$function$;

revoke execute on function public.issue_order_contract(uuid) from public, anon;
grant execute on function public.issue_order_contract(uuid) to authenticated, service_role;

-- التسليم: المدة اللي الموظف بيبعتها بقت تتكتب على الطلب والعقد كمان.
create or replace function public._sync_warranty_choice(
  p_request_id uuid, p_months integer)
returns void
language plpgsql
security definer
set search_path = public
as $function$
begin
  if p_months is null then return; end if;
  if p_months < 6 or p_months > 60 then
    raise exception 'warranty_months_out_of_range';
  end if;

  update public.requests
     set warranty_months = p_months
   where id = p_request_id
     and coalesce(warranty_months, 0) <> p_months;

  update public.order_contracts
     set warranty_months = p_months
   where request_id = p_request_id
     and coalesce(warranty_months, 0) <> p_months;
end;
$function$;

revoke execute on function public._sync_warranty_choice(uuid, integer) from public, anon;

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

  -- المدة المختارة للطلب هي المصدر الواحد: بتتكتب على الطلب والعقد، فالعقد
  -- وكروت الضمان ما يختلفوش.
  perform public._sync_warranty_choice(p_request_id, v_months);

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
  if v_status in ('ready_for_delivery', 'in_production') then
    perform public.transition_request_status(p_request_id, 'delivered', 'تسليم');
  end if;

  return v_id;
end;
$function$;


revoke execute on function public.staff_record_delivery(uuid, text, integer) from public, anon;
grant execute on function public.staff_record_delivery(uuid, text, integer) to authenticated, service_role;
