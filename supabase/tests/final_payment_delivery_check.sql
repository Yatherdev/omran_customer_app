-- فحص مسار «آخر دفعة ← التسليم» على داتا حقيقية، جوّه transaction واحد وبعدين rollback.
--
-- التشغيل:
--   psql "$DATABASE_URL" -f supabase/tests/final_payment_delivery_check.sql
--   psql "$DATABASE_URL" -f supabase/tests/final_payment_delivery_check.sql -v ord=OM-001164
--
-- مفيش أي كتابة دايمة: كل حاجة بترجع بـROLLBACK، والفحص بيطبع أعداد الصفوف
-- قبل وبعد عشان تتأكد إن مفيش أثر.
--
-- التصميم اللي بيفحصه (20261223000005): التصنيع هو اللي بيحرّك الطلب
-- لـ«جاهز للتسليم»، والدفعة بتتسجل بعده. الدفع عمره ما بيحرّك الحالة.
--
-- السيناريوهات:
--   ١. الطلب جاهز للتسليم + الدفعة الأخيرة due → تتعتمد ✓، الحالة تفضل
--      ready_for_delivery، ومهمة «سجّل التسليم» تتعمل ✓.
--   ٢. الطلب في التصنيع + الدفعة الأخيرة due → تترفض ✓، ومفيش أي مهمة تتعمل.
--   ٣. تحويل طلب لـ«جاهز للتسليم» وفيه فلوس متبقية → مهمة «حصّل المتبقي
--      [المبلغ] ثم سجّل التسليم» ✓ والمبلغ في العنوان صح.
--   ٤. تحويل طلب لـ«جاهز للتسليم» والفلوس كاملة → مهمة «سجّل التسليم» ✓.
--   ٥. staff_record_delivery من in_production → مرفوض ✓.
--   ٦. paid → paid → مرفوض ✓.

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

-- تنظيف بين السيناريوهات: قفل المهام اللي فحصناها.
create or replace function pg_temp.reset_tasks() returns void
language sql as $$
  update public.tasks set status = 'cancelled'
   where status = 'open'
     and type in ('final_payment_record_delivery',
                  'final_payment_paid_not_ready',
                  'ready_for_delivery_deliver',
                  'ready_for_delivery_collect');
$$;

-- ---------------------------------------------------------------------------
-- ١) جاهز للتسليم + الدفعة الأخيرة due → تتعتمد، الحالة تفضل زي ما هي، مهمة التسليم
-- ---------------------------------------------------------------------------
select pg_temp.reset_tasks();
update public.order_payments set state = 'paid', paid_at = now()
 where request_id = :'req_id' and id <> :'final_pay_id';
update public.order_payments set state = 'due', paid_at = null
 where id = :'final_pay_id';
update public.requests set status = 'ready_for_delivery' where id = :'req_id';
select pg_temp.reset_tasks();

\echo '=== ١) قبل الاعتماد ==='
select r.status as request_status,
       (select state from public.order_payments where id = :'final_pay_id') as final_state
  from public.requests r where r.id = :'req_id';

do $$
declare v_pay uuid := current_setting('chk.pay')::uuid;
begin
  perform public.staff_set_payment_state(v_pay, 'paid', null);
  raise notice '١) الاعتماد عدّى';
exception when others then
  raise notice '١) مشكلة: الاعتماد اترفض: %', sqlerrm;
end $$;

\echo '=== ١) بعد الاعتماد: الحالة والمهمة (المتوقع: الحالة زي ما هي + مهمة التسليم = ١) ==='
select r.status as request_status,
       (select state from public.order_payments where id = :'final_pay_id') as final_state,
       (select count(*) from public.tasks t
         where t.request_id = r.id and t.status = 'open'
           and t.type = 'final_payment_record_delivery') as delivery_task
  from public.requests r where r.id = :'req_id';

-- ---------------------------------------------------------------------------
-- ٢) الطلب في التصنيع + الدفعة الأخيرة due → مرفوضة، ومفيش مهمة
-- ---------------------------------------------------------------------------
select pg_temp.reset_tasks();
update public.order_payments set state = 'due', paid_at = null
 where id = :'final_pay_id';
update public.requests set status = 'in_production' where id = :'req_id';

do $$
declare v_pay uuid := current_setting('chk.pay')::uuid;
begin
  perform public.staff_set_payment_state(v_pay, 'paid', null);
  raise notice '٢) مشكلة: الاعتماد عدّى والطلب في التصنيع!';
exception when others then
  raise notice '٢) اترفض صح: %', sqlerrm;
end $$;

\echo '=== ٢) بعد المحاولة (المتوقع: الدفعة due + صفر مهام + الحالة in_production) ==='
select r.status as request_status,
       (select state from public.order_payments where id = :'final_pay_id') as final_state,
       (select count(*) from public.tasks t
         where t.request_id = r.id and t.status = 'open'
           and t.type in ('final_payment_record_delivery',
                          'final_payment_paid_not_ready',
                          'ready_for_delivery_deliver',
                          'ready_for_delivery_collect')) as open_tasks
  from public.requests r where r.id = :'req_id';

-- ---------------------------------------------------------------------------
-- ٣) تحويل لـ«جاهز للتسليم» وفيه متبقي → مهمة تحصيل بالمبلغ الصح
-- ---------------------------------------------------------------------------
select pg_temp.reset_tasks();
update public.order_payments set state = 'paid', paid_at = now()
 where request_id = :'req_id' and id <> :'final_pay_id';
update public.order_payments set state = 'due', paid_at = null
 where id = :'final_pay_id';
update public.requests set status = 'in_production' where id = :'req_id';

select coalesce(sum(p.amount_egp), 0) as due_amount
  from public.order_payments p
 where p.request_id = :'req_id' and p.state <> 'paid' \gset

update public.requests set status = 'ready_for_delivery' where id = :'req_id';

\echo '=== ٣) المهمة اللي اتعملت (المتوقع: واحدة، تحصيل، وفيها المبلغ) ==='
select t.type, t.title, t.priority
  from public.tasks t
 where t.request_id = :'req_id' and t.status = 'open'
   and t.type in ('ready_for_delivery_deliver', 'ready_for_delivery_collect');

do $$
declare
  v_req uuid := current_setting('chk.req')::uuid;
  v_due numeric := :'due_amount';
  v_title text;
begin
  select title into v_title from public.tasks
   where request_id = v_req and status = 'open'
     and type = 'ready_for_delivery_collect'
   order by created_at desc limit 1;
  if v_title is null then
    raise notice '٣) مشكلة: مفيش مهمة تحصيل';
  elsif position(to_char(round(v_due), 'FM999,999,999') in v_title) > 0 then
    raise notice '٣) صح: المبلغ % ظاهر في عنوان المهمة', round(v_due);
  else
    raise notice '٣) مشكلة: المبلغ % مش في العنوان: %', round(v_due), v_title;
  end if;
end $$;

-- ---------------------------------------------------------------------------
-- ٤) تحويل لـ«جاهز للتسليم» والفلوس كاملة → مهمة تسليم
-- ---------------------------------------------------------------------------
select pg_temp.reset_tasks();
update public.order_payments set state = 'paid', paid_at = now()
 where request_id = :'req_id';
update public.requests set status = 'in_production' where id = :'req_id';
update public.requests set status = 'ready_for_delivery' where id = :'req_id';

\echo '=== ٤) المهمة اللي اتعملت (المتوقع: تسليم، من غير تحصيل) ==='
select t.type, t.title
  from public.tasks t
 where t.request_id = :'req_id' and t.status = 'open'
   and t.type in ('ready_for_delivery_deliver', 'ready_for_delivery_collect');

-- ---------------------------------------------------------------------------
-- ٥) staff_record_delivery من in_production → مرفوض
-- ---------------------------------------------------------------------------
update public.requests set status = 'in_production' where id = :'req_id';

do $$
declare v_req uuid := current_setting('chk.req')::uuid;
begin
  perform public.staff_record_delivery(v_req, null, 12);
  raise notice '٥) مشكلة: التسليم اتسجل والطلب في الورشة!';
exception when others then
  raise notice '٥) اترفض صح: %', sqlerrm;
end $$;

-- ---------------------------------------------------------------------------
-- ٦) paid → paid → مرفوض
-- ---------------------------------------------------------------------------
do $$
declare v_pay uuid := current_setting('chk.pay')::uuid;
begin
  perform public.staff_set_payment_state(v_pay, 'paid', null);
  raise notice '٦) مشكلة: paid → paid عدّى!';
exception when others then
  raise notice '٦) اترفض صح: %', sqlerrm;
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
