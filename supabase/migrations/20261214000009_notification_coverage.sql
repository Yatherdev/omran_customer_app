-- Migration: every meaningful action on an order leaves an in-app notification.
-- No push, no FCM — the customer's notifications screen is the channel.

-- ---------------------------------------------------------------------------
-- 1. Delivery recorded -> customer.
-- ---------------------------------------------------------------------------
create or replace function public._notify_customer_delivery()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  perform public._notify(new.customer_id, 'delivery_recorded',
    jsonb_build_object(
      'request_id', new.request_id,
      'title_ar', 'تم تسجيل تسليم طلبك',
      'body_ar', 'أكد الاستلام وقيّم المنتج من صفحة الطلب.'));
  return new;
end;
$$;
drop trigger if exists trg_notify_customer_delivery on public.deliveries;
create trigger trg_notify_customer_delivery
  after insert on public.deliveries
  for each row execute function public._notify_customer_delivery();

-- ---------------------------------------------------------------------------
-- 2. Refund recorded -> customer.
-- ---------------------------------------------------------------------------
create or replace function public._notify_customer_refund()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_req uuid;
  v_cust uuid;
begin
  select p.request_id into v_req
    from public.order_payments p where p.id = new.payment_id;
  if v_req is null then return new; end if;
  v_cust := public._request_customer(v_req);
  if v_cust is null then return new; end if;
  perform public._notify(v_cust, 'refund_recorded',
    jsonb_build_object(
      'request_id', v_req,
      'title_ar', 'تم استرداد مبلغ',
      'body_ar', 'اترد ' || new.amount_egp::text || ' ج.م — ' || new.reason));
  return new;
end;
$$;
drop trigger if exists trg_notify_customer_refund on public.order_refunds;
create trigger trg_notify_customer_refund
  after insert on public.order_refunds
  for each row execute function public._notify_customer_refund();

-- ---------------------------------------------------------------------------
-- 3. Warranty registered -> customer.
-- ---------------------------------------------------------------------------
create or replace function public._notify_customer_warranty()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  perform public._notify(new.customer_id, 'warranty_added',
    jsonb_build_object(
      'title_ar', 'الضمان اتسجل',
      'body_ar', coalesce(new.product_name, 'طلبك') || ' — ساري لحد ' ||
                coalesce(new.expires_at::text, '')));
  return new;
end;
$$;
drop trigger if exists trg_notify_customer_warranty on public.warranties;
create trigger trg_notify_customer_warranty
  after insert on public.warranties
  for each row execute function public._notify_customer_warranty();

-- ---------------------------------------------------------------------------
-- 4. Customer cancelled the order -> the assigned employee.
-- ---------------------------------------------------------------------------
create or replace function public._notify_staff_cancelled()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.status = 'cancelled' and old.status is distinct from 'cancelled' then
    perform public._notify_request_staff(new.id, 'request_cancelled',
      'العميل لغى الطلب', 'راجع السبب واقفل الملف.');
  end if;
  return new;
end;
$$;
drop trigger if exists trg_notify_staff_cancelled on public.requests;
create trigger trg_notify_staff_cancelled
  after update of status on public.requests
  for each row execute function public._notify_staff_cancelled();

-- ---------------------------------------------------------------------------
-- 5. Customer answered a change request -> the assigned employee.
-- ---------------------------------------------------------------------------
create or replace function public._notify_staff_change_answered()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.state in ('accepted', 'declined') and old.state = 'pending' then
    perform public._notify_request_staff(new.request_id, 'change_answered',
      'رد العميل على التعديل',
      case when new.state = 'accepted' then 'وافق على التعديل.'
           else 'رفض التعديل.' end);
  end if;
  return new;
end;
$$;
drop trigger if exists trg_notify_staff_change_answered on public.order_change_requests;
create trigger trg_notify_staff_change_answered
  after update on public.order_change_requests
  for each row execute function public._notify_staff_change_answered();
