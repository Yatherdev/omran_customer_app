-- ---------------------------------------------------------------------------
-- Phase 2 — journey critical path.
--
-- ٢.١ رقم طلب رسمي: sequence + trigger + backfill للـ٢١ صف الموجودين.
-- ٢.٢ submit_request: شيل فحص required_photos_missing (العميل بيرفع الصور
--     من غير slot_key فالفحص ميقدرش يعدّي أبداً).
-- ٢.٣ get_order_review_v2: الصور بتتربط بالأوضة بـ room_id، ورجوع
--     لـ room_index للصور القديمة اللي room_id فيها null.
-- ٢.٤ save_journey_rooms: أوضة من غير قسم = خطأ واضح (category_required_for_room)
--     + استرجاع حل القسم بالاسم اللي ٢٠٢٦١٢٢٠٠٠٠٠١ كان شاله بالغلط.
--     get_order_review_v2: join categories بقى left join.
-- ٢.٥ save_journey_rooms: الطلب المقفول (مش draft/rejected) يرفض الحفظ
--     بـ request_locked.
-- ٢.٦ save_journey_rooms: p_rooms فاضية مرفوضة (rooms_required)، والمسح بقى
--     بالـ ids اللي العميل بيشيلها بس (p_removed_room_ids)، وstyle/door_swing
--     بيتكتبوا بس لو المفتاح موجود في الحمولة.
begin;

-- ===========================================================================
-- ٢.١ Order number generation
-- ===========================================================================

create sequence if not exists public.order_number_seq start 1000;

create or replace function public.set_order_number()
returns trigger language plpgsql as $$
begin
  if new.order_number is null or btrim(new.order_number) = '' then
    new.order_number := 'OM-' || lpad(nextval('public.order_number_seq')::text, 6, '0');
  end if;
  return new;
end $$;

drop trigger if exists requests_order_number on public.requests;
create trigger requests_order_number
  before insert on public.requests
  for each row execute function public.set_order_number();

update public.requests
   set order_number = 'OM-' || lpad(nextval('public.order_number_seq')::text, 6, '0')
 where order_number is null or btrim(order_number) = '';

-- ===========================================================================
-- ٢.٢ submit_request — نفس نسخة ٢٠٢٦١٢٢٢٠٠٠٠٠٢ بالظبط، ناقص بلوك
--     required_photos_missing بس. مفيش أي تغيير تاني.
-- ===========================================================================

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

-- ===========================================================================
-- ٢.٣ + ٢.٤ get_order_review_v2 — نفس نسخة ٢٠٢٦١٢١٦٠٠٠٠٠١ بالظبط،
--     بتغييرين بس:
--       ١. ربط الصور: room_id الأول، ورجوع لـ room_index للصور القديمة.
--       ٢. categories بقى left join واسم الأوضة بيرجع «أوضة بدون قسم»
--          لو القسم مش موجود.
-- ===========================================================================

create or replace function public.get_order_review_v2(p_request_id uuid)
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
      'name', coalesce(c.name_ar, 'أوضة بدون قسم'),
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
          'annotations', (
            select coalesce(jsonb_agg(t.a order by t.ord), '[]'::jsonb)
            from jsonb_array_elements(coalesce(p.annotations, '[]'::jsonb))
                 with ordinality as t(a, ord)
            where t.a ? 'sent_at'
          ))
          order by p.sort, p.created_at)
        from public.request_photos p
        where p.request_id = p_request_id
          and (p.room_id = rr.id
               or (p.room_id is null and p.room_index = rr.sort))
      ), '[]'::jsonb)
    ) as room_json
    from public.request_rooms rr
    left join public.categories c on c.id = rr.category_id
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
revoke execute on function public.get_order_review_v2(uuid) from public, anon;
grant execute on function public.get_order_review_v2(uuid) to authenticated;

-- ===========================================================================
-- ٢.٤ (أ) + ٢.٥ + ٢.٦ save_journey_rooms — نفس نسخة ٢٠٢٦١٢٢٢٠٠٠٠٠٢،
--     بالتغييرات المطلوبة بس:
--       * request_locked لو الطلب مش draft/rejected.
--       * rooms_required لو الحمولة فاضية.
--       * استرجاع حل القسم بالاسم (كان موجود في ٢٠٢٦١٢١٨٠٠٠٠٠٢ واتشال
--         بالغلط في ٢٠٢٦١٢٢٠٠٠٠٠١) + category_required_for_room بدل
--         التجاوز الصامت — الخيار (أ) في البند ٢.٤.
--       * العناصر الفاضية {} (حشو saveRoom القديم) بتتخطى زي زمان.
--       * المسح بقى بـ p_removed_room_ids بس، مع حارس يمنع مسح صف
--         اتكتب في نفس النداء.
--       * style/door_swing بيتكتبوا بس لو المفتاح موجود في الحمولة.
-- ===========================================================================

drop function if exists public.save_journey_rooms(uuid, jsonb, uuid);

create or replace function public.save_journey_rooms(
  p_request_id uuid,
  p_rooms jsonb,
  p_category_id uuid default null,
  p_removed_room_ids uuid[] default '{}'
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
  v_upserted uuid[] := '{}';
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

  -- الطلب اللي اتبعت للورشة مقفول: مفيش إعادة كتابة للأوض والمقاسات بعد
  -- ما الفريق سعّرها.
  if v_req.status not in ('draft', 'rejected') then
    raise exception 'request_locked';
  end if;

  -- حمولة فاضية = مسح كل الأوض بالغلط. الحذف بيحصل بالـ ids بس.
  if p_rooms is null or jsonb_array_length(p_rooms) = 0 then
    raise exception 'rooms_required';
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
         category_id = coalesce(
           p_category_id,
           category_id,
           (select c.id
              from public.categories c
             where btrim(c.name_ar) =
                   btrim(coalesce(p_rooms -> 0 ->> 'name_ar', ''))
               and c.active
               and c.customer_visible
             limit 1)
         ),
         needs = v_needs,
         level = case when v_level is not null then v_level else level end,
         -- الطراز وفتح الأبواب من أول أوضة — الفلو بقى أوضة واحدة.
         -- بيتكتبوا بس لو المفتاح موجود في الحمولة: حفظ تاني ناقص المفتاح
         -- ما يمسحش قيمة اتسجلت قبل كده.
         style = case when p_rooms -> 0 ? 'style'
                      then nullif(btrim(coalesce(p_rooms -> 0 ->> 'style', '')), '')
                      else style end,
         door_swing = case when p_rooms -> 0 ? 'doors'
                           then nullif(btrim(coalesce(p_rooms -> 0 ->> 'doors', '')), '')
                           else door_swing end
   where id = p_request_id
  returning * into v_req;

  -- الوحدات: صف لكل أوضة بترتيب العميل. الصف الموجود بيتحدّث في مكانه
  -- (معرّفه ما بيتغيّرش، فصور وبنود العرض المربوطة بيه ما تتوهش).
  for v_i in 0 .. jsonb_array_length(p_rooms) - 1 loop
    v_room := p_rooms -> v_i;

    -- عنصر فاضي {} = حشو من المسار القديم (saveRoom بيملا الفجوات)،
    -- مش أوضة — بيتخطى زي ما الدالة كانت بتعمل.
    if v_room = '{}'::jsonb then
      continue;
    end if;

    v_cid := nullif(btrim(coalesce(v_room ->> 'category_id', '')), '');
    -- القسم ممكن ييجي بالاسم بس (الشاشة بتبعت الاسم دايمًا): بنحله هنا
    -- من الكتالوج المرئي. الأقسام المخفية مش بتتاخد.
    if v_cid is null then
      select c.id::text into v_cid
      from public.categories c
      where btrim(c.name_ar) = btrim(coalesce(v_room ->> 'name_ar', ''))
        and c.active
        and c.customer_visible
      limit 1;
    end if;
    if v_cid is null then
      raise exception 'category_required_for_room'
        using errcode = 'P0001',
              hint = coalesce(v_room ->> 'name_ar', '');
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
    v_upserted := v_upserted || v_room_id;
  end loop;

  -- المسح بقى بالأوض اللي العميل شالها بس (p_removed_room_ids). أي صف تاني
  -- — حتى لو مش موجود في الحمولة — بيفضل. والحارس بيمنع مسح صف اتعمل
  -- upsert في نفس النداء (لو العميل حسب الـ id قبل ما الصف يتكتب).
  delete from public.request_rooms rr
   where rr.request_id = p_request_id
     and rr.id = any(p_removed_room_ids)
     and rr.id <> all (v_upserted);

  -- مقاسات كل أوضة مربوطة بصفها: بتمسح القديم وتكتب الجديد في نفس
  -- النداء. الأوضة اللي مالهاش صف (عنصر فاضي) مالهاش مقاسات.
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

revoke all on function public.save_journey_rooms(uuid, jsonb, uuid, uuid[]) from public, anon;
grant execute on function public.save_journey_rooms(uuid, jsonb, uuid, uuid[]) to authenticated;

commit;
