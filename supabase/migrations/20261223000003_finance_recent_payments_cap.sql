-- كل الإيصالات: سقف كبير بدل ٢٠، مش سقف وظيفي.
CREATE OR REPLACE FUNCTION public.get_my_finance()
 RETURNS json
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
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
                 coalesce(sum(op.amount_egp) filter (where op.state = 'paid'), 0)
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
   limit 200;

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
end $function$
