-- ---------------------------------------------------------------------------
-- إجابات الرحلة في مكان واحد: سؤال، نوعه، اختياراته، واللي العميل اختاره.
--
-- المشكلة: الإجابات دلوقتي متفرقة على تلات أماكن — أعمدة في requests
-- (priorities, budget_band, budget_min, budget_max, level, needs)، وجزء جوه
-- requests.rooms (jsonb فيه style/level/doors/kitchen/chairs/place_ready لكل
-- أوضة)، والمقاسات في request_field_values. مفيش مكان واحد يجاوب السؤال
-- اللي شاشة الورشة وورقة الطلب بيسألوه: «إيه الأسئلة اللي اتسألت، وإيه
-- اختياراتها كلها، والعميل اختار إيه؟»
--
-- الحل: كتالوج أسئلة + جدول إجابات.
--   journey_question_defs: مفتاح ثابت، النطاق (طلب/أوضة)، النوع
--     (اختيار واحد/متعدد/رقم)، والاختيارات بترتيبها.
--   request_answers: صف لكل سؤال اتجاوب — الأوضة، الاختيارات المختارة
--     بمفاتيحها، أو الرقم لو السؤال رقمي.
--
-- القديم ما اتلمسش: أعمدة requests و requests.rooms و request_field_values
-- زي ما هي، والجديد بيتكتب معاها. أي قارئ قديم بيفضل شغال، وأي بيانات
-- قديمة بتتنقل بالـ backfill بنفس القيمة اللي كانت مخزّنة.
-- ---------------------------------------------------------------------------

-- ١. كتالوج الأسئلة -----------------------------------------------------------
create table if not exists public.journey_question_defs (
  key text primary key,
  scope text not null check (scope in ('order', 'room')),
  type text not null check (type in ('single', 'multiple', 'number', 'measurement')),
  label_ar text not null,
  label_en text not null,
  hint_ar text,
  hint_en text,
  -- [{key, label_ar, label_en, legacy_ar, rooms?}]
  -- legacy_ar = القيمة اللي كانت بتتخزن قبل الجدول ده بالحرف، والـ backfill
  -- بيمشي عليها. rooms = الاختيار ده بيتسأل في أنهي أوض (فاضي = كل الأوض).
  options jsonb not null default '[]'::jsonb,
  sort integer not null default 0,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

comment on table public.journey_question_defs is
  'كتالوج أسئلة رحلة الطلب: مفتاح ثابت ونوع واختيارات لكل سؤال.';

-- ٢. الإجابات ----------------------------------------------------------------
create table if not exists public.request_answers (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.requests(id) on delete cascade,
  -- null = سؤال على الطلب كله (الأولويات والميزانية)، غير كده على أوضة.
  room_id uuid references public.request_rooms(id) on delete cascade,
  question_key text not null references public.journey_question_defs(key),
  option_keys text[] not null default '{}',
  value_number numeric,
  value_text text,
  -- journey = اتكتب من الشاشة، legacy = اتنقل من التخزين القديم،
  -- staff = الورشة صحّحت/كمّلت.
  source text not null default 'journey' check (source in ('journey', 'legacy', 'staff')),
  answered_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.request_answers is
  'إجابة كل سؤال في كل طلب/أوضة: الاختيارات بمفاتيحها أو الرقم.';

-- صف واحد لكل سؤال في كل أوضة (والأسئلة العامة room_id = null).
create unique index if not exists request_answers_unique
  on public.request_answers (
    request_id,
    coalesce(room_id, '00000000-0000-0000-0000-000000000000'::uuid),
    question_key
  );

create index if not exists request_answers_request_idx
  on public.request_answers (request_id);

-- ٣. الأسئلة نفسها -----------------------------------------------------------
-- المفاتيح هي اللي الكود بيقرا بيها. legacy_ar هو النص اللي كان بيتخزن قبل
-- كده، فالنقل القديم بيمشي عليه من غير تخمين.
insert into public.journey_question_defs (key, scope, type, label_ar, label_en, options, sort)
values
  -- أسئلة الطلب كله
  ('order.priorities', 'order', 'multiple', 'الأولويات', 'Priorities',
   jsonb_build_array(
     jsonb_build_object('key','quality','label_ar','أعلى جودة','label_en','Highest quality','legacy_ar','أعلى جودة'),
     jsonb_build_object('key','space','label_ar','أفضل استغلال للمساحة','label_en','Best use of space','legacy_ar','أفضل استغلال للمساحة'),
     jsonb_build_object('key','modern','label_ar','أنيق وعصري','label_en','Elegant and modern','legacy_ar','أنيق وعصري'),
     jsonb_build_object('key','cheap','label_ar','أقل تكلفة','label_en','Lowest cost','legacy_ar','أقل تكلفة'),
     jsonb_build_object('key','easy_clean','label_ar','سهل التنظيف','label_en','Easy to clean','legacy_ar','سهل التنظيف')
   ), 10),
  ('order.budget_band', 'order', 'single', 'الميزانية التقريبية', 'Rough budget',
   jsonb_build_array(
     jsonb_build_object('key','lowest','label_ar','أقل تكلفة ممكنة','label_en','As low as possible','legacy_ar','lowest'),
     jsonb_build_object('key','medium','label_ar','متوسطة','label_en','Medium','legacy_ar','medium'),
     jsonb_build_object('key','higher','label_ar','مستعد أدفع مقابل جودة أعلى','label_en','Happy to pay more for better quality','legacy_ar','higher'),
     jsonb_build_object('key','undecided','label_ar','لسه مش محدد','label_en','Not decided yet','legacy_ar','undecided')
   ), 20),
  ('order.budget_min', 'order', 'number', 'أقل مبلغ في الميزانية', 'Budget from', '[]'::jsonb, 30),
  ('order.budget_max', 'order', 'number', 'أعلى مبلغ في الميزانية', 'Budget to', '[]'::jsonb, 40),

  -- أسئلة الأوضة
  ('room.style', 'room', 'single', 'الطراز', 'Style',
   jsonb_build_array(
     jsonb_build_object('key','modern','label_ar','مودرن','label_en','Modern','legacy_ar','مودرن'),
     jsonb_build_object('key','classic','label_ar','كلاسيك','label_en','Classic','legacy_ar','كلاسيك'),
     jsonb_build_object('key','unsure','label_ar','مش متأكد','label_en','Not sure','legacy_ar','مش متأكد')
   ), 50),
  ('room.level', 'room', 'single', 'فئة الخامة', 'Material grade',
   jsonb_build_array(
     jsonb_build_object('key','economy','label_ar','اقتصادي','label_en','Economy','legacy_ar','اقتصادي'),
     jsonb_build_object('key','balanced','label_ar','متوازن','label_en','Balanced','legacy_ar','متوازن'),
     jsonb_build_object('key','premium','label_ar','فاخر','label_en','Premium','legacy_ar','فاخر'),
     jsonb_build_object('key','recommend','label_ar','رشّح لي','label_en','Recommend for me','legacy_ar','رشّح لي')
   ), 60),
  ('room.doors', 'room', 'single', 'الأبواب بتفتح إزاي؟', 'How the doors open',
   jsonb_build_array(
     jsonb_build_object('key','sliding','label_ar','سحاب جرار','label_en','Sliding','legacy_ar','سحاب جرار'),
     jsonb_build_object('key','hinged','label_ar','مفصلي','label_en','Hinged','legacy_ar','مفصلي'),
     jsonb_build_object('key','unsure','label_ar','مش متأكد · انصحوني','label_en','Not sure, advise me','legacy_ar','مش متأكد · انصحوني')
   ), 70),
  ('room.storage', 'room', 'multiple', 'التخزين في المطبخ', 'Kitchen storage',
   jsonb_build_array(
     jsonb_build_object('key','drawers','label_ar','أدراج','label_en','Drawers','legacy_ar','أدراج'),
     jsonb_build_object('key','doors','label_ar','ضلف','label_en','Cabinet doors','legacy_ar','ضلف')
   ), 80),
  ('room.appliances', 'room', 'multiple', 'الأجهزة الكهربائية', 'Appliances',
   jsonb_build_array(
     jsonb_build_object('key','stove','label_ar','بوتاجاز','label_en','Stove','legacy_ar','بوتاجاز'),
     jsonb_build_object('key','oven','label_ar','فرن','label_en','Oven','legacy_ar','فرن'),
     jsonb_build_object('key','hood','label_ar','شفاط','label_en','Extractor hood','legacy_ar','شفاط'),
     jsonb_build_object('key','fridge','label_ar','تلاجة','label_en','Fridge','legacy_ar','تلاجة'),
     jsonb_build_object('key','dishwasher','label_ar','غسالة أطباق','label_en','Dishwasher','legacy_ar','غسالة أطباق')
   ), 90),
  -- الاحتياجات: سؤال واحد، وكل اختيار بيقول هو بيتسأل في أنهي أوض.
  ('room.needs', 'room', 'multiple', 'الاحتياجات', 'Needs',
   jsonb_build_array(
     jsonb_build_object('key','island','label_ar','جزيرة وسطية','label_en','Kitchen island','legacy_ar','جزيرة وسطية','rooms',jsonb_build_array('المطبخ')),
     jsonb_build_object('key','bar','label_ar','بار','label_en','Bar','legacy_ar','بار','rooms',jsonb_build_array('المطبخ')),
     jsonb_build_object('key','extra_storage','label_ar','تخزين إضافي','label_en','Extra storage','legacy_ar','تخزين إضافي','rooms',jsonb_build_array('المطبخ','دريسنج')),
     jsonb_build_object('key','built_in','label_ar','أجهزة مدمجة','label_en','Built-in appliances','legacy_ar','أجهزة مدمجة','rooms',jsonb_build_array('المطبخ')),
     jsonb_build_object('key','under_cabinet_light','label_ar','إضاءة تحت الدولاب','label_en','Under-cabinet lighting','legacy_ar','إضاءة تحت الدولاب','rooms',jsonb_build_array('المطبخ')),
     jsonb_build_object('key','mirrors','label_ar','مرايا','label_en','Mirrors','legacy_ar','مرايا','rooms',jsonb_build_array('دريسنج')),
     jsonb_build_object('key','vanity','label_ar','تسريحة','label_en','Vanity','legacy_ar','تسريحة','rooms',jsonb_build_array('أوضة نوم')),
     jsonb_build_object('key','lighting','label_ar','إضاءة','label_en','Lighting','legacy_ar','إضاءة','rooms',jsonb_build_array('أوضة نوم')),
     jsonb_build_object('key','bunk_bed','label_ar','سرير بدورين','label_en','Bunk bed','legacy_ar','سرير بدورين','rooms',jsonb_build_array('غرفة أطفال')),
     jsonb_build_object('key','desk','label_ar','مكتب دراسة','label_en','Study desk','legacy_ar','مكتب دراسة','rooms',jsonb_build_array('غرفة أطفال')),
     jsonb_build_object('key','under_bed_storage','label_ar','تخزين تحت السرير','label_en','Storage under the bed','legacy_ar','تخزين تحت السرير','rooms',jsonb_build_array('غرفة أطفال')),
     jsonb_build_object('key','wall_shelves','label_ar','رفوف مثبتة','label_en','Wall shelves','legacy_ar','رفوف مثبتة','rooms',jsonb_build_array('غرفة أطفال')),
     jsonb_build_object('key','sofa_corner','label_ar','ركنة','label_en','Corner sofa','legacy_ar','ركنة','rooms',jsonb_build_array('ركنة أو أنتريه')),
     jsonb_build_object('key','sofa_set','label_ar','أنتريه','label_en','Sofa set','legacy_ar','أنتريه','rooms',jsonb_build_array('ركنة أو أنتريه')),
     jsonb_build_object('key','side_table','label_ar','طاولة صغيرة','label_en','Side table','legacy_ar','طاولة صغيرة','rooms',jsonb_build_array('ركنة أو أنتريه')),
     jsonb_build_object('key','under_sofa_storage','label_ar','تخزين تحت الكنب','label_en','Storage under the sofa','legacy_ar','تخزين تحت الكنب','rooms',jsonb_build_array('ركنة أو أنتريه')),
     jsonb_build_object('key','chairs_count','label_ar','عدد الكراسي','label_en','Number of chairs','legacy_ar','عدد الكراسي','rooms',jsonb_build_array('سفرة')),
     jsonb_build_object('key','dish_storage','label_ar','تخزين أطباق','label_en','Dish storage','legacy_ar','تخزين أطباق','rooms',jsonb_build_array('سفرة')),
     jsonb_build_object('key','extendable','label_ar','تمديد','label_en','Extendable','legacy_ar','تمديد','rooms',jsonb_build_array('سفرة'))
   ), 100),
  ('room.chairs', 'room', 'number', 'عدد الكراسي', 'Number of chairs', '[]'::jsonb, 110),
  ('room.place_ready', 'room', 'single', 'حالة المكان', 'Place readiness',
   jsonb_build_array(
     jsonb_build_object('key','ready','label_ar','المكان جاهز','label_en','The place is ready','legacy_ar','ready'),
     jsonb_build_object('key','finishing','label_ar','لسه بيتشطب','label_en','Still finishing','legacy_ar','finishing'),
     jsonb_build_object('key','under_construction','label_ar','تحت الإنشاء','label_en','Under construction','legacy_ar','under_construction'),
     jsonb_build_object('key','design_only','label_ar','تصميم بس','label_en','Design only','legacy_ar','design_only')
   ), 120)
on conflict (key) do nothing;

-- ٤. الصلاحيات ---------------------------------------------------------------
alter table public.journey_question_defs enable row level security;
alter table public.request_answers enable row level security;

drop policy if exists journey_question_defs_read on public.journey_question_defs;
create policy journey_question_defs_read on public.journey_question_defs
  for select to authenticated
  using (true);

drop policy if exists journey_question_defs_staff_write on public.journey_question_defs;
create policy journey_question_defs_staff_write on public.journey_question_defs
  for all to authenticated
  using (public.is_staff() and public.has_role('owner'))
  with check (public.is_staff() and public.has_role('owner'));

-- صاحب الطلب بيقرا إجاباته، والورشة بتقرا كل حاجة.
drop policy if exists request_answers_customer_read on public.request_answers;
create policy request_answers_customer_read on public.request_answers
  for select to authenticated
  using (
    exists (
      select 1 from public.requests r
      where r.id = request_id and r.customer_id = auth.uid()
    )
  );

drop policy if exists request_answers_staff_read on public.request_answers;
create policy request_answers_staff_read on public.request_answers
  for select to authenticated
  using (public.is_staff());

-- الكتابة للعميل على طلبه وهو مسودة/مرفوض، وللورشة في أي وقت.
drop policy if exists request_answers_customer_write on public.request_answers;
create policy request_answers_customer_write on public.request_answers
  for all to authenticated
  using (
    exists (
      select 1 from public.requests r
      where r.id = request_id
        and r.customer_id = auth.uid()
        and r.status in ('draft', 'rejected')
    )
  )
  with check (
    exists (
      select 1 from public.requests r
      where r.id = request_id
        and r.customer_id = auth.uid()
        and r.status in ('draft', 'rejected')
    )
  );

drop policy if exists request_answers_staff_write on public.request_answers;
create policy request_answers_staff_write on public.request_answers
  for all to authenticated
  using (public.is_staff())
  with check (public.is_staff());

revoke all on public.journey_question_defs from anon;
revoke all on public.request_answers from anon;

-- ٥. النقل من التخزين القديم ------------------------------------------------
-- بيمشي على requests.rooms (jsonb) و أعمدة requests، وبيكتب صف لكل سؤال.
-- آمن يتنفذ أكتر من مرة: on conflict do nothing، وما بيكتبش فوق إجابة
-- اتكتبت من الشاشة.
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
  v_kitchen jsonb;
begin
  select * into v_req from public.requests where id = p_request_id;
  if not found then
    return 0;
  end if;

  -- أسئلة الطلب كله
  if v_req.priorities is not null and array_length(v_req.priorities, 1) > 0 then
    v_options := '{}';
    foreach v_legacy in array v_req.priorities loop
      select o ->> 'key' into v_option
        from public.journey_question_defs d,
             jsonb_array_elements(d.options) o
       where d.key = 'order.priorities'
         and o ->> 'legacy_ar' = btrim(v_legacy)
       limit 1;
      if v_option is not null then
        v_options := v_options || v_option;
      end if;
    end loop;
    insert into public.request_answers
      (request_id, room_id, question_key, option_keys, source)
    values (p_request_id, null, 'order.priorities', v_options, 'legacy')
    on conflict do nothing;
  end if;

  if v_req.budget_band is not null and btrim(v_req.budget_band) <> '' then
    select o ->> 'key' into v_option
      from public.journey_question_defs d, jsonb_array_elements(d.options) o
     where d.key = 'order.budget_band'
       and o ->> 'legacy_ar' = btrim(v_req.budget_band)
     limit 1;
    insert into public.request_answers
      (request_id, room_id, question_key, option_keys, source)
    values (p_request_id, null, 'order.budget_band',
            case when v_option is null then '{}' else array[v_option] end, 'legacy')
    on conflict do nothing;
  end if;

  if v_req.budget_min is not null then
    insert into public.request_answers
      (request_id, room_id, question_key, value_number, source)
    values (p_request_id, null, 'order.budget_min', v_req.budget_min, 'legacy')
    on conflict do nothing;
  end if;

  if v_req.budget_max is not null then
    insert into public.request_answers
      (request_id, room_id, question_key, value_number, source)
    values (p_request_id, null, 'order.budget_max', v_req.budget_max, 'legacy')
    on conflict do nothing;
  end if;

  -- أسئلة كل أوضة
  if jsonb_typeof(v_req.rooms) = 'array' then
    for v_room in select value from jsonb_array_elements(v_req.rooms) loop
      -- صف الأوضة في request_rooms: بالـ room_key الأول، وبالترتيب كـ fallback.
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
          on conflict do nothing;
        end if;
      end loop;

      -- place_ready: كود إنجليزي (ready/finishing/...)
      v_val := btrim(coalesce(v_room ->> 'place_ready', ''));
      if v_val <> '' then
        insert into public.request_answers
          (request_id, room_id, question_key, option_keys, source)
        values (p_request_id, v_room_row.id, 'room.place_ready', array[v_val], 'legacy')
        on conflict do nothing;
      end if;

      -- needs: مصفوفة نصوص عربية
      if jsonb_typeof(v_room -> 'needs') = 'array' then
        v_options := '{}';
        for v_legacy in select jsonb_array_elements_text(v_room -> 'needs') loop
          select o ->> 'key' into v_option
            from public.journey_question_defs d, jsonb_array_elements(d.options) o
           where d.key = 'room.needs'
             and o ->> 'legacy_ar' = btrim(v_legacy)
           limit 1;
          if v_option is not null then
            v_options := v_options || v_option;
          end if;
        end loop;
        if array_length(v_options, 1) > 0 then
          insert into public.request_answers
            (request_id, room_id, question_key, option_keys, source)
          values (p_request_id, v_room_row.id, 'room.needs', v_options, 'legacy')
          on conflict do nothing;
        end if;
      end if;

      -- kitchen: {storage: [...], appliances: [...]}
      v_kitchen := v_room -> 'kitchen';
      if jsonb_typeof(v_kitchen) = 'object' then
        foreach v_key in array array['storage', 'appliances'] loop
          if jsonb_typeof(v_kitchen -> v_key) = 'array' then
            v_options := '{}';
            for v_legacy in select jsonb_array_elements_text(v_kitchen -> v_key) loop
              select o ->> 'key' into v_option
                from public.journey_question_defs d, jsonb_array_elements(d.options) o
               where d.key = 'room.' || v_key
                 and o ->> 'legacy_ar' = btrim(v_legacy)
               limit 1;
              if v_option is not null then
                v_options := v_options || v_option;
              end if;
            end loop;
            if array_length(v_options, 1) > 0 then
              insert into public.request_answers
                (request_id, room_id, question_key, option_keys, source)
              values (p_request_id, v_room_row.id, 'room.' || v_key, v_options, 'legacy')
              on conflict do nothing;
            end if;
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
        on conflict do nothing;
      end if;

      v_i := v_i + 1;
    end loop;
  end if;

  -- العدد اللي رجع = كل الإجابات المحفوظة للطلب بعد النقل، مش عدد المحاولات.
  select count(*) into v_written
    from public.request_answers where request_id = p_request_id;
  return v_written;
end;
$$;

revoke execute on function public._backfill_request_answers(uuid) from public, anon;

-- ٦. النقل مرة واحدة للطلبات الموجودة ---------------------------------------
do $$
declare
  r record;
begin
  for r in select id from public.requests loop
    perform public._backfill_request_answers(r.id);
  end loop;
end;
$$;

-- ٧. الكتابة الجديدة: أي حفظ من الشاشة بيكتب في الجدول الجديد كمان -----------
-- الأولويات والميزانية بيتكتبوا على requests مباشرة من الكلاينت، فالتريجر
-- ده هو اللي بيوصلهم للجدول الجديد. القديم ما بيتغيرش.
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

  return new;
end;
$$;

drop trigger if exists requests_sync_order_answers on public.requests;
create trigger requests_sync_order_answers
  after insert or update of priorities, budget_band, budget_min, budget_max
  on public.requests
  for each row execute function public._sync_order_answers();

-- ٨. القراءة: كل الأسئلة واختياراتها واللي اتختار ---------------------------
-- بيرجع سؤال واحد لكل صف، ومعه الاختيارات كلها بـ chosen، عشان شاشة الورشة
-- وورقة الطلب يرتكبوا من نفس الحاجة: السؤال، كل اختياراته، والمختار معلَّم.
create or replace function public.get_request_answers(p_request_id uuid)
returns table (
  question_key text,
  scope text,
  type text,
  label_ar text,
  label_en text,
  room_id uuid,
  room_key text,
  room_name_ar text,
  option_keys text[],
  options jsonb,
  value_number numeric,
  value_text text,
  source text,
  sort integer
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.requests;
begin
  select * into v_req from public.requests where id = p_request_id;
  if not found then
    raise exception 'request_not_found';
  end if;
  if v_req.customer_id is distinct from auth.uid() and not public.is_staff() then
    raise exception 'not_allowed';
  end if;

  return query
  select
    d.key,
    d.scope,
    d.type,
    d.label_ar,
    d.label_en,
    a.room_id,
    rr.room_key,
    c.name_ar,
    coalesce(a.option_keys, '{}'),
    -- كل اختيارات السؤال، والمختار منها معلَّم.
    coalesce((
      select jsonb_agg(
               o || jsonb_build_object(
                 'chosen',
                 (o ->> 'key') = any (coalesce(a.option_keys, '{}'))
               )
               order by ord
             )
        from jsonb_array_elements(d.options) with ordinality as t(o, ord)
       where jsonb_typeof(d.options) = 'array'
         -- الاختيار اللي بيقول هو بيتسأل في أنهي أوض بيظهر في أوضه بس.
         and (o -> 'rooms' is null
              or (c.name_ar is not null and (o -> 'rooms') ? c.name_ar))
    ), '[]'::jsonb),
    a.value_number,
    a.value_text,
    coalesce(a.source, ''),
    d.sort
  from public.journey_question_defs d
  join public.request_answers a
    on a.question_key = d.key and a.request_id = p_request_id
  left join public.request_rooms rr on rr.id = a.room_id
  left join public.categories c on c.id = rr.category_id
  where d.active
  order by d.scope desc, d.sort, rr.sort, d.key;
end;
$$;

revoke execute on function public.get_request_answers(uuid) from public, anon;
grant execute on function public.get_request_answers(uuid) to authenticated;

-- ٩. تسجيل الميجريشن في السجل ------------------------------------------------
insert into supabase_migrations.schema_migrations (version, name, created_at)
values ('20270102000001', '20270102000001_journey_answers', '2027-01-02T00:00:01+00')
on conflict (version) do nothing;
