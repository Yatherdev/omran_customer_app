-- ---------------------------------------------------------------------------
-- ٧. المدفوعات الجزئية: الموظف بيكتب المبلغ اللي اتقبض فعلًا.
--
--    order_payments.paid_egp = المقبوض على الدفعة (٠ لحد amount_egp).
--    الدفعة تفضل 'due' لحد ما paid_egp توصل amount_egp، وساعتها بس تبقى
--    'paid'. أي مسار قديم بيسجّل 'paid' مباشرة بياخد paid_egp = amount_egp
--    من التريجر، فمفيش دفعة مدفوعة برقم صفر.
--
--    إضافي بالكامل: عمود بقيمة افتراضية، وتريجر بيملاه، وأربع دوال بتتعاد
--    بنفس توقيعها (واحدة منهم بتاخد معامل اختياري جديد).
-- ---------------------------------------------------------------------------

alter table public.order_payments
  add column if not exists paid_egp numeric(12, 2) not null default 0;

alter table public.order_payments
  drop constraint if exists order_payments_paid_egp_check;
alter table public.order_payments
  add constraint order_payments_paid_egp_check
  check (paid_egp >= 0 and paid_egp <= amount_egp);

-- الدفعات المدفوعة قبل النهارده: المدفوع = المبلغ كله.
update public.order_payments
   set paid_egp = amount_egp
 where state = 'paid' and paid_egp = 0;

-- أي مسار بيسجّل 'paid' من غير ما يكتب paid_egp: التريجر بيكمّله.
create or replace function public._sync_paid_egp()
returns trigger
language plpgsql
as $$
begin
  if new.state = 'paid' and new.paid_egp < new.amount_egp then
    new.paid_egp := new.amount_egp;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_sync_paid_egp on public.order_payments;
create trigger trg_sync_paid_egp
before insert or update on public.order_payments
for each row execute function public._sync_paid_egp();

-- الدالة القديمة بتوقيع (uuid, text) لازم تتشال: زيادة معامل بتعمل overload
-- مش استبدال، والنسخة القديمة بتسجّل 'paid' على طول من غير فحص إثبات.
drop function if exists public.staff_mark_payment_paid(uuid, text);

-- تسجيل المقبوض: من غير مبلغ = الباقي كله، وبمبلغ = قسط.
create or replace function public.staff_mark_payment_paid(
  p_payment_id uuid,
  p_method text default null,
  p_amount numeric default null
) returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_pay public.order_payments;
  v_status public.request_status;
  v_left numeric;
  v_add numeric;
  v_paid numeric;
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

  v_left := v_pay.amount_egp - v_pay.paid_egp;
  if v_left <= 0 then
    raise exception 'already_paid: الدفعة دي متسجلة مدفوعة بالفعل.'
      using errcode = 'P0002';
  end if;
  v_add := coalesce(p_amount, v_left);
  if v_add <= 0 then
    raise exception 'bad_amount: المبلغ لازم يكون أكبر من صفر.'
      using errcode = '22023';
  end if;
  if v_add > v_left then
    raise exception 'amount_too_large: المبلغ أكبر من الباقي على الدفعة (%).', v_left
      using errcode = '22023';
  end if;

  -- تحويل من غير إثبات مابيتقفلش: الكاش في الورشة هو الوحيد اللي بيتسجل
  -- من غير صورة، لأنه مش تحويل أصلًا.
  if coalesce(v_pay.method, p_method) in ('vodafone_cash', 'instapay')
     and not exists (select 1 from public.payment_proofs pp
                      where pp.payment_id = v_pay.id) then
    raise exception 'proof_required: الدفعة دي تحويل — مفيش إثبات عليها، سجّلها بعد ما الإثبات يوصل.'
      using errcode = '22023';
  end if;

  v_paid := v_pay.paid_egp + v_add;

  update public.order_payments
     set paid_egp = v_paid,
         state = case when v_paid >= amount_egp then 'paid' else 'due' end,
         paid_at = coalesce(paid_at, now()),
         verified_by = auth.uid(),
         -- الطريقة بتتكتب أول مرة بس؛ بعد كده ممنوع تتغيّر بالاختيار.
         method = coalesce(method, p_method),
         reject_reason = null
   where id = p_payment_id
     and state in ('due', 'under_review', 'rejected')
   returning * into v_pay;
  if v_pay.id is null then
    raise exception 'payment not found or already paid'
      using errcode = 'P0002';
  end if;
  -- الطلب بيتقدّم لما الدفعة تخلص بالكامل، مش مع أول قسط.
  if v_pay.state = 'paid' then
    perform public._advance_after_final_payment(p_payment_id);
  end if;
end;
$$;
revoke all on function public.staff_mark_payment_paid(uuid, text, numeric)
  from public, anon;
grant execute on function public.staff_mark_payment_paid(uuid, text, numeric)
  to authenticated;



create or replace function public.get_order_payments(p_request_id uuid)
returns json
language plpgsql
security definer
set search_path = public
as $$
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
             'id', p.id,
             'kind', p.kind,
             'amount_egp', p.amount_egp,
             'paid_egp', p.paid_egp,
             'method', p.method,
             'percent', p.deposit_percent,
             'state', p.state,
             'reject_reason', p.reject_reason,
             'due_at', p.due_at,
             'paid_at', p.paid_at,
             'state_changed_at', p.state_changed_at,
             'due_now',
               p.state = 'due'
               and public.payment_stage_reached(p.kind, v_request.status::text)
           ) order by case p.kind
                        when 'deposit' then 1
                        when 'making' then 2
                        when 'delivery' then 3
                        else 4
                      end), '[]'::jsonb)
    from public.order_payments p
    where p.request_id = p_request_id
  );
end;
$$;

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
    select coalesce(sum(paid_egp), 0)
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

create or replace function public.get_my_finance()
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_rows jsonb;
  v_payments jsonb;
  v_contracted numeric := 0;
  v_paid numeric := 0;
  v_due numeric := 0;
  v_due_count int := 0;
begin
  if v_uid is null then
    raise exception 'not_signed_in';
  end if;

  select coalesce(jsonb_agg(row_json order by sort_key desc), '[]'::jsonb)
    into v_rows
    from (
      select jsonb_build_object(
               'request_id', r.id,
               'order_number', coalesce(r.order_number, ''),
               'status', r.status::text,
               'title_ar', coalesce(cat.name_ar, 'طلب'),
               'rooms_count', coalesce(rm.n, 0),
               'total_egp', coalesce(t.total_egp, 0),
               'paid_egp', coalesce(pay.paid_egp, 0),
               'remaining_egp',
                 greatest(coalesce(t.total_egp, 0) - coalesce(pay.paid_egp, 0), 0),
               'due_now_egp', coalesce(pay.due_egp, 0),
               'due_now_count', coalesce(pay.due_n, 0),
               'next_due_kind', pay.next_kind
             ) as row_json,
             r.updated_at as sort_key
        from public.requests r
        left join public.categories cat on cat.id = r.category_id
        left join (
          select rr2.id as request_id,
                 coalesce(ct.total_egp, qt.total_egp, 0) as total_egp
            from public.requests rr2
            left join public.order_contracts ct on ct.request_id = rr2.id
            left join (
              select qq.request_id, sum(coalesce(v.total, 0)) as total_egp
                from public.quotes qq
                join public.quote_versions v on v.id = qq.current_version_id
               where v.status in ('sent', 'accepted')
               group by qq.request_id
            ) qt on qt.request_id = rr2.id
        ) t on t.request_id = r.id
        left join (
          select rr2.request_id, count(*) as n
            from public.request_rooms rr2 group by rr2.request_id
        ) rm on rm.request_id = r.id
        left join (
          select op.request_id,
                 coalesce(sum(op.paid_egp), 0)
                   as paid_egp,
                 coalesce(sum(op.amount_egp) filter (
                   where op.state = 'due'
                     and public.payment_stage_reached(
                           op.kind, rr.status::text)), 0) as due_egp,
                 count(*) filter (
                   where op.state = 'due'
                     and public.payment_stage_reached(
                           op.kind, rr.status::text)) as due_n,
                 (array_agg(op.kind order by case op.kind
                    when 'deposit' then 1 when 'making' then 2
                    when 'delivery' then 3 else 4 end)
                  filter (where op.state = 'due'
                    and public.payment_stage_reached(
                          op.kind, rr.status::text)))[1] as next_kind
            from public.order_payments op
            join public.requests rr on rr.id = op.request_id
           where rr.customer_id = v_uid
           group by op.request_id
        ) pay on pay.request_id = r.id
       where r.customer_id = v_uid
         and r.draft = false
         and r.status not in ('cancelled', 'rejected')
    ) s;

  -- آخر ٢٠ دفعة مدفوعة، للقايمة تحت. receipt_no بييجي من payment_receipts.
  select coalesce(jsonb_agg(jsonb_build_object(
           'payment_id', op.id,
           'request_id', op.request_id,
           'order_number', coalesce(r.order_number, ''),
           'kind', op.kind,
           'amount_egp', op.amount_egp,
           'paid_at', op.paid_at,
           'has_receipt', pr.id is not null,
           'receipt_no', pr.receipt_no
         ) order by op.paid_at desc), '[]'::jsonb)
    into v_payments
    from public.order_payments op
    join public.requests r on r.id = op.request_id
    left join public.payment_receipts pr on pr.payment_id = op.id
   where r.customer_id = v_uid
     and op.state = 'paid'
   limit 20;

  select coalesce(sum((e ->> 'total_egp')::numeric), 0),
         coalesce(sum((e ->> 'paid_egp')::numeric), 0),
         coalesce(sum((e ->> 'due_now_egp')::numeric), 0),
         coalesce(sum((e ->> 'due_now_count')::int), 0)
    into v_contracted, v_paid, v_due, v_due_count
    from jsonb_array_elements(v_rows) e;

  return jsonb_build_object(
    'totals', jsonb_build_object(
      'contracted_egp', v_contracted,
      'paid_egp', v_paid,
      'remaining_egp', greatest(v_contracted - v_paid, 0),
      'due_now_egp', v_due,
      'due_now_count', v_due_count,
      'payments_count', (
        select count(*) from public.order_payments op
          join public.requests r2 on r2.id = op.request_id
         where r2.customer_id = v_uid and op.state = 'paid'),
      'receipts_count', (
        select count(*) from public.order_payments op
          join public.requests r2 on r2.id = op.request_id
          join public.payment_receipts pr on pr.payment_id = op.id
         where r2.customer_id = v_uid and op.state = 'paid')
    ),
    'requests', v_rows,
    'recent_payments', v_payments
  );
end $$;

create or replace function public.get_payment_receipt(p_payment_id uuid)
returns json
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_uid uuid := auth.uid();
  v_pay public.order_payments;
  v_rec public.payment_receipts;
  v_req public.requests;
  v_prof public.profiles;
  v_total numeric := 0;
  v_paid numeric := 0;
  v_cutoff timestamptz;
begin
  if v_uid is null then raise exception 'not_signed_in'; end if;

  select * into v_pay from public.order_payments where id = p_payment_id;
  if not found then raise exception 'not_found'; end if;

  select * into v_req from public.requests where id = v_pay.request_id;
  if v_req.customer_id <> v_uid and not public.is_staff() then
    raise exception 'not_owner';
  end if;

  select * into v_rec from public.payment_receipts where payment_id = p_payment_id;
  if not found then raise exception 'receipt_not_issued'; end if;

  select * into v_prof from public.profiles where id = v_req.customer_id;

  select coalesce(c.total_egp, 0) into v_total
    from public.order_contracts c where c.request_id = v_req.id;
  if v_total = 0 then
    select coalesce(sum(v.total), 0) into v_total
      from public.quotes q
      join public.quote_versions v on v.id = q.current_version_id
     where q.request_id = v_req.id;
  end if;

  v_cutoff := coalesce(v_rec.paid_at, v_rec.issued_at, now());

  select coalesce(sum(case when coalesce(paid_at, created_at) <= v_cutoff
                           then paid_egp else 0 end), 0)
    into v_paid
    from public.order_payments where request_id = v_req.id;

  return jsonb_build_object(
    'receipt_no', v_rec.receipt_no,
    'issued_at', v_rec.issued_at,
    'paid_at', v_rec.paid_at,
    'amount_egp', v_rec.amount_egp,
    'method', v_rec.method,
    'kind', v_pay.kind,
    'order_number', coalesce(v_req.order_number, ''),
    'customer_name', coalesce(v_prof.full_name, ''),
    'customer_phone', coalesce(v_prof.phone, ''),
    'order_total_egp', v_total,
    'order_paid_egp', v_paid,
    'order_remaining_egp', greatest(v_total - v_paid, 0),
    'company', jsonb_build_object(
      'name', coalesce(nullif(public._config_text('workshop_name_ar'), ''),
                      'عمران للأثاث والتصنيع'),
      'address', coalesce(public._config_text('payment_workshop_address_ar'), ''),
      'phone', coalesce(public._config_text('payment_support_whatsapp'), '')
    )
  );
end $function$;
