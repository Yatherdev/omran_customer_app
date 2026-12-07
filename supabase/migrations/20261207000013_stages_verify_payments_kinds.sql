-- Decision pass 3: stage ETA/delay, verification re-quote, balance payment
-- at delivery, quote item kinds labor/unit + per-kind reporting.

-- ---------------------------------------------------------------------------
-- 1. order_stages: expected_on + delay_reason. order_contracts.delivery_date
--    is never updated by the app (read-only display value).
-- ---------------------------------------------------------------------------
alter table public.order_stages
  add column if not exists expected_on date,
  add column if not exists delay_reason text;

create or replace function public.get_order_stages(p_request_id uuid)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v public.requests;
  v_defs jsonb;
  v_records jsonb;
  v_current text;
  v_idx int;
  v_count int;
  v_done int;
  v_lead int;
  v_delivery date;
  v_engineer text;
  v_hours text;
begin
  v := public._assert_owns_request(p_request_id);

  select coalesce(jsonb_agg(jsonb_build_object(
      'key', d.key, 'position', d.position) order by d.position), '[]'::jsonb)
    into v_defs from public.production_stage_defs d;

  select count(*), coalesce(max(d.position), 0)
    into v_count, v_idx
  from public.production_stage_defs d;

  select d.position into v_idx
  from public.order_stages s
  join public.production_stage_defs d on d.key = s.stage_key
  where s.request_id = p_request_id
  order by d.position desc limit 1;

  select coalesce(max(d.position), 0) into v_done
  from public.order_stages s
  join public.production_stage_defs d on d.key = s.stage_key
  where s.request_id = p_request_id;

  v_current := null;
  select s.stage_key into v_current from public.order_stages s
    where s.request_id = p_request_id
    order by (select d.position from public.production_stage_defs d
              where d.key = s.stage_key) desc limit 1;

  select coalesce(jsonb_agg(jsonb_build_object(
      'stage_key', s.stage_key, 'happened_on', s.happened_on,
      'expected_on', s.expected_on, 'delay_reason', s.delay_reason,
      'note', s.note_ar,
      'photos', coalesce((
        select jsonb_agg(jsonb_build_object(
          'id', ph.id, 'path', ph.storage_path, 'position', ph.position
        ) order by ph.position)
        from public.order_stage_photos ph where ph.stage_id = s.id
      ), '[]'::jsonb)
    ) order by (select d.position from public.production_stage_defs d
                where d.key = s.stage_key) desc), '[]'::jsonb)
    into v_records
  from public.order_stages s
  where s.request_id = p_request_id;

  select coalesce(c.lead_days, 0), c.delivery_date
    into v_lead, v_delivery
  from public.order_contracts c where c.request_id = p_request_id;

  select coalesce(p.full_name, '') into v_engineer
  from public.profiles p where p.id = v.assigned_staff_id;

  v_hours := public._config_text('quote_turnaround_hours');

  return json_build_object(
    'defs', v_defs,
    'records', v_records,
    'current_key', v_current,
    'current_index', coalesce(v_idx, 0),
    'stage_count', v_count,
    'progress_percent', case when v_count > 0
      then round(v_done::numeric / v_count * 100) else 0 end,
    'elapsed_days', case when v_delivery is not null
      then greatest(0, (current_date - (v_delivery - v_lead))::int) else 0 end,
    'lead_days', v_lead,
    'delivery_date', v_delivery,
    'next_key', null,
    'next_date', null,
    'engineer_name', v_engineer,
    'engineer_hours', v_hours
  );
end $$;
revoke execute on function public.get_order_stages(uuid) from public, anon;
grant execute on function public.get_order_stages(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 2. Verification: staff resolution produces a NEW draft quote version that
--    the customer approves again through the normal send/accept flow.
-- ---------------------------------------------------------------------------
create or replace function public.staff_resolve_verification(
  p_verification_id uuid,
  p_note text default null
) returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_vr public.verification_requests;
  v_version public.quote_versions;
  v_quote public.quotes;
  v_new_ver uuid;
  v_new_no int;
  v_item jsonb;
begin
  if not (public.is_staff() and public.has_permission('issue_quote')) then
    raise exception 'forbidden';
  end if;

  select * into v_vr from public.verification_requests
   where id = p_verification_id for update;
  if not found then raise exception 'not_found'; end if;
  if v_vr.status in ('resolved', 'cancelled') then
    raise exception 'already_resolved';
  end if;

  select * into v_version from public.quote_versions
   where id = v_vr.quote_version_id;
  select * into v_quote from public.quotes where id = v_version.quote_id;

  update public.verification_requests
     set status = 'resolved', resolved_at = now()
   where id = p_verification_id;

  -- new draft version, next version_no, copying every line item
  select coalesce(max(version_no), 0) + 1 into v_new_no
    from public.quote_versions where quote_id = v_quote.id;

  insert into public.quote_versions
    (quote_id, version_no, status, valid_until, payment_terms,
     warranty_terms, subtotal, transport, installation, total,
     change_reason, change_summary, created_by)
  values (
    v_quote.id, v_new_no, 'draft', v_version.valid_until,
    v_version.payment_terms, v_version.warranty_terms,
    v_version.subtotal, v_version.transport, v_version.installation,
    v_version.total, 'verification_resolution',
    jsonb_build_object('from_version', v_version.id, 'note', p_note),
    auth.uid()
  )
  returning id into v_new_ver;

  insert into public.quote_items
    (version_id, kind, title, spec, color_id, thickness_mm, qty, unit,
     unit_price, line_total, availability_status, feasibility_status, sort)
  select v_new_ver, kind, title, spec, color_id, thickness_mm, qty, unit,
         unit_price, line_total, availability_status, feasibility_status, sort
    from public.quote_items where version_id = v_version.id;

  return v_new_ver;
end $$;
revoke all on function public.staff_resolve_verification(uuid, text)
  from public, anon;
grant execute on function public.staff_resolve_verification(uuid, text)
  to authenticated;

-- ---------------------------------------------------------------------------
-- 3. Payments: one balance payment is created when the order is delivered.
--    Deposit stays as created by submit_order (percent from app_config).
-- ---------------------------------------------------------------------------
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
    select coalesce(sum(amount_egp), 0) into v_paid
      from public.order_payments
      where request_id = new.id and state = 'paid';

    select coalesce(v.total, 0) into v_total
      from public.quote_versions v
      join public.quotes q on q.id = v.quote_id
      join public.requests r on r.id = q.request_id
     where r.id = new.id and v.id = q.current_version_id;

    v_balance := v_total - v_paid;
    if v_balance > 0 and not exists (
      select 1 from public.order_payments
      where request_id = new.id and kind = 'balance'
    ) then
      select method into v_method from public.order_payments
       where request_id = new.id order by created_at limit 1;
      insert into public.order_payments
        (request_id, kind, amount_egp, method, state)
      values (new.id, 'balance', v_balance, v_method, 'due');
    end if;
  end if;
  return new;
end $$;

drop trigger if exists trg_balance_on_delivery on public.requests;
create trigger trg_balance_on_delivery
  after update of status on public.requests
  for each row execute function public._create_balance_on_delivery();

-- ---------------------------------------------------------------------------
-- 4. Quote item kinds: add labor + unit. Every kind reported separately.
-- ---------------------------------------------------------------------------
alter table public.quote_items drop constraint if exists quote_items_kind_check;
alter table public.quote_items
  add constraint quote_items_kind_check
  check (kind in ('material','accessory','finish','transport',
                  'installation','labor','unit','other'));

create or replace function public.get_quote(p_version_id uuid)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_version public.quote_versions;
  v_quote public.quotes;
  v_request public.requests;
  v_profile public.profiles;
  v_category text;
  v_items jsonb;
  v_kind_totals jsonb;
  v_offer_no text;
  v_pct int;
  v_deposit numeric;
  v_balance numeric;
begin
  select * into v_version from public.quote_versions where id = p_version_id;
  if not found then raise exception 'not_found'; end if;
  select * into v_quote from public.quotes where id = v_version.quote_id;
  select * into v_request from public.requests where id = v_quote.request_id;
  if v_request.customer_id <> auth.uid() then
    raise exception 'not_owner';
  end if;

  select * into v_profile from public.profiles where id = v_request.customer_id;
  select name_ar into v_category from public.categories where id = v_request.category_id;

  select coalesce(jsonb_agg(jsonb_build_object(
           'id', qi.id,
           'kind', qi.kind,
           'title', qi.title,
           'spec', coalesce(qi.spec ->> 'summary', qi.spec ->> 'label', ''),
           'quantity', qi.qty,
           'unit', qi.unit,
           'line_total', qi.line_total
         ) order by qi.sort, qi.created_at), '[]'::jsonb)
  into v_items
  from public.quote_items qi
  where qi.version_id = p_version_id;

  select coalesce(jsonb_object_agg(kind, total), '{}'::jsonb)
    into v_kind_totals
  from (
    select kind, sum(line_total) as total
      from public.quote_items
      where version_id = p_version_id
      group by kind
  ) t;

  v_offer_no := coalesce(
    v_request.order_number,
    v_version.offer_number,
    'OM-' || v_version.version_no || '-' || upper(substr(v_quote.id::text, 1, 4))
  );

  v_pct := coalesce(v_version.deposit_percent,
                    nullif(public._config_text('payment_deposit_percent'), '')::int,
                    40);
  if v_version.deposit_egp is null then
    v_deposit := round(v_version.total * v_pct / 100.0);
    v_balance := v_version.total - v_deposit;
  else
    v_deposit := v_version.deposit_egp;
    v_balance := v_version.balance_egp;
  end if;

  return jsonb_build_object(
    'offer_id', p_version_id,
    'request_id', v_request.id,
    'order_number', v_request.order_number,
    'offer_number', v_offer_no,
    'issued_at', coalesce(v_version.issued_at, v_version.created_at),
    'valid_until', v_version.valid_until,
    'expired', v_version.valid_until is not null
               and v_version.valid_until < current_date,
    'client_name', v_profile.full_name,
    'client_phone', v_profile.phone,
    'category', v_category,
    'subtotal', v_version.subtotal,
    'transport', v_version.transport,
    'installation', v_version.installation,
    'total', v_version.total,
    'items', v_items,
    'kind_totals', v_kind_totals,
    'deposit_percent', v_pct,
    'deposit_egp', v_deposit,
    'balance_egp', v_balance,
    'terms_ar', coalesce(v_version.payment_terms,
                         public._config_text('quote_terms_ar')),
    'status', v_request.status::text,
    'version_status', v_version.status
  );
end;
$$;
revoke execute on function public.get_quote(uuid) from public, anon;
grant execute on function public.get_quote(uuid) to authenticated;
