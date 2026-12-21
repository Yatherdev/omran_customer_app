-- آخر دفعة ← التسليم: الدورة بتتقفل من غير قفز مراحل.
--
-- المشكلة اللي الملف ده بيصلحها (OM-001164):
--   * اعتماد دفعة التسليم كان بيوقّف عند «الدفعة بقت paid» — الطلب بيفضل
--     contracted ومحدش بيتبلّغ إن فيه خطوة جاية.
--   * مفيش أي شرط مرحلة: ينفع تعتمد دفعة التسليم والطلب لسه في الورشة.
--   * staff_record_delivery كانت بتسمح بالقفز من in_production على طول.
--   * staff_set_payment_state كانت بتقبل paid → paid وتكتب paid_at من جديد.
--
-- اللي هنا:
--   ١. _advance_after_final_payment — لما كل التزامات الطلب تبقى paid:
--        in_production  → ready_for_delivery + مهمة «سجّل التسليم».
--        contracted     → مفيش قفز: مهمة «ابدأ التصنيع» والطلب زي ما هو.
--   ٢. _assert_payment_stage — شرط المرحلة قبل أي اعتماد، برسالة عربية واضحة.
--   ٣. staff_record_delivery — من ready_for_delivery بس.
--   ٤. staff_set_payment_state — idempotent: نفس الحالة = رفض، ومن غير لمس paid_at.

-- ---------------------------------------------------------------------------
-- ١. مهمة موظف مرة واحدة: لو فيه مهمة مفتوحة بنفس النوع على نفس الطلب، مفيش تكرار.
-- ---------------------------------------------------------------------------
create or replace function public._staff_task_once(
  p_type text,
  p_title text,
  p_request_id uuid,
  p_priority text default 'normal',
  p_hours int default 24
) returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if p_request_id is null then
    return;
  end if;
  if exists (
    select 1 from public.tasks t
     where t.type = p_type
       and t.status = 'open'
       and t.request_id = p_request_id
  ) then
    return;
  end if;
  perform public._staff_task(p_type, p_title, p_request_id, p_priority, p_hours);
end;
$$;
revoke all on function public._staff_task_once(text, text, uuid, text, int)
  from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- ٢. اسم المرحلة بالعربي — الرسالة للموظف مش للسيرفر.
-- ---------------------------------------------------------------------------
create or replace function public._status_ar(p_status text)
returns text
language sql
immutable
as $$
  select case p_status
    when 'submitted' then 'اتقدم'
    when 'in_review' then 'تحت المراجعة'
    when 'awaiting_customer' then 'مستني رد العميل'
    when 'quoted' then 'عرض سعر'
    when 'negotiating' then 'تفاوض'
    when 'verification_requested' then 'مستني تأكيد'
    when 'awaiting_contract' then 'مستني العقد'
    when 'contracted' then 'متعاقد عليه'
    when 'in_production' then 'في التصنيع'
    when 'ready_for_delivery' then 'جاهز للتسليم'
    when 'delivered' then 'اتسلّم'
    when 'closed' then 'مقفول'
    when 'cancelled' then 'ملغي'
    else coalesce(p_status, '—')
  end;
$$;
revoke all on function public._status_ar(text) from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- ٣. شرط المرحلة: الدفعة بتتحصل لما الطلب يوصل مرحلتها.
--    القاعدة نفسها اللي في payment_stage_reached — مفيش قاعدة تانية.
-- ---------------------------------------------------------------------------
create or replace function public._assert_payment_stage(
  p_kind text,
  p_status text
) returns void
language plpgsql
immutable
as $$
declare
  v_need text;
begin
  if public.payment_stage_reached(p_kind, p_status) then
    return;
  end if;
  v_need := case p_kind
    when 'making' then 'بعد التعاقد'
    when 'delivery' then 'جاهز للتسليم'
    when 'balance' then 'جاهز للتسليم'
    else 'مرحلة تانية'
  end;
  raise exception
    'payment_stage_not_reached: الطلب دلوقتي في «%» والدفعة دي (%) بتتحصل في «%» — حرّك الطلب الأول.',
    public._status_ar(p_status), p_kind, v_need
    using errcode = '22023';
end;
$$;
revoke all on function public._assert_payment_stage(text, text)
  from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- ٤. بعد أي دفعة paid: سلوك المقدم زي ما هو، وبعدها قفلة الدورة.
-- ---------------------------------------------------------------------------
create or replace function public._advance_after_final_payment(p_payment_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_pay public.order_payments;
  v_status public.request_status;
  v_open int;
begin
  select * into v_pay from public.order_payments where id = p_payment_id;
  if not found or v_pay.state <> 'paid' then
    return;
  end if;

  -- المقدم بيفتح العقد (awaiting_contract → contracted) — سلوك موجود ومحتفظ به.
  perform public._advance_after_deposit(p_payment_id);

  -- لسه فيه التزام مش مدفوع؟ مفيش قفلة.
  select count(*) into v_open
    from public.order_payments
   where request_id = v_pay.request_id
     and state <> 'paid';
  if v_open > 0 then
    return;
  end if;
  if not exists (
    select 1 from public.order_payments where request_id = v_pay.request_id
  ) then
    return;
  end if;

  select status into v_status from public.requests
   where id = v_pay.request_id;
  if v_status is null then
    return;
  end if;

  if v_status = 'in_production' then
    begin
      perform public._transition_request_status(
        v_pay.request_id, 'ready_for_delivery',
        'الدفعة الأخيرة اتأكدت');
    exception when others then
      -- التحرير ممنوع بإعدادات؟ الاعتماد نفسه مايفشلش بسببه — بنسيبها مهمة للموظف.
      perform public._staff_task_once(
        'final_payment_move_to_delivery',
        'الدفعة الأخيرة اتأكدت — حرّك الطلب لجاهز للتسليم',
        v_pay.request_id, 'high', 12);
      return;
    end;
    perform public._staff_task_once(
      'final_payment_record_delivery',
      'الدفعة الأخيرة اتأكدت — سجّل التسليم',
      v_pay.request_id, 'high', 24);
  elsif v_status = 'contracted' then
    -- الطلب متعاقد عليه بس التصنيع لسه ما بدأش: مفيش قفز مرحلتين.
    perform public._staff_task_once(
      'final_payment_start_production',
      'الطلب مدفوع بالكامل — ابدأ التصنيع',
      v_pay.request_id, 'high', 24);
  end if;
end;
$$;
revoke all on function public._advance_after_final_payment(uuid)
  from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- ٥. اعتماد إثبات الدفع: شرط المرحلة + القفلة.
-- ---------------------------------------------------------------------------
create or replace function public.verify_payment_proof(
  p_proof_id uuid,
  p_approve boolean,
  p_reason text
)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_proof public.payment_proofs;
  v_payment public.order_payments;
  v_request public.requests;
begin
  if not public.is_staff() then
    raise exception 'not_allowed';
  end if;

  select * into v_proof from public.payment_proofs
  where id = p_proof_id for update;
  if not found then
    raise exception 'not_found';
  end if;
  select * into v_payment from public.order_payments
  where id = v_proof.payment_id for update;
  select * into v_request from public.requests
  where id = v_payment.request_id for update;

  if p_approve then
    -- الدفعة بتتحصل في مرحلتها بس: مفيش اعتماد دفعة تسليم وطلب لسه في الورشة.
    perform public._assert_payment_stage(v_payment.kind, v_request.status::text);

    update public.payment_proofs
    set state = 'approved', reviewed_by = auth.uid(), reviewed_at = now()
    where id = p_proof_id;
    update public.payment_proofs
    set state = 'rejected', reviewed_by = auth.uid(), reviewed_at = now(),
        reject_reason = 'superseded'
    where payment_id = v_payment.id and state = 'under_review';

    update public.order_payments
    set state = 'paid', paid_at = now(), verified_by = auth.uid(),
        reject_reason = null
    where id = v_payment.id;

    perform public._advance_after_final_payment(v_payment.id);
  else
    update public.payment_proofs
    set state = 'rejected', reject_reason = p_reason,
        reviewed_by = auth.uid(), reviewed_at = now()
    where id = p_proof_id;
    update public.order_payments
    set state = 'rejected', reject_reason = p_reason
    where id = v_payment.id;
  end if;

  return jsonb_build_object('proof_id', p_proof_id, 'approved', p_approve);
end;
$$;

-- ---------------------------------------------------------------------------
-- ٦. تحصيل كاش: نفس شرط المرحلة + القفلة.
-- ---------------------------------------------------------------------------
create or replace function public.staff_mark_payment_paid(
  p_payment_id uuid,
  p_method text default null
) returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_pay public.order_payments;
  v_status public.request_status;
begin
  if not (public.is_staff() and public.has_permission('record_payment')) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if p_method is not null
     and p_method not in ('vodafone_cash', 'instapay', 'cash_at_workshop') then
    raise exception 'invalid method' using errcode = '22023';
  end if;

  select * into v_pay from public.order_payments
   where id = p_payment_id for update;
  if not found then
    raise exception 'payment not found or already paid'
      using errcode = 'P0002';
  end if;
  if v_pay.state = 'paid' then
    raise exception 'already_paid: الدفعة دي متسجلة مدفوعة بالفعل.'
      using errcode = 'P0002';
  end if;

  select status into v_status from public.requests
   where id = v_pay.request_id;
  perform public._assert_payment_stage(v_pay.kind, v_status::text);

  update public.order_payments
     set state = 'paid',
         paid_at = now(),
         verified_by = auth.uid(),
         method = coalesce(p_method, method)
   where id = p_payment_id
     and state in ('due', 'under_review', 'rejected')
   returning * into v_pay;
  if v_pay.id is null then
    raise exception 'payment not found or already paid'
      using errcode = 'P0002';
  end if;
  perform public._advance_after_final_payment(p_payment_id);
end;
$$;

-- ---------------------------------------------------------------------------
-- ٧. staff_set_payment_state: idempotent + شرط المرحلة + القفلة.
-- ---------------------------------------------------------------------------
create or replace function public.staff_set_payment_state(
  p_payment_id uuid,
  p_state text,
  p_reason text default null
)
returns public.order_payments
language plpgsql
security definer
set search_path = public
as $$
declare
  v_pay public.order_payments;
  v_request public.requests;
begin
  if not (public.is_staff() and public.has_permission('record_payment')) then
    raise exception 'forbidden';
  end if;
  if p_state not in ('due', 'under_review', 'paid', 'rejected', 'cancelled') then
    raise exception 'bad_state';
  end if;

  select * into v_pay from public.order_payments where id = p_payment_id
    for update;
  if not found then
    raise exception 'not_found';
  end if;

  -- نفس الحالة = مفيش تغيير: بنرفض بدل ما نكتب paid_at جديد ونبعت إشعار تاني.
  if p_state = v_pay.state then
    raise exception 'same_state: الدفعة بالفعل «%» — مفيش حاجة تتغير.', p_state
      using errcode = '22023';
  end if;

  select * into v_request from public.requests where id = v_pay.request_id;

  if p_state = 'paid' then
    perform public._assert_payment_stage(v_pay.kind, v_request.status::text);
  end if;

  update public.order_payments
     set state = p_state,
         reject_reason = case when p_state = 'rejected' then p_reason else null end,
         paid_at = case when p_state = 'paid' then now() else paid_at end
   where id = p_payment_id
  returning * into v_pay;

  insert into public.notifications (user_id, type, payload)
  values (
    v_request.customer_id,
    'payment_' || p_state,
    jsonb_build_object(
      'request_id', v_pay.request_id,
      'payment_id', v_pay.id,
      'kind', v_pay.kind,
      'amount_egp', v_pay.amount_egp,
      'reason', coalesce(p_reason, ''),
      'title_ar', case p_state
                    when 'paid' then 'اتأكدت دفعتك'
                    when 'rejected' then 'إثبات الدفع محتاج مراجعة'
                    else 'تحديث على دفعتك'
                  end,
      'body_ar', case p_state
                   when 'paid' then 'شكرًا، اتأكدت الدفعة والطلب ماشي.'
                   when 'rejected' then coalesce(p_reason, 'ارفض إثبات الدفع تاني.')
                   else 'فيه تحديث على حالة الدفعة.'
                 end
    )
  );

  if p_state = 'paid' then
    perform public._advance_after_final_payment(p_payment_id);
  end if;

  return v_pay;
end;
$$;

-- ---------------------------------------------------------------------------
-- ٨. تسجيل التسليم: من «جاهز للتسليم» بس — مفيش قفز من الورشة.
-- ---------------------------------------------------------------------------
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

  -- التسليم بعد «جاهز للتسليم» بس. الطلب في الورشة = مفيش تسليم.
  select status into v_status from public.requests
   where id = p_request_id for update;
  if v_status <> 'ready_for_delivery' then
    raise exception
      'not_ready_for_delivery: الطلب دلوقتي في «%» — التسليم بيتسجل من «جاهز للتسليم» بس.',
      public._status_ar(v_status::text)
      using errcode = '22023';
  end if;

  -- تسليم من غير دليل مصوّر مرفوض: لازم صورة واحدة على الأقل على مرحلة
  -- التسليم (handover) نفسها.
  if not exists (
    select 1
      from public.order_stages s
      join public.order_stage_photos p on p.stage_id = s.id
     where s.request_id = p_request_id
       and s.stage_key = 'handover'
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

  if v_months is null or v_months < 6 or v_months > 60 then
    raise exception 'warranty_months_out_of_range';
  end if;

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

  -- الحالة بقت ready_for_delivery قبل السطر ده بحكم الشرط فوق.
  perform public.transition_request_status(p_request_id, 'delivered', 'تسليم');

  return v_id;
end;
$function$;
