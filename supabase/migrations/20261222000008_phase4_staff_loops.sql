-- ---------------------------------------------------------------------------
-- الحلقات الناقصة في الربط مع تطبيق الموظفين.
--
-- ١. العميل بيرفض عرض السعر: الستاف بياخد task وإشعار، مش سكوت.
-- ٢. reject_request بيمشي على مسار تغيير الحالة، فبيتكتب في السجل وبيروح
--    إشعار للعميل، والسبب بيتحفظ زي ما هو.
-- ٣. التسليم بيتسجل من «في التصنيع» كمان، مش من «جاهز للتسليم» بس.
-- ٤. العميل بيقدر يقرا الاستردادات اللي على طلبه.
-- ٥. staff_get_quote: نفس مستند عرض السعر للستاف، بنفس شكل رد get_quote.
--
-- مفيش بيانات بتتغير: كله دوال، والجداول اللي بتتأثر (عروض، دفعات، تسليمات)
-- فاضية في القاعدة الحالية.
-- ---------------------------------------------------------------------------

begin;

-- ===========================================================================
-- ١. رفض عرض السعر بيوصل للستاف زي القبول
-- ===========================================================================
CREATE OR REPLACE FUNCTION public._notify_staff_quote_accepted()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_rid uuid;
begin
  if new.status = 'accepted' and coalesce(old.status, '') <> 'accepted' then
    select q.request_id into v_rid from public.quotes q where q.id = new.quote_id;
    if v_rid is null then return new; end if;
    perform public._staff_task('quote_accepted',
      'العميل قبل عرض السعر', v_rid, 'high', 24);
    perform public._notify_request_staff(v_rid, 'quote_accepted',
      'العميل قبل عرض السعر', 'اتأكد من العربون وابعت العقد.');
  elsif new.status = 'rejected' and coalesce(old.status, '') <> 'rejected' then
    select q.request_id into v_rid from public.quotes q where q.id = new.quote_id;
    if v_rid is null then return new; end if;
    perform public._staff_task('quote_rejected',
      'العميل رفض عرض السعر', v_rid, 'high', 24);
    perform public._notify_request_staff(v_rid, 'quote_rejected',
      'العميل رفض عرض السعر', 'اعرف السبب، وابعت عرض جديد أو اقفل الملف.');
  end if;
  return new;
end;
$function$;

-- ===========================================================================
-- ٢. مسار تغيير الحالة: الرفض بقى حالة معروفة، والتسليم بيقبل من التصنيع
-- ===========================================================================
CREATE OR REPLACE FUNCTION public._transition_request_status(p_request_id uuid, p_to request_status, p_reason text DEFAULT NULL::text)
 RETURNS request_status
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_from public.request_status;
  v_allowed boolean;
  v_title text;
  v_body text;
begin
  select status into v_from from public.requests
   where id = p_request_id for update;
  if v_from is null then raise exception 'not_found'; end if;
  if v_from = p_to then return v_from; end if;

  v_allowed := case v_from
    when 'submitted' then p_to in ('in_review','awaiting_customer','quoted','cancelled','rejected')
    when 'in_review' then p_to in ('awaiting_customer','quoted','cancelled','rejected')
    when 'awaiting_customer' then p_to in ('in_review','quoted','cancelled','rejected')
    when 'quoted' then p_to in ('negotiating','awaiting_contract','in_review','cancelled','rejected')
    when 'negotiating' then p_to in ('quoted','awaiting_contract','cancelled','rejected')
    when 'verification_requested' then p_to in ('awaiting_contract','quoted','cancelled','rejected')
    when 'awaiting_contract' then p_to in ('contracted','cancelled','rejected')
    when 'contracted' then p_to in ('in_production','cancelled')
    -- التسليم ممكن يتسجل والطلب لسه في التصنيع: الستاف بياخد التسليم على
    -- الطلب اللي خلص فعلاً، والعميل مايفضلش شايف «في التصنيع» بعد التسليم.
    when 'in_production' then p_to in ('ready_for_delivery','delivered','cancelled')
    when 'ready_for_delivery' then p_to in ('delivered','cancelled')
    when 'delivered' then p_to = 'closed'
    else false
  end;
  if not v_allowed then
    raise exception 'bad_transition: % -> %', v_from, p_to;
  end if;

  perform public.allow_status_change(p_reason);
  update public.requests set status = p_to, updated_at = now()
   where id = p_request_id;

  v_title := case p_to
    when 'in_review' then 'طلبك تحت المراجعة'
    when 'awaiting_customer' then 'مطلوب رد منك'
    when 'quoted' then 'عرض سعر جديد'
    when 'negotiating' then 'فريقنا بيتفاوض على التفاصيل'
    when 'awaiting_contract' then 'العقد جاهز للمراجعة'
    when 'contracted' then 'تم توقيع العقد'
    when 'in_production' then 'طلبك بدأ التنفيذ'
    when 'ready_for_delivery' then 'طلبك جاهز للتسليم'
    when 'delivered' then 'تم تسليم طلبك'
    when 'closed' then 'تم إغلاق الطلب'
    when 'cancelled' then 'تم إلغاء الطلب'
    when 'rejected' then 'طلبك ماتقبلش'
    else 'تحديث على طلبك'
  end;
  v_body := case p_to
    when 'ready_for_delivery' then 'تقدر تحجز موعد استلام من صفحة الطلب.'
    when 'delivered' then 'أكد الاستلام وسجّل تقييمك للمنتج.'
    when 'closed' then 'شكراً لتعاملك معنا.'
    when 'rejected' then coalesce(nullif(btrim(p_reason), ''),
                                  'راجع التفاصيل، وكلّمنا لو محتاج توضيح.')
    else coalesce(p_reason, '')
  end;
  perform public._notify(public._request_customer(p_request_id),
    'request_' || p_to::text,
    jsonb_build_object('request_id', p_request_id,
                       'title_ar', v_title, 'body_ar', v_body,
                       'from_status', v_from::text, 'to_status', p_to::text));

  if p_to = 'delivered' then
    perform public._staff_task('delivery_done',
      'تسليم طلب — تأكيد الإغلاق', p_request_id, 'normal', 48);
  end if;

  return p_to;
end;
$function$;

-- ===========================================================================
-- ٣. reject_request: نفس مسار الحالة، والسبب بيتحفظ على الطلب
-- ===========================================================================
CREATE OR REPLACE FUNCTION public.reject_request(p_request_id uuid, p_reason text)
 RETURNS requests
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_req public.requests;
begin
  select * into v_req
  from public.requests
  where id = p_request_id
  for update;

  if not found then
    raise exception 'request_not_found';
  end if;

  if not (
    public.has_role('management')
    or public.has_role('owner')
    or public.has_role('customer_service')
    or public.has_role('expert')
  ) then
    raise exception 'not_allowed';
  end if;

  if v_req.status in (
    'contracted', 'in_production', 'ready_for_delivery',
    'delivered', 'closed', 'cancelled'
  ) then
    raise exception 'cannot_reject_at_this_stage';
  end if;

  -- الرفض بيمشي على مسار تغيير الحالة: سطر في request_status_history
  -- وإشعار للعميل. المسودة مش بتوصل للستاف أصلاً، فبتتكتب مباشرة زي الأول.
  if v_req.status <> 'draft' then
    perform public._transition_request_status(p_request_id, 'rejected', p_reason);
  end if;

  perform public.allow_status_change(p_reason);
  update public.requests
  set status = 'rejected',
      rejection_reason = nullif(btrim(p_reason), '')
  where id = p_request_id
  returning * into v_req;

  return v_req;
end;
$function$;

-- ===========================================================================
-- ٤. تسجيل التسليم: من «جاهز للتسليم» أو «في التصنيع»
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
  if v_status in ('ready_for_delivery', 'in_production') then
    perform public.transition_request_status(p_request_id, 'delivered', 'تسليم');
  end if;

  return v_id;
end;
$function$;

-- ===========================================================================
-- ٥. استرداد الفلوس: العميل بيشوف اللي اترد على طلبه
-- ===========================================================================
CREATE OR REPLACE FUNCTION public.get_request_refunds(p_request_id uuid)
 RETURNS json
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_request public.requests;
begin
  select * into v_request from public.requests where id = p_request_id;
  if not found then
    raise exception 'not_found';
  end if;
  if v_request.customer_id <> auth.uid() and not public.is_staff() then
    raise exception 'not_owner';
  end if;

  return (
    select coalesce(jsonb_agg(jsonb_build_object(
             'id', r.id,
             'payment_id', r.payment_id,
             'payment_kind', p.kind,
             'amount_egp', r.amount_egp,
             'reason', r.reason,
             'created_at', r.created_at
           ) order by r.created_at desc), '[]'::jsonb)
    from public.order_refunds r
    join public.order_payments p on p.id = r.payment_id
    where p.request_id = p_request_id
  );
end;
$function$;

revoke execute on function public.get_request_refunds(uuid) from public, anon;
grant execute on function public.get_request_refunds(uuid) to authenticated;

-- ===========================================================================
-- ٦. staff_get_quote: نفس مستند العميل للستاف، بنفس شكل الرد بالحرف
-- ===========================================================================
CREATE OR REPLACE FUNCTION public.staff_get_quote(p_version_id uuid)
 RETURNS json
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not public.is_staff() then
    raise exception 'forbidden';
  end if;
  -- نفس دالة العميل: نفس المفاتيح ونفس القيم، عشان تطبيق الموظفين يرندر
  -- نفس المستند من غير أي تحويل. أي تعديل على المستند بيحصل في مكان واحد.
  return public.get_quote(p_version_id);
end;
$function$;

revoke execute on function public.staff_get_quote(uuid) from public, anon;
grant execute on function public.staff_get_quote(uuid) to authenticated;

commit;
