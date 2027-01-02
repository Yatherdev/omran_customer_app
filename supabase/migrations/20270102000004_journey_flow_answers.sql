-- ---------------------------------------------------------------------------
-- إجابات الرحلة الجديدة بتوصل لجدول الإجابات من غير ما الشاشة تكتب فيه.
--
-- الشاشات بتحفظ في نفس الحمولة القديمة (`requests.rooms`)، وكل أوضة فيها
-- كمان مفتاح `answers`: مفاتيح أسئلة الكتالوج والاختيارات اللي اتختارت.
-- التريجر تحت هو اللي بيحوّل الحمولة دي لصفوف في `request_answers`، فمفيش
-- مسار كتابة تاني للعميل، ومفيش شاشة بتكتب في الجدول بإيدها.
--
-- القديم ما اتلمسش: نفس الحمولة، نفس الدالة، نفس الأعمدة. اللي اتضاف:
--   * عمود `requests.finish_time` («محتاج الشغل إمتى؟») + نقله لجدول الإجابات.
--   * تريجر على `request_rooms` بينقل أسئلة الأوضة (القديمة والجديدة).
--   * عنوان سؤال الميعاد بقى بكلام العميل نفسه.
-- ---------------------------------------------------------------------------

-- ١. ميعاد الشغل على الطلب ------------------------------------------------
-- سؤال واحد على الطلب كله، زي الأولويات والميزانية بالظبط.
alter table public.requests
  add column if not exists finish_time text;

alter table public.requests drop constraint if exists requests_finish_time_check;
alter table public.requests
  add constraint requests_finish_time_check
  check (
    finish_time is null
    or finish_time in ('within_month', 'one_to_three', 'more_than_three', 'undecided')
  );

comment on column public.requests.finish_time is
  'محتاج الشغل إمتى: within_month · one_to_three · more_than_three · undecided';

-- ٢. عنوان السؤال بكلام العميل ---------------------------------------------
-- العميل بيقرا «محتاج الشغل إمتى؟»، فلازم الورشة تقرا نفس السؤال.
update public.journey_question_defs
   set label_ar = 'محتاج الشغل إمتى؟',
       label_en = 'When do you need the work?'
 where key = 'order.finish_time'
   and label_ar <> 'محتاج الشغل إمتى؟';

-- ٢ب. أسماء الاختيارات بكلام التصميم المعتمد -------------------------------
-- نفس الاختيار بنفس المفتاح، والنص بس اللي بيتظبط: العميل بيقرا «فرن بلت إن»
-- والورشة لازم تقرا نفس الكلمة. القيمة القديمة بتفضل في legacy_ar، فالإجابات
-- القديمة زي ما هي.
update public.journey_question_defs d
   set options = (
         select jsonb_agg(
                  o || jsonb_build_object('label_ar', v.label_ar, 'label_en', v.label_en)
                  order by ord)
           from jsonb_array_elements(d.options) with ordinality as t(o, ord)
           join (values
             ('oven', 'فرن بلت إن', 'Built-in oven'),
             ('microwave', 'ميكروويف بلت إن', 'Built-in microwave'),
             ('fridge', 'ثلاجة', 'Fridge'),
             ('freezer_drawer', 'ديب فريزر', 'Chest freezer'),
             ('sink', 'حوض', 'Sink'),
             ('under_sink_heater', 'سخان صغير تحت الحوض', 'Small under-sink heater')
           ) as v(key, label_ar, label_en) on v.key = o ->> 'key'
       )
 where d.key = 'room.appliances';

update public.journey_question_defs d
   set options = (
         select jsonb_agg(
                  o || jsonb_build_object('label_ar', v.label_ar, 'label_en', v.label_en)
                  order by ord)
           from jsonb_array_elements(d.options) with ordinality as t(o, ord)
           join (values
             ('yes', 'نعم موجودة', 'Yes, I have them'),
             ('no', 'لأ لسه', 'No, not yet')
           ) as v(key, label_ar, label_en) on v.key = o ->> 'key'
       )
 where d.key = 'room.appliances_exist';

-- ٣. ميعاد الشغل بيتنقل لجدول الإجابات --------------------------------------
-- نفس دالة الأولويات والميزانية، ومعاها سؤال واحد زيادة. القديم زي ما هو.
create or replace function public._sync_order_answers()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_option text;
  v_legacy text;
  v_options text[];
begin
  if new.priorities is not null then
    v_options := '{}';
    foreach v_legacy in array new.priorities loop
      select o ->> 'key' into v_option
        from public.journey_question_defs d, jsonb_array_elements(d.options) o
       where d.key = 'order.priorities'
         and o ->> 'legacy_ar' = btrim(v_legacy)
       limit 1;
      if v_option is not null then
        v_options := v_options || v_option;
      end if;
    end loop;
    insert into public.request_answers
      (request_id, room_id, question_key, option_keys, source)
    values (new.id, null, 'order.priorities', v_options, 'journey')
    on conflict (request_id, coalesce(room_id, '00000000-0000-0000-0000-000000000000'::uuid), question_key)
    do update set option_keys = excluded.option_keys, updated_at = now();
  end if;

  if new.budget_band is not null and btrim(new.budget_band) <> '' then
    select o ->> 'key' into v_option
      from public.journey_question_defs d, jsonb_array_elements(d.options) o
     where d.key = 'order.budget_band'
       and o ->> 'legacy_ar' = btrim(new.budget_band)
     limit 1;
    insert into public.request_answers
      (request_id, room_id, question_key, option_keys, source)
    values (new.id, null, 'order.budget_band',
            case when v_option is null then '{}' else array[v_option] end, 'journey')
    on conflict (request_id, coalesce(room_id, '00000000-0000-0000-0000-000000000000'::uuid), question_key)
    do update set option_keys = excluded.option_keys, updated_at = now();
  end if;

  insert into public.request_answers
    (request_id, room_id, question_key, value_number, source)
  values (new.id, null, 'order.budget_min', new.budget_min, 'journey')
  on conflict (request_id, coalesce(room_id, '00000000-0000-0000-0000-000000000000'::uuid), question_key)
  do update set value_number = excluded.value_number, updated_at = now();

  insert into public.request_answers
    (request_id, room_id, question_key, value_number, source)
  values (new.id, null, 'order.budget_max', new.budget_max, 'journey')
  on conflict (request_id, coalesce(room_id, '00000000-0000-0000-0000-000000000000'::uuid), question_key)
  do update set value_number = excluded.value_number, updated_at = now();

  -- «محتاج الشغل إمتى؟» — الاختيار بمفتاحه، والمسح بيشيل الصف.
  if new.finish_time is not null and btrim(new.finish_time) <> '' then
    insert into public.request_answers
      (request_id, room_id, question_key, option_keys, source)
    values (new.id, null, 'order.finish_time', array[btrim(new.finish_time)], 'journey')
    on conflict (request_id, coalesce(room_id, '00000000-0000-0000-0000-000000000000'::uuid), question_key)
    do update set option_keys = excluded.option_keys, updated_at = now();
  else
    delete from public.request_answers
     where request_id = new.id
       and room_id is null
       and question_key = 'order.finish_time';
  end if;

  return new;
end;
$$;

drop trigger if exists requests_sync_order_answers on public.requests;
create trigger requests_sync_order_answers
  after insert or update of priorities, budget_band, budget_min, budget_max, finish_time
  on public.requests
  for each row execute function public._sync_order_answers();

-- ٤. إجابات الأوضة من الحمولة ----------------------------------------------
-- بيربط سؤال الكتالوج بصف الأوضة اللي في `request_rooms`، ويكتب الإجابة
-- اللي في الحمولة. بيتنادى من تريجر على `request_rooms`، فالصف موجود
-- والحمولة (`requests.rooms`) مكتوبة قبله.
--
-- مصدرين:
--   * الحقول القديمة (style / level / doors / needs / kitchen / chairs /
--     place_ready) — بتتحوّل لمفاتيح الكتالوج من legacy_ar، وأي قيمة
--     مش في الكتالوج بتتحفظ زي ما هي في value_text بدل ما تضيع.
--   * `answers`: مفاتيح أسئلة الكتالوج والاختيارات المختارة.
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

  -- (د) التخزين والأجهزة --------------------------------------------------
  if jsonb_typeof(v_room -> 'kitchen') = 'object' then
    foreach v_key in array array['storage', 'appliances'] loop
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

-- ٥. تسجيل الميجريشن في السجل ----------------------------------------------
insert into supabase_migrations.schema_migrations (version, name, created_at)
values ('20270102000004', '20270102000004_journey_flow_answers', '2027-01-02T00:00:04+00')
on conflict (version) do nothing;
