-- ---------------------------------------------------------------------------
-- طلب واحد: عنوان من العناوين المحفوظة + الطراز وفتح الأبواب على requests +
-- سؤال الفريق في get_order_journey.
--
-- ١. submit_request: الـ area_text بيتكتب من customer_addresses (الافتراضي،
--    وأول صف بالـ sort كـ fallback)، وprofiles.area آخر fallback.
-- ٢. save_journey_rooms: أول أوضة بتكتب requests.style وrequests.door_swing.
-- ٣. get_order_journey: مفتاح customer_question = آخر رسالة غير داخلية في
--    محادثة الطلب لو المرسل staff (سؤال/team لسه مستني رد العميل).
-- ---------------------------------------------------------------------------

-- ١. submit_request: العنوان من العناوين المحفوظة.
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

-- ٢. save_journey_rooms: نفس الدالة، بس بتكتب كمان style وdoor_swing من
--    أول أوضة (الفلو بقى أوضة واحدة).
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

-- ٣. get_order_journey: نفس الدالة + customer_question. السؤال = آخر رسالة
--    غير داخلية في محادثة الطلب، وبترجع بس لو المرسل من الفريق — يعني فيه
--    رد مستني العميل. مفيش عمود سؤال مخصص في السكيما؛ المحادثة هي المصدر.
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
    'customer_question', (
      select case when sp.kind = 'staff' then msg.body end
        from (
          select m.body, m.sender_id
            from public.messages m
            join public.conversations c on c.id = m.conversation_id
           where c.request_id = v.id
             and c.type = 'request'
             and not m.internal
           order by m.created_at desc
           limit 1
        ) msg
        join public.profiles sp on sp.id = msg.sender_id
    ),
    'last_update', v_last_update
  );
end $$;
revoke execute on function public.get_order_journey(uuid) from public, anon;
grant execute on function public.get_order_journey(uuid) to authenticated;
