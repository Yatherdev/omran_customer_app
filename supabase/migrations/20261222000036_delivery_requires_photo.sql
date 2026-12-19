-- التسليم مش بيتسجل من غير صورة — على مستوى القاعدة.
--
-- الشرط كان في شاشة الموظف بس، فأي مسار تاني (نداء مباشر للدالة، سكربت،
-- نسخة قديمة من التطبيق) كان يقدر يسجّل تسليم من غير ولا صورة. العميل بعد
-- كده بيشوف طلب «اتسلّم» من غير أي دليل مصوّر.
--
-- الإصلاح: staff_record_delivery بترفض لو الطلب مالوش ولا صورة في
-- order_stage_photos (عن طريق مراحله في order_stages)، بكود
-- 'delivery_photos_required'.
--
-- الصور مرتبطة بالمرحلة مش بالطلب، فالفحص بيمشي: طلب ← مراحله ← صورها.

create or replace function public.staff_record_delivery(
  p_request_id uuid,
  p_signature_path text default null,
  p_warranty_months integer default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $function$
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

  -- تسليم من غير دليل مصوّر مرفوض: لازم صورة واحدة على الأقل من مراحل الطلب.
  if not exists (
    select 1
      from public.order_stages s
      join public.order_stage_photos p on p.stage_id = s.id
     where s.request_id = p_request_id
  ) then
    raise exception 'delivery_photos_required';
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
