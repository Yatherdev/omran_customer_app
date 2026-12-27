-- العقد قبل المقدم (قرار المالك، ٢٧ ديسمبر ٢٠٢٦).
--
-- ١) إصدار العقد مابقاش بيتشرط دفع المقدم. مبلغ المقدم في العقد بيتاخد من
--    خطة العرض (deposit_egp) بدل المدفوع، فالعميل بيوقّع عقد بأرقام صح
--    قبل ما يدفع.
-- ٢) «متعاقد» بقت معناها عقد موجود فعلًا — المقدم لوحده مايخلّصش الخطوة.
-- ٣) البوابتين اللي المالك طلب الحفاظ عليهم: التصنيع مايبدأش قبل دفع
--    المقدم، والتسليم مايحصلش قبل دفع دفعة التصنيع.

CREATE OR REPLACE FUNCTION public.issue_order_contract(p_request_id uuid)
 RETURNS json
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_req public.requests;
  v_offer public.quote_versions;
  v_existing public.order_contracts;
  v_deposit numeric;
  v_total int;
  v_product text;
  v_num text;
  v_warranty int;
  v_lead int;
  v_replacement int;
  v_paid numeric;
begin
  if not public.has_permission('issue_contract') then
    raise exception 'forbidden';
  end if;
  select * into v_req from public.requests where id = p_request_id;
  if not found then raise exception 'not_found'; end if;

  select * into v_existing from public.order_contracts
    where request_id = p_request_id;

  -- عقد موقّع = مستند متجمّد، ميتغيرش أبدًا.
  if found and v_existing.signed_at is not null then
    return json_build_object('id', v_existing.id, 'existing', true);
  end if;

  v_offer := public._latest_offer(p_request_id);
  if v_offer.id is null then raise exception 'no_offer'; end if;

  -- مبلغ المقدم بياخده من خطة العرض مش من المدفوع: العقد بقى بيصدر
  -- أول ما العميل يقبل العرض، قبل دفع المقدم (قرار المالك ٢٧ ديسمبر ٢٠٢٦).
  -- لو فيه مقدم مدفوع فعلًا، رقمه هو الأدق.
  select coalesce(sum(amount_egp) filter (where kind = 'deposit'), 0)
    into v_deposit from public.order_payments
    where request_id = p_request_id and state = 'paid';
  v_deposit := coalesce(
    nullif(v_offer.deposit_egp, 0),
    nullif(v_deposit, 0),
    (select coalesce(sum(amount_egp) filter (where kind = 'deposit'), 0)
       from public.order_payments where request_id = p_request_id),
    0);

  select coalesce(sum(amount_egp) filter (where state = 'paid'), 0)
    into v_paid from public.order_payments
    where request_id = p_request_id;

  v_total := round(v_offer.total)::int;

  select string_agg(qi.title, ' + ' order by qi.sort)
    into v_product from public.quote_items qi where qi.version_id = v_offer.id;

  v_num := 'CT-' || coalesce(v_req.order_number, upper(substr(
    replace(p_request_id::text, '-', ''), 1, 6)));

  v_lead := coalesce(
    v_offer.lead_days,
    public._ar_int(v_offer.execution_period),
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

  -- عقد مش متوقّع: بيتحدّث بأرقام النسخة الحالية من العرض.
  if v_existing.id is not null then
    update public.order_contracts set
      quote_version_id = v_offer.id,
      contract_number = v_num,
      total_egp = v_total,
      deposit_egp = round(v_deposit)::int,
      balance_egp = greatest(0, v_total - round(v_deposit)::int),
      product_line_ar = coalesce(v_product, 'طلب مخصص'),
      lead_days = v_lead,
      delivery_date = current_date + v_lead,
      warranty_months = v_warranty,
      replacement_days = v_replacement,
      terms_ar = coalesce(nullif(v_offer.terms_accepted_text, ''),
                          public._config_text('quote_terms_ar'))
    where id = v_existing.id;

    return json_build_object('id', v_existing.id, 'existing', true, 'updated', true);
  end if;

  insert into public.order_contracts (
    request_id, quote_version_id, contract_number, total_egp,
    deposit_egp, balance_egp, product_line_ar, lead_days, delivery_date,
    warranty_months, replacement_days, terms_ar)
  values (
    p_request_id, v_offer.id, v_num, v_total,
    round(v_deposit)::int, greatest(0, v_total - round(v_deposit)::int),
    coalesce(v_product, 'طلب مخصص'),
    v_lead,
    current_date + v_lead,
    v_warranty,
    v_replacement,
    coalesce(nullif(v_offer.terms_accepted_text, ''),
             public._config_text('quote_terms_ar'))
  ) returning id into v_existing.id;

  update public.requests
     set warranty_months = v_warranty
   where id = p_request_id
     and coalesce(warranty_months, 0) <> v_warranty;

  return json_build_object('id', v_existing.id, 'existing', false);
end $function$;

CREATE OR REPLACE FUNCTION public._advance_after_deposit(p_payment_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_pay public.order_payments;
  v_status public.request_status;
begin
  select * into v_pay from public.order_payments where id = p_payment_id;
  if not found or v_pay.kind <> 'deposit' or v_pay.state <> 'paid' then
    return;
  end if;
  select status into v_status from public.requests
   where id = v_pay.request_id;
  -- «متعاقد» معناها عقد موجود. المقدم لوحده مايخلّصش الطلب من خطوة العقد.
  if v_status = 'awaiting_contract'
     and exists (select 1 from public.order_contracts where request_id = v_pay.request_id) then
    perform public._transition_request_status(
      v_pay.request_id, 'contracted', 'deposit_paid');
  end if;
end;
$function$;

CREATE OR REPLACE FUNCTION public.create_order_stage(p_request_id uuid, p_stage_key text, p_happened_on date, p_note_ar text, p_storage_paths text[])
 RETURNS json
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_stage_id uuid;
  v_path text;
  v_pos int := 0;
  v_requester_uid text := auth.uid()::text;
  v_status public.request_status;
  v_status_before public.request_status;
  v_stage_name text;
  v_photos int;
  v_title text;
  v_body text;
begin
  if not public.has_permission('publish_stage_photos') then
    raise exception 'forbidden';
  end if;
  if p_note_ar is null or btrim(p_note_ar) = '' then
    raise exception 'note_required';
  end if;
  if coalesce(array_length(p_storage_paths, 1), 0) > 6 then
    raise exception 'err_stage_limit';
  end if;
  select d.name_ar into v_stage_name
    from public.production_stage_defs d where d.key = p_stage_key;
  if v_stage_name is null then
    raise exception 'bad_stage';
  end if;
  if not exists (select 1 from public.requests where id = p_request_id) then
    raise exception 'not_found';
  end if;

  foreach v_path in array coalesce(p_storage_paths, '{}') loop
    if v_path is null or position(v_requester_uid in v_path) <> 1 then
      raise exception 'bad_path';
    end if;
  end loop;

  select status into v_status_before from public.requests where id = p_request_id;

  -- كل الإشعارات اللي جوه الاستدعاء ده بتتكتم: المرحلة بتكتب إشعار واحد بس.
  perform set_config('omran.quiet_notify', 'on', true);

  insert into public.order_stages
    (request_id, stage_key, happened_on, note_ar, created_by)
  values (p_request_id, p_stage_key, p_happened_on, p_note_ar, auth.uid())
  on conflict (request_id, stage_key) do update
    set happened_on = excluded.happened_on,
        note_ar = excluded.note_ar,
        updated_at = now()
  returning id into v_stage_id;

  delete from public.order_stage_photos where stage_id = v_stage_id;
  foreach v_path in array coalesce(p_storage_paths, '{}') loop
    v_pos := v_pos + 1;
    insert into public.order_stage_photos (stage_id, position, storage_path)
      values (v_stage_id, v_pos, v_path);
  end loop;

  select status into v_status from public.requests where id = p_request_id;
  if v_status = 'contracted' then
    -- التصنيع مايبدأش قبل ما المقدم (دفعة العقد) يبقى مدفوع.
    if not exists (
      select 1 from public.order_payments
       where request_id = p_request_id and kind = 'deposit' and state = 'paid'
    ) then
      raise exception
        'deposit_unpaid: المقدم لازم يبقى مدفوع قبل بدء التصنيع'
        using errcode = '22023';
    end if;
    perform public._transition_request_status(
      p_request_id, 'in_production', 'بدء مرحلة إنتاج');
    v_status := 'in_production';
  end if;
  if p_stage_key = 'handover' and v_status = 'in_production' then
    -- التسليم مايحصلش قبل ما دفعة التصنيع تبقى مدفوعة.
    if not exists (
      select 1 from public.order_payments
       where request_id = p_request_id and kind = 'making' and state = 'paid'
    ) then
      raise exception
        'making_unpaid: دفعة التصنيع لازم تبقى مدفوعة قبل التسليم'
        using errcode = '22023';
    end if;
    perform public._transition_request_status(
      p_request_id, 'ready_for_delivery', 'الطلب جاهز للتسليم');
  end if;

  perform set_config('omran.quiet_notify', 'off', true);

  -- إشعار واحد: المرحلة + صورها + تغيّر الحالة لو حصل.
  v_photos := coalesce(array_length(p_storage_paths, 1), 0);
  v_title := 'اتسجلت مرحلة ' || v_stage_name;
  v_body := 'تم تسجيل مرحلة ' || v_stage_name || ' في طلبك';
  if v_photos > 0 then
    v_body := v_body || ' مع ' || public._ar_photos(v_photos);
  end if;
  v_body := v_body || '.';
  if v_status_before = 'contracted' and v_status = 'in_production' then
    v_body := v_body || ' وطلبك بدأ التنفيذ.';
  elsif p_stage_key = 'handover' and v_status = 'ready_for_delivery' then
    v_body := v_body || ' وطلبك بقى جاهز للتسليم، تقدر تحجز موعد استلام من صفحة الطلب.';
  end if;

  perform public._notify(
    (select r.customer_id from public.requests r where r.id = p_request_id),
    'stage_published',
    jsonb_build_object(
      'request_id', p_request_id,
      'stage_key', p_stage_key,
      'stage_name_ar', v_stage_name,
      'photo_count', v_photos,
      'title_ar', v_title,
      'body_ar', v_body));

  return json_build_object('stage_id', v_stage_id);
end $function$
;
