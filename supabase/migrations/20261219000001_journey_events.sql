-- ---------------------------------------------------------------------------
-- Journey built from events, not from requests.status.
--
-- ١. get_order_journey.steps → ٦ مفاتيح بتواريخ أحداثها (received, review,
--    quote, contract, payment, production).
-- ٢. sign_contract / cash payments / create_order_stage all move the order
--    through the same status machine via transition_request_status.
-- ٣. _transition_request_status: the machine body without the is_staff gate,
--    so customer-facing RPCs (sign_contract) can use it after they assert
--    ownership. transition_request_status stays staff-only and delegates.
-- ٤. get_order_stages hides in_workshop + assembly from customers; staff
--    still get the full feed.
-- ---------------------------------------------------------------------------

-- ١. the status machine, callable after the caller already authorized.
create or replace function public._transition_request_status(
  p_request_id uuid,
  p_to public.request_status,
  p_reason text default null
) returns public.request_status
language plpgsql security definer set search_path = public as $$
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
    when 'submitted' then p_to in ('in_review','awaiting_customer','quoted','cancelled')
    when 'in_review' then p_to in ('awaiting_customer','quoted','cancelled')
    when 'awaiting_customer' then p_to in ('in_review','quoted','cancelled')
    when 'quoted' then p_to in ('negotiating','awaiting_contract','in_review','cancelled')
    when 'negotiating' then p_to in ('quoted','awaiting_contract','cancelled')
    when 'verification_requested' then p_to in ('awaiting_contract','quoted','cancelled')
    when 'awaiting_contract' then p_to in ('contracted','cancelled')
    when 'contracted' then p_to in ('in_production','cancelled')
    when 'in_production' then p_to in ('ready_for_delivery','cancelled')
    when 'ready_for_delivery' then p_to = 'delivered'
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
    else 'تحديث على طلبك'
  end;
  v_body := case p_to
    when 'ready_for_delivery' then 'تقدر تحجز موعد استلام من صفحة الطلب.'
    when 'delivered' then 'أكد الاستلام وسجّل تقييمك للمنتج.'
    when 'closed' then 'شكراً لتعاملك معنا.'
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
$$;
revoke all on function public._transition_request_status(uuid, public.request_status, text)
  from public, anon, authenticated;

-- transition_request_status: نفس الماكينة، بس للستاف بس — بيفوّض للجسم الداخلي.
create or replace function public.transition_request_status(
  p_request_id uuid,
  p_to public.request_status,
  p_reason text default null
) returns public.request_status
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_staff() then
    raise exception 'forbidden';
  end if;
  return public._transition_request_status(p_request_id, p_to, p_reason);
end;
$$;
revoke all on function public.transition_request_status(uuid, public.request_status, text) from public, anon;
grant execute on function public.transition_request_status(uuid, public.request_status, text) to authenticated;

-- ٢. أول دفعة مدفوعة → العقد يتقفل. منطق واحد بتندهه التلات مسارات
--    (إثبات الدفع، دفعة كاش، تحديد حالة الدفع) بدل ما يتكرر.
create or replace function public._advance_after_deposit(p_payment_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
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
  if v_status = 'awaiting_contract' then
    perform public._transition_request_status(
      v_pay.request_id, 'contracted', 'deposit_paid');
  end if;
end;
$$;
revoke all on function public._advance_after_deposit(uuid) from public, anon, authenticated;

-- ٣. sign_contract: التوقيع بيحرك awaiting_contract → contracted.
create or replace function public.sign_contract(
  p_request_id uuid, p_name_ar text, p_device text)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.requests;
  v_c public.order_contracts;
  v_hash text;
begin
  v_req := public._assert_owns_request(p_request_id);
  select * into v_c from public.order_contracts
    where request_id = p_request_id for update;
  if not found then raise exception 'err_no_contract'; end if;
  if v_c.signed_at is not null then
    return json_build_object('signed_at', v_c.signed_at, 'already', true);
  end if;

  v_hash := md5(v_c.id::text || '|' || p_name_ar || '|' || now()::text);
  update public.order_contracts
    set signed_at = now(), signed_by = auth.uid(),
        signature_name_ar = p_name_ar,
        signature_device = p_device,
        signature_hash = v_hash
    where id = v_c.id;

  -- التوقيع حدث حقيقي: الحالة بتتحرك في الماكينة (اللي بتكتب
  -- request_status_history وتبعت إشعار) بدل سطر from = to.
  if v_req.status = 'awaiting_contract' then
    perform public._transition_request_status(
      v_req.id, 'contracted', 'تم توقيع العقد إلكترونيًا');
  end if;

  return json_build_object('signed_at', now(), 'already', false);
end $$;
revoke execute on function public.sign_contract(uuid, text, text)
  from public, anon;
grant execute on function public.sign_contract(uuid, text, text)
  to authenticated;

-- ٤. get_order_journey: steps بستة مفاتيح، كل تاريخ من الحدث اللي
--    أنتجه — مش من requests.status.
create or replace function public.get_order_journey(p_request_id uuid)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v public.requests;
  v_offer public.quote_versions;
  v_contract public.order_contracts;
  v_items jsonb;
  v_deposit numeric;
  v_total numeric;
  v_paid numeric := 0;
  v_last_update timestamptz;
  v_steps jsonb;
begin
  v := public._assert_owns_request(p_request_id);
  v_offer := public._latest_offer(p_request_id);

  if v_offer.id is not null then
    v_total := v_offer.total;
    select coalesce(jsonb_agg(qi.title order by qi.sort), '[]'::jsonb)
      into v_items
    from public.quote_items qi where qi.version_id = v_offer.id;
    select coalesce(sum(amount_egp) filter (where state = 'paid'), 0)
      into v_paid from public.order_payments where request_id = p_request_id;
    select amount_egp into v_deposit from public.order_payments
      where request_id = p_request_id and kind = 'deposit';
  end if;

  select * into v_contract from public.order_contracts
    where request_id = p_request_id;

  select greatest(
    coalesce((select max(reviewed_at) from public.order_reviews
              where request_id = p_request_id), '-infinity'::timestamptz),
    coalesce((select max(created_at) from public.order_stages
              where request_id = p_request_id), '-infinity'::timestamptz),
    coalesce(v.updated_at, '-infinity'::timestamptz)
  ) into v_last_update;

  -- الخطوات الست بترتيبها، والتاريخ بتاع كل واحدة من حدثها:
  -- received=submitted_at، review=آخر مراجعة، quote=تاريخ العرض الحالي،
  -- contract=signed_at، payment=أول دفعة اتدفعت، production=آخر مرحلة.
  v_steps := jsonb_build_array(
    jsonb_build_object('key', 'received', 'date', v.submitted_at),
    jsonb_build_object('key', 'review', 'date',
      (select max(reviewed_at) from public.order_reviews
       where request_id = p_request_id)),
    jsonb_build_object('key', 'quote', 'date',
      case when v_offer.id is null then null else v_offer.created_at end,
      'offer_id', v_offer.id),
    jsonb_build_object('key', 'contract', 'date',
      case when v_contract.id is null then null else v_contract.signed_at end),
    jsonb_build_object('key', 'payment', 'date',
      (select min(paid_at) from public.order_payments
       where request_id = p_request_id and state = 'paid')),
    jsonb_build_object('key', 'production', 'date',
      (select max(happened_on)::timestamptz from public.order_stages
       where request_id = p_request_id))
  );

  return json_build_object(
    'request_id', v.id,
    'order_number', v.order_number,
    'status', v.status::text,
    'title', coalesce(v.notes, ''),
    'steps', v_steps,
    'has_quote', v_offer.id is not null,
    'offer_id', v_offer.id,
    'items', coalesce(v_items, '[]'::jsonb),
    'cost', json_build_object(
      'total_egp', coalesce(v_total, 0),
      'paid_egp', v_paid,
      'remaining_egp', greatest(0, coalesce(v_total, 0) - v_paid),
      'paid_percent', case when coalesce(v_total, 0) > 0
        then round(v_paid / v_total * 100) else 0 end,
      'offer_no', v_offer.id
    ),
    'delivery', json_build_object(
      'expected_date', case when v_contract.id is null then null
        else v_contract.delivery_date end,
      'lead_days', case when v_contract.id is null then null
        else v_contract.lead_days end,
      'warranty', case when v_contract.id is null then null
        else v_contract.warranty_months || ' شهر' end
    ),
    'contract_signed', v_contract.signed_at is not null,
    'last_update', v_last_update
  );
end $$;
revoke execute on function public.get_order_journey(uuid) from public, anon;
grant execute on function public.get_order_journey(uuid) to authenticated;

-- ٥. get_order_stages: العميل ميشوفش in_workshop وassembly — بييجيه
--    التصنيع والتشطيب والتسليم بس. الستاف بيفضل شايف الخط كله.
create or replace function public.get_order_stages(p_request_id uuid)
returns json
language plpgsql
security definer
set search_path = public
as $$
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
end $$;
revoke execute on function public.get_order_stages(uuid) from public, anon;
grant execute on function public.get_order_stages(uuid) to authenticated;

-- ٦. create_order_stage: أول مرحلة بتقفل العقد (contracted → in_production)،
--    وhandover بيقفل الإنتاج (in_production → ready_for_delivery).
create or replace function public.create_order_stage(
  p_request_id uuid, p_stage_key text, p_happened_on date,
  p_note_ar text, p_storage_paths text[])
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_stage_id uuid;
  v_path text;
  v_pos int := 0;
  v_requester_uid text := auth.uid()::text;
  v_status public.request_status;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  if p_note_ar is null or btrim(p_note_ar) = '' then
    raise exception 'note_required';
  end if;
  if coalesce(array_length(p_storage_paths, 1), 0) > 6 then
    raise exception 'err_stage_limit';
  end if;
  if not exists (select 1 from public.production_stage_defs
                 where key = p_stage_key) then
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

  -- المرحلة حدث: العقد بيتقفل للإنتاج، والتسليم بيقفل للإنتاج للتسليم.
  select status into v_status from public.requests
   where id = p_request_id;
  if v_status = 'contracted' then
    perform public._transition_request_status(
      p_request_id, 'in_production', 'بدء مرحلة إنتاج');
    v_status := 'in_production';
  end if;
  if p_stage_key = 'handover' and v_status = 'in_production' then
    perform public._transition_request_status(
      p_request_id, 'ready_for_delivery', 'الطلب جاهز للتسليم');
  end if;

  return json_build_object('stage_id', v_stage_id);
end $$;
revoke execute on function public.create_order_stage(uuid, text, date, text, text[])
  from public, anon;
grant execute on function public.create_order_stage(uuid, text, date, text, text[])
  to authenticated;

-- ٧. verify_payment_proof: تأكيد الإيداع بيقفل العقد عن طريق نفس الدالة.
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

    perform public._advance_after_deposit(v_payment.id);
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
revoke execute on function public.verify_payment_proof(uuid, boolean, text) from public, anon;
grant execute on function public.verify_payment_proof(uuid, boolean, text) to authenticated;

-- ٨. staff_mark_payment_paid: الدفعة الكاش بتقفل العقد زي الإثبات بالظبط.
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
begin
  if not (public.is_staff() and public.has_permission('record_payment')) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if p_method is not null
     and p_method not in ('vodafone_cash', 'instapay', 'cash_at_workshop') then
    raise exception 'invalid method' using errcode = '22023';
  end if;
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
  perform public._advance_after_deposit(p_payment_id);
end;
$$;
revoke all on function public.staff_mark_payment_paid(uuid, text)
  from public, anon;
grant execute on function public.staff_mark_payment_paid(uuid, text)
  to authenticated;

-- ٩. staff_set_payment_state: نفس القاعدة لما الستاف يحدد «paid».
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
  select * into v_request from public.requests where id = v_pay.request_id;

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
                   when 'rejected' then coalesce(p_reason, 'ارفع إثبات الدفع تاني.')
                   else 'فيه تحديث على حالة الدفعة.'
                 end
    )
  );

  if p_state = 'paid' then
    perform public._advance_after_deposit(p_payment_id);
  end if;

  return v_pay;
end;
$$;
revoke all on function public.staff_set_payment_state(uuid, text, text)
  from public, anon;
grant execute on function public.staff_set_payment_state(uuid, text, text)
  to authenticated;
