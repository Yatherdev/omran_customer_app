-- Migration: recording a delivery creates the customer's warranty and closes
-- the delivery step on the order.

create or replace function public.staff_record_delivery(
  p_request_id uuid,
  p_signature_path text default null,
  p_warranty_months int default null
) returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.requests;
  v_id uuid;
  v_status public.request_status;
  v_product text;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  select * into v_req from public.requests where id = p_request_id;
  if not found then raise exception 'not_found'; end if;
  if exists (select 1 from public.deliveries where request_id = p_request_id) then
    raise exception 'already_recorded';
  end if;

  insert into public.deliveries
    (request_id, customer_id, signature_path, warranty_months,
     warranty_start, warranty_end)
  values (
    p_request_id, v_req.customer_id, p_signature_path, p_warranty_months,
    case when p_warranty_months is not null then current_date end,
    case when p_warranty_months is not null
         then (current_date + make_interval(months => p_warranty_months))::date end
  )
  returning id into v_id;

  -- ضمان العميل: بيظهر في شاشة «ضماناتي».
  if p_warranty_months is not null then
    select string_agg(qi.title, ' + ' order by qi.sort)
      into v_product
      from public.quotes q
      join public.quote_versions v on v.id = q.current_version_id
      join public.quote_items qi on qi.version_id = v.id
     where q.request_id = p_request_id;

    insert into public.warranties
      (customer_id, product_name, order_ref, purchased_at, expires_at)
    values (
      v_req.customer_id,
      coalesce(v_product, 'طلب مخصص'),
      v_req.order_number,
      current_date,
      (current_date + make_interval(months => p_warranty_months))::date
    );
  end if;

  -- التسليم بينقل الطلب لـ delivered لو الماكينة بتسمح.
  select status into v_status from public.requests
   where id = p_request_id for update;
  if v_status = 'ready_for_delivery' then
    perform public.transition_request_status(
      p_request_id, 'delivered', 'تسليم');
  end if;

  return v_id;
end;
$$;
revoke all on function public.staff_record_delivery(uuid, text, int)
  from public, anon;
grant execute on function public.staff_record_delivery(uuid, text, int)
  to authenticated;
