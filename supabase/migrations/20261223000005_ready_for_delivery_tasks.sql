-- الربط بين الدفع والتسليم: على المرحلة، مش على الدفعة.
--
-- ليه اتصمم كده (بدل 20261223000004 اللي كان بيحرّك الحالة من مسار الدفع):
--   * «جاهز للتسليم» بتوصل من التصنيع (سجل المرحلة)، مش من الفلوس.
--   * 20261223000004 كان بيستنى اعتماد دفعة التسليم عشان يحرّك الطلب
--     لـready_for_delivery، والاعتماد نفسه مستني الطلب يبقى ready_for_delivery
--     (شرط المرحلة) — قفل مغلق: الطلب عمره ما بيتحرك.
--   * القاعدة الصح: التصنيع بيحرّك الطلب، والدفعة بتتسجل بعده.
--
-- اللي هنا:
--   ١. _advance_after_final_payment — مفيش تحريك حالة خالص. اعتماد آخر دفعة
--      بيعمل مهمة «سجّل التسليم» وخلاص (والمقدم زي ما هو).
--   ٢. _on_request_ready_for_delivery — تريجر على requests: أول ما الطلب يوصل
--      ready_for_delivery من أي مسار، مهمة واحدة: «سجّل التسليم» لو الفلوس
--      كاملة، أو «حصّل المتبقي [المبلغ] ثم سجّل التسليم».
--   ٣. شرط المرحلة (_assert_payment_stage) و staff_record_delivery زي ما هم
--      في 20261223000004 — مفيش لمس.

-- ---------------------------------------------------------------------------
-- ١. بعد آخر دفعة: مهمة، من غير أي تغيير في حالة الطلب.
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

  if not exists (
    select 1 from public.order_payments where request_id = v_pay.request_id
  ) then
    return;
  end if;

  select count(*) into v_open
    from public.order_payments
   where request_id = v_pay.request_id
     and state <> 'paid';
  if v_open > 0 then
    return;
  end if;

  select status into v_status from public.requests where id = v_pay.request_id;
  if v_status is null then
    return;
  end if;

  if v_status = 'ready_for_delivery' then
    perform public._staff_task_once(
      'final_payment_record_delivery',
      'الدفعة الأخيرة اتأكدت — سجّل التسليم',
      v_pay.request_id, 'high', 24);
  else
    -- الفلوس كاملة والطلب لسه ما وصلش للتسليم: مفيش تحريك حالة من هنا،
    -- بس مهمة تفضل قدام الموظف لحد ما التصنيع يخلّص.
    perform public._staff_task_once(
      'final_payment_paid_not_ready',
      'الطلب مدفوع بالكامل — كمّل لحد التسليم',
      v_pay.request_id, 'normal', 72);
  end if;
end;
$$;
revoke all on function public._advance_after_final_payment(uuid)
  from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- ٢. أول ما الطلب يبقى «جاهز للتسليم»: مهمة واحدة، مبنية على المتبقي.
-- ---------------------------------------------------------------------------
create or replace function public._on_request_ready_for_delivery()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_open int;
  v_due numeric;
begin
  select count(*), coalesce(sum(p.amount_egp), 0)
    into v_open, v_due
    from public.order_payments p
   where p.request_id = new.id
     and p.state <> 'paid';

  if v_open = 0 then
    perform public._staff_task_once(
      'ready_for_delivery_deliver',
      'الطلب جاهز للتسليم والفلوس مكتملة — سجّل التسليم',
      new.id, 'high', 24);
  else
    perform public._staff_task_once(
      'ready_for_delivery_collect',
      'الطلب جاهز للتسليم — حصّل المتبقي '
        || to_char(round(v_due), 'FM999,999,999')
        || ' جنيه ثم سجّل التسليم',
      new.id, 'high', 24);
  end if;

  return null;
end;
$$;
revoke all on function public._on_request_ready_for_delivery()
  from public, anon, authenticated;

drop trigger if exists trg_ready_for_delivery_task on public.requests;
create trigger trg_ready_for_delivery_task
after update of status on public.requests
for each row
when (new.status = 'ready_for_delivery'
      and old.status is distinct from new.status)
execute function public._on_request_ready_for_delivery();
