-- ---------------------------------------------------------------------------
-- اختبارات قاعدة البيانات للدفعات التلاتة.
--
-- بتتشغل على داتابيز فاضية أو محلية (مش على الإنتاج):
--   supabase db reset
--   psql "$(supabase status -o env | grep DB_URL | cut -d= -f2- | tr -d '\"')" \
--        -f supabase/tests/payments.sql
--
-- أو أي psql على داتابيز فيها الميجريشنز. كل حاجة جوه transaction وبتترجع
-- في الآخر (rollback)، فمفيش أي بيانات بتتسيب.
-- ---------------------------------------------------------------------------
\set ON_ERROR_STOP on
\pset pager off

begin;

-- ---------------------------------------------------------------------------
-- 1. بيانات الاختبار: عميل، موظف بصلاحية record_payment، طلب، عرض بنسب ٤٠/٣٠/٣٠
-- ---------------------------------------------------------------------------
insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_user_meta_data, created_at, updated_at
) values
  ('11111111-1111-1111-1111-111111111111',
   '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
   'pay-test-customer@example.invalid', '', now(),
   '{"kind":"customer"}'::jsonb, now(), now()),
  ('22222222-2222-2222-2222-222222222222',
   '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
   'pay-test-staff@example.invalid', '', now(),
   '{"kind":"staff"}'::jsonb, now(), now())
on conflict (id) do nothing;

insert into public.staff_members (profile_id, employee_code)
values ('22222222-2222-2222-2222-222222222222', 'TEST-1')
on conflict (profile_id) do nothing;

insert into public.staff_roles (staff_id, role)
values ('22222222-2222-2222-2222-222222222222', 'owner')
on conflict do nothing;

insert into public.requests (id, customer_id, status, submitted_at)
values ('33333333-3333-3333-3333-333333333333',
        '11111111-1111-1111-1111-111111111111', 'quoted', now())
on conflict (id) do nothing;

insert into public.quotes (id, request_id)
values ('44444444-4444-4444-4444-444444444444',
        '33333333-3333-3333-3333-333333333333')
on conflict (id) do nothing;

insert into public.quote_versions (
  id, quote_id, version_no, status, total, valid_until, offer_number,
  pay_first_percent, pay_making_percent, pay_delivery_percent
) values (
  '55555555-5555-5555-5555-555555555555',
  '44444444-4444-4444-4444-444444444444', 1, 'sent', 48200,
  current_date + 5, 'OM-TEST-1', 40, 30, 30
)
on conflict (id) do nothing;

update public.quotes
   set current_version_id = '55555555-5555-5555-5555-555555555555'
 where id = '44444444-4444-4444-4444-444444444444';

-- ---------------------------------------------------------------------------
-- 2. التقسيم التلاتي: ١٠٠ بيعدي، مش ١٠٠ بيترفض، والتلاتة فاضيين بيعدي.
-- ---------------------------------------------------------------------------
do $$
begin
  -- مجموع مش ١٠٠ لازم يترفض.
  begin
    insert into public.quote_versions (
      quote_id, version_no, status, total,
      pay_first_percent, pay_making_percent, pay_delivery_percent
    ) values (
      '44444444-4444-4444-4444-444444444444', 90, 'draft', 100, 40, 40, 10
    );
    raise exception 'FAIL: نسخة بمجموع نسب ٩٠ اتقبلت';
  exception when check_violation then
    null; -- المتوقع
  end;

  -- ناقص نسبة واحدة لازم يترفض.
  begin
    insert into public.quote_versions (
      quote_id, version_no, status, total,
      pay_first_percent, pay_making_percent
    ) values (
      '44444444-4444-4444-4444-444444444444', 91, 'draft', 100, 40, 60
    );
    raise exception 'FAIL: نسخة بنسبتين بس اتقبلت';
  exception when check_violation then
    null; -- المتوقع
  end;

  -- التلاتة فاضيين = صفوف قديمة، لازم يعدي.
  insert into public.quote_versions (quote_id, version_no, status, total)
  values ('44444444-4444-4444-4444-444444444444', 92, 'draft', 100);
end $$;

-- ---------------------------------------------------------------------------
-- 2b. مرحلة نسبتها ٠٪ بتترفض في submit_order برسالة واضحة
--     (مش بتتخطى، ومش بتسيب دفعة أولى ناقصة).
-- ---------------------------------------------------------------------------
insert into public.quote_versions (
  id, quote_id, version_no, status, total, valid_until, offer_number,
  pay_first_percent, pay_making_percent, pay_delivery_percent
) values (
  '55555555-5555-5555-5555-555555555556',
  '44444444-4444-4444-4444-444444444444', 2, 'sent', 48200,
  current_date + 5, 'OM-TEST-2', 0, 50, 50
);
update public.quotes
   set current_version_id = '55555555-5555-5555-5555-555555555556'
 where id = '44444444-4444-4444-4444-444444444444';

select set_config('request.jwt.claim.sub',
                  '11111111-1111-1111-1111-111111111111', true);
select set_config('request.jwt.claims',
                  '{"sub":"11111111-1111-1111-1111-111111111111"}', true);
set local role authenticated;

do $$
declare
  v_blocked boolean := false;
begin
  begin
    perform public.submit_order(
      '55555555-5555-5555-5555-555555555556', 'instapay', true);
  exception when others then
    if sqlerrm like '%pay_split_zero_stage%' then
      v_blocked := true;
    else
      raise exception 'FAIL: submit_order رفض بسبب تاني: %', sqlerrm;
    end if;
  end;
  if not v_blocked then
    raise exception 'FAIL: submit_order قبل تقسيم فيه مرحلة ٠٪';
  end if;
end $$;

reset role;

-- نرجّع العرض الصحيح ونمسح النسخة الزيادة.
update public.quotes
   set current_version_id = '55555555-5555-5555-5555-555555555555'
 where id = '44444444-4444-4444-4444-444444444444';
delete from public.quote_versions
 where id = '55555555-5555-5555-5555-555555555556';

-- ---------------------------------------------------------------------------
-- 3. payment_stage_reached: القاعدة الوحيدة لاستحقاق الدفعة.
-- ---------------------------------------------------------------------------
do $$
declare
  r record;
  got boolean;
begin
  for r in
    select * from (values
      ('deposit',  'awaiting_contract',   true),
      ('deposit',  'contracted',          true),
      ('deposit',  'cancelled',           true),
      ('making',   'awaiting_contract',   false),
      ('making',   'contracted',          true),
      ('making',   'in_production',       true),
      ('making',   'ready_for_delivery',  true),
      ('making',   'delivered',           true),
      ('delivery', 'contracted',          false),
      ('delivery', 'in_production',       false),
      ('delivery', 'ready_for_delivery',  true),
      ('delivery', 'delivered',           true),
      ('balance',  'in_production',       false),
      ('balance',  'ready_for_delivery',  true)
    ) as t(kind, status, expected)
  loop
    got := public.payment_stage_reached(r.kind, r.status);
    if got <> r.expected then
      raise exception 'FAIL: payment_stage_reached(%, %) = %, المتوقع %',
        r.kind, r.status, got, r.expected;
    end if;
  end loop;
end $$;

-- ---------------------------------------------------------------------------
-- 4. submit_order بيسجّل تلات صفوف بالمبالغ الصح.
-- ---------------------------------------------------------------------------
select set_config('request.jwt.claim.sub',
                  '11111111-1111-1111-1111-111111111111', true);
select set_config('request.jwt.claims',
                  '{"sub":"11111111-1111-1111-1111-111111111111"}', true);
set local role authenticated;

select public.submit_order(
  '55555555-5555-5555-5555-555555555555', 'instapay', true);

reset role;

do $$
declare
  v_count int;
  v_deposit numeric;
  v_making numeric;
  v_delivery numeric;
  v_method text;
begin
  select count(*) into v_count
    from public.order_payments
   where request_id = '33333333-3333-3333-3333-333333333333';
  if v_count <> 3 then
    raise exception 'FAIL: submit_order عمل % صفوف بدل ٣', v_count;
  end if;

  select amount_egp, method into v_deposit, v_method
    from public.order_payments
   where request_id = '33333333-3333-3333-3333-333333333333'
     and kind = 'deposit';
  select amount_egp into v_making
    from public.order_payments
   where request_id = '33333333-3333-3333-3333-333333333333'
     and kind = 'making';
  select amount_egp into v_delivery
    from public.order_payments
   where request_id = '33333333-3333-3333-3333-333333333333'
     and kind = 'delivery';

  if v_deposit <> 19280 or v_making <> 14460 or v_delivery <> 14460 then
    raise exception 'FAIL: المبالغ غلط: % / % / %',
      v_deposit, v_making, v_delivery;
  end if;
  if v_deposit + v_making + v_delivery <> 48200 then
    raise exception 'FAIL: مجموع الدفعات مش إجمالي العرض';
  end if;
  if v_method <> 'instapay' then
    raise exception 'FAIL: طريقة الدفع مش متسجلة على الدفعة الأولى';
  end if;
end $$;

-- ---------------------------------------------------------------------------
-- 5. الاستحقاق: الدفعة الأولى بس مستحقة، والباقي مسجل ومش مستحق.
-- ---------------------------------------------------------------------------
do $$
declare
  v jsonb;
  v_due int;
begin
  v := public.get_order_payments('33333333-3333-3333-3333-333333333333')::jsonb;
  if jsonb_array_length(v) <> 3 then
    raise exception 'FAIL: get_order_payments رجّع % صفوف', jsonb_array_length(v);
  end if;

  select count(*) into v_due
    from jsonb_array_elements(v) e
   where (e ->> 'due_now')::boolean;
  if v_due <> 1 then
    raise exception 'FAIL: عدد الدفعات المستحقة % بدل ١', v_due;
  end if;

  if (select e ->> 'kind' from jsonb_array_elements(v) e
       where (e ->> 'due_now')::boolean) <> 'deposit' then
    raise exception 'FAIL: الدفعة المستحقة مش الدفعة الأولى';
  end if;
end $$;

-- ---------------------------------------------------------------------------
-- 6. الدفعة المستحقة بتظهر في «طلباتي» وفي الطلب.
-- ---------------------------------------------------------------------------
do $$
declare
  v jsonb;
begin
  v := public.my_due_payments()::jsonb;
  if jsonb_array_length(v) <> 1 then
    raise exception 'FAIL: my_due_payments رجّع % طلبات بدل ١', jsonb_array_length(v);
  end if;
  if (v -> 0 ->> 'request_id') <> '33333333-3333-3333-3333-333333333333' then
    raise exception 'FAIL: my_due_payments رجّع طلب تاني';
  end if;
  if (v -> 0 ->> 'total_egp')::numeric <> 19280 then
    raise exception 'FAIL: إجمالي المستحق في طلباتي مش ١٩٢٨٠';
  end if;
end $$;

-- ---------------------------------------------------------------------------
-- 7. الإثبات: بيربط بالدفعة الصح، والاعتماد بيحوّلها مدفوعة.
-- ---------------------------------------------------------------------------
select set_config('request.jwt.claim.sub',
                  '11111111-1111-1111-1111-111111111111', true);
select set_config('request.jwt.claims',
                  '{"sub":"11111111-1111-1111-1111-111111111111"}', true);
set local role authenticated;

select public.submit_payment_proof(
  (select id from public.order_payments
    where request_id = '33333333-3333-3333-3333-333333333333'
      and kind = 'deposit'),
  '11111111-1111-1111-1111-111111111111/33333333-3333-3333-3333-333333333333/deposit.jpg',
  'TRX-TEST-1'
);

reset role;

do $$
declare
  v_state text;
  v_proof uuid;
begin
  select state into v_state from public.order_payments
   where request_id = '33333333-3333-3333-3333-333333333333'
     and kind = 'deposit';
  if v_state <> 'under_review' then
    raise exception 'FAIL: حالة الدفعة بعد رفع الإثبات % بدل under_review', v_state;
  end if;

  -- الإثبات مربوط بالدفعة الصح.
  select id into v_proof from public.payment_proofs
   where payment_id = (select id from public.order_payments
                        where request_id = '33333333-3333-3333-3333-333333333333'
                          and kind = 'deposit');
  if v_proof is null then
    raise exception 'FAIL: الإثبات مش مربوط بالدفعة';
  end if;
end $$;

-- الستاف بيعتمد.
select set_config('request.jwt.claim.sub',
                  '22222222-2222-2222-2222-222222222222', true);
select set_config('request.jwt.claims',
                  '{"sub":"22222222-2222-2222-2222-222222222222"}', true);
set local role authenticated;

select public.verify_payment_proof(
  (select id from public.payment_proofs
    where payment_id = (select id from public.order_payments
                         where request_id = '33333333-3333-3333-3333-333333333333'
                           and kind = 'deposit')),
  true, null);

reset role;

do $$
declare
  v_state text;
  v_reason text;
begin
  select state into v_state from public.order_payments
   where request_id = '33333333-3333-3333-3333-333333333333'
     and kind = 'deposit';
  if v_state <> 'paid' then
    raise exception 'FAIL: الاعتماد مسابش الدفعة % بدل paid', v_state;
  end if;

  -- الرفض بيرجّع السبب على الدفعة.
  perform public.staff_set_payment_state(
    (select id from public.order_payments
      where request_id = '33333333-3333-3333-3333-333333333333'
        and kind = 'making'),
    'rejected', 'الصورة مش واضحة');

  select state, reject_reason into v_state, v_reason
    from public.order_payments
   where request_id = '33333333-3333-3333-3333-333333333333'
     and kind = 'making';
  if v_state <> 'rejected' or v_reason <> 'الصورة مش واضحة' then
    raise exception 'FAIL: الرفض مسابش حالة/سبب صح: % / %', v_state, v_reason;
  end if;
end $$;

-- ---------------------------------------------------------------------------
-- 8. لما الطلب يوصل التصنيع: دفعة التصنيع بتبقى مستحقة وإشعارها بيتولد.
--    (بنرجّع حالة دفعة التصنيع لـdue مباشرة عشان نعزل الـtrigger عن أي إشعار
--    اتبعت قبل كده.)
-- ---------------------------------------------------------------------------
update public.order_payments
   set state = 'due', reject_reason = null
 where request_id = '33333333-3333-3333-3333-333333333333'
   and kind = 'making';

delete from public.notifications
 where user_id = '11111111-1111-1111-1111-111111111111';

select public.allow_status_change('test: to in_production');
update public.requests
   set status = 'in_production'
 where id = '33333333-3333-3333-3333-333333333333';

do $$
declare
  v_due int;
  v_notif int;
begin
  select count(*) into v_due
    from public.order_payments p
    join public.requests r on r.id = p.request_id
   where p.request_id = '33333333-3333-3333-3333-333333333333'
     and p.state = 'due'
     and public.payment_stage_reached(p.kind, r.status::text);
  if v_due <> 1 then
    raise exception 'FAIL: بعد التصنيع فيه % دفعة مستحقة بدل ١', v_due;
  end if;

  select count(*) into v_notif
    from public.notifications
   where user_id = '11111111-1111-1111-1111-111111111111'
     and type = 'payment_due'
     and (payload ->> 'kind') = 'making';
  if v_notif <> 1 then
    raise exception 'FAIL: إشعارات payment_due للتصنيع % بدل ١', v_notif;
  end if;
end $$;

-- ---------------------------------------------------------------------------
-- 9. العقد بيرجّع التلات دفعات.
-- ---------------------------------------------------------------------------
insert into public.order_contracts (
  request_id, quote_version_id, contract_number, total_egp, deposit_egp,
  balance_egp, product_line_ar, lead_days, delivery_date, warranty_months,
  replacement_days
) values (
  '33333333-3333-3333-3333-333333333333',
  '55555555-5555-5555-5555-555555555555', 'CT-TEST-1', 48200, 19280,
  28920, 'دولاب + تسريحة', 21, current_date + 21, 12, 14
);

select set_config('request.jwt.claim.sub',
                  '11111111-1111-1111-1111-111111111111', true);
select set_config('request.jwt.claims',
                  '{"sub":"11111111-1111-1111-1111-111111111111"}', true);
set local role authenticated;

do $$
declare
  v jsonb;
  v_payments jsonb;
begin
  v := public.get_order_contract('33333333-3333-3333-3333-333333333333')::jsonb;
  v_payments := v -> 'contract' -> 'payments';
  if v_payments is null or jsonb_typeof(v_payments) <> 'array' then
    raise exception 'FAIL: العقد مابيرجّعش مصفوفة payments';
  end if;
  if jsonb_array_length(v_payments) <> 3 then
    raise exception 'FAIL: العقد بيرجّع % دفعات بدل ٣', jsonb_array_length(v_payments);
  end if;
  -- الحقول القديمة لسه موجودة (مفيش حاجة قديمة اتكسرت).
  if (v -> 'contract' ->> 'deposit_egp') is null
     or (v -> 'contract' ->> 'balance_egp') is null then
    raise exception 'FAIL: deposit_egp / balance_egp اختفوا من العقد';
  end if;
  -- والترتيب: الأولى ثم التصنيع ثم التسليم.
  if (v_payments -> 0 ->> 'kind') <> 'deposit'
     or (v_payments -> 1 ->> 'kind') <> 'making'
     or (v_payments -> 2 ->> 'kind') <> 'delivery' then
    raise exception 'FAIL: ترتيب الدفعات في العقد غلط';
  end if;
end $$;


-- ---------------------------------------------------------------------------
-- ٤. المدفوعات الجزئية: المقبوض، الباقي، سقف الدفعة، والإثبات على التحويل.
-- ---------------------------------------------------------------------------
-- إعداد (بدور المالك، لأن RLS بيمنع أي كتابة مباشرة على order_payments).
update public.order_payments set method = 'instapay'
 where request_id = '33333333-3333-3333-3333-333333333333' and kind = 'deposit';

select set_config('request.jwt.claim.sub',
                  '22222222-2222-2222-2222-222222222222', true);
select set_config('request.jwt.claims',
                  '{"sub":"22222222-2222-2222-2222-222222222222"}', true);
set local role authenticated;

do $$
declare
  v_pay public.order_payments;
  v_failed boolean := false;
begin
  select * into v_pay from public.order_payments
   where request_id = '33333333-3333-3333-3333-333333333333' and kind = 'deposit';

  -- تحويل من غير إثبات: ممنوع يتقفل.
  begin
    perform public.staff_mark_payment_paid(v_pay.id, 'instapay', 100);
  exception when others then
    v_failed := true;
  end;
  if not v_failed then
    raise exception 'FAIL: تحويل من غير إثبات اتسجل';
  end if;
end $$;

reset role;
update public.order_payments set method = 'cash_at_workshop'
 where request_id = '33333333-3333-3333-3333-333333333333' and kind = 'deposit';
set local role authenticated;

do $$
declare
  v_pay public.order_payments;
  v_id uuid;
  v_part numeric;
  v_failed boolean;
begin
  select * into v_pay from public.order_payments
   where request_id = '33333333-3333-3333-3333-333333333333' and kind = 'deposit';
  v_id := v_pay.id;
  v_part := round(v_pay.amount_egp / 2, 2);

  -- قسط أول: الدفعة تفضل مستحقة بالباقي.
  perform public.staff_mark_payment_paid(v_id, 'cash_at_workshop', v_part);
  select * into v_pay from public.order_payments where id = v_id;
  if v_pay.state <> 'due' then
    raise exception 'FAIL: الدفعة الجزئية قفلت (state=%)', v_pay.state;
  end if;
  if v_pay.paid_egp <> v_part then
    raise exception 'FAIL: المقبوض % بدل %', v_pay.paid_egp, v_part;
  end if;

  -- زيادة على الباقي: مرفوضة.
  v_failed := false;
  begin
    perform public.staff_mark_payment_paid(v_id, 'cash_at_workshop',
                                           v_pay.amount_egp);
  exception when others then
    v_failed := true;
  end;
  if not v_failed then
    raise exception 'FAIL: مبلغ أكبر من الباقي اتقبل';
  end if;

  -- تاني قسط: يقفلها.
  perform public.staff_mark_payment_paid(v_id, 'cash_at_workshop',
                                         v_pay.amount_egp - v_part);
  select * into v_pay from public.order_payments where id = v_id;
  if v_pay.state <> 'paid' then
    raise exception 'FAIL: الدفعة مقفلتش بعد آخر قسط (state=%)', v_pay.state;
  end if;
  if v_pay.paid_egp <> v_pay.amount_egp then
    raise exception 'FAIL: المقبوض % والمطلوب %', v_pay.paid_egp, v_pay.amount_egp;
  end if;
end $$;

-- العميل: المدفوع في رحلة الطلب جاي من paid_egp.
reset role;
select set_config('request.jwt.claim.sub',
                  '11111111-1111-1111-1111-111111111111', true);
select set_config('request.jwt.claims',
                  '{"sub":"11111111-1111-1111-1111-111111111111"}', true);
set local role authenticated;

do $$
declare
  v jsonb;
  v_paid numeric;
  v_should numeric;
begin
  v := public.get_order_journey('33333333-3333-3333-3333-333333333333')::jsonb;
  v_paid := coalesce((v -> 'cost' ->> 'paid_egp')::numeric, -1);
  select coalesce(sum(paid_egp), 0) into v_should
    from public.order_payments
   where request_id = '33333333-3333-3333-3333-333333333333';
  if v_paid <> v_should then
    raise exception 'FAIL: رحلة الطلب بتقول مدفوع % والداتابيز %',
      v_paid, v_should;
  end if;
end $$;

reset role;

rollback;

\echo 'كل اختبارات الدفعات عدّت.'
