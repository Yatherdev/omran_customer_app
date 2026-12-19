-- Phase 1 — consolidated definitions of every multiply-defined function.
--
-- Each body below is copied VERBATIM from the newest migration that defines
-- the function (see supabase/FUNCTIONS.md). Nothing inside the bodies was
-- changed; only ordering was chosen so callees are defined before callers.
-- This file exists so there is one unambiguous "current" definition per
-- function — later fixes must go here or in a newer migration.
--
-- Functions included (15):
--   can_view_request, transition_request_status, _task_on_chat_message,
--   submit_request, save_journey_rooms, get_order_journey, get_order_review,
--   get_order_contract, get_order_stages, get_quote, submit_order,
--   staff_save_quote, staff_send_quote, staff_update_complaint,
--   staff_record_delivery

begin;

-- ==========================================================================
-- Source: 20261214000013_staff_visibility_by_role.sql
-- ==========================================================================

create or replace function public.can_view_request(p_request_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.requests r
    where r.id = p_request_id
      and (
        r.customer_id = auth.uid()
        or (public.is_staff() and (
          public.has_role('owner')
          or public.has_role('management')
          or public.has_role('customer_service')
          or public.has_role('expert')
          or ((public.has_role('carpenter') or public.has_role('workshop_worker'))
              and r.status in ('contracted', 'in_production',
                               'ready_for_delivery', 'delivered'))
        ))
      )
  );
$$;

-- ==========================================================================
-- Source: 20261219000001_journey_events.sql
-- ==========================================================================

create or replace function public.transition_request_status(
  p_request_id uuid,
  p_to public.request_status,
  p_reason text default null
) returns public.request_status
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_staff() then
    raise exception 'forbidden';
  end if;
  return public._transition_request_status(p_request_id, p_to, p_reason);
end;
$$;
revoke all on function public.transition_request_status(uuid, public.request_status, text) from public, anon;
grant execute on function public.transition_request_status(uuid, public.request_status, text) to authenticated;

-- ==========================================================================
-- Source: 20261207000009_chat_trigger_fixes.sql
-- ==========================================================================

create or replace function public._task_on_chat_message()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_c public.conversations; v_is_staff boolean;
begin
  -- system messages and internal staff notes never move the conversation.
  if new.kind = 'system' or coalesce(new.internal, false) then
    return new;
  end if;
  select * into v_c from public.conversations where id = new.conversation_id;
  v_is_staff := public.is_staff() or exists (
    select 1 from public.staff_members sm
    where sm.profile_id = new.sender_id and sm.is_active);
  -- sender_id is the writer; for customer messages create/refresh a task.
  if v_c.customer_id = new.sender_id and not v_is_staff then
    -- one open task per conversation, not one per message
    if not exists (
      select 1 from public.tasks t
      where t.type = 'chat_message' and t.status = 'open'
        and t.payload->>'conversation_id' = v_c.id::text
    ) then
      insert into public.tasks (type, title, request_id, priority, due_at,
                                payload)
      values ('chat_message', 'رسالة جديدة من عميل', v_c.request_id,
              'normal', now() + interval '12 hours',
              jsonb_build_object('request_id', v_c.request_id,
                                 'conversation_id', v_c.id));
    else
      update public.tasks set updated_at = now()
       where type = 'chat_message' and status = 'open'
         and payload->>'conversation_id' = v_c.id::text;
    end if;
    update public.conversations set status = 'waiting_staff',
      updated_at = now() where id = v_c.id;
  elsif v_is_staff then
    update public.conversations set status = 'waiting_customer',
      updated_at = now() where id = v_c.id;
  end if;
  return new;
end;
$$;

-- ==========================================================================
-- Source: 20261220000001_request_address_style_question.sql
-- ==========================================================================

create or replace function public.submit_request(p_request_id uuid)
returns public.requests
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.requests;
  v_area text;
begin
  select * into v_req
  from public.requests
  where id = p_request_id
  for update;

  if not found then
    raise exception 'request_not_found';
  end if;
  if v_req.customer_id is distinct from auth.uid() then
    raise exception 'not_request_owner';
  end if;
  if not (
    (v_req.draft and v_req.status = 'draft')
    or v_req.status = 'rejected'
  ) then
    raise exception 'request_already_submitted';
  end if;
  if v_req.category_id is null then
    raise exception 'category_required';
  end if;

  if exists (
    select 1
    from public.category_photo_slots s
    where s.category_id = v_req.category_id
      and s.required
      and not exists (
        select 1
        from public.request_photos p
        where p.request_id = v_req.id
          and p.slot_key = s.key
      )
  ) then
    raise exception 'required_photos_missing';
  end if;

  -- العنوان المحفوظ: is_default الأول، وأول صف بالـ sort كـ fallback.
  -- الصيغة «مدينة، شارع، علامة» — Landmark بيتساب لو فاضي.
  select nullif(btrim(concat_ws('، ',
           nullif(btrim(a.city), ''),
           nullif(btrim(a.street), ''),
           nullif(btrim(a.landmark), ''))), '')
    into v_area
    from public.customer_addresses a
   where a.customer_id = v_req.customer_id
   order by a.is_default desc, a.sort asc, a.created_at asc
   limit 1;

  -- مفيش عنوان محفوظ = نرجع لمساحة البروفايل زي ما كان.
  if v_area is null then
    select nullif(btrim(p.area), '') into v_area
      from public.profiles p
     where p.id = v_req.customer_id;
  end if;

  perform public.allow_status_change('submit_request');

  update public.requests
  set status = 'submitted',
      draft = false,
      rejection_reason = null,
      submitted_at = now(),
      area_text = coalesce(nullif(btrim(area_text), ''), v_area)
  where id = p_request_id
  returning * into v_req;

  insert into public.conversations (type, request_id, customer_id, status)
  select 'request', v_req.id, v_req.customer_id, 'open'
  where not exists (
    select 1 from public.conversations
    where request_id = v_req.id and type = 'request'
  );

  return v_req;
end;
$$;

grant execute on function public.submit_request(uuid) to authenticated;

-- ==========================================================================
-- Source: 20261220000001_request_address_style_question.sql
-- ==========================================================================

create or replace function public.save_journey_rooms(
  p_request_id uuid,
  p_rooms jsonb,
  p_category_id uuid default null
)
returns public.requests
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.requests;
  v_needs text[] := '{}';
  v_level text;
  v_seen jsonb := '{}'::jsonb;
  v_room jsonb;
  v_need text;
  v_i int;
  v_cid text;
  v_n int;
  v_key text;
  v_ready text;
  v_has_ready boolean;
  v_room_id uuid;
  v_room_ids uuid[] := '{}';
  v_kept_cats uuid[] := '{}';
  v_kept_keys text[] := '{}';
begin
  select * into v_req
  from public.requests
  where id = p_request_id
  for update;

  if not found then
    raise exception 'request_not_found';
  end if;
  if v_req.customer_id is distinct from auth.uid() then
    raise exception 'not_request_owner';
  end if;

  -- الاحتياجات بتتجمع من كل الأوض بالترتيب، من غير تكرار — نفس Set بتاع
  -- الكلاينت.
  for v_room in select value from jsonb_array_elements(p_rooms) loop
    if jsonb_typeof(v_room -> 'needs') = 'array' then
      for v_need in
        select jsonb_array_elements_text(v_room -> 'needs')
      loop
        v_need := btrim(v_need);
        if v_need <> '' and not (v_needs @> array[v_need]) then
          v_needs := v_needs || v_need;
        end if;
      end loop;
    end if;
  end loop;

  -- المستوى بيتكتب على الطلب في وضع الأوضة الواحدة بس، وبنفس ترجمة
  -- levelToDb: العربي اللي الشاشة بتكتبه → قيمة العمود.
  if jsonb_array_length(p_rooms) = 1 then
    v_level := case btrim(coalesce(p_rooms -> 0 ->> 'level', ''))
      when 'اقتصادي' then 'economy'
      when 'متوازن' then 'balanced'
      when 'فاخر' then 'premium'
      when 'رشّح لي' then 'recommend'
      else null
    end;
  end if;

  update public.requests
     set rooms = p_rooms,
         category_id = coalesce(p_category_id, category_id),
         needs = v_needs,
         level = case when v_level is not null then v_level else level end,
         -- الطراز وفتح الأبواب من أول أوضة — الفلو بقى أوضة واحدة.
         style = nullif(btrim(coalesce(p_rooms -> 0 ->> 'style', '')), ''),
         door_swing = nullif(btrim(coalesce(p_rooms -> 0 ->> 'doors', '')), '')
   where id = p_request_id
  returning * into v_req;

  -- الوحدات: صف لكل أوضة بترتيب العميل. الصف الموجود بيتحدّث في مكانه
  -- (معرّفه ما بيتغيّرش، فصور وبنود العرض المربوطة بيه ما تتوهش).
  for v_i in 0 .. jsonb_array_length(p_rooms) - 1 loop
    v_room := p_rooms -> v_i;
    v_cid := nullif(btrim(coalesce(v_room ->> 'category_id', '')), '');
    -- مفيش قسم = مفيش وحدة تتسجل.
    if v_cid is null then
      continue;
    end if;

    v_n := coalesce((v_seen ->> v_cid)::int, 0);
    v_seen := jsonb_set(v_seen, array[v_cid], to_jsonb(v_n + 1));
    v_key := case when v_n = 0 then '' else v_cid || '#' || v_n end;

    v_has_ready := v_room ? 'place_ready';
    v_ready := case
      when v_room ->> 'place_ready' in
        ('ready', 'finishing', 'under_construction', 'design_only')
        then v_room ->> 'place_ready'
      else null
    end;

    update public.request_rooms rr
       set category_id = v_cid::uuid,
           room_key = v_key,
           sort = v_i,
           notes_ar = nullif(btrim(coalesce(v_room ->> 'notes', '')), ''),
           -- القيمة بتتكتب بس لو الأوضة عندها واحدة — حفظ تاني ما يمسحش
           -- جاهزية اتسجلت قبل كده.
           place_ready = case
             when v_has_ready then v_ready
             else rr.place_ready
           end
     where rr.request_id = p_request_id
       and rr.category_id = v_cid::uuid
       and rr.room_key = v_key
    returning id into v_room_id;

    if v_room_id is null then
      insert into public.request_rooms
        (request_id, category_id, room_key, sort, notes_ar, place_ready)
      values
        (p_request_id, v_cid::uuid, v_key, v_i,
         nullif(btrim(coalesce(v_room ->> 'notes', '')), ''),
         v_ready)
      returning id into v_room_id;
    end if;

    v_room_ids[v_i + 1] := v_room_id;
    v_kept_cats := v_kept_cats || v_cid::uuid;
    v_kept_keys := v_kept_keys || v_key;
  end loop;

  -- الوحدات اللي اتشالت من الطلب بتتشال هي ومقاساتها (cascade).
  delete from public.request_rooms rr
   where rr.request_id = p_request_id
     and not exists (
       select 1
         from unnest(v_kept_cats, v_kept_keys) as k(cat, key)
        where k.cat = rr.category_id
          and k.key = rr.room_key
     );

  -- مقاسات كل أوضة مربوطة بصفها: بتمسح القديم وتكتب الجديد في نفس
  -- النداء. الأوضة اللي مالهاش صف (لسه مختارتش قسم) مالهاش مقاسات.
  for v_i in 0 .. jsonb_array_length(p_rooms) - 1 loop
    v_room := p_rooms -> v_i;
    v_room_id := v_room_ids[v_i + 1];
    if v_room_id is null
       or jsonb_typeof(v_room -> 'fields') is distinct from 'object' then
      continue;
    end if;

    delete from public.request_field_values
     where request_id = p_request_id
       and room_id = v_room_id;

    insert into public.request_field_values
      (request_id, room_id, field_key, label_ar, value_cm, source, sort)
    select p_request_id,
           v_room_id,
           f.key,
           case
             when jsonb_typeof(f.value -> 'label') = 'string'
               then f.value ->> 'label'
             else f.key
           end,
           case
             when jsonb_typeof(f.value -> 'value_cm') = 'number'
               then (f.value ->> 'value_cm')::numeric
             else null
           end,
           case
             when f.value ->> 'source' in ('measured', 'estimated', 'unknown')
               then f.value ->> 'source'
             else 'unknown'
           end,
           v_i * 100 + row_number() over (order by f.key) - 1
      from jsonb_each(v_room -> 'fields') as f(key, value)
     where jsonb_typeof(f.value) = 'object';
  end loop;

  return v_req;
end;
$$;

grant execute on function public.save_journey_rooms(uuid, jsonb, uuid)
  to authenticated;

-- ==========================================================================
-- Source: 20261220000001_request_address_style_question.sql
-- ==========================================================================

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

  -- الخطوات الست بترتيبها، والتاريخ بتاع كل واحدة من حدثها:
  -- received=submitted_at، review=آخر مراجعة، quote=تاريخ العرض الحالي،
  -- contract=signed_at، payment=أول دفعة اتدفعت، production=آخر مرحلة.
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
    jsonb_build_object('key', 'payment', 'date',
      (select min(paid_at) from public.order_payments
       where request_id = p_request_id and state = 'paid')),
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

-- ==========================================================================
-- Source: 20261215000024_review_notes_room_replies.sql
-- ==========================================================================

create or replace function public.get_order_review(p_request_id uuid)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_review public.order_reviews;
  v_reviewer public.profiles;
  v_notes jsonb;
  v_general jsonb;
  v_rooms jsonb;
  v_changes jsonb;
  v_conversation uuid;
begin
  perform public._assert_owns_request(p_request_id);

  select id into v_conversation from public.conversations
    where request_id = p_request_id and customer_id = auth.uid()
    order by created_at limit 1;

  select * into v_review from public.order_reviews
    where request_id = p_request_id
    order by round desc limit 1;

  if not found then
    return json_build_object(
      'review', null,
      'changes', '[]'::jsonb,
      'general_notes', '[]'::jsonb,
      'rooms', '[]'::jsonb,
      'conversation_id', v_conversation,
      'turnaround_hours', public._config_text('quote_turnaround_hours'));
  end if;

  select * into v_reviewer from public.profiles where id = v_review.reviewer_id;

  -- الشكل المسطح القديم — شاشة متابعة الطلب بتقرا منه.
  select coalesce(jsonb_agg(jsonb_build_object(
      'id', n.id, 'position', n.position, 'body', n.body_ar)
      order by n.position), '[]'::jsonb)
    into v_notes
  from public.order_review_notes n where n.review_id = v_review.id;

  -- ملاحظات على الطلب كله (من غير أوضة).
  select coalesce(jsonb_agg(jsonb_build_object(
      'id', n.id, 'position', n.position, 'body', n.body_ar,
      'reply', case when r.id is null then null else jsonb_build_object(
        'id', r.id, 'body', r.body_ar, 'state', r.state) end)
      order by n.position), '[]'::jsonb)
    into v_general
  from public.order_review_notes n
  left join public.order_review_note_replies r on r.note_id = n.id
  where n.review_id = v_review.id
    and n.room_id is null;

  -- الأوض: كل أوضة في الطلب ومعاها ملاحظاتها وصورها وتعليقات كل صورة.
  select coalesce(jsonb_agg(room_json order by sort), '[]'::jsonb)
    into v_rooms
  from (
    select rr.sort, jsonb_build_object(
      'room_id', rr.id,
      'name', c.name_ar,
      'sort', rr.sort,
      'notes', coalesce((
        select jsonb_agg(jsonb_build_object(
          'id', n.id, 'position', n.position, 'body', n.body_ar,
          'reply', case when r.id is null then null else jsonb_build_object(
            'id', r.id, 'body', r.body_ar, 'state', r.state) end)
          order by n.position)
        from public.order_review_notes n
        left join public.order_review_note_replies r on r.note_id = n.id
        where n.review_id = v_review.id
          and n.room_id = rr.id
      ), '[]'::jsonb),
      'photos', coalesce((
        select jsonb_agg(jsonb_build_object(
          'id', p.id, 'storage_path', p.storage_path, 'sort', p.sort,
          'annotations', coalesce(p.annotations, '[]'::jsonb))
          order by p.sort, p.created_at)
        from public.request_photos p
        where p.request_id = p_request_id
          and p.room_index = rr.sort
      ), '[]'::jsonb)
    ) as room_json
    from public.request_rooms rr
    join public.categories c on c.id = rr.category_id
    where rr.request_id = p_request_id
  ) t;

  select coalesce(jsonb_agg(jsonb_build_object(
      'id', c.id, 'from', c.from_ar, 'to', c.to_ar,
      'saving_egp', c.saving_egp, 'state', c.state,
      'decided_at', c.decided_at, 'created_at', c.created_at
    ) order by c.created_at), '[]'::jsonb)
    into v_changes
  from public.order_change_requests c
  where c.request_id = p_request_id;

  return json_build_object(
    'review', jsonb_build_object(
      'id', v_review.id, 'round', v_review.round,
      'reviewed_at', v_review.reviewed_at,
      'reviewer_id', v_review.reviewer_id,
      'reviewer_name', coalesce(v_reviewer.full_name, ''),
      'reviewer_role', coalesce(v_reviewer.kind::text, 'staff'),
      'notes', v_notes),
    'general_notes', v_general,
    'rooms', v_rooms,
    'changes', v_changes,
    'conversation_id', v_conversation,
    'turnaround_hours', public._config_text('quote_turnaround_hours'));
end $$;
revoke execute on function public.get_order_review(uuid) from public, anon;
grant execute on function public.get_order_review(uuid) to authenticated;

-- ==========================================================================
-- Source: 20261216000008_contract_payments.sql
-- ==========================================================================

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
  v_payments jsonb;
begin
  v := public._assert_owns_request(p_request_id);
  select * into v_c from public.order_contracts where request_id = p_request_id;
  select * into v_prof from public.profiles where id = v.customer_id;

  if not found then
    return json_build_object(
      'contract', null,
      'order_number', v.order_number,
      'customer_name', coalesce(v_prof.full_name, ''),
      'customer_phone', coalesce(v_prof.phone, ''),
      'expected_hours', public._config_text('quote_turnaround_hours')
    );
  end if;

  if v_c.quote_version_id is not null then
    select * into v_offer from public.quote_versions where id = v_c.quote_version_id;
  end if;

  -- The payment rows of this contract's quote version. Same shape as
  -- get_order_payments(): amount, percent, state and due_now all come from
  -- order_payments + the request status, never from the client.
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
             and public.payment_stage_reached(p.kind, v.status::text)
         ) order by case p.kind
                      when 'deposit' then 1
                      when 'making' then 2
                      when 'delivery' then 3
                      else 4
                    end), '[]'::jsonb)
    into v_payments
  from public.order_payments p
  where p.request_id = p_request_id
    and (v_c.quote_version_id is null
         or p.quote_version_id = v_c.quote_version_id);

  return json_build_object(
    'contract', json_build_object(
      'id', v_c.id, 'number', v.order_number, 'issued_at', v_c.issued_at,
      'total_egp', v_c.total_egp, 'deposit_egp', v_c.deposit_egp,
      'balance_egp', v_c.balance_egp, 'product_line', v_c.product_line_ar,
      'lead_days', v_c.lead_days, 'delivery_date', v_c.delivery_date,
      'warranty_months', v_c.warranty_months,
      'replacement_days', v_c.replacement_days, 'terms', v_c.terms_ar,
      'signed_at', v_c.signed_at, 'signature_name', v_c.signature_name_ar,
      'signature_device', v_c.signature_device,
      'offer_id', v_c.quote_version_id,
      'payments', v_payments
    ),
    'order_number', v.order_number,
    'customer_name', coalesce(v_prof.full_name, ''),
    'customer_phone', coalesce(v_prof.phone, '')
  );
end $$;
revoke execute on function public.get_order_contract(uuid) from public, anon;
grant execute on function public.get_order_contract(uuid) to authenticated;

-- ==========================================================================
-- Source: 20261219000001_journey_events.sql
-- ==========================================================================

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
  v_staff boolean;
  v_hidden text[] := '{}';
begin
  v := public._assert_owns_request(p_request_id);
  v_staff := public.is_staff();
  if not v_staff then
    v_hidden := array['in_workshop', 'assembly'];
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
      'key', d.key, 'position', d.position) order by d.position), '[]'::jsonb)
    into v_defs
    from public.production_stage_defs d
   where d.key <> all (v_hidden);

  select count(*) into v_count
    from public.production_stage_defs d
   where d.key <> all (v_hidden);

  if v_staff then
    select d.position into v_idx
      from public.order_stages s
      join public.production_stage_defs d on d.key = s.stage_key
     where s.request_id = p_request_id
     order by d.position desc limit 1;
    select coalesce(max(d.position), 0) into v_done
      from public.order_stages s
      join public.production_stage_defs d on d.key = s.stage_key
     where s.request_id = p_request_id;
  else
    -- للعميل العدّادات بتتحسب على المراحل الظاهرة بس.
    select count(*) into v_done
      from public.order_stages s
     where s.request_id = p_request_id
       and s.stage_key <> all (v_hidden);
    select count(*) into v_idx
      from public.production_stage_defs d
     where d.key <> all (v_hidden)
       and d.position <= coalesce((
         select max(dd.position)
           from public.order_stages s
           join public.production_stage_defs dd on dd.key = s.stage_key
          where s.request_id = p_request_id
            and s.stage_key <> all (v_hidden)), 0);
  end if;

  v_current := null;
  select s.stage_key into v_current
    from public.order_stages s
   where s.request_id = p_request_id
     and s.stage_key <> all (v_hidden)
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
   where s.request_id = p_request_id
     and s.stage_key <> all (v_hidden);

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

-- ==========================================================================
-- Source: 20261216000006_three_payment_stages.sql
-- ==========================================================================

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

-- ==========================================================================
-- Source: 20261216000007_three_payment_obligations.sql
-- ==========================================================================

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

-- ==========================================================================
-- Source: 20261216000006_three_payment_stages.sql
-- ==========================================================================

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

revoke all on function public.staff_save_quote(uuid, jsonb, date, text, text, uuid, text, text, text, text, jsonb, int, int, int, int) from public, anon;
grant execute on function public.staff_save_quote(uuid, jsonb, date, text, text, uuid, text, text, text, text, jsonb, int, int, int, int) to authenticated;

-- ==========================================================================
-- Source: 20261216000004_quote_flow_rpcs.sql
-- ==========================================================================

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

-- ==========================================================================
-- Source: 20261214000004_complaint_staff_note.sql
-- ==========================================================================

create or replace function public.staff_update_complaint(
  p_complaint_id uuid, p_status text, p_note text default null
) returns void language plpgsql security definer set search_path = public as $$
declare
  v_note text := nullif(btrim(coalesce(p_note, '')), '');
begin
  if not (public.is_staff() and public.has_permission('handle_complaints')) then
    raise exception 'forbidden';
  end if;
  if p_status not in ('open', 'in_progress', 'resolved') then
    raise exception 'bad_status';
  end if;
  if p_status = 'resolved' and v_note is null then
    raise exception 'note_required';
  end if;
  update public.complaints
     set status = p_status,
         staff_note = coalesce(v_note, staff_note),
         staff_note_at = case when v_note is not null then now()
                              else staff_note_at end,
         resolved_at = case when p_status = 'resolved' then now()
                            else resolved_at end,
         resolved_by = case when p_status = 'resolved' then auth.uid()
                            else resolved_by end
   where id = p_complaint_id;
end;
$$;
revoke all on function public.staff_update_complaint(uuid, text, text) from public, anon;
grant execute on function public.staff_update_complaint(uuid, text, text) to authenticated;

-- ==========================================================================
-- Source: 20261218000001_glass_features.sql
-- ==========================================================================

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

commit;
