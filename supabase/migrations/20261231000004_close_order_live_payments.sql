-- إغلاق الطلب كان بيقرا من جدول public.payments اللي اتشال من زمان ومش موجود،
-- فكل محاولة إغلاق كانت بترمي relation does not exist. الفلوس المدفوعة
-- مكانها الحقيقي public.order_payments وحالتها state = 'paid' — وهو نفس
-- اللي التطبيق بيحسب منه المدفوع في كل الشاشات.

create or replace function public.staff_close_order(p_request_id uuid)
returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_req public.requests;
  v_total numeric := 0;
  v_paid numeric := 0;
  v_balance numeric := 0;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  if not public.has_permission('close_order') then
    raise exception 'forbidden_permission';
  end if;

  select * into v_req from public.requests where id = p_request_id;
  if not found then raise exception 'not_found'; end if;
  if v_req.status = 'closed' then raise exception 'already_closed'; end if;
  if v_req.status <> 'delivered' then raise exception 'not_delivered'; end if;

  -- الإجمالي: العقد لو موجود (هو الملزم)، وإلا العرض المعتمد.
  select coalesce(
           (select oc.total_egp::numeric from public.order_contracts oc
             where oc.request_id = p_request_id),
           (select qv.total
              from public.quotes q
              join public.quote_versions qv on qv.id = q.current_version_id
             where q.request_id = p_request_id),
           0
         )
    into v_total;

  -- المدفوع من الدفعات الحقيقية (order_payments)، مش من جدول اتشال.
  select coalesce(sum(op.amount_egp), 0)
    into v_paid
    from public.order_payments op
   where op.request_id = p_request_id
     and op.state = 'paid';

  v_balance := v_total - v_paid;
  if v_balance > 0.5 then raise exception 'balance_open'; end if;

  if exists (
    select 1 from public.complaints c
     where c.customer_id = v_req.customer_id
       and c.status in ('open', 'in_progress')
       and (
         c.order_number = v_req.order_number
         or (v_req.order_number is null and c.order_number is null)
       )
  ) then
    raise exception 'complaint_open';
  end if;

  perform public._transition_request_status(
    p_request_id, 'closed', 'إغلاق الطلب بعد التسليم');
end;
$function$;
