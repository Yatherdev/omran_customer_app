-- أرقام العقد تيجي من اللي الموظف كتبه في العرض، مش من app_config.
--
-- `issue_order_contract` كانت بتاخد lead_days وreplacement_days من app_config
-- (٢٥/١٤) والضمان من `_warranty_months_for`، فالعقد يطلع بأرقام مش بتاعة
-- الطلب. المصدر الحقيقي هو نسخة العرض: `execution_period` و`warranty_terms`
-- نصّين بأرقام عربي، فبنحوّلهم لأرقام في أعمدة على `quote_versions`،
-- و`issue_order_contract` بتقرا منهم الأول وapp_config يبقى fallback.

-- ١) أعمدة رقمية على نسخة العرض.
alter table public.quote_versions
  add column if not exists lead_days int,
  add column if not exists warranty_months int,
  add column if not exists replacement_days int;

-- ٢) تحويل رقم مكتوب عربي إلى int («٣٠» → 30).
create or replace function public._ar_int(p_text text)
returns int
language sql
immutable
as $function$
  select nullif(
    regexp_replace(translate(coalesce(p_text, ''),
                             '٠١٢٣٤٥٦٧٨٩', '0123456789'),
                   '[^0-9]', '', 'g'),
    '')::int;
$function$;

-- ٣) شهور الضمان من نص حر: «٣ سنوات» → 36، «١٢ شهر» → 12، «سنة» → 12.
create or replace function public._warranty_months_from_text(p_text text)
returns int
language sql
immutable
as $function$
  select case
    when p_text is null or btrim(p_text) = '' then null
    when p_text like '%سن%' then
      coalesce(public._ar_int(p_text), 1) * 12
    else public._ar_int(p_text)
  end;
$function$;

-- ٤) التريجر: أي كتابة على العرض بتحسب الأرقام من النص، من غير ما نلمس
--    تطبيق الموظفين (بيكتب النص زي ما هو).
create or replace function public._quote_version_numbers()
returns trigger
language plpgsql
as $function$
begin
  new.lead_days := coalesce(
    new.lead_days, public._ar_int(new.execution_period));
  new.warranty_months := coalesce(
    new.warranty_months, public._warranty_months_from_text(new.warranty_terms));
  return new;
end $function$;

drop trigger if exists quote_versions_numbers on public.quote_versions;
create trigger quote_versions_numbers
  before insert or update of execution_period, warranty_terms
  on public.quote_versions
  for each row execute function public._quote_version_numbers();

-- ٥) تعبئة الصفوف الموجودة.
update public.quote_versions
   set lead_days = public._ar_int(execution_period)
 where lead_days is null and execution_period is not null;

update public.quote_versions
   set warranty_months = public._warranty_months_from_text(warranty_terms)
 where warranty_months is null and warranty_terms is not null;

-- ٦) العقد يقرا من العرض الأول، وقبل التوقيع بيتزامن مع العرض الحالي.
create or replace function public.issue_order_contract(p_request_id uuid)
returns json
language plpgsql
security definer
set search_path to 'public'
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

  select coalesce(sum(amount_egp) filter (where kind = 'deposit'), 0)
    into v_deposit from public.order_payments
    where request_id = p_request_id and state = 'paid';
  if v_deposit <= 0 then raise exception 'deposit_missing'; end if;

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
