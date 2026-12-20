-- ربط الصور بالأوضة، وقايمة صور كل أوضة من مصدر واحد
--
-- المشكلة: الصور بتترفع قبل ما صف الأوضة يتسجل (العميل بيصوّر الأول)،
-- فـ request_photos.room_id بيفضل null. التطبيق كان بيكتب photo_ids في
-- requests.rooms من ذاكرته، ولو الحفظ اتأخر أو فشل بتفضل [] — فالفريق
-- يشوف «٠ صور» والصور موجودة.
--
-- الحل: الدالة بتربط أي صورة من غير room_id بصف أوضتها (بنفس room_index)،
-- وبعدها بتكتب photo_ids لكل أوضة من request_photos نفسها — مش من الحمولة.

create or replace function public.save_journey_rooms(
  p_request_id uuid,
  p_rooms jsonb,
  p_category_id uuid default null,
  p_removed_room_ids uuid[] default null
)
returns public.requests
language plpgsql
security definer
set search_path to 'public'
as $function$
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

  -- ٢-٥: الطلب بيتقفل بعد الإرسال. التعديل مسموح في المسودة والمرفوض بس.
  if v_req.status not in ('draft', 'rejected') then
    raise exception 'request_locked';
  end if;

  -- ٢-٦: حمولة فاضية مش معناها «امسح كل الأوض».
  if p_rooms is null
     or jsonb_typeof(p_rooms) is distinct from 'array'
     or jsonb_array_length(p_rooms) = 0 then
    raise exception 'rooms_required';
  end if;

  -- الاحتياجات بتتجمع من كل الأوض بالترتيب، من غير تكرار.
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

  -- المستوى بيتكتب على الطلب في وضع الأوضة الواحدة بس.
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
         style = case
           when p_rooms -> 0 ? 'style'
             then nullif(btrim(coalesce(p_rooms -> 0 ->> 'style', '')), '')
           else style
         end,
         door_swing = case
           when p_rooms -> 0 ? 'doors'
             then nullif(btrim(coalesce(p_rooms -> 0 ->> 'doors', '')), '')
           else door_swing
         end
   where id = p_request_id
  returning * into v_req;

  -- الوحدات: صف لكل أوضة بترتيب العميل.
  for v_i in 0 .. jsonb_array_length(p_rooms) - 1 loop
    v_room := p_rooms -> v_i;
    v_cid := nullif(btrim(coalesce(v_room ->> 'category_id', '')), '');
    if v_cid is null then
      raise exception 'category_required_for_room';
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
  if p_removed_room_ids is not null then
    if coalesce(array_length(p_removed_room_ids, 1), 0) > 0 then
      delete from public.request_rooms rr
       where rr.request_id = p_request_id
         and rr.id = any(p_removed_room_ids);
    end if;
  else
    delete from public.request_rooms rr
     where rr.request_id = p_request_id
       and not exists (
         select 1
           from unnest(v_kept_cats, v_kept_keys) as k(cat, key)
          where k.cat = rr.category_id
            and k.key = rr.room_key
       );
  end if;

  -- ٢-٧: الصورة اللي اترفعت قبل ما صف الأوضة يتسجل بتتربط بيه هنا.
  -- room_index في الصورة = ترتيب الأوضة في الطلب.
  update public.request_photos p
     set room_id = rr.id
    from public.request_rooms rr
   where p.request_id = p_request_id
     and p.room_id is null
     and rr.request_id = p_request_id
     and rr.sort = p.room_index;

  -- مقاسات كل أوضة مربوطة بصفها.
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

  -- ٢-٨: photo_ids لكل أوضة من request_photos نفسها — المصدر الواحد.
  -- (كانت بتتكتب من ذاكرة التطبيق، فأي حفظ متأخر أو فاشل يخليها فاضية.)
  update public.requests r
     set rooms = (
       select jsonb_agg(
                jsonb_set(
                  t.room_row,
                  '{photo_ids}',
                  coalesce((
                    select jsonb_agg(p.id order by p.sort, p.created_at)
                      from public.request_photos p
                     where p.request_id = p_request_id
                       and p.room_id = rr.id
                       and p.kind <> 'place'
                  ), '[]'::jsonb)
                )
                order by t.ord
              )
         from jsonb_array_elements(r.rooms) with ordinality as t(room_row, ord)
         left join public.request_rooms rr
           on rr.request_id = p_request_id
          and rr.sort = t.ord - 1
     )
   where r.id = p_request_id
     and jsonb_array_length(coalesce(r.rooms, '[]'::jsonb)) > 0;

  select * into v_req from public.requests where id = p_request_id;
  return v_req;
end;
$function$;

-- مرة واحدة: نفس الربط للطلبات اللي اتسجلت قبل كده.
update public.request_photos p
   set room_id = rr.id
  from public.request_rooms rr
 where p.room_id is null
   and rr.request_id = p.request_id
   and rr.sort = p.room_index;

update public.requests r
   set rooms = (
     select jsonb_agg(
              jsonb_set(
                t.room_row,
                '{photo_ids}',
                coalesce((
                  select jsonb_agg(p.id order by p.sort, p.created_at)
                    from public.request_photos p
                   where p.request_id = r.id
                     and p.room_id = rr.id
                     and p.kind <> 'place'
                ), '[]'::jsonb)
              )
              order by t.ord
            )
       from jsonb_array_elements(r.rooms) with ordinality as t(room_row, ord)
       left join public.request_rooms rr
         on rr.request_id = r.id
        and rr.sort = t.ord - 1
   )
 where jsonb_array_length(coalesce(r.rooms, '[]'::jsonb)) > 0;
