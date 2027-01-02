-- ---------------------------------------------------------------------------
-- تكميل كتالوج الاحتياجات، والنقل ما يسيبش قيمة من غير صف.
--
-- اللي ظهر بعد تنفيذ 20270102000001: شاشة أوضة النوم بتسأل عن احتياجات
-- مختلفة عن اللي في الكتالوج (زي «إضاءة وتشطيب»)، والدريسنج ليه لستته كمان.
-- النتيجة إن طلب واحد فيه احتياج مالوش صف في request_answers — البيانات
-- القديمة سليمة، الناقص في الجدول الجديد بس.
--
-- الإصلاح تلات حاجات:
--   ١. الاختيارات الناقصة تتضاف بنطاق أوضتها.
--   ٢. النقل يحفظ أي قيمة مش عارفها كنص بدل ما يسيبها — فأي لستة تتغير
--      بعد كده ما تضيّعش إجابة.
--   ٣. إعادة النقل تلمس الصفوف اللي مصدرها legacy بس. أي إجابة جاية من
--      الشاشة أو من الورشة ما بتتغيرش.
-- ---------------------------------------------------------------------------

-- ١. الاختيارات الناقصة -------------------------------------------------------
-- احتياجات أوضة النوم (لستة الشاشة): «إضاءة وتشطيب».
update public.journey_question_defs d
   set options = d.options || jsonb_build_array(
         jsonb_build_object(
           'key','lighting_finish',
           'label_ar','إضاءة وتشطيب',
           'label_en','Lighting and finishing',
           'legacy_ar','إضاءة وتشطيب',
           'rooms', jsonb_build_array('أوضة نوم')
         )
       )
 where d.key = 'room.needs'
   and not exists (
     select 1 from jsonb_array_elements(d.options) o
      where o ->> 'key' = 'lighting_finish'
   );

-- احتياجات الدريسنج (لستة الشاشة): تخزين · شكل الأبواب · سهل التنظيف.
update public.journey_question_defs d
   set options = d.options || jsonb_build_array(
         jsonb_build_object(
           'key','dressing_storage',
           'label_ar','تخزين',
           'label_en','Storage',
           'legacy_ar','تخزين',
           'rooms', jsonb_build_array('دريسنج')
         ),
         jsonb_build_object(
           'key','door_style',
           'label_ar','شكل الأبواب',
           'label_en','Door style',
           'legacy_ar','شكل الأبواب',
           'rooms', jsonb_build_array('دريسنج')
         ),
         jsonb_build_object(
           'key','easy_clean',
           'label_ar','سهل التنظيف',
           'label_en','Easy to clean',
           'legacy_ar','سهل التنظيف',
           'rooms', jsonb_build_array('دريسنج')
         )
       )
 where d.key = 'room.needs'
   and not exists (
     select 1 from jsonb_array_elements(d.options) o
      where o ->> 'key' = 'dressing_storage'
   );

-- «تخزين تحت السرير» بيتسأل في أوضة النوم كمان، مش غرفة الأطفال بس.
update public.journey_question_defs d
   set options = (
         select jsonb_agg(
                  case
                    when o ->> 'key' = 'under_bed_storage'
                     and not (o -> 'rooms') ? 'أوضة نوم'
                    then jsonb_set(o, '{rooms}',
                           (o -> 'rooms') || '["أوضة نوم"]'::jsonb)
                    else o
                  end
                  order by ord)
           from jsonb_array_elements(d.options) with ordinality as t(o, ord)
       )
 where d.key = 'room.needs'
   and exists (
     select 1 from jsonb_array_elements(d.options) o
      where o ->> 'key' = 'under_bed_storage'
        and not (o -> 'rooms') ? 'أوضة نوم'
   );

-- ٢. النقل: القيمة اللي مش في الكتالوج بتتحفظ نص، مش بتترمي -------------------
create or replace function public._backfill_request_answers(p_request_id uuid)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.requests;
  v_room jsonb;
  v_room_row public.request_rooms;
  v_i int := 0;
  v_written int := 0;
  v_key text;
  v_legacy text;
  v_val text;
  v_option text;
  v_options text[];
  v_left text[];
  v_kitchen jsonb;
begin
  select * into v_req from public.requests where id = p_request_id;
  if not found then
    return 0;
  end if;

  -- أسئلة الطلب كله: الأولويات
  if v_req.priorities is not null and array_length(v_req.priorities, 1) > 0 then
    v_options := '{}'; v_left := '{}';
    foreach v_legacy in array v_req.priorities loop
      select o ->> 'key' into v_option
        from public.journey_question_defs d, jsonb_array_elements(d.options) o
       where d.key = 'order.priorities'
         and o ->> 'legacy_ar' = btrim(v_legacy)
       limit 1;
      if v_option is not null then
        v_options := v_options || v_option;
      elsif btrim(v_legacy) <> '' then
        v_left := v_left || btrim(v_legacy);
      end if;
    end loop;
    insert into public.request_answers
      (request_id, room_id, question_key, option_keys, value_text, source)
    values (p_request_id, null, 'order.priorities', v_options,
            nullif(array_to_string(v_left, ' · '), ''), 'legacy')
    on conflict (request_id, coalesce(room_id, '00000000-0000-0000-0000-000000000000'::uuid), question_key)
    do update set option_keys = excluded.option_keys,
                  value_text = excluded.value_text,
                  updated_at = now()
             where public.request_answers.source = 'legacy';
  end if;

  -- شريحة الميزانية
  if v_req.budget_band is not null and btrim(v_req.budget_band) <> '' then
    select o ->> 'key' into v_option
      from public.journey_question_defs d, jsonb_array_elements(d.options) o
     where d.key = 'order.budget_band'
       and o ->> 'legacy_ar' = btrim(v_req.budget_band)
     limit 1;
    insert into public.request_answers
      (request_id, room_id, question_key, option_keys, value_text, source)
    values (p_request_id, null, 'order.budget_band',
            case when v_option is null then '{}' else array[v_option] end,
            case when v_option is null then btrim(v_req.budget_band) else null end,
            'legacy')
    on conflict (request_id, coalesce(room_id, '00000000-0000-0000-0000-000000000000'::uuid), question_key)
    do update set option_keys = excluded.option_keys,
                  value_text = excluded.value_text,
                  updated_at = now()
             where public.request_answers.source = 'legacy';
  end if;

  if v_req.budget_min is not null then
    insert into public.request_answers
      (request_id, room_id, question_key, value_number, source)
    values (p_request_id, null, 'order.budget_min', v_req.budget_min, 'legacy')
    on conflict (request_id, coalesce(room_id, '00000000-0000-0000-0000-000000000000'::uuid), question_key)
    do update set value_number = excluded.value_number, updated_at = now()
             where public.request_answers.source = 'legacy';
  end if;

  if v_req.budget_max is not null then
    insert into public.request_answers
      (request_id, room_id, question_key, value_number, source)
    values (p_request_id, null, 'order.budget_max', v_req.budget_max, 'legacy')
    on conflict (request_id, coalesce(room_id, '00000000-0000-0000-0000-000000000000'::uuid), question_key)
    do update set value_number = excluded.value_number, updated_at = now()
             where public.request_answers.source = 'legacy';
  end if;

  -- أسئلة كل أوضة
  if jsonb_typeof(v_req.rooms) = 'array' then
    for v_room in select value from jsonb_array_elements(v_req.rooms) loop
      select * into v_room_row
        from public.request_rooms rr
       where rr.request_id = p_request_id
         and rr.room_key = coalesce(nullif(btrim(v_room ->> 'room_key'), ''), '')
       limit 1;
      if v_room_row.id is null then
        select * into v_room_row
          from public.request_rooms rr
         where rr.request_id = p_request_id
         order by rr.sort
         offset v_i limit 1;
      end if;

      -- style / level / doors: نص عربي واحد
      foreach v_key in array array['style', 'level', 'doors'] loop
        v_val := btrim(coalesce(v_room ->> v_key, ''));
        if v_val <> '' then
          select o ->> 'key' into v_option
            from public.journey_question_defs d, jsonb_array_elements(d.options) o
           where d.key = 'room.' || v_key
             and o ->> 'legacy_ar' = v_val
           limit 1;
          insert into public.request_answers
            (request_id, room_id, question_key, option_keys, value_text, source)
          values (p_request_id, v_room_row.id, 'room.' || v_key,
                  case when v_option is null then '{}' else array[v_option] end,
                  case when v_option is null then v_val else null end, 'legacy')
          on conflict (request_id, coalesce(room_id, '00000000-0000-0000-0000-000000000000'::uuid), question_key)
          do update set option_keys = excluded.option_keys,
                        value_text = excluded.value_text,
                        updated_at = now()
                   where public.request_answers.source = 'legacy';
        end if;
      end loop;

      -- place_ready: كود إنجليزي (ready/finishing/...)
      v_val := btrim(coalesce(v_room ->> 'place_ready', ''));
      if v_val <> '' then
        select o ->> 'key' into v_option
          from public.journey_question_defs d, jsonb_array_elements(d.options) o
         where d.key = 'room.place_ready'
           and o ->> 'legacy_ar' = v_val
         limit 1;
        insert into public.request_answers
          (request_id, room_id, question_key, option_keys, value_text, source)
        values (p_request_id, v_room_row.id, 'room.place_ready',
                case when v_option is null then '{}' else array[v_option] end,
                case when v_option is null then v_val else null end, 'legacy')
        on conflict (request_id, coalesce(room_id, '00000000-0000-0000-0000-000000000000'::uuid), question_key)
        do update set option_keys = excluded.option_keys,
                      value_text = excluded.value_text,
                      updated_at = now()
                 where public.request_answers.source = 'legacy';
      end if;

      -- needs: مصفوفة نصوص عربية — اللي مش في الكتالوج بيتحفظ نص
      if jsonb_typeof(v_room -> 'needs') = 'array'
         and jsonb_array_length(v_room -> 'needs') > 0 then
        v_options := '{}'; v_left := '{}';
        for v_legacy in select jsonb_array_elements_text(v_room -> 'needs') loop
          select o ->> 'key' into v_option
            from public.journey_question_defs d, jsonb_array_elements(d.options) o
           where d.key = 'room.needs'
             and o ->> 'legacy_ar' = btrim(v_legacy)
           limit 1;
          if v_option is not null then
            v_options := v_options || v_option;
          elsif btrim(v_legacy) <> '' then
            v_left := v_left || btrim(v_legacy);
          end if;
        end loop;
        insert into public.request_answers
          (request_id, room_id, question_key, option_keys, value_text, source)
        values (p_request_id, v_room_row.id, 'room.needs', v_options,
                nullif(array_to_string(v_left, ' · '), ''), 'legacy')
        on conflict (request_id, coalesce(room_id, '00000000-0000-0000-0000-000000000000'::uuid), question_key)
        do update set option_keys = excluded.option_keys,
                      value_text = excluded.value_text,
                      updated_at = now()
                 where public.request_answers.source = 'legacy';
      end if;

      -- kitchen: {storage: [...], appliances: [...]}
      v_kitchen := v_room -> 'kitchen';
      if jsonb_typeof(v_kitchen) = 'object' then
        foreach v_key in array array['storage', 'appliances'] loop
          if jsonb_typeof(v_kitchen -> v_key) = 'array'
             and jsonb_array_length(v_kitchen -> v_key) > 0 then
            v_options := '{}'; v_left := '{}';
            for v_legacy in select jsonb_array_elements_text(v_kitchen -> v_key) loop
              select o ->> 'key' into v_option
                from public.journey_question_defs d, jsonb_array_elements(d.options) o
               where d.key = 'room.' || v_key
                 and o ->> 'legacy_ar' = btrim(v_legacy)
               limit 1;
              if v_option is not null then
                v_options := v_options || v_option;
              elsif btrim(v_legacy) <> '' then
                v_left := v_left || btrim(v_legacy);
              end if;
            end loop;
            insert into public.request_answers
              (request_id, room_id, question_key, option_keys, value_text, source)
            values (p_request_id, v_room_row.id, 'room.' || v_key, v_options,
                    nullif(array_to_string(v_left, ' · '), ''), 'legacy')
            on conflict (request_id, coalesce(room_id, '00000000-0000-0000-0000-000000000000'::uuid), question_key)
            do update set option_keys = excluded.option_keys,
                          value_text = excluded.value_text,
                          updated_at = now()
                     where public.request_answers.source = 'legacy';
          end if;
        end loop;
      end if;

      -- chairs: رقم مكتوب كنص
      v_val := btrim(coalesce(v_room ->> 'chairs', ''));
      if v_val <> '' then
        insert into public.request_answers
          (request_id, room_id, question_key, value_number, source)
        values (p_request_id, v_room_row.id, 'room.chairs',
                nullif(regexp_replace(v_val, '[^0-9.]', '', 'g'), '')::numeric, 'legacy')
        on conflict (request_id, coalesce(room_id, '00000000-0000-0000-0000-000000000000'::uuid), question_key)
        do update set value_number = excluded.value_number, updated_at = now()
                 where public.request_answers.source = 'legacy';
      end if;

      v_i := v_i + 1;
    end loop;
  end if;

  -- العدد اللي رجع = كل الإجابات المحفوظة للطلب بعد النقل.
  select count(*) into v_written
    from public.request_answers where request_id = p_request_id;
  return v_written;
end;
$$;

revoke execute on function public._backfill_request_answers(uuid) from public, anon;

-- ٣. إعادة النقل على الطلبات الموجودة ---------------------------------------
do $$
declare
  r record;
begin
  for r in select id from public.requests loop
    perform public._backfill_request_answers(r.id);
  end loop;
end;
$$;

-- ٤. تسجيل الميجريشن في السجل ------------------------------------------------
insert into supabase_migrations.schema_migrations (version, name, created_at)
values ('20270102000002', '20270102000002_journey_needs_options', '2027-01-02T00:00:02+00')
on conflict (version) do nothing;
