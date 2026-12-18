-- ---------------------------------------------------------------------------
-- save_journey_rooms: القسم بيتحدد على السيرفر.
--
-- الشاشة بتبعت اسم القسم دايمًا (name_ar) وp_category_id لو عرفه. الدالة
-- بتحل القسم من الكتالوج المرئي لو الـid مش موجود، وبترمي missing_category
-- بدل ما تكتب NULL أو صف وحدة من غير قسم. الأقسام المخفية
-- (customer_visible = false) أو الموقوفة (active = false) مش بتتاخد.
-- ---------------------------------------------------------------------------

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
         style = nullif(btrim(coalesce(p_rooms -> 0 ->> 'style', '')), ''),
         door_swing = nullif(btrim(coalesce(p_rooms -> 0 ->> 'doors', '')), '')
   where id = p_request_id
  returning * into v_req;

  -- الوحدات: صف لكل أوضة بترتيب العميل. الصف الموجود بيتحدّث في مكانه
  -- (معرّفه ما بيتغيّرش، فصور وبنود العرض المربوطة بيه ما تتوهش).
  for v_i in 0 .. jsonb_array_length(p_rooms) - 1 loop
    v_room := p_rooms -> v_i;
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
      raise exception 'missing_category'
        using errcode = 'P0001',
              hint = coalesce(v_room ->> 'name_ar', '');
    end if;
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
