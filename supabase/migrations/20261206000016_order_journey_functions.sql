-- Migration 0016: order journey RPCs. Customer reads compose one snapshot
-- per screen; writes go through functions only. orders -> requests,
-- workshop_offers -> quote_versions, offer -> quote_versions row.

-- Shared ownership assert.
create or replace function public._assert_owns_request(p_request_id uuid)
returns public.requests
language plpgsql
security definer
set search_path = public
as $$
declare
  v public.requests;
begin
  select * into v from public.requests where id = p_request_id;
  if not found or v.customer_id <> auth.uid() then
    raise exception 'not_owner';
  end if;
  return v;
end $$;
revoke execute on function public._assert_owns_request(uuid) from public, anon;

-- Shared: latest quote version for a request (sent or later).
create or replace function public._latest_offer(p_request_id uuid)
returns public.quote_versions
language sql
stable
security definer
set search_path = public
as $$
  select qv.* from public.quote_versions qv
  join public.quotes q on q.id = qv.quote_id
  where q.request_id = p_request_id
    and qv.status in ('sent', 'accepted')
  order by qv.version_no desc
  limit 1;
$$;
revoke execute on function public._latest_offer(uuid) from public, anon;

-- 1. get_order_receipt -------------------------------------------------------
create or replace function public.get_order_receipt(p_request_id uuid)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v public.requests;
  v_items jsonb;
  v_photos jsonb;
  v_finishes jsonb;
begin
  v := public._assert_owns_request(p_request_id);

  select coalesce(jsonb_agg(jsonb_build_object(
      'id', qi.id, 'title', qi.title, 'qty', qi.qty,
      'spec', qi.spec, 'kind', qi.kind) order by qi.sort), '[]'::jsonb)
    into v_items
  from public.quote_items qi
  join public.quote_versions qv on qv.id = qi.version_id
  join public.quotes q on q.id = qv.quote_id
  where q.request_id = p_request_id
    and qv.id = (select id from public._latest_offer(p_request_id));

  select coalesce(jsonb_agg(jsonb_build_object(
      'id', p.id, 'path', p.storage_path, 'sort', p.sort)
      order by p.sort), '[]'::jsonb)
    into v_photos
  from public.request_photos p
  where p.request_id = p_request_id and p.kind <> 'expert_request';

  select coalesce(jsonb_agg(distinct qi.spec ->> 'finish'), '[]'::jsonb)
    into v_finishes
  from public.quote_items qi
  join public.quote_versions qv on qv.id = qi.version_id
  join public.quotes q on q.id = qv.quote_id
  where q.request_id = p_request_id
    and qv.id = (select id from public._latest_offer(p_request_id))
    and qi.spec ->> 'finish' is not null;

  return json_build_object(
    'request_id', v.id,
    'order_number', v.order_number,
    'status', v.status::text,
    'submitted_at', v.submitted_at,
    'created_at', v.created_at,
    'title', coalesce(v.notes, ''),
    'notes', v.notes,
    'items', v_items,
    'photos', v_photos,
    'finishes', v_finishes,
    'turnaround_hours', public._config_text('quote_turnaround_hours')
  );
end $$;
revoke execute on function public.get_order_receipt(uuid) from public, anon;
grant execute on function public.get_order_receipt(uuid) to authenticated;

-- 2. get_order_review --------------------------------------------------------
create or replace function public.get_order_review(p_request_id uuid)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_review public.order_reviews;
  v_change public.order_change_requests;
  v_reviewer public.profiles;
  v_notes jsonb;
begin
  perform public._assert_owns_request(p_request_id);

  select * into v_review from public.order_reviews
    where request_id = p_request_id
    order by round desc limit 1;

  if not found then
    return json_build_object('review', null);
  end if;

  select * into v_reviewer from public.profiles where id = v_review.reviewer_id;

  select coalesce(jsonb_agg(jsonb_build_object(
      'id', n.id, 'position', n.position, 'body', n.body_ar
    ) order by n.position), '[]'::jsonb)
    into v_notes
  from public.order_review_notes n where n.review_id = v_review.id;

  select * into v_change from public.order_change_requests
    where request_id = p_request_id
    order by created_at desc limit 1;

  return json_build_object(
    'review', json_build_object(
      'id', v_review.id, 'round', v_review.round,
      'reviewed_at', v_review.reviewed_at,
      'reviewer_name', coalesce(v_reviewer.full_name, ''),
      'reviewer_role', coalesce(v_reviewer.kind::text, 'staff'),
      'notes', v_notes
    ),
    'change', case when v_change.id is null then null else json_build_object(
      'id', v_change.id, 'from', v_change.from_ar, 'to', v_change.to_ar,
      'saving_egp', v_change.saving_egp, 'state', v_change.state
    ) end,
    'turnaround_hours', public._config_text('quote_turnaround_hours')
  );
end $$;
revoke execute on function public.get_order_review(uuid) from public, anon;
grant execute on function public.get_order_review(uuid) to authenticated;

-- 3. get_order_contract ------------------------------------------------------
create or replace function public.get_order_contract(p_request_id uuid)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v public.requests;
  v_c public.order_contracts;
  v_prof public.profiles;
  v_offer public.quote_versions;
begin
  v := public._assert_owns_request(p_request_id);
  select * into v_c from public.order_contracts where request_id = p_request_id;
  select * into v_prof from public.profiles where id = v.customer_id;

  if not found then
    return json_build_object(
      'contract', null,
      'customer_name', coalesce(v_prof.full_name, ''),
      'customer_phone', coalesce(v_prof.phone, ''),
      'expected_hours', public._config_text('quote_turnaround_hours')
    );
  end if;

  if v_c.quote_version_id is not null then
    select * into v_offer from public.quote_versions where id = v_c.quote_version_id;
  end if;

  return json_build_object(
    'contract', json_build_object(
      'id', v_c.id, 'number', v_c.contract_number, 'issued_at', v_c.issued_at,
      'total_egp', v_c.total_egp, 'deposit_egp', v_c.deposit_egp,
      'balance_egp', v_c.balance_egp, 'product_line', v_c.product_line_ar,
      'lead_days', v_c.lead_days, 'delivery_date', v_c.delivery_date,
      'warranty_months', v_c.warranty_months,
      'replacement_days', v_c.replacement_days, 'terms', v_c.terms_ar,
      'signed_at', v_c.signed_at, 'signature_name', v_c.signature_name_ar,
      'signature_device', v_c.signature_device,
      'offer_id', v_c.quote_version_id
    ),
    'customer_name', coalesce(v_prof.full_name, ''),
    'customer_phone', coalesce(v_prof.phone, '')
  );
end $$;
revoke execute on function public.get_order_contract(uuid) from public, anon;
grant execute on function public.get_order_contract(uuid) to authenticated;

-- 4. get_order_stages --------------------------------------------------------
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

-- 5. get_order_journey -------------------------------------------------------
create or replace function public.get_order_journey(p_request_id uuid)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v public.requests;
  v_offer public.quote_versions;
  v_contract public.order_contracts;
  v_items jsonb;
  v_deposit numeric;
  v_total numeric;
  v_paid numeric := 0;
  v_last_update timestamptz;
  v_steps jsonb;
begin
  v := public._assert_owns_request(p_request_id);
  v_offer := public._latest_offer(p_request_id);

  if v_offer.id is not null then
    v_total := v_offer.total;
    select coalesce(jsonb_agg(qi.title order by qi.sort), '[]'::jsonb)
      into v_items
    from public.quote_items qi where qi.version_id = v_offer.id;
    select coalesce(sum(amount_egp) filter (where state = 'paid'), 0)
      into v_paid from public.order_payments where request_id = p_request_id;
    select amount_egp into v_deposit from public.order_payments
      where request_id = p_request_id and kind = 'deposit';
  end if;

  select * into v_contract from public.order_contracts
    where request_id = p_request_id;

  select greatest(
    coalesce((select max(reviewed_at) from public.order_reviews
              where request_id = p_request_id), '-infinity'::timestamptz),
    coalesce((select max(created_at) from public.order_stages
              where request_id = p_request_id), '-infinity'::timestamptz),
    coalesce(v.updated_at, '-infinity'::timestamptz)
  ) into v_last_update;

  -- Timeline steps with dates derived from the data that produced them.
  v_steps := jsonb_build_array(
    jsonb_build_object('key', 'received', 'date', v.submitted_at),
    jsonb_build_object('key', 'review', 'date',
      (select max(reviewed_at) from public.order_reviews
       where request_id = p_request_id)),
    jsonb_build_object('key', 'quote', 'date',
      case when v_offer.id is null then null else v_offer.created_at end,
      'offer_id', v_offer.id),
    jsonb_build_object('key', 'contract', 'date',
      case when v_contract.id is null then null else v_contract.signed_at end),
    jsonb_build_object('key', 'production', 'date',
      (select max(happened_on)::timestamptz from public.order_stages
       where request_id = p_request_id))
  );

  return json_build_object(
    'request_id', v.id,
    'order_number', v.order_number,
    'status', v.status::text,
    'title', coalesce(v.notes, ''),
    'steps', v_steps,
    'has_quote', v_offer.id is not null,
    'offer_id', v_offer.id,
    'items', coalesce(v_items, '[]'::jsonb),
    'cost', json_build_object(
      'total_egp', coalesce(v_total, 0),
      'paid_egp', v_paid,
      'remaining_egp', greatest(0, coalesce(v_total, 0) - v_paid),
      'paid_percent', case when coalesce(v_total, 0) > 0
        then round(v_paid / v_total * 100) else 0 end,
      'offer_no', v_offer.id
    ),
    'delivery', json_build_object(
      'expected_date', case when v_contract.id is null then null
        else v_contract.delivery_date end,
      'lead_days', case when v_contract.id is null then null
        else v_contract.lead_days end,
      'warranty', case when v_contract.id is null then null
        else v_contract.warranty_months || ' شهر' end
    ),
    'contract_signed', v_contract.signed_at is not null,
    'last_update', v_last_update
  );
end $$;
revoke execute on function public.get_order_journey(uuid) from public, anon;
grant execute on function public.get_order_journey(uuid) to authenticated;

-- 6. respond_to_change -------------------------------------------------------
create or replace function public.respond_to_change(
  p_change_id uuid, p_accept boolean)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v public.order_change_requests;
begin
  select * into v from public.order_change_requests
    where id = p_change_id for update;
  if not found then raise exception 'not_found'; end if;
  perform public._assert_owns_request(v.request_id);
  if v.state <> 'pending' then
    return json_build_object('state', v.state);
  end if;

  update public.order_change_requests
    set state = case when p_accept then 'accepted' else 'declined' end,
        decided_at = now(), decided_by = auth.uid()
    where id = p_change_id;

  insert into public.notifications (user_id, type, payload)
  values (
    (select customer_id from public.requests where id = v.request_id),
    'change_decision',
    jsonb_build_object(
      'request_id', v.request_id, 'change_id', p_change_id,
      'accepted', p_accept,
      'title', case when p_accept then 'تم قبول التعديل'
                    else 'تم رفض التعديل' end,
      'body', case when p_accept
        then 'الورشة هتبعتلك عرض سعر جديد.'
        else 'الطلب هيفضل على المقاس الأصلي.' end)
  );

  return json_build_object(
    'state', case when p_accept then 'accepted' else 'declined' end);
end $$;
revoke execute on function public.respond_to_change(uuid, boolean)
  from public, anon;
grant execute on function public.respond_to_change(uuid, boolean)
  to authenticated;

-- 7. sign_contract -----------------------------------------------------------
create or replace function public.sign_contract(
  p_request_id uuid, p_name_ar text, p_device text)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.requests;
  v_c public.order_contracts;
  v_hash text;
begin
  v_req := public._assert_owns_request(p_request_id);
  select * into v_c from public.order_contracts
    where request_id = p_request_id for update;
  if not found then raise exception 'err_no_contract'; end if;
  if v_c.signed_at is not null then
    return json_build_object('signed_at', v_c.signed_at, 'already', true);
  end if;

  v_hash := md5(v_c.id::text || '|' || p_name_ar || '|' || now()::text);
  update public.order_contracts
    set signed_at = now(), signed_by = auth.uid(),
        signature_name_ar = p_name_ar,
        signature_device = p_device,
        signature_hash = v_hash
    where id = v_c.id;

  insert into public.request_status_history
    (request_id, from_status, to_status, reason, changed_by)
  values (v_req.id, v_req.status, v_req.status,
          'تم توقيع العقد إلكترونيًا', auth.uid());

  return json_build_object('signed_at', now(), 'already', false);
end $$;
revoke execute on function public.sign_contract(uuid, text, text)
  from public, anon;
grant execute on function public.sign_contract(uuid, text, text)
  to authenticated;

-- ---------------------------------------------------------------------------
-- Staff functions (8-12). All require is_staff().
-- ---------------------------------------------------------------------------

-- 8. submit_order_review -----------------------------------------------------
create or replace function public.submit_order_review(
  p_request_id uuid, p_notes_ar text[], p_change jsonb)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_round int;
  v_review_id uuid;
  v_note text;
  v_i int := 0;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  if not exists (select 1 from public.requests where id = p_request_id) then
    raise exception 'not_found';
  end if;

  select coalesce(max(round), 0) + 1 into v_round
    from public.order_reviews where request_id = p_request_id;

  insert into public.order_reviews (request_id, round, reviewer_id)
    values (p_request_id, v_round, auth.uid())
    returning id into v_review_id;

  foreach v_note in array p_notes_ar loop
    v_i := v_i + 1;
    insert into public.order_review_notes (review_id, position, body_ar)
      values (v_review_id, v_i, v_note);
  end loop;

  if p_change is not null and p_change <> '{}'::jsonb then
    if exists (select 1 from public.order_change_requests
               where request_id = p_request_id and state = 'pending') then
      raise exception 'change_already_pending';
    end if;
    insert into public.order_change_requests
      (request_id, review_id, from_ar, to_ar, saving_egp)
    values (
      p_request_id, v_review_id,
      p_change ->> 'from_ar', p_change ->> 'to_ar',
      nullif(p_change ->> 'saving_egp', '')::int
    );
  end if;

  return json_build_object('review_id', v_review_id, 'round', v_round);
end $$;
revoke execute on function public.submit_order_review(uuid, text[], jsonb)
  from public, anon;
grant execute on function public.submit_order_review(uuid, text[], jsonb)
  to authenticated;

-- 9. issue_order_contract ----------------------------------------------------
create or replace function public.issue_order_contract(p_request_id uuid)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.requests;
  v_offer public.quote_versions;
  v_existing public.order_contracts;
  v_deposit numeric;
  v_total int;
  v_product text;
  v_num text;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  select * into v_req from public.requests where id = p_request_id;
  if not found then raise exception 'not_found'; end if;

  select * into v_existing from public.order_contracts
    where request_id = p_request_id;
  if found then
    return json_build_object('id', v_existing.id, 'existing', true);
  end if;

  v_offer := public._latest_offer(p_request_id);
  if v_offer.id is null then raise exception 'no_offer'; end if;

  select coalesce(sum(amount_egp) filter (where kind = 'deposit'), 0)
    into v_deposit from public.order_payments
    where request_id = p_request_id and state = 'paid';
  if v_deposit <= 0 then raise exception 'deposit_missing'; end if;

  v_total := round(v_offer.total)::int;

  select string_agg(qi.title, ' + ' order by qi.sort)
    into v_product from public.quote_items qi where qi.version_id = v_offer.id;

  v_num := 'CT-' || coalesce(v_req.order_number, upper(substr(
    replace(p_request_id::text, '-', ''), 1, 6)));

  insert into public.order_contracts (
    request_id, quote_version_id, contract_number, total_egp,
    deposit_egp, balance_egp, product_line_ar, lead_days, delivery_date,
    warranty_months, replacement_days, terms_ar)
  values (
    p_request_id, v_offer.id, v_num, v_total,
    round(v_deposit)::int, greatest(0, v_total - round(v_deposit)::int),
    coalesce(v_product, 'طلب مخصص'),
    coalesce(nullif(public._config_text('contract_lead_days'), '')::int, 25),
    current_date + coalesce(nullif(public._config_text('contract_lead_days'), '')::int, 25),
    coalesce(nullif(public._config_text('contract_warranty_months'), '')::int, 12),
    coalesce(nullif(public._config_text('contract_replacement_days'), '')::int, 14),
    public._config_text('quote_terms_ar')
  ) returning id into v_existing.id;

  return json_build_object('id', v_existing.id, 'existing', false);
end $$;
revoke execute on function public.issue_order_contract(uuid) from public, anon;
grant execute on function public.issue_order_contract(uuid) to authenticated;

-- 10. create_order_stage -----------------------------------------------------
create or replace function public.create_order_stage(
  p_request_id uuid, p_stage_key text, p_happened_on date,
  p_note_ar text, p_storage_paths text[])
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_stage_id uuid;
  v_path text;
  v_pos int := 0;
  v_requester_uid text := auth.uid()::text;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  if p_note_ar is null or btrim(p_note_ar) = '' then
    raise exception 'note_required';
  end if;
  if coalesce(array_length(p_storage_paths, 1), 0) > 6 then
    raise exception 'err_stage_limit';
  end if;
  if not exists (select 1 from public.production_stage_defs
                 where key = p_stage_key) then
    raise exception 'bad_stage';
  end if;
  if not exists (select 1 from public.requests where id = p_request_id) then
    raise exception 'not_found';
  end if;

  foreach v_path in array coalesce(p_storage_paths, '{}') loop
    if v_path is null or position(v_requester_uid in v_path) <> 1 then
      raise exception 'bad_path';
    end if;
  end loop;

  insert into public.order_stages
    (request_id, stage_key, happened_on, note_ar, created_by)
  values (p_request_id, p_stage_key, p_happened_on, p_note_ar, auth.uid())
  on conflict (request_id, stage_key) do update
    set happened_on = excluded.happened_on,
        note_ar = excluded.note_ar,
        updated_at = now()
  returning id into v_stage_id;

  delete from public.order_stage_photos where stage_id = v_stage_id;
  foreach v_path in array coalesce(p_storage_paths, '{}') loop
    v_pos := v_pos + 1;
    insert into public.order_stage_photos (stage_id, position, storage_path)
      values (v_stage_id, v_pos, v_path);
  end loop;

  return json_build_object('stage_id', v_stage_id);
end $$;
revoke execute on function public.create_order_stage(uuid, text, date, text, text[])
  from public, anon;
grant execute on function public.create_order_stage(uuid, text, date, text, text[])
  to authenticated;

-- 11. update_order_stage -----------------------------------------------------
create or replace function public.update_order_stage(
  p_stage_id uuid, p_happened_on date, p_note_ar text)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v public.order_stages;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  select * into v from public.order_stages where id = p_stage_id;
  if not found then raise exception 'not_found'; end if;
  if p_note_ar is null or btrim(p_note_ar) = '' then
    raise exception 'note_required';
  end if;
  update public.order_stages
    set happened_on = p_happened_on, note_ar = p_note_ar, updated_at = now()
    where id = p_stage_id;
  return json_build_object('stage_id', p_stage_id);
end $$;
revoke execute on function public.update_order_stage(uuid, date, text)
  from public, anon;
grant execute on function public.update_order_stage(uuid, date, text)
  to authenticated;

-- 12. delete_order_stage_photo -----------------------------------------------
create or replace function public.delete_order_stage_photo(p_photo_id uuid)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_path text;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  select storage_path into v_path from public.order_stage_photos
    where id = p_photo_id;
  if not found then raise exception 'not_found'; end if;
  delete from public.order_stage_photos where id = p_photo_id;
  delete from storage.objects
    where bucket_id = 'order-stage-photos' and name = v_path;
  return json_build_object('deleted', true);
end $$;
revoke execute on function public.delete_order_stage_photo(uuid)
  from public, anon;
grant execute on function public.delete_order_stage_photo(uuid)
  to authenticated;
