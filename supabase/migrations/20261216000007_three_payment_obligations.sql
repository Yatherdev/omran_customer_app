-- ---------------------------------------------------------------------------
-- The three payment stages as real obligations, with a live state.
--
-- Decision (Ahmed): the customer pays three stages — at approval, at
-- manufacturing time, at delivery. Each stage is a row in order_payments with
-- its own state, and the app shows it the moment the order reaches that stage.
--
-- Nothing is computed in the UI: the stage a payment belongs to, whether it is
-- due now, and what it costs all come from here.
-- ---------------------------------------------------------------------------

-- 1. Three kinds. 'balance' stays for rows created before this migration.
alter table public.order_payments
  drop constraint if exists order_payments_kind_check;
alter table public.order_payments
  add constraint order_payments_kind_check
  check (kind in ('deposit', 'making', 'delivery', 'balance'));

-- 2. One row per kind per quote version. A revised offer gets its own three.
do $$
declare
  v_name text;
begin
  select conname into v_name
  from pg_constraint
  where conrelid = 'public.order_payments'::regclass
    and contype = 'u'
    and pg_get_constraintdef(oid) like '%(request_id, kind)%';
  if v_name is not null then
    execute format(
      'alter table public.order_payments drop constraint %I', v_name);
  end if;
end $$;

create unique index if not exists order_payments_request_version_kind_uniq
  on public.order_payments (request_id, quote_version_id, kind);

-- 3. Who changed a payment and when. The app shows the customer the reason
--    when a proof is rejected, and the staff the trail.
alter table public.order_payments
  add column if not exists state_changed_at timestamptz,
  add column if not exists state_changed_by uuid references public.profiles (id),
  add column if not exists due_at date;

comment on column public.order_payments.state_changed_at is
  'آخر تغيير في حالة الدفعة.';
comment on column public.order_payments.due_at is
  'تاريخ استحقاق الدفعة، بيتحسب من مرحلة الطلب.';

create or replace function public._stamp_payment_state()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.state is distinct from old.state then
    new.state_changed_at := now();
    new.state_changed_by := auth.uid();
  end if;
  return new;
end $$;

drop trigger if exists trg_stamp_payment_state on public.order_payments;
create trigger trg_stamp_payment_state
  before update on public.order_payments
  for each row execute function public._stamp_payment_state();

-- 4. Delivery payment: the old trigger invented one payment for everything
--    left over. With the split recorded there is nothing to invent — the three
--    rows already exist. It only fills the gap for orders created before the
--    split existed.
create or replace function public._create_balance_on_delivery()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_total numeric;
  v_paid numeric;
  v_balance numeric;
  v_method text;
begin
  if new.status = 'delivered' and old.status is distinct from 'delivered' then
    -- A split order already carries its delivery row: leave it alone.
    if exists (
      select 1 from public.order_payments
      where request_id = new.id and kind in ('delivery', 'balance')
    ) then
      return new;
    end if;

    select coalesce(sum(amount_egp), 0) into v_paid
      from public.order_payments
      where request_id = new.id and state = 'paid';

    select coalesce(v.total, 0) into v_total
      from public.quote_versions v
      join public.quotes q on q.id = v.quote_id
      join public.requests r on r.id = q.request_id
     where r.id = new.id and v.id = q.current_version_id;

    v_balance := v_total - v_paid;
    if v_balance > 0 then
      select method into v_method from public.order_payments
       where request_id = new.id order by created_at limit 1;
      insert into public.order_payments
        (request_id, kind, amount_egp, method, state)
      values (new.id, 'balance', v_balance, v_method, 'due');
    end if;
  end if;
  return new;
end $$;

-- 5. Stage rules, in one place. A payment is due when the order reached its
--    stage; the app never decides this.
create or replace function public.payment_stage_reached(
  p_kind text,
  p_status text
)
returns boolean
language sql
immutable
as $$
  select case p_kind
    when 'deposit' then true
    when 'making' then p_status in ('contracted', 'in_production',
                                    'ready_for_delivery', 'delivered',
                                    'completed')
    when 'delivery' then p_status in ('ready_for_delivery', 'delivered',
                                      'completed')
    when 'balance' then p_status in ('ready_for_delivery', 'delivered',
                                     'completed')
    else false
  end;
$$;

-- 6. The customer's payments for one request: amount, percent, state, reason.
create or replace function public.get_order_payments(p_request_id uuid)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_request public.requests;
begin
  select * into v_request from public.requests where id = p_request_id;
  if not found then
    raise exception 'not_found';
  end if;
  if v_request.customer_id <> auth.uid() and not public.is_staff() then
    raise exception 'not_owner';
  end if;

  return (
    select coalesce(jsonb_agg(jsonb_build_object(
             'id', p.id,
             'kind', p.kind,
             'amount_egp', p.amount_egp,
             'percent', p.deposit_percent,
             'state', p.state,
             'reject_reason', p.reject_reason,
             'due_at', p.due_at,
             'paid_at', p.paid_at,
             'state_changed_at', p.state_changed_at,
             'due_now',
               p.state = 'due'
               and public.payment_stage_reached(p.kind, v_request.status::text)
           ) order by case p.kind
                        when 'deposit' then 1
                        when 'making' then 2
                        when 'delivery' then 3
                        else 4
                      end), '[]'::jsonb)
    from public.order_payments p
    where p.request_id = p_request_id
  );
end;
$$;

revoke all on function public.get_order_payments(uuid) from public, anon;
grant execute on function public.get_order_payments(uuid) to authenticated;

-- 7. Every request that has a payment due now — one call for the list screen.
create or replace function public.my_due_payments()
returns json
language plpgsql
security definer
set search_path = public
as $$
begin
  return (
    select coalesce(jsonb_agg(jsonb_build_object(
             'request_id', d.request_id,
             'count', d.n,
             'total_egp', d.total
           )), '[]'::jsonb)
    from (
      select p.request_id, count(*) as n, sum(p.amount_egp) as total
      from public.order_payments p
      join public.requests r on r.id = p.request_id
      where r.customer_id = auth.uid()
        and p.state = 'due'
        and public.payment_stage_reached(p.kind, r.status::text)
      group by p.request_id
    ) d
  );
end;
$$;

revoke all on function public.my_due_payments() from public, anon;
grant execute on function public.my_due_payments() to authenticated;

-- 8. A notification the moment a payment becomes due. Fires on the status
--    change that reaches the stage, and once per payment.
create or replace function public._notify_due_payment()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_pay public.order_payments;
begin
  if new.status is distinct from old.status then
    for v_pay in
      select * from public.order_payments
      where request_id = new.id and state = 'due'
    loop
      if public.payment_stage_reached(v_pay.kind, new.status::text)
         and not public.payment_stage_reached(v_pay.kind, old.status::text)
         and not exists (
           select 1 from public.notifications n
           where n.user_id = new.customer_id
             and n.type = 'payment_due'
             and (n.payload ->> 'payment_id') = v_pay.id::text
         )
      then
        insert into public.notifications (user_id, type, payload)
        values (
          new.customer_id,
          'payment_due',
          jsonb_build_object(
            'request_id', new.id,
            'payment_id', v_pay.id,
            'kind', v_pay.kind,
            'amount_egp', v_pay.amount_egp,
            'title_ar', 'دفعة مستحقة على طلبك',
            'body_ar', 'فيه دفعة مستحقة على طلبك، افتح الطلب عشان تشوفها.'
          )
        );
      end if;
    end loop;
  end if;
  return new;
end $$;

drop trigger if exists trg_notify_due_payment on public.requests;
create trigger trg_notify_due_payment
  after update of status on public.requests
  for each row execute function public._notify_due_payment();

-- 9. Staff records a collection and confirms/rejects a proof — one entry point
--    per stage, with the state trail kept.
create or replace function public.staff_set_payment_state(
  p_payment_id uuid,
  p_state text,
  p_reason text default null
)
returns public.order_payments
language plpgsql
security definer
set search_path = public
as $$
declare
  v_pay public.order_payments;
  v_request public.requests;
begin
  if not (public.is_staff() and public.has_permission('record_payment')) then
    raise exception 'forbidden';
  end if;
  if p_state not in ('due', 'under_review', 'paid', 'rejected', 'cancelled') then
    raise exception 'bad_state';
  end if;

  select * into v_pay from public.order_payments where id = p_payment_id
    for update;
  if not found then
    raise exception 'not_found';
  end if;
  select * into v_request from public.requests where id = v_pay.request_id;

  update public.order_payments
     set state = p_state,
         reject_reason = case when p_state = 'rejected' then p_reason else null end,
         paid_at = case when p_state = 'paid' then now() else paid_at end
   where id = p_payment_id
  returning * into v_pay;

  insert into public.notifications (user_id, type, payload)
  values (
    v_request.customer_id,
    'payment_' || p_state,
    jsonb_build_object(
      'request_id', v_pay.request_id,
      'payment_id', v_pay.id,
      'kind', v_pay.kind,
      'amount_egp', v_pay.amount_egp,
      'reason', coalesce(p_reason, ''),
      'title_ar', case p_state
                    when 'paid' then 'اتأكدت دفعتك'
                    when 'rejected' then 'إثبات الدفع محتاج مراجعة'
                    else 'تحديث على دفعتك'
                  end,
      'body_ar', case p_state
                   when 'paid' then 'شكرًا، اتأكدت الدفعة والطلب ماشي.'
                   when 'rejected' then coalesce(p_reason, 'ارفع إثبات الدفع تاني.')
                   else 'فيه تحديث على حالة الدفعة.'
                 end
    )
  );

  return v_pay;
end;
$$;

revoke all on function public.staff_set_payment_state(uuid, text, text)
  from public, anon;
grant execute on function public.staff_set_payment_state(uuid, text, text)
  to authenticated;

-- ---------------------------------------------------------------------------
-- 10. submit_order creates all three obligations, not one.
--     The customer pays the first now; the other two sit 'due' and surface
--     when the order reaches their stage.
-- ---------------------------------------------------------------------------
create or replace function public.submit_order(
  p_version_id uuid,
  p_method text,
  p_terms boolean
)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_version public.quote_versions;
  v_quote public.quotes;
  v_request public.requests;
  v_existing public.order_payments;
  v_payment public.order_payments;
  v_first numeric;
  v_making numeric;
  v_delivery numeric;
begin
  if p_terms is not true then
    raise exception 'terms_required';
  end if;
  if p_method not in ('vodafone_cash', 'instapay', 'cash_at_workshop') then
    raise exception 'bad_method';
  end if;

  select * into v_version from public.quote_versions where id = p_version_id;
  if not found then
    raise exception 'not_found';
  end if;
  select * into v_quote from public.quotes where id = v_version.quote_id;
  select * into v_request from public.requests where id = v_quote.request_id
    for update;

  if v_request.customer_id <> auth.uid() then
    raise exception 'not_owner';
  end if;
  if v_quote.current_version_id <> p_version_id then
    raise exception 'not_current_offer';
  end if;
  if v_version.status not in ('sent', 'accepted') then
    raise exception 'offer_not_open';
  end if;
  if v_version.valid_until is not null and v_version.valid_until < current_date then
    raise exception 'offer_expired';
  end if;

  if v_version.pay_first_percent is null
     or v_version.pay_making_percent is null
     or v_version.pay_delivery_percent is null then
    raise exception 'pay_split_missing';
  end if;
  if v_version.pay_first_percent + v_version.pay_making_percent
     + v_version.pay_delivery_percent <> 100 then
    raise exception 'pay_split_not_100';
  end if;
  -- A 0% stage is not a payment: it would create a 0 EGP obligation and leave
  -- the customer with a stage that can never be paid. Refused, not skipped,
  -- so the employee fixes the split instead of shipping a hole.
  if v_version.pay_first_percent = 0
     or v_version.pay_making_percent = 0
     or v_version.pay_delivery_percent = 0 then
    raise exception 'pay_split_zero_stage';
  end if;

  select * into v_existing from public.order_payments
  where request_id = v_request.id and kind = 'deposit';
  if found then
    return jsonb_build_object(
      'order_id', v_request.id,
      'payment_id', v_existing.id,
      'deposit', v_existing.amount_egp,
      'balance', v_version.total - v_existing.amount_egp,
      'method', v_existing.method,
      'idempotent', true
    );
  end if;

  v_first := coalesce(
    v_version.pay_first_egp,
    round(v_version.total * v_version.pay_first_percent / 100.0));
  v_making := coalesce(
    v_version.pay_making_egp,
    round(v_version.total * v_version.pay_making_percent / 100.0));
  v_delivery := coalesce(
    v_version.pay_delivery_egp,
    round(v_version.total * v_version.pay_delivery_percent / 100.0));

  perform public._accept_quote_and_cancel_siblings(p_version_id);

  update public.quote_versions
     set deposit_percent = v_version.pay_first_percent,
         deposit_egp = v_first,
         balance_egp = v_making + v_delivery
   where id = p_version_id;

  -- Three obligations, one row per stage, all created now and each one due
  -- only when the order reaches its stage. The zero-stage check above means
  -- every one of the three always exists, so payment_id below is never null.
  insert into public.order_payments
    (request_id, quote_version_id, kind, amount_egp, method,
     deposit_percent, state)
  values
    (v_request.id, p_version_id, 'deposit', v_first, p_method,
     v_version.pay_first_percent, 'due'),
    (v_request.id, p_version_id, 'making', v_making, null,
     v_version.pay_making_percent, 'due'),
    (v_request.id, p_version_id, 'delivery', v_delivery, null,
     v_version.pay_delivery_percent, 'due');

  select * into v_payment from public.order_payments
  where request_id = v_request.id and kind = 'deposit';

  perform public.allow_status_change('submit_order');
  update public.requests
  set status = 'awaiting_contract', updated_at = now()
  where id = v_request.id;

  insert into public.request_status_history
    (request_id, from_status, to_status, changed_by, reason)
  values
    (v_request.id, v_request.status, 'awaiting_contract', auth.uid(),
     'deposit_method:' || p_method);

  return jsonb_build_object(
    'order_id', v_request.id,
    'payment_id', v_payment.id,
    'deposit', v_first,
    'balance', v_making + v_delivery,
    'method', p_method,
    'idempotent', false
  );
end;
$$;

revoke execute on function public.submit_order(uuid, text, boolean) from public, anon;
grant execute on function public.submit_order(uuid, text, boolean) to authenticated;
