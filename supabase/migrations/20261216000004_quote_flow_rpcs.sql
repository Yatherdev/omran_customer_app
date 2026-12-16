-- ---------------------------------------------------------------------------
-- 20261216000002 — Quote v2, part 2: RPCs.
--
-- Every rule of the settled model lives here, in the database, so the two apps
-- cannot drift apart:
--   staff_create_quote        — open a quote for one room
--   staff_save_quote          — write/rewrite the draft (refused once sent)
--   staff_new_quote_version   — a revision: new version, new number, old kept
--   staff_send_quote          — issue: own number, valid exactly 7 days
--   staff_cancel_quote        — withdraw a sent offer
--   quote_accept              — customer approves ONE offer, siblings cancelled
--   get_quote                 — the customer's document snapshot
--   get_quote_history         — the سجل (every version, every room)
--
-- Additive and idempotent: safe to re-run.
-- ---------------------------------------------------------------------------

begin;

-- ---------------------------------------------------------------------------
-- 1. The one approval rule.
--
-- Accepting an offer cancels every OTHER sent offer of the same order. Drafts
-- are left alone (they are the employee's unfinished work and the customer
-- never sees them). Nothing is deleted: a cancelled offer keeps its number,
-- its date and its lines, so it still prints from the سجل.
-- ---------------------------------------------------------------------------
create or replace function public._accept_quote_and_cancel_siblings(
  p_version_id uuid
)
returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  v_request uuid;
  v_customer uuid;
  v_sib uuid;
  v_count int := 0;
begin
  select q.request_id, r.customer_id
    into v_request, v_customer
  from public.quote_versions v
  join public.quotes q on q.id = v.quote_id
  join public.requests r on r.id = q.request_id
  where v.id = p_version_id;

  if v_request is null then
    raise exception 'version_not_found';
  end if;

  update public.quote_versions
     set status = 'accepted',
         customer_response = 'accepted',
         responded_at = now()
   where id = p_version_id
     and status <> 'accepted';

  for v_sib in
    select v.id
    from public.quote_versions v
    join public.quotes q on q.id = v.quote_id
    where q.request_id = v_request
      and v.id <> p_version_id
      and v.status = 'sent'
  loop
    update public.quote_versions
       set status = 'cancelled',
           cancelled_reason = 'sibling_accepted',
           superseded_by = p_version_id,
           responded_at = now()
     where id = v_sib;
    v_count := v_count + 1;
  end loop;

  if v_count > 0 then
    perform public._notify_request_staff(
      v_request,
      'quotes_siblings_cancelled',
      'العميل اعتمد عرض واحد',
      'اتلغى ' || v_count::text || ' عرض تاني في نفس الطلب. سجل العروض فيه كل حاجة.');
  end if;

  return v_count;
end;
$$;

revoke all on function public._accept_quote_and_cancel_siblings(uuid) from public, anon;
grant execute on function public._accept_quote_and_cancel_siblings(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 2. staff_create_quote — open a quote for one room.
--    The employee decides the split. Nothing is created automatically.
-- ---------------------------------------------------------------------------
create or replace function public.staff_create_quote(
  p_request_id uuid,
  p_room_name text default null,
  p_request_room_id uuid default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_quote uuid;
begin
  if not (public.is_staff() and public.has_permission('issue_quote')) then
    raise exception 'forbidden';
  end if;
  if not public.can_view_request(p_request_id) then
    raise exception 'not_allowed';
  end if;

  insert into public.quotes (request_id, room_name, room_key,
                             request_room_id, created_by)
  values (p_request_id,
          coalesce(btrim(p_room_name), ''),
          public._room_key(p_room_name),
          p_request_room_id,
          auth.uid())
  returning id into v_quote;

  return v_quote;
end;
$$;

revoke all on function public.staff_create_quote(uuid, text, uuid) from public, anon;
grant execute on function public.staff_create_quote(uuid, text, uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 3. staff_save_quote — write the draft.
--
-- Replaces the old 5-argument version (which assumed one quote per order).
-- Called with p_request_id + p_items only, it still works while the order has
-- a single quote; with several rooms it raises 'quote_required' and the app
-- must name the quote with p_quote_id.
--
-- p_items: [{kind, title, pricing_method, basis_line, qty, unit, unit_price,
--            storeys, spec}]
-- ---------------------------------------------------------------------------
drop function if exists public.staff_save_quote(uuid, jsonb, date, text, text);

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
  p_deposit_percent int default null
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
       deposit_percent, created_by)
    values
      (v_quote, 1, 'draft', p_valid_until, p_payment_terms,
       p_warranty_terms, p_execution_period, p_exclusions, p_pricing_confidence,
       p_deposit_percent, auth.uid())
    returning id into v_ver;
  else
    update public.quote_versions
       set valid_until = p_valid_until,
           payment_terms = p_payment_terms,
           warranty_terms = p_warranty_terms,
           execution_period = p_execution_period,
           exclusions_ar = p_exclusions,
           pricing_confidence = p_pricing_confidence,
           deposit_percent = p_deposit_percent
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

revoke all on function public.staff_save_quote(uuid, jsonb, date, text, text,
  uuid, text, text, text, text, jsonb, int) from public, anon;
grant execute on function public.staff_save_quote(uuid, jsonb, date, text, text,
  uuid, text, text, text, text, jsonb, int) to authenticated;

-- ---------------------------------------------------------------------------
-- 4. staff_new_quote_version — a revision.
--    Copies the newest version into a fresh draft. Nothing that went out is
--    touched, and the new version gets its own number when it is sent.
-- ---------------------------------------------------------------------------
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
     created_by)
  values
    (p_quote_id, v_last.version_no + 1, 'draft', v_last.payment_terms,
     v_last.warranty_terms, v_last.execution_period, v_last.exclusions_ar,
     v_last.pricing_confidence, v_last.deposit_percent, auth.uid())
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
-- 5. staff_send_quote — issue the document.
--
-- Own number, issued now, valid for exactly 7 days from the issue date. An
-- offer cannot leave empty or at zero. Nothing about the request status
-- machine changes: a sent offer moves the order to 'quoted'.
-- ---------------------------------------------------------------------------
create or replace function public.staff_send_quote(p_version_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_rid uuid;
  v_status public.request_status;
  v_version public.quote_versions;
  v_items int;
begin
  if not (public.is_staff() and public.has_permission('issue_quote')) then
    raise exception 'forbidden';
  end if;

  select * into v_version
  from public.quote_versions
  where id = p_version_id
  for update;

  if not found then
    raise exception 'not_found';
  end if;
  if v_version.status <> 'draft' then
    raise exception 'not_draft';
  end if;

  select count(*) into v_items
  from public.quote_items
  where version_id = p_version_id;
  if v_items = 0 then
    raise exception 'quote_has_no_items';
  end if;
  if coalesce(v_version.total, 0) <= 0 then
    raise exception 'quote_total_is_zero';
  end if;

  select q.request_id into v_rid
  from public.quote_versions v
  join public.quotes q on q.id = v.quote_id
  where v.id = p_version_id;

  -- Issue: number, date, and exactly 7 days of validity.
  update public.quote_versions
     set status = 'sent',
         offer_number = coalesce(offer_number, public._next_offer_number()),
         issued_at = now(),
         valid_until = current_date + 7
   where id = p_version_id;

  select status into v_status from public.requests where id = v_rid for update;
  if v_status in ('submitted', 'in_review', 'awaiting_customer',
                  'quoted', 'negotiating', 'verification_requested') then
    perform public.transition_request_status(v_rid, 'quoted', 'عرض سعر');
  end if;
end;
$$;

revoke all on function public.staff_send_quote(uuid) from public, anon;
grant execute on function public.staff_send_quote(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 6. staff_cancel_quote — withdraw a sent offer.
-- ---------------------------------------------------------------------------
create or replace function public.staff_cancel_quote(
  p_version_id uuid,
  p_reason text default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_status text;
begin
  if not (public.is_staff() and public.has_permission('issue_quote')) then
    raise exception 'forbidden';
  end if;

  select status into v_status from public.quote_versions where id = p_version_id;
  if v_status is null then
    raise exception 'not_found';
  end if;
  if v_status not in ('draft', 'sent') then
    raise exception 'quote_not_cancellable';
  end if;

  update public.quote_versions
     set status = 'cancelled',
         cancelled_reason = coalesce(nullif(btrim(p_reason), ''), 'staff_cancelled'),
         responded_at = now()
   where id = p_version_id;
end;
$$;

revoke all on function public.staff_cancel_quote(uuid, text) from public, anon;
grant execute on function public.staff_cancel_quote(uuid, text) to authenticated;

-- ---------------------------------------------------------------------------
-- 7. quote_accept — the customer approves one offer.
--    No approval after expiry. Approving cancels the siblings in the order.
-- ---------------------------------------------------------------------------
create or replace function public.quote_accept(p_version_id uuid)
returns public.quote_versions
language plpgsql
security definer
set search_path = public
as $$
declare
  v_v public.quote_versions;
  v_req public.requests;
begin
  select * into v_v
  from public.quote_versions
  where id = p_version_id
  for update;
  if not found then
    raise exception 'version_not_found';
  end if;

  select r.* into v_req
  from public.quotes q
  join public.requests r on r.id = q.request_id
  where q.id = v_v.quote_id;

  if v_req.customer_id is distinct from auth.uid() then
    raise exception 'not_request_owner';
  end if;
  if v_v.status <> 'sent' then
    raise exception 'version_not_open';
  end if;
  if v_v.valid_until is not null and v_v.valid_until < current_date then
    raise exception 'offer_expired';
  end if;

  perform public._accept_quote_and_cancel_siblings(p_version_id);

  select * into v_v from public.quote_versions where id = p_version_id;
  return v_v;
end;
$$;

revoke all on function public.quote_accept(uuid) from public, anon;
grant execute on function public.quote_accept(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 8. quote_respond — the older customer reply (accept / reject / ask change).
--    Accept now goes through the same approval rule.
-- ---------------------------------------------------------------------------
create or replace function public.quote_respond(
  p_version_id uuid,
  p_action text
)
returns public.quote_versions
language plpgsql
security definer
set search_path = public
as $$
declare
  v_v public.quote_versions;
  v_req public.requests;
begin
  select * into v_v
  from public.quote_versions
  where id = p_version_id
  for update;
  if not found then
    raise exception 'version_not_found';
  end if;

  select r.* into v_req
  from public.quotes q
  join public.requests r on r.id = q.request_id
  where q.id = v_v.quote_id;

  if v_req.customer_id is distinct from auth.uid() then
    raise exception 'not_request_owner';
  end if;
  if v_v.status <> 'sent' then
    raise exception 'version_not_open';
  end if;
  if p_action not in ('accept', 'reject', 'ask_change') then
    raise exception 'bad_action';
  end if;

  if p_action = 'accept' then
    if v_v.valid_until is not null and v_v.valid_until < current_date then
      raise exception 'offer_expired';
    end if;
    perform public._accept_quote_and_cancel_siblings(p_version_id);
  elsif p_action = 'reject' then
    update public.quote_versions
       set status = 'rejected',
           customer_response = 'rejected',
           responded_at = now()
     where id = p_version_id;
  else
    update public.quote_versions
       set customer_response = 'change_requested',
           responded_at = now()
     where id = p_version_id;
    perform public.allow_status_change('customer asked for a change');
    update public.requests set status = 'negotiating' where id = v_req.id;
  end if;

  select * into v_v from public.quote_versions where id = p_version_id;
  return v_v;
end;
$$;

revoke all on function public.quote_respond(uuid, text) from public, anon;
grant execute on function public.quote_respond(uuid, text) to authenticated;

-- ---------------------------------------------------------------------------
-- 9. submit_order — the customer accepts and picks a payment method.
--    Same shape as before, plus the sibling rule and the 7-day check.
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
  -- 'accepted' is allowed so approving first and paying right after works.
  if v_version.status not in ('sent', 'accepted') then
    raise exception 'offer_not_open';
  end if;
  if v_version.valid_until is not null and v_version.valid_until < current_date then
    raise exception 'offer_expired';
  end if;

  -- Idempotent: deposit obligation already exists -> return it.
  select * into v_existing from public.order_payments
  where request_id = v_request.id and kind = 'deposit';
  if found then
    return jsonb_build_object(
      'order_id', v_request.id,
      'payment_id', v_existing.id,
      'deposit', v_existing.amount_egp,
      'balance', v_version.balance_egp,
      'method', v_existing.method,
      'idempotent', true
    );
  end if;

  -- The employee's own deposit share wins (it is what the sheet prints);
  -- the config percent is only the fallback when he left it empty.
  v_pct := coalesce(v_version.deposit_percent,
                    nullif(public._config_text('payment_deposit_percent'), '')::int,
                    40);
  v_deposit := round(v_version.total * v_pct / 100.0);
  v_balance := v_version.total - v_deposit;

  -- Approving this offer cancels the other offers of the same order.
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
-- 10. get_quote — the customer's document snapshot.
--
-- Additive to the old payload: room, employee terms, VAT note, and the printed
-- basis line of every بند. The customer sees the item name, its short basis
-- line and its price. Unit price, cost and margin never leave the building.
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
  v_pct int;
  v_deposit numeric;
  v_balance numeric;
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

  -- Deposit figures: frozen columns win; otherwise derive for display only
  -- from the config percent. The app never computes either.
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
    'deposit_percent', v_pct,
    'deposit_egp', v_deposit,
    'balance_egp', v_balance,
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
-- 11. get_quote_history — the سجل.
--     Every version of every quote of one order, newest first. The customer
--     never sees drafts.
-- ---------------------------------------------------------------------------
create or replace function public.get_quote_history(p_request_id uuid)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_staff boolean;
begin
  if not public.can_view_request(p_request_id) then
    raise exception 'not_allowed';
  end if;
  v_staff := public.is_staff();

  return (
    select coalesce(jsonb_agg(jsonb_build_object(
             'version_id', v.id,
             'quote_id', q.id,
             'room_name', q.room_name,
             'offer_number', coalesce(v.offer_number, ''),
             'version_no', v.version_no,
             'status', v.status,
             'issued_at', v.issued_at,
             'valid_until', v.valid_until,
             'total', v.total,
             'pricing_confidence', v.pricing_confidence,
             'cancelled_reason', v.cancelled_reason,
             'superseded_by', v.superseded_by,
             'is_current', q.current_version_id = v.id
           ) order by coalesce(v.issued_at, v.created_at) desc), '[]'::jsonb)
    from public.quote_versions v
    join public.quotes q on q.id = v.quote_id
    where q.request_id = p_request_id
      and (v_staff or v.status <> 'draft')
  );
end;
$$;

revoke execute on function public.get_quote_history(uuid) from public, anon;
grant execute on function public.get_quote_history(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 12. get_public_config — add the VAT note to the allowlist.
-- ---------------------------------------------------------------------------
create or replace function public.get_public_config()
returns json
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(jsonb_object_agg(key, value), '{}'::jsonb)
  from public.app_config
  where key in (
    'payment_vodafone_number',
    'payment_instapay_address',
    'payment_workshop_address_ar',
    'payment_workshop_hours_ar',
    'payment_deposit_percent',
    'payment_proof_hold_hours',
    'payment_visit_slot_minutes',
    'quote_terms_ar',
    'payment_support_whatsapp',
    'quote_valid_days',
    'quote_vat_note_ar',
    'quote_terms_six_ar',
    'workshop_name_ar',
    'workshop_phone',
    'workshop_phone_2'
  );
$$;

revoke execute on function public.get_public_config() from public, anon;
grant execute on function public.get_public_config() to authenticated;

commit;
