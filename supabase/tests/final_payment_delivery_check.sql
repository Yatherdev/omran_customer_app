-- فحص مسار «آخر دفعة ← التسليم» على داتا حقيقية، جوّه transaction واحد وبعدين rollback.
--
-- التشغيل:
--   psql "$DATABASE_URL" -f supabase/tests/final_payment_delivery_check.sql
--   psql "$DATABASE_URL" -f supabase/tests/final_payment_delivery_check.sql -v ord=OM-001164
--
-- مفيش أي كتابة دايمة: كل حاجة بترجع بـROLLBACK، والفحص بيطبع أعداد الصفوف
-- قبل وبعد عشان تتأكد إن مفيش أثر.
--
-- بيغطي:
--   ١. in_production + كل الالتزامات مدفوعة إلا الأخيرة → اعتماد الأخيرة:
--      الطلب بيتحرك ready_for_delivery + مهمة «سجّل التسليم».
--   ٢. contracted + نفس الحالة → مفيش قفز: مهمة «ابدأ التصنيع» والطلب زي ما هو.
--   ٣. اعتماد دفعة تسليم والطلب contracted → مرفوض برسالة المرحلة.
--   ٤. staff_record_delivery من in_production → مرفوض.
--   ٥. paid → paid → مرفوض.

\set ON_ERROR_STOP on
\if :{?ord}
\else
  \set ord OM-001164
\endif

begin;

\echo '=== قبل أي حاجة: أعداد الصفوف ==='
select
  (select count(*) from public.requests)               as requests,
  (select count(*) from public.order_payments)         as payments,
  (select count(*) from public.tasks)                  as tasks,
  (select count(*) from public.deliveries)             as deliveries,
  (select count(*) from public.request_status_history) as history;

-- موظف حقيقي نشط، عشان البوابات (is_staff / record_payment) تعدّي.
select sm.profile_id as staff_id
  from public.staff_members sm
 where sm.is_active
 limit 1 \gset

select set_config('request.jwt.claim.sub', :'staff_id', true)   as claim_sub,
       set_config('request.jwt.claims',
                  json_build_object('sub', :'staff_id',
                                    'role', 'authenticated')::text, true) as claim_json;

\echo '=== الموظف المستخدم في الفحص ==='
select :'staff_id' as staff_id, public.is_staff() as is_staff;

-- ---------------------------------------------------------------------------
-- الطلب المطلوب ودفعاته
-- ---------------------------------------------------------------------------
select r.id as req_id from public.requests r
 where r.order_number = :'ord' \gset

\echo '=== الطلب ==='
select r.order_number, r.status,
       (select count(*) from public.order_payments p where p.request_id = r.id) as payments,
       (select count(*) from public.deliveries d where d.request_id = r.id)     as deliveries
  from public.requests r where r.id = :'req_id';

\echo '=== الدفعات الأصلية ==='
select kind, amount_egp, state from public.order_payments
 where request_id = :'req_id' order by kind;

-- آخر التزام = delivery، وإلا balance، وإلا أي دفعة.
select p.id as final_pay_id, p.kind as final_kind
  from public.order_payments p
 where p.request_id = :'req_id'
 order by case p.kind when 'delivery' then 0 when 'balance' then 1 else 2 end,
          p.created_at desc
 limit 1 \gset

select set_config('chk.req', :'req_id', true),
       set_config('chk.pay', :'final_pay_id', true);

\echo '=== الدفعة الأخيرة ==='
select :'final_kind' as kind, :'final_pay_id' as payment_id;

-- ---------------------------------------------------------------------------
-- ١) in_production + كل الالتزامات مدفوعة إلا الأخيرة → اعتماد الأخيرة
-- ---------------------------------------------------------------------------
update public.order_payments set state = 'paid', paid_at = now()
 where request_id = :'req_id' and id <> :'final_pay_id';
update public.order_payments set state = 'due', paid_at = null
 where id = :'final_pay_id';
update public.requests set status = 'in_production' where id = :'req_id';

\echo '=== ١) قبل الاعتماد ==='
select r.status as request_status,
       (select state from public.order_payments where id = :'final_pay_id') as final_state
  from public.requests r where r.id = :'req_id';

-- لو الدفعة الأخيرة ليها إثبات، الفحص بيمشي على مسار التطبيق (اعتماد الإثبات).
-- غير كده بيمشي على مسار التحصيل المباشر.
select exists (
  select 1 from public.payment_proofs pf
   where pf.payment_id = :'final_pay_id'
) as has_proof \gset

do $$
declare
  v_pay uuid := current_setting('chk.pay')::uuid;
  v_proof uuid;
begin
  select id into v_proof from public.payment_proofs
   where payment_id = v_pay order by created_at desc limit 1;
  if v_proof is not null then
    update public.payment_proofs set state = 'under_review',
           reject_reason = null where id = v_proof;
    raise notice '١) بيمشي على مسار اعتماد الإثبات: %', v_proof;
    perform public.staff_review_payment_proof(v_proof, true, null);
  else
    raise notice '١) مفيش إثبات على الدفعة — مسار التحصيل المباشر';
    perform public.staff_set_payment_state(v_pay, 'paid', null);
  end if;
exception when others then
  raise notice '١) فشل اعتماد الأخيرة: %', sqlerrm;
end $$;

\echo '=== ١) بعد الاعتماد: الحالة والمهمة ==='
select r.status as request_status,
       (select state from public.order_payments where id = :'final_pay_id') as final_state,
       (select count(*) from public.tasks t
         where t.request_id = r.id and t.status = 'open'
           and t.type = 'final_payment_record_delivery') as delivery_task,
       (select count(*) from public.tasks t
         where t.request_id = r.id and t.status = 'open'
           and t.type = 'final_payment_start_production') as start_task,
       (select count(*) from public.tasks t
         where t.request_id = r.id and t.status = 'open'
           and t.type = 'final_payment_move_to_delivery') as manual_task
  from public.requests r where r.id = :'req_id';

-- ---------------------------------------------------------------------------
-- ٢) contracted + نفس الحالة → مفيش قفز
-- ---------------------------------------------------------------------------
update public.tasks set status = 'cancelled'
 where request_id = :'req_id' and status = 'open'
   and type in ('final_payment_record_delivery','final_payment_start_production',
                'final_payment_move_to_delivery');
update public.order_payments set state = 'due', paid_at = null
 where id = :'final_pay_id';
update public.requests set status = 'contracted' where id = :'req_id';

do $$
declare v_pay uuid := current_setting('chk.pay')::uuid;
begin
  perform public.staff_set_payment_state(v_pay, 'paid', null);
exception when others then
  raise notice '٢) فشل اعتماد الأخيرة (contracted): %', sqlerrm;
end $$;

\echo '=== ٢) بعد الاعتماد والطلب contracted ==='
select r.status as request_status,
       (select count(*) from public.tasks t
         where t.request_id = r.id and t.status = 'open'
           and t.type = 'final_payment_start_production') as start_task,
       (select count(*) from public.tasks t
         where t.request_id = r.id and t.status = 'open'
           and t.type = 'final_payment_record_delivery') as delivery_task
  from public.requests r where r.id = :'req_id';

-- ---------------------------------------------------------------------------
-- ٣) اعتماد دفعة تسليم والطلب contracted → مرفوض
-- ---------------------------------------------------------------------------
update public.order_payments set state = 'under_review', paid_at = null
 where id = :'final_pay_id';

do $$
declare v_pay uuid := current_setting('chk.pay')::uuid;
begin
  perform public.staff_set_payment_state(v_pay, 'paid', null);
  raise notice '٣) مشكلة: الاعتماد عدّى والطلب contracted!';
exception when others then
  raise notice '٣) اترفض صح: %', sqlerrm;
end $$;

-- ---------------------------------------------------------------------------
-- ٤) staff_record_delivery من in_production → مرفوض
-- ---------------------------------------------------------------------------
update public.requests set status = 'in_production' where id = :'req_id';

do $$
declare v_req uuid := current_setting('chk.req')::uuid;
begin
  perform public.staff_record_delivery(v_req, null, 12);
  raise notice '٤) مشكلة: التسليم اتسجل والطلب في الورشة!';
exception when others then
  raise notice '٤) اترفض صح: %', sqlerrm;
end $$;

-- ---------------------------------------------------------------------------
-- ٥) paid → paid → مرفوض
-- ---------------------------------------------------------------------------
update public.order_payments set state = 'paid', paid_at = now()
 where id = :'final_pay_id';

do $$
declare v_pay uuid := current_setting('chk.pay')::uuid;
begin
  perform public.staff_set_payment_state(v_pay, 'paid', null);
  raise notice '٥) مشكلة: paid → paid عدّى!';
exception when others then
  raise notice '٥) اترفض صح: %', sqlerrm;
end $$;

\echo '=== أعداد الصفوف قبل الـrollback ==='
select
  (select count(*) from public.requests)               as requests,
  (select count(*) from public.order_payments)         as payments,
  (select count(*) from public.tasks)                  as tasks,
  (select count(*) from public.deliveries)             as deliveries,
  (select count(*) from public.request_status_history) as history;

rollback;

\echo '=== بعد الـrollback (لازم يساوي «قبل أي حاجة») ==='
select
  (select count(*) from public.requests)               as requests,
  (select count(*) from public.order_payments)         as payments,
  (select count(*) from public.tasks)                  as tasks,
  (select count(*) from public.deliveries)             as deliveries,
  (select count(*) from public.request_status_history) as history;
