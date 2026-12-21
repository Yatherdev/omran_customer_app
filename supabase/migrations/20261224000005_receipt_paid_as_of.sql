-- الإيصال لازم يكون صورة للحظة إصداره، مش حالة الطلب النهاردة.
-- كان المدفوع والمتبقي بيتحسبوا من كل الدفعات الحالية، فإيصال قديم
-- كان بيوري متبقي النهاردة جنب مبلغه هو. بقوا بيتحسبوا لحد وقت الدفع.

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

  select coalesce(sum(amount_egp) filter (
           where state = 'paid'
             and coalesce(paid_at, created_at) <= v_cutoff), 0)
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
