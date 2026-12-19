-- ---------------------------------------------------------------------------
-- المرحلة ٢ — المسار الحرج للرحلة
--
-- ٢-١  رقم الطلب بيتولد تلقائيًا (sequence + trigger + ترقيم الـ٢١ القديمة).
-- ٢-٢  فحص الصور المطلوبة بيتشال من submit_request (قرار أحمد: صور المكان اختيارية).
-- ٢-٣  صور الأوض بتتربط بمعرّف الأوضة (room_id) مش بترتيبها، مع احتياطي للقديم.
-- ٢-٤  الأوضة اللي من غير قسم بترفض الحفظ برسالة واضحة بدل ما تختفي،
--      ومراجعة الفريق بقت left join فالأوضة تظهر باسم «بدون قسم».
-- ٢-٥  الطلب بيتقفل بعد الإرسال — التعديل في المسودة والمرفوض بس.
-- ٢-٦  الحفظ ما بيمسحش اللي قبله: حمولة فاضية بترفض، وstyle/doors بيتكتبوا
--      بس لو المفتاح موجود، والحذف بقى صريح (p_removed_room_ids).
--
-- الترتيب مهم: الدوال بتتعاد تعريفها قبل الترقيم والتعبئة.
-- ---------------------------------------------------------------------------

begin;

-- ===========================================================================
-- ٢-١. رقم الطلب: تسلسل + تريجر + ترقيم الطلبات القديمة
-- ===========================================================================
create sequence if not exists public.order_number_seq start 1000;

create or replace function public.set_order_number()
returns trigger
language plpgsql
as $$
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

-- الـ٢١ طلب اللي في الإنتاج بلا رقم — بياخدوا أرقام من نفس التسلسل.
update public.requests
   set order_number = 'OM-' || lpad(nextval('public.order_number_seq')::text, 6, '0')
 where order_number is null or btrim(order_number) = '';

-- ===========================================================================
-- ٢-٢. submit_request: نفس الدالة بدون فحص الصور المطلوبة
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
-- ٢-٣ + ٢-٤. get_order_review_v2: ربط الصور بمعرّف الأوضة، والأوضة بلا قسم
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
      'name', coalesce(c.name_ar, 'بدون قسم'),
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
          -- ٢-٣: الربط بمعرّف الأوضة مش بترتيبها. room_index احتياطي
          -- للصور القديمة اللي اتسجلت قبل ما العميل يكتب room_id.
          and (p.room_id = rr.id
               or (p.room_id is null and p.room_index = rr.sort))
      ), '[]'::jsonb)
    ) as room_json
    from public.request_rooms rr
    -- ٢-٤: أوضة من غير قسم تفضل ظاهرة بدل ما تختفي.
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
-- ٢-٤ + ٢-٥ + ٢-٦. save_journey_rooms: قسم مطلوب، قفل بعد الإرسال،
--                    وحفظ ما بيمسحش اللي قبله
-- ===========================================================================
-- التوقيع بقى فيه p_removed_room_ids، فلازم نشيل النسخة القديمة الأول
-- (وإلا يبقى فيه نسختين والنداء بثلاث باراميترات يبقى غامض).
drop function if exists public.save_journey_rooms(uuid, jsonb, uuid);


create or replace function public.save_journey_rooms(
  p_request_id uuid,
  p_rooms jsonb,
  p_category_id uuid default null,
  p_removed_room_ids uuid[] default null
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
         -- ٢-٦: القيمة بتتكتب بس لو المفتاح موجود في الحمولة، عشان حفظ
         -- شاشة تانية ما يمسحش اللي اتسجل قبل كده.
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

  -- الوحدات: صف لكل أوضة بترتيب العميل. الصف الموجود بيتحدّث في مكانه
  -- (معرّفه ما بيتغيّرش، فصور وبنود العرض المربوطة بيه ما تتوهش).
  for v_i in 0 .. jsonb_array_length(p_rooms) - 1 loop
    v_room := p_rooms -> v_i;
    v_cid := nullif(btrim(coalesce(v_room ->> 'category_id', '')), '');
    -- ٢-٤: أوضة من غير قسم كانت بتتخطى بصمت وتختفي من الفريق.
    -- دلوقتي الحفظ بيفشل برسالة واضحة بدل ما الشغل يضيع.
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
  -- ٢-٦: الحذف بقى صريح — بنحذف بس اللي العميل بعت إنه شاله. لو ما بعتش
  -- القايمة (null) بنرجع للسلوك القديم (أي وحدة مش في الحمولة تتشال) عشان
  -- التطبيق الحالي ما يتكسرش.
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

revoke all on function public.save_journey_rooms(uuid, jsonb, uuid, uuid[]) from public, anon;
grant execute on function public.save_journey_rooms(uuid, jsonb, uuid, uuid[]) to authenticated;

-- ===========================================================================
-- ٢-٣. تعبئة room_id للصور القديمة من ترتيب الأوضة (مرة واحدة)
-- ===========================================================================
update public.request_photos p
   set room_id = rr.id
  from public.request_rooms rr
 where rr.request_id = p.request_id
   and p.room_id is null
   and p.room_index = rr.sort;

commit;
