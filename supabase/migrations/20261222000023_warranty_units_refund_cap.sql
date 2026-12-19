-- ضمان الوحدات + سقف الاسترداد: القواعد اللي كانت في الدارت بقت في القاعدة.
--
-- ١) ضمان الوحدات
--    order_warranties فيها room_id، وفهرس فريد لكل (طلب، وحدة) موجود من
--    ميجريشن قديمة. الناقص إن التحقق من المدى (٦–٦٠ شهر) كان جوه
--    staff_set_warranty بس — أي كتابة مباشرة على الجدول بتعدّيه، وends_on
--    ممكن يتخزّن غلط أو ما يتحددش أصلًا.
--    الميجريشن بتضيف تريجر: مدى ٦–٦٠، ends_on محسوب من starts_on،
--    customer_id من الطلب لو مش متحدد (ضمان من غير صاحب يبقى مش موجود في
--    شاشة العميل).
--
-- ٢) سقف الاسترداد
--    مفيش أي قيد على order_refunds: أي حد عنده management/owner كان يقدر
--    يسجّل استرداد أكبر من الدفعة نفسها، أو على دفعة لسه ما اتحصلتش.
--    التريجر: المبلغ > صفر، الدفعة لازم تكون paid، ومجموع الاستردادات على
--    الدفعة ما يعديش مبلغها.

-- ١) ضمان الوحدات ----------------------------------------------------------

-- صف واحد لكل (طلب، وحدة) مضمون أصلًا بالفهرس الفريد
-- order_warranties_request_room_uniq اللي موجود من ميجريشن قديمة، فمفيش
-- فهرس تاني هنا.

create or replace function public.guard_order_warranty()
returns trigger
language plpgsql
security definer
set search_path = public
as $function$
declare
  v_months integer;
begin
  v_months := coalesce(
    new.months,
    (select r.warranty_months from public.requests r where r.id = new.request_id),
    (select oc.warranty_months from public.order_contracts oc
      where oc.request_id = new.request_id)
  );
  if v_months is null then
    raise exception 'warranty_months_required' using errcode = '22023';
  end if;
  if v_months < 6 or v_months > 60 then
    raise exception 'warranty_months_out_of_range' using errcode = '22023';
  end if;

  new.months := v_months;
  new.starts_on := coalesce(new.starts_on, current_date);
  -- ends_on محسوب دايمًا من starts_on + months: مفيش صف بيتخزّن بتاريخ نهاية
  -- مش مطابق لمدته.
  new.ends_on := (new.starts_on + make_interval(months => v_months))::date;

  new.title_ar := coalesce(
    nullif(btrim(coalesce(new.title_ar, '')), ''),
    (select nullif(btrim(c.name_ar), '')
       from public.request_rooms rr
       join public.categories c on c.id = rr.category_id
      where rr.id = new.room_id),
    'وحدة'
  );

  new.customer_id := coalesce(
    new.customer_id,
    (select r.customer_id from public.requests r where r.id = new.request_id)
  );

  return new;
end;
$function$;

drop trigger if exists order_warranties_guard on public.order_warranties;
create trigger order_warranties_guard
  before insert or update on public.order_warranties
  for each row execute function public.guard_order_warranty();

-- ٢) سقف الاسترداد ---------------------------------------------------------

create or replace function public.guard_order_refund()
returns trigger
language plpgsql
security definer
set search_path = public
as $function$
declare
  v_payment public.order_payments;
  v_used numeric;
begin
  if new.amount_egp is null or new.amount_egp <= 0 then
    raise exception 'refund_amount_invalid' using errcode = '22023';
  end if;

  select * into v_payment from public.order_payments where id = new.payment_id;
  if not found then
    raise exception 'payment_not_found' using errcode = 'P0002';
  end if;
  if v_payment.state <> 'paid' then
    raise exception 'refund_requires_paid_payment' using errcode = '22023';
  end if;

  select coalesce(sum(r.amount_egp), 0) into v_used
    from public.order_refunds r
   where r.payment_id = new.payment_id
     and (tg_op = 'INSERT' or r.id <> new.id);

  if v_used + new.amount_egp > v_payment.amount_egp then
    raise exception 'refund_exceeds_payment' using errcode = '22023';
  end if;

  return new;
end;
$function$;

drop trigger if exists order_refunds_guard on public.order_refunds;
create trigger order_refunds_guard
  before insert or update on public.order_refunds
  for each row execute function public.guard_order_refund();

-- التريجرات مش بتتنادى من التطبيق، ومش محتاجة EXECUTE لـanon.
revoke execute on function public.guard_order_warranty() from public, anon;
revoke execute on function public.guard_order_refund() from public, anon;
