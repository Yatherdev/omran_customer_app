-- ---------------------------------------------------------------------------
-- «التخزين في المطبخ» بيتدمج في «إيه اللي محتاجه في المطبخ؟»
--
-- قرار المالك: مفيش سؤال تخزين لوحده. «أدراج» و«ضلف» بقوا اختيارين جوه
-- سؤال الاحتياجات، والسؤال المستقل اتشال من الشاشة.
--
-- اللي بيحصل هنا:
--   ١. اختيارين جداد في room.needs: أدراج (drawers) وضلف (doors)،
--      بيتسألوا في المطبخ بس، وترتيبهم بعد «تخزين إضافي».
--   ٢. إجابات room.storage القديمة بتتنقل لـroom.needs (اتحاد مع اللي
--      موجود، مش استبدال)، وبعدين صفوف room.storage بتتشال.
--   ٣. نفس النقل في `requests.rooms`: kitchen.storage بيتضم لـneeds،
--      وبعدين المفتاح القديم بيتشال — فاللي اختاره قبل كده بيفضل مختار.
--   ٤. السؤال room.storage بيتوقف (active = false). الصف بيفضل في الكتالوج
--      عشان الإجابات القديمة يفضل لها مرجع، والشاشة مش بتسأله.
--   ٥. _sync_room_answers بقى بيقرا الأجهزة بس من kitchen.
-- ---------------------------------------------------------------------------

-- ١. اختيارين جداد في الاحتياجات ---------------------------------------------
update public.journey_question_defs d
   set options = (
         select jsonb_agg(x.o order by x.ord, x.sub)
           from (
             select o, ord, 0 as sub
               from jsonb_array_elements(d.options) with ordinality as t(o, ord)
             union all
             select jsonb_build_object(
                      'key', 'drawers',
                      'label_ar', 'أدراج',
                      'label_en', 'Drawers',
                      'legacy_ar', 'أدراج',
                      'rooms', jsonb_build_array('المطبخ')
                    ), ord, 1
               from jsonb_array_elements(d.options) with ordinality as t(o, ord)
              where o ->> 'key' = 'extra_storage'
             union all
             select jsonb_build_object(
                      'key', 'doors',
                      'label_ar', 'ضلف',
                      'label_en', 'Cabinet doors',
                      'legacy_ar', 'ضلف',
                      'rooms', jsonb_build_array('المطبخ')
                    ), ord, 2
               from jsonb_array_elements(d.options) with ordinality as t(o, ord)
              where o ->> 'key' = 'extra_storage'
           ) x
       )
 where d.key = 'room.needs'
   and not exists (
     select 1 from jsonb_array_elements(d.options) o
      where o ->> 'key' = 'drawers'
   );

-- ٢. إجابات التخزين القديمة → الاحتياجات --------------------------------------
insert into public.request_answers
  (request_id, room_id, question_key, option_keys, source)
select a.request_id,
       a.room_id,
       'room.needs',
       array(
         select distinct e
           from unnest(coalesce(n.option_keys, '{}'::text[]) || a.option_keys) as e
       ),
       coalesce(n.source, a.source)
  from public.request_answers a
  left join public.request_answers n
    on n.request_id = a.request_id
   and n.room_id is not distinct from a.room_id
   and n.question_key = 'room.needs'
 where a.question_key = 'room.storage'
   and array_length(a.option_keys, 1) is not null
on conflict (request_id, coalesce(room_id, '00000000-0000-0000-0000-000000000000'::uuid), question_key)
do update set option_keys = excluded.option_keys,
              updated_at = now()
where public.request_answers.source <> 'staff';

delete from public.request_answers where question_key = 'room.storage';

-- ٣. نفس النقل في حمولة الطلب -------------------------------------------------
-- كل أوضة عندها kitchen.storage: القيمة بتتضم لـneeds (من غير تكرار)،
-- وبعدين المفتاح القديم بيتشال من الأوضة.
do $merge$
declare
  r record;
  rm jsonb;
  out_rooms jsonb;
  needs jsonb;
  stor jsonb;
  i integer;
begin
  for r in
    select id, rooms from public.requests
     where jsonb_typeof(rooms) = 'array'
       and exists (
         select 1 from jsonb_array_elements(rooms) x
          where jsonb_typeof(x -> 'kitchen') = 'object'
            and (x -> 'kitchen') ? 'storage'
       )
  loop
    out_rooms := '[]'::jsonb;
    for i in 0 .. jsonb_array_length(r.rooms) - 1 loop
      rm := r.rooms -> i;
      if jsonb_typeof(rm) = 'object'
         and jsonb_typeof(rm -> 'kitchen') = 'object'
         and (rm -> 'kitchen') ? 'storage'
      then
        stor := rm -> 'kitchen' -> 'storage';
        needs := case when jsonb_typeof(rm -> 'needs') = 'array'
                      then rm -> 'needs'
                      else '[]'::jsonb end;
        if jsonb_typeof(stor) = 'array' then
          select coalesce(jsonb_agg(e), '[]'::jsonb) into needs
            from (
              select distinct e
                from (
                  select value as e from jsonb_array_elements(needs)
                  union all
                  select value as e from jsonb_array_elements(stor)
                ) s
            ) d;
        end if;
        rm := jsonb_set(rm, '{needs}', needs);
        rm := jsonb_set(rm, '{kitchen}', (rm -> 'kitchen') - 'storage');
      end if;
      out_rooms := out_rooms || jsonb_build_array(rm);
    end loop;
    update public.requests set rooms = out_rooms where id = r.id;
  end loop;
end
$merge$;

-- ٤. السؤال المستقل بيتوقف ---------------------------------------------------
update public.journey_question_defs
   set active = false
 where key = 'room.storage';

-- ٥. المزامنة بقت بتقرا الأجهزة بس -------------------------------------------
create or replace function public._sync_room_answers()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.requests;
  v_room jsonb;
  v_key text;
  v_val text;
  v_option text;
  v_options text[];
  v_answers jsonb;
  v_list jsonb;
begin
  select * into v_req from public.requests where id = new.request_id;
  if not found or jsonb_typeof(v_req.rooms) <> 'array' then
    return new;
  end if;

  v_room := v_req.rooms -> new.sort;
  if v_room is null or jsonb_typeof(v_room) <> 'object' then
    return new;
  end if;

  -- (أ) الأسئلة القديمة: نص عربي واحد --------------------------------------
  foreach v_key in array array['style', 'level', 'doors'] loop
    if not (v_room ? v_key) then
      continue;
    end if;
    v_val := btrim(coalesce(v_room ->> v_key, ''));
    if v_val = '' then
      delete from public.request_answers
       where request_id = new.request_id
         and room_id = new.id
         and question_key = 'room.' || v_key;
      continue;
    end if;
    select o ->> 'key' into v_option
      from public.journey_question_defs d, jsonb_array_elements(d.options) o
     where d.key = 'room.' || v_key
       and o ->> 'legacy_ar' = v_val
     limit 1;
    insert into public.request_answers
      (request_id, room_id, question_key, option_keys, value_text, source)
    values (new.request_id, new.id, 'room.' || v_key,
            case when v_option is null then '{}' else array[v_option] end,
            case when v_option is null then v_val else null end, 'journey')
    on conflict (request_id, coalesce(room_id, '00000000-0000-0000-0000-000000000000'::uuid), question_key)
    do update set option_keys = excluded.option_keys,
                  value_text = excluded.value_text,
                  source = excluded.source,
                  updated_at = now()
    where public.request_answers.source <> 'staff';
  end loop;

  -- (ب) جاهزية المكان: كود إنجليزي ----------------------------------------
  if v_room ? 'place_ready' then
    v_val := btrim(coalesce(v_room ->> 'place_ready', ''));
    if v_val = '' then
      delete from public.request_answers
       where request_id = new.request_id and room_id = new.id
         and question_key = 'room.place_ready';
    else
      insert into public.request_answers
        (request_id, room_id, question_key, option_keys, source)
      values (new.request_id, new.id, 'room.place_ready', array[v_val], 'journey')
      on conflict (request_id, coalesce(room_id, '00000000-0000-0000-0000-000000000000'::uuid), question_key)
      do update set option_keys = excluded.option_keys,
                    source = excluded.source,
                    updated_at = now()
      where public.request_answers.source <> 'staff';
    end if;
  end if;

  -- (ج) الاحتياجات: مصفوفة نصوص عربية --------------------------------------
  if v_room ? 'needs' then
    v_options := '{}';
    if jsonb_typeof(v_room -> 'needs') = 'array' then
      for v_val in select btrim(jsonb_array_elements_text(v_room -> 'needs')) loop
        if v_val = '' then
          continue;
        end if;
        select o ->> 'key' into v_option
          from public.journey_question_defs d, jsonb_array_elements(d.options) o
         where d.key = 'room.needs'
           and o ->> 'legacy_ar' = v_val
         limit 1;
        if v_option is not null then
          v_options := v_options || v_option;
        end if;
      end loop;
    end if;
    if array_length(v_options, 1) is null then
      delete from public.request_answers
       where request_id = new.request_id and room_id = new.id
         and question_key = 'room.needs';
    else
      insert into public.request_answers
        (request_id, room_id, question_key, option_keys, source)
      values (new.request_id, new.id, 'room.needs', v_options, 'journey')
      on conflict (request_id, coalesce(room_id, '00000000-0000-0000-0000-000000000000'::uuid), question_key)
      do update set option_keys = excluded.option_keys,
                    source = excluded.source,
                    updated_at = now()
      where public.request_answers.source <> 'staff';
    end if;
  end if;

  -- (د) الأجهزة ----------------------------------------------------------
  -- «التخزين» بقى جوه الاحتياجات (room.needs)، فمفيش حقل kitchen.storage
  -- بيتقرا هنا تاني — قيمته القديمة اتنقلت في الميجريشن ده.
  if jsonb_typeof(v_room -> 'kitchen') = 'object' then
    foreach v_key in array array['appliances'] loop
      if not ((v_room -> 'kitchen') ? v_key) then
        continue;
      end if;
      v_options := '{}';
      if jsonb_typeof(v_room -> 'kitchen' -> v_key) = 'array' then
        for v_val in
          select btrim(jsonb_array_elements_text(v_room -> 'kitchen' -> v_key))
        loop
          if v_val = '' then
            continue;
          end if;
          select o ->> 'key' into v_option
            from public.journey_question_defs d, jsonb_array_elements(d.options) o
           where d.key = 'room.' || v_key
             and o ->> 'legacy_ar' = v_val
           limit 1;
          if v_option is not null then
            v_options := v_options || v_option;
          end if;
        end loop;
      end if;
      if array_length(v_options, 1) is null then
        delete from public.request_answers
         where request_id = new.request_id and room_id = new.id
           and question_key = 'room.' || v_key;
      else
        insert into public.request_answers
          (request_id, room_id, question_key, option_keys, source)
        values (new.request_id, new.id, 'room.' || v_key, v_options, 'journey')
        on conflict (request_id, coalesce(room_id, '00000000-0000-0000-0000-000000000000'::uuid), question_key)
        do update set option_keys = excluded.option_keys,
                      source = excluded.source,
                      updated_at = now()
        where public.request_answers.source <> 'staff';
      end if;
    end loop;
  end if;

  -- (هـ) عدد الكراسي: رقم مكتوب كنص ---------------------------------------
  if v_room ? 'chairs' then
    v_val := btrim(coalesce(v_room ->> 'chairs', ''));
    if v_val = '' then
      delete from public.request_answers
       where request_id = new.request_id and room_id = new.id
         and question_key = 'room.chairs';
    else
      insert into public.request_answers
        (request_id, room_id, question_key, value_number, source)
      values (new.request_id, new.id, 'room.chairs',
              nullif(regexp_replace(v_val, '[^0-9.]', '', 'g'), '')::numeric,
              'journey')
      on conflict (request_id, coalesce(room_id, '00000000-0000-0000-0000-000000000000'::uuid), question_key)
      do update set value_number = excluded.value_number,
                    source = excluded.source,
                    updated_at = now()
      where public.request_answers.source <> 'staff';
    end if;
  end if;

  -- (و) الأسئلة الجديدة: answers ------------------------------------------
  v_answers := v_room -> 'answers';
  if jsonb_typeof(v_answers) = 'object' then
    for v_key, v_list in select key, value from jsonb_each(v_answers) loop
      -- مفتاح مش في الكتالوج = خطأ برمجي: الحفظ بيتوقف بدل ما إجابة تضيع.
      if not exists (
        select 1 from public.journey_question_defs d
         where d.key = v_key and d.scope = 'room'
      ) then
        raise exception 'unknown_room_answer_key'
          using errcode = 'P0001', hint = v_key;
      end if;

      v_options := '{}';
      if jsonb_typeof(v_list) = 'array' then
        for v_val in select jsonb_array_elements_text(v_list) loop
          -- الاختيار لازم يكون من اختيارات السؤال نفسه.
          if exists (
            select 1 from public.journey_question_defs d,
                          jsonb_array_elements(d.options) o
             where d.key = v_key and o ->> 'key' = v_val
          ) then
            v_options := v_options || v_val;
          end if;
        end loop;
      end if;

      if array_length(v_options, 1) is null then
        delete from public.request_answers
         where request_id = new.request_id and room_id = new.id
           and question_key = v_key;
      else
        insert into public.request_answers
          (request_id, room_id, question_key, option_keys, source)
        values (new.request_id, new.id, v_key, v_options, 'journey')
        on conflict (request_id, coalesce(room_id, '00000000-0000-0000-0000-000000000000'::uuid), question_key)
        do update set option_keys = excluded.option_keys,
                      source = excluded.source,
                      updated_at = now()
        where public.request_answers.source <> 'staff';
      end if;
    end loop;
  end if;

  return new;
end;
$$;


drop trigger if exists request_rooms_sync_answers on public.request_rooms;
create trigger request_rooms_sync_answers
  after insert or update
  on public.request_rooms
  for each row execute function public._sync_room_answers();

-- ٦. تسجيل الميجريشن في السجل ----------------------------------------------
insert into supabase_migrations.schema_migrations (version, name, created_at)
values ('20270102000005', '20270102000005_journey_storage_merge', '2027-01-02T00:00:05+00')
on conflict (version) do nothing;
