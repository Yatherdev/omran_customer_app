-- ---------------------------------------------------------------------------
-- dir-glass screens data layer: حسابي المالي + ضماناتي + إيصال الدفع.
--
-- ١. get_my_finance(): one read for the whole finance page, extended with
--    payments_count / receipts_count in totals and receipt_no per recent
--    payment (from payment_receipts).
-- ٢. order_warranties: one warranty row per room, written by
--    staff_record_delivery; staff_set_warranty edits it; get_my_warranties
--    returns it with a server-computed days counter.
-- ٣. payment_receipts: auto-issued by trigger when an order_payments row
--    becomes 'paid'; get_payment_receipt returns the full receipt in one call.
-- ---------------------------------------------------------------------------

create index if not exists order_payments_request_idx
  on public.order_payments (request_id);

-- ١. RPC الصفحة المالية: كل حاجة في نداء واحد، مفيش حساب في الواجهة.
create or replace function public.get_my_finance()
returns json
language plpgsql
security definer
set search_path = public
as $$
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
   limit 20;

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
end $$;

revoke all on function public.get_my_finance() from public, anon;
grant execute on function public.get_my_finance() to authenticated;

-- ٢. ضمان لكل قسم.
create table if not exists public.order_warranties (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.requests (id) on delete cascade,
  customer_id uuid not null references public.profiles (id) on delete cascade,
  room_id uuid references public.request_rooms (id) on delete set null,
  title_ar text not null,
  months int not null check (months between 1 and 120),
  starts_on date not null,
  ends_on date not null,
  source text not null default 'delivery'
    check (source in ('delivery', 'manual')),
  note_ar text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ضمان واحد لكل قسم في الطلب. الصفوف اللي مش مربوطة بأوضة (room_id null)
-- بتتميز بمفتاح ثابت عشان ما يتكررش.
create unique index if not exists order_warranties_request_room_uniq
  on public.order_warranties (
    request_id,
    coalesce(room_id, '00000000-0000-0000-0000-000000000000'::uuid)
  );

create index if not exists order_warranties_customer_idx
  on public.order_warranties (customer_id);

alter table public.order_warranties enable row level security;

create policy order_warranties_select_own on public.order_warranties
  for select to authenticated
  using (customer_id = auth.uid());

create policy order_warranties_staff on public.order_warranties
  for all to authenticated
  using (public.is_staff())
  with check (public.is_staff());

-- تسجيل التسليم: نفس السلوك القديم + صف ضمان لكل أوضة.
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
  v_months int;
  v_start date := current_date;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  select * into v_req from public.requests where id = p_request_id;
  if not found then raise exception 'not_found'; end if;
  if exists (select 1 from public.deliveries where request_id = p_request_id) then
    raise exception 'already_recorded';
  end if;

  v_months := coalesce(
    p_warranty_months,
    (select warranty_months from public.order_contracts
      where request_id = p_request_id),
    nullif(public._config_text('contract_warranty_months'), '')::int,
    12
  );

  insert into public.deliveries
    (request_id, customer_id, signature_path, warranty_months,
     warranty_start, warranty_end)
  values (
    p_request_id, v_req.customer_id, p_signature_path, v_months,
    v_start, (v_start + make_interval(months => v_months))::date
  )
  returning id into v_id;

  insert into public.order_warranties
    (request_id, customer_id, room_id, title_ar, months, starts_on, ends_on, source)
  select p_request_id,
         v_req.customer_id,
         rr.id,
         coalesce(nullif(btrim(c.name_ar), ''), 'قسم'),
         v_months,
         v_start,
         (v_start + make_interval(months => v_months))::date,
         'delivery'
    from public.request_rooms rr
    left join public.categories c on c.id = rr.category_id
   where rr.request_id = p_request_id
     and not exists (
       select 1 from public.order_warranties w
        where w.request_id = p_request_id
          and coalesce(w.room_id, '00000000-0000-0000-0000-000000000000'::uuid)
              = coalesce(rr.id, '00000000-0000-0000-0000-000000000000'::uuid)
     );

  -- طلب قديم من غير أوض: صف واحد باسم الطلب.
  if not exists (select 1 from public.order_warranties where request_id = p_request_id) then
    select string_agg(qi.title, ' + ' order by qi.sort) into v_product
      from public.quotes q
      join public.quote_versions v on v.id = q.current_version_id
      join public.quote_items qi on qi.version_id = v.id
     where q.request_id = p_request_id;
    insert into public.order_warranties
      (request_id, customer_id, room_id, title_ar, months, starts_on, ends_on, source)
    values (
      p_request_id, v_req.customer_id, null,
      coalesce(v_product, 'طلب مخصص'), v_months, v_start,
      (v_start + make_interval(months => v_months))::date, 'delivery'
    );
  end if;

  -- الصف القديم في warranties بيفضل زي ما هو للتوافق مع أي تقرير قديم.
  insert into public.warranties
    (customer_id, product_name, order_ref, purchased_at, expires_at)
  values (
    v_req.customer_id,
    coalesce((select string_agg(title_ar, ' + ') from public.order_warranties
               where request_id = p_request_id), 'طلب مخصص'),
    v_req.order_number,
    v_start,
    (v_start + make_interval(months => v_months))::date
  );

  select status into v_status from public.requests
   where id = p_request_id for update;
  if v_status = 'ready_for_delivery' then
    perform public.transition_request_status(p_request_id, 'delivered', 'تسليم');
  end if;

  return v_id;
end;
$$;
revoke all on function public.staff_record_delivery(uuid, text, int) from public, anon;
grant execute on function public.staff_record_delivery(uuid, text, int) to authenticated;

-- الستاف يعدّل ضمان قسم واحد (مدة أو تاريخ بداية).
create or replace function public.staff_set_warranty(
  p_warranty_id uuid,
  p_months int default null,
  p_starts_on date default null,
  p_note_ar text default null
) returns public.order_warranties
language plpgsql
security definer
set search_path = public
as $$
declare
  v public.order_warranties;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  select * into v from public.order_warranties where id = p_warranty_id for update;
  if not found then raise exception 'not_found'; end if;

  v.months := coalesce(p_months, v.months);
  v.starts_on := coalesce(p_starts_on, v.starts_on);
  v.ends_on := (v.starts_on + make_interval(months => v.months))::date;
  v.note_ar := coalesce(p_note_ar, v.note_ar);

  update public.order_warranties
     set months = v.months,
         starts_on = v.starts_on,
         ends_on = v.ends_on,
         note_ar = v.note_ar,
         updated_at = now()
   where id = p_warranty_id
  returning * into v;

  return v;
end;
$$;
revoke all on function public.staff_set_warranty(uuid, int, date, text) from public, anon;
grant execute on function public.staff_set_warranty(uuid, int, date, text) to authenticated;

-- ضمانات العميل بعداد الأيام — نداء واحد.
create or replace function public.get_my_warranties()
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then raise exception 'not_signed_in'; end if;

  return (
    select coalesce(jsonb_agg(jsonb_build_object(
             'id', w.id,
             'request_id', w.request_id,
             'order_number', coalesce(r.order_number, ''),
             'title_ar', w.title_ar,
             'months', w.months,
             'starts_on', w.starts_on,
             'ends_on', w.ends_on,
             'days_left', (w.ends_on - current_date),
             'state', case
               when w.starts_on > current_date then 'pending'
               when w.ends_on < current_date then 'expired'
               else 'active'
             end,
             'note_ar', w.note_ar
           ) order by (w.ends_on - current_date) desc, w.title_ar), '[]'::jsonb)
      from public.order_warranties w
      join public.requests r on r.id = w.request_id
     where w.customer_id = v_uid
  );
end $$;
revoke all on function public.get_my_warranties() from public, anon;
grant execute on function public.get_my_warranties() to authenticated;

-- ٣. ترقيم الإيصالات: رقم متسلسل مش بيتكرر ومش بيتحسب في الواجهة.
create sequence if not exists public.payment_receipt_seq start 1001;

create table if not exists public.payment_receipts (
  id uuid primary key default gen_random_uuid(),
  payment_id uuid not null unique
    references public.order_payments (id) on delete cascade,
  request_id uuid not null references public.requests (id) on delete cascade,
  customer_id uuid not null references public.profiles (id) on delete cascade,
  receipt_no text not null unique,
  amount_egp numeric(12, 2) not null,
  method text,
  paid_at timestamptz not null,
  issued_at timestamptz not null default now(),
  note_ar text
);

create index if not exists payment_receipts_customer_idx
  on public.payment_receipts (customer_id);

alter table public.payment_receipts enable row level security;

create policy payment_receipts_select_own on public.payment_receipts
  for select to authenticated
  using (customer_id = auth.uid());

create policy payment_receipts_staff on public.payment_receipts
  for all to authenticated
  using (public.is_staff())
  with check (public.is_staff());

-- الإيصال بيتولد لوحده أول ما الدفعة تبقى paid.
create or replace function public._issue_payment_receipt()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.requests;
begin
  if new.state <> 'paid' then
    return new;
  end if;
  if exists (select 1 from public.payment_receipts where payment_id = new.id) then
    return new;
  end if;

  select * into v_req from public.requests where id = new.request_id;

  insert into public.payment_receipts
    (payment_id, request_id, customer_id, receipt_no, amount_egp, method, paid_at)
  values (
    new.id,
    new.request_id,
    v_req.customer_id,
    'RC-' || lpad(nextval('public.payment_receipt_seq')::text, 5, '0'),
    new.amount_egp,
    new.method,
    coalesce(new.paid_at, now())
  );

  return new;
end;
$$;

drop trigger if exists trg_issue_payment_receipt on public.order_payments;
create trigger trg_issue_payment_receipt
after insert or update of state on public.order_payments
for each row execute function public._issue_payment_receipt();

-- الإيصال كامل في نداء واحد.
create or replace function public.get_payment_receipt(p_payment_id uuid)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_pay public.order_payments;
  v_rec public.payment_receipts;
  v_req public.requests;
  v_prof public.profiles;
  v_total numeric := 0;
  v_paid numeric := 0;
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

  select coalesce(sum(amount_egp) filter (where state = 'paid'), 0) into v_paid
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
end $$;

revoke all on function public.get_payment_receipt(uuid) from public, anon;
grant execute on function public.get_payment_receipt(uuid) to authenticated;
