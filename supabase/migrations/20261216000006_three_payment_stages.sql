-- ---------------------------------------------------------------------------
-- Three payment stages on a quote, and no default percentage anywhere.
--
-- Decision (Ahmed): the split is three percentages — first at approval, one at
-- manufacturing time, one at delivery. The employee types all three; each is
-- computed on the quote total; the three must add up to 100%. There is no
-- default and no fallback: a quote without the three cannot be approved.
--
-- This migration also removes the old single-percent default
-- (payment_deposit_percent = 40) that 20261206000013 seeded and that
-- get_quote / submit_order fell back to.
-- ---------------------------------------------------------------------------

alter table public.quote_versions
  add column if not exists pay_first_percent int,
  add column if not exists pay_making_percent int,
  add column if not exists pay_delivery_percent int,
  add column if not exists pay_first_egp numeric(12, 2),
  add column if not exists pay_making_egp numeric(12, 2),
  add column if not exists pay_delivery_egp numeric(12, 2);

comment on column public.quote_versions.pay_first_percent is
  'الدفعة الأولى عند الاعتماد، يكتبها الموظف.';
comment on column public.quote_versions.pay_making_percent is
  'الدفعة الثانية وقت التصنيع، يكتبها الموظف.';
comment on column public.quote_versions.pay_delivery_percent is
  'الدفعة الثالثة عند التسليم، يكتبها الموظف.';

-- All three or none, and they must add up to 100. This is the guarantee; the
-- staff form checks it before saving too, and submit_order refuses below.
alter table public.quote_versions
  drop constraint if exists quote_versions_pay_split_check;
alter table public.quote_versions
  add constraint quote_versions_pay_split_check check (
    (pay_first_percent is null
      and pay_making_percent is null
      and pay_delivery_percent is null)
    or (
      pay_first_percent is not null
      and pay_making_percent is not null
      and pay_delivery_percent is not null
      and pay_first_percent >= 0
      and pay_making_percent >= 0
      and pay_delivery_percent >= 0
      and pay_first_percent + pay_making_percent + pay_delivery_percent = 100
    )
  );

-- The single-percent config row goes away: nothing may read it again.
delete from public.app_config where key = 'payment_deposit_percent';

-- ---------------------------------------------------------------------------
-- get_quote: the three stages, straight from the quote version.
-- No default, no fallback: a missing percent stays null and the app prints «—».
-- ---------------------------------------------------------------------------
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
  v_materials jsonb;
  v_offer_no text;
  v_deposit numeric;
  v_balance numeric;
  v_first numeric;
  v_making numeric;
  v_delivery numeric;
begin
  select * into v_version from public.quote_versions where id = p_version_id;
  if not found then
    raise exception 'not_found';
  end if;
  select * into v_quote from public.quotes where id = v_version.quote_id;
  select * into v_request from public.requests where id = v_quote.request_id;

  -- Staff previews the same document; the customer only sees his own.
  if v_request.customer_id <> auth.uid() and not public.is_staff() then
    raise exception 'not_owner';
  end if;

  select * into v_profile from public.profiles where id = v_request.customer_id;
  select name_ar into v_category from public.categories where id = v_request.category_id;

  select coalesce(jsonb_agg(jsonb_build_object(
           'title', qi.title,
           'basis_line', qi.basis_line,
           'pricing_method', qi.pricing_method,
           'spec', coalesce(qi.spec ->> 'summary', qi.spec ->> 'label', ''),
           'quantity', qi.qty,
           'unit', qi.unit,
           'storeys', qi.storeys,
           'line_total', qi.line_total
         ) order by qi.sort, qi.created_at), '[]'::jsonb)
  into v_items
  from public.quote_items qi
  where qi.version_id = p_version_id;

  select coalesce(jsonb_agg(jsonb_build_object(
           'name', qm.name_ar,
           'code', qm.code,
           'kind', qm.kind
         ) order by qm.sort, qm.created_at), '[]'::jsonb)
  into v_materials
  from public.quote_materials qm
  where qm.version_id = p_version_id;

  v_offer_no := coalesce(v_version.offer_number, '');

  -- Stage amounts: computed here from the quote total. Null percent stays null.
  v_first := case when v_version.pay_first_percent is null then null
             else coalesce(v_version.pay_first_egp,
                           round(v_version.total * v_version.pay_first_percent / 100.0))
             end;
  v_making := case when v_version.pay_making_percent is null then null
              else coalesce(v_version.pay_making_egp,
                            round(v_version.total * v_version.pay_making_percent / 100.0))
              end;
  v_delivery := case when v_version.pay_delivery_percent is null then null
                else coalesce(v_version.pay_delivery_egp,
                              round(v_version.total * v_version.pay_delivery_percent / 100.0))
                end;

  -- Kept for older clients: what is due at approval, and what is left after it.
  v_deposit := v_first;
  v_balance := case when v_first is null then null else v_version.total - v_first end;

  return jsonb_build_object(
    'offer_id', p_version_id,
    'request_id', v_request.id,
    'offer_number', v_offer_no,
    'room_name', v_quote.room_name,
    'issued_at', coalesce(v_version.issued_at, v_version.created_at),
    'valid_until', v_version.valid_until,
    'valid_days', 7,
    'expired', v_version.valid_until is not null
               and v_version.valid_until < current_date,
    'client_name', v_profile.full_name,
    'client_phone', v_profile.phone,
    'address', coalesce(v_request.area_text, ''),
    'category', v_category,
    'subtotal', v_version.subtotal,
    'transport', v_version.transport,
    'installation', v_version.installation,
    'total', v_version.total,
    'items', v_items,
    'materials', v_materials,
    'terms', coalesce(
      (select value from public.app_config where key = 'quote_terms_six_ar'),
      '[]'::jsonb),
    'company', jsonb_build_object(
      'name', coalesce(public._config_text('workshop_name_ar'), ''),
      'address', coalesce(public._config_text('payment_workshop_address_ar'), ''),
      'phone1', coalesce(public._config_text('workshop_phone'), ''),
      'phone2', coalesce(public._config_text('workshop_phone_2'), '')
    ),
    'pricing_confidence', v_version.pricing_confidence,
    'execution_period', v_version.execution_period,
    'exclusions', v_version.exclusions_ar,
    'vat_note', coalesce(
      nullif(public._config_text('quote_vat_note_ar'), ''),
      'الأسعار غير شاملة ضريبة القيمة المضافة'),
    'deposit_percent', v_version.pay_first_percent,
    'deposit_egp', v_deposit,
    'balance_egp', v_balance,
    'pay_first_percent', v_version.pay_first_percent,
    'pay_making_percent', v_version.pay_making_percent,
    'pay_delivery_percent', v_version.pay_delivery_percent,
    'pay_first_egp', v_first,
    'pay_making_egp', v_making,
    'pay_delivery_egp', v_delivery,
    'terms_ar', coalesce(v_version.payment_terms,
                         public._config_text('quote_terms_ar')),
    'warranty_terms', v_version.warranty_terms,
    'status', v_request.status::text,
    'version_status', v_version.status
  );
end;
$$;

revoke execute on function public.get_quote(uuid) from public, anon;
grant execute on function public.get_quote(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- submit_order: the customer pays the FIRST stage only.
-- Refuses explicitly when the employee did not write the three percentages, or
-- when they do not add up to 100. No default is invented here.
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
  v_pct int;
  v_deposit numeric;
  v_balance numeric;
  v_payment public.order_payments;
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

  -- No percentages, no approval. No default, no fallback.
  if v_version.pay_first_percent is null
     or v_version.pay_making_percent is null
     or v_version.pay_delivery_percent is null then
    raise exception 'pay_split_missing';
  end if;
  if v_version.pay_first_percent + v_version.pay_making_percent
     + v_version.pay_delivery_percent <> 100 then
    raise exception 'pay_split_not_100';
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

  v_pct := v_version.pay_first_percent;
  v_deposit := coalesce(
    v_version.pay_first_egp,
    round(v_version.total * v_pct / 100.0));
  v_balance := v_version.total - v_deposit;

  perform public._accept_quote_and_cancel_siblings(p_version_id);

  update public.quote_versions
     set deposit_percent = v_pct,
         deposit_egp = v_deposit,
         balance_egp = v_balance
   where id = p_version_id;

  insert into public.order_payments
    (request_id, quote_version_id, kind, amount_egp, method,
     deposit_percent, state)
  values
    (v_request.id, p_version_id, 'deposit', v_deposit, p_method,
     v_pct, 'due')
  returning * into v_payment;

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
    'deposit', v_deposit,
    'balance', v_balance,
    'method', p_method,
    'idempotent', false
  );
end;
$$;

revoke execute on function public.submit_order(uuid, text, boolean) from public, anon;
grant execute on function public.submit_order(uuid, text, boolean) to authenticated;

-- ---------------------------------------------------------------------------
-- The staff side can write the three percentages.
--
-- staff_save_quote keeps its old parameters and gains three more, so the
-- employee's form can save the split with the rest of the draft. The old
-- 12-argument signature is dropped first, otherwise Postgres would keep it as
-- an overload and the staff app could still call the version without a split.
-- staff_new_quote_version carries the split into the new draft.
-- ---------------------------------------------------------------------------
-- Both older signatures go: the 12-argument one from 000004 and the 5-argument
-- one from 20261207000004. Leaving either would keep an overload that saves a
-- quote with no split at all.
drop function if exists public.staff_save_quote(uuid, jsonb, date, text, text);
drop function if exists public.staff_save_quote(
  uuid, jsonb, date, text, text, uuid, text, text, text, text, jsonb, int);

create or replace function public.staff_save_quote(
  p_request_id uuid,
  p_items jsonb,
  p_valid_until date default null,
  p_payment_terms text default null,
  p_warranty_terms text default null,
  p_quote_id uuid default null,
  p_room_name text default null,
  p_execution_period text default null,
  p_exclusions text default null,
  p_pricing_confidence text default null,
  p_materials jsonb default null,
  p_deposit_percent int default null,
  p_pay_first_percent int default null,
  p_pay_making_percent int default null,
  p_pay_delivery_percent int default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_quote uuid;
  v_ver uuid;
  v_count int;
  v_subtotal numeric := 0;
  v_item jsonb;
  v_i int := 0;
  v_qty numeric;
  v_price numeric;
  v_storeys int;
  v_line numeric;
  v_title text;
  v_mat jsonb;
  v_m int := 0;
begin
  if not (public.is_staff() and public.has_permission('issue_quote')) then
    raise exception 'forbidden';
  end if;
  if not public.can_view_request(p_request_id) then
    raise exception 'not_allowed';
  end if;
  if p_deposit_percent is not null
     and (p_deposit_percent < 0 or p_deposit_percent > 100) then
    raise exception 'bad_deposit_percent';
  end if;

  -- Which quote (which room) are we writing?
  if p_quote_id is not null then
    select id into v_quote
    from public.quotes
    where id = p_quote_id and request_id = p_request_id;
    if v_quote is null then
      raise exception 'quote_not_found';
    end if;
  else
    select count(*) into v_count from public.quotes where request_id = p_request_id;
    if v_count = 0 then
      insert into public.quotes (request_id, room_name, room_key, created_by)
      values (p_request_id,
              coalesce(btrim(p_room_name), ''),
              public._room_key(p_room_name),
              auth.uid())
      returning id into v_quote;
    elsif v_count = 1 then
      select id into v_quote from public.quotes where request_id = p_request_id;
    else
      -- Several rooms: never guess which one the employee means.
      raise exception 'quote_required';
    end if;
  end if;

  if p_room_name is not null and btrim(p_room_name) <> '' then
    update public.quotes
       set room_name = btrim(p_room_name),
           room_key = public._room_key(p_room_name)
     where id = v_quote;
  end if;

  -- A quote has exactly one draft at a time. If the newest version already
  -- went out, writing here is refused: a revision is a new version.
  select id into v_ver
  from public.quote_versions
  where quote_id = v_quote and status = 'draft'
  order by version_no desc
  limit 1;

  if v_ver is null then
    if exists (select 1 from public.quote_versions where quote_id = v_quote) then
      raise exception 'quote_already_sent';
    end if;

    insert into public.quote_versions
      (quote_id, version_no, status, valid_until, payment_terms,
       warranty_terms, execution_period, exclusions_ar, pricing_confidence,
       deposit_percent, pay_first_percent, pay_making_percent,
       pay_delivery_percent, created_by)
    values
      (v_quote, 1, 'draft', p_valid_until, p_payment_terms,
       p_warranty_terms, p_execution_period, p_exclusions, p_pricing_confidence,
       p_deposit_percent, p_pay_first_percent, p_pay_making_percent,
       p_pay_delivery_percent, auth.uid())
    returning id into v_ver;
  else
    update public.quote_versions
       set valid_until = p_valid_until,
           payment_terms = p_payment_terms,
           warranty_terms = p_warranty_terms,
           execution_period = p_execution_period,
           exclusions_ar = p_exclusions,
           pricing_confidence = p_pricing_confidence,
           deposit_percent = p_deposit_percent,
           pay_first_percent = p_pay_first_percent,
           pay_making_percent = p_pay_making_percent,
           pay_delivery_percent = p_pay_delivery_percent
     where id = v_ver;

    delete from public.quote_items where version_id = v_ver;
    delete from public.quote_materials where version_id = v_ver;
  end if;

  -- Materials block: الخامة · الكود · النوع.
  for v_mat in select * from jsonb_array_elements(coalesce(p_materials, '[]'::jsonb))
  loop
    if btrim(coalesce(v_mat->>'name', '')) = '' then
      continue;
    end if;
    v_m := v_m + 1;
    insert into public.quote_materials (version_id, name_ar, code, kind, sort)
    values (v_ver,
            btrim(v_mat->>'name'),
            btrim(coalesce(v_mat->>'code', '')),
            btrim(coalesce(v_mat->>'kind', '')),
            v_m);
  end loop;

  for v_item in select * from jsonb_array_elements(coalesce(p_items, '[]'::jsonb))
  loop
    v_title := btrim(coalesce(v_item->>'title', ''));
    continue when v_title = '';

    v_i := v_i + 1;
    v_qty := coalesce(nullif(v_item->>'qty', '')::numeric, 1);
    v_price := coalesce(nullif(v_item->>'unit_price', '')::numeric, 0);
    v_storeys := coalesce(nullif(v_item->>'storeys', '')::int, 1);
    if v_storeys < 1 then
      v_storeys := 1;
    end if;
    v_line := public._quote_line_total(v_qty, v_price, v_storeys);

    insert into public.quote_items
      (version_id, kind, title, spec, qty, unit, unit_price, line_total,
       sort, pricing_method, basis_line, storeys)
    values
      (v_ver,
       coalesce(nullif(v_item->>'kind', ''), 'other'),
       v_title,
       coalesce(v_item->'spec', '{}'::jsonb),
       v_qty,
       nullif(v_item->>'unit', ''),
       v_price,
       v_line,
       v_i,
       coalesce(v_item->>'pricing_method', ''),
       coalesce(v_item->>'basis_line', ''),
       v_storeys);

    v_subtotal := v_subtotal + v_line;
  end loop;

  update public.quote_versions
     set subtotal = v_subtotal, total = v_subtotal
   where id = v_ver;

  update public.quotes set current_version_id = v_ver where id = v_quote;

  return v_ver;
end;
$$;

revoke all on function public.staff_save_quote(
  uuid, jsonb, date, text, text, uuid, text, text, text, text, jsonb, int,
  int, int, int) from public, anon;
grant execute on function public.staff_save_quote(
  uuid, jsonb, date, text, text, uuid, text, text, text, text, jsonb, int,
  int, int, int) to authenticated;

create or replace function public.staff_new_quote_version(p_quote_id uuid)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_last public.quote_versions;
  v_new uuid;
begin
  if not (public.is_staff() and public.has_permission('issue_quote')) then
    raise exception 'forbidden';
  end if;

  select * into v_last
  from public.quote_versions
  where quote_id = p_quote_id
  order by version_no desc
  limit 1;

  if not found then
    raise exception 'not_found';
  end if;
  if v_last.status = 'draft' then
    raise exception 'draft_exists';
  end if;

  insert into public.quote_versions
    (quote_id, version_no, status, payment_terms, warranty_terms,
     execution_period, exclusions_ar, pricing_confidence, deposit_percent,
     pay_first_percent, pay_making_percent, pay_delivery_percent,
     created_by)
  values
    (p_quote_id, v_last.version_no + 1, 'draft', v_last.payment_terms,
     v_last.warranty_terms, v_last.execution_period, v_last.exclusions_ar,
     v_last.pricing_confidence, v_last.deposit_percent,
     v_last.pay_first_percent, v_last.pay_making_percent,
     v_last.pay_delivery_percent, auth.uid())
  returning id into v_new;

  insert into public.quote_items
    (version_id, kind, title, spec, color_id, thickness_mm, qty, unit,
     unit_price, line_total, sort, pricing_method, basis_line, storeys)
  select v_new, kind, title, spec, color_id, thickness_mm, qty, unit,
         unit_price, line_total, sort, pricing_method, basis_line, storeys
  from public.quote_items
  where version_id = v_last.id;

  insert into public.quote_materials (version_id, name_ar, code, kind, sort)
  select v_new, name_ar, code, kind, sort
  from public.quote_materials
  where version_id = v_last.id;

  -- A revision is the same document: carry its money across, so it can be
  -- re-sent as-is. (Without this the clone would total 0 and refuse to send.)
  update public.quote_versions v
     set subtotal = coalesce(
           (select sum(i.line_total) from public.quote_items i
             where i.version_id = v_new), 0)
   where v.id = v_new;
  update public.quote_versions v
     set total = v.subtotal
   where v.id = v_new;

  update public.quotes set current_version_id = v_new where id = p_quote_id;

  return v_new;
end;
$$;

revoke all on function public.staff_new_quote_version(uuid) from public, anon;
grant execute on function public.staff_new_quote_version(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- The freeze guard also covers the three payment stages: once a quote leaves
-- the employee's hands the split cannot move either. An edit = a new version.
-- ---------------------------------------------------------------------------
create or replace function public.guard_quote_content_freeze()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if old.status <> 'draft' then
    if new.total             is distinct from old.total
       or new.subtotal       is distinct from old.subtotal
       or new.transport      is distinct from old.transport
       or new.installation   is distinct from old.installation
       or new.payment_terms  is distinct from old.payment_terms
       or new.warranty_terms is distinct from old.warranty_terms
       or new.execution_period   is distinct from old.execution_period
       or new.exclusions_ar      is distinct from old.exclusions_ar
       or new.pricing_confidence is distinct from old.pricing_confidence
       or new.valid_until    is distinct from old.valid_until
       or new.offer_number   is distinct from old.offer_number
       or new.issued_at      is distinct from old.issued_at
       or new.pay_first_percent    is distinct from old.pay_first_percent
       or new.pay_making_percent   is distinct from old.pay_making_percent
       or new.pay_delivery_percent is distinct from old.pay_delivery_percent
       or new.pay_first_egp    is distinct from old.pay_first_egp
       or new.pay_making_egp   is distinct from old.pay_making_egp
       or new.pay_delivery_egp is distinct from old.pay_delivery_egp then
      raise exception 'quote_locked';
    end if;
  end if;
  return new;
end;
$$;
