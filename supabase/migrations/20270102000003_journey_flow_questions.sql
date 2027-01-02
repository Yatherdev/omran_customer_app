-- ---------------------------------------------------------------------------
-- أسئلة الرحلة الجديدة في الكتالوج (بدون أي تغيير على الموجود).
--
-- الرحلة المعتمدة ثمان صفحات، وفيها أسئلة مش موجودة في كتالوج 20270102000001:
--   صفحة ٤ (الخيارات): نوع الشغل · الشكل · اللمعة · العلوي · الرخامة
--   صفحة ٥ (الاستخدام): الأجهزة موجودة؟ + أجهزة أكتر من اللي في الكتالوج
--   صفحة ٦ (المقاسات): شكل المطبخ (حرف L / حرف U / حرف واحد / متوازي)
--   صفحة ٧ (الميزانية): متاح التشطيب إمتى · الدور · أسانسير
-- من غير الصفوف دي الإجابة الجديدة مش هينفع تتخزن في request_answers
-- (المفتاح مالوش تعريف)، فالورشة وورقة الطلب مش هيشوفوها.
--
-- ملاحظتان:
--   * «خامة الضلف» اتشالت بقرار المالك — مش موجودة هنا.
--   * «الدور» و«أسانسير» اتشالوا من الفلو كمان — مش موجودين هنا.
--   * «فئة الخامة» هي نفس سؤال room.level، بس بأسماء الاختيارات اللي في
--     التصميم (متوسطة · عالية · رشّح لي). المفاتيح القديمة بتفضل زي ما هي
--     (economy/balanced/premium/recommend) عشان أي إجابة قديمة تفضل مربوطة،
--     والاقتصادي بيفضل في الكتالوج وبيتخفي من الشاشة بس.
-- المقاسات (أطوال الحيطان والارتفاع والعمق والرخام) مش أسئلة اختيار —
-- بتفضل حقول مقاسات في request_field_values زي ما هي.
-- ---------------------------------------------------------------------------

insert into public.journey_question_defs (key, scope, type, label_ar, label_en, options, sort)
values
  ('room.work_type', 'room', 'single', 'نوع الشغل', 'Work type',
   jsonb_build_array(
     jsonb_build_object('key','pressed_paint','label_ar','كبس ودهان','label_en','Pressed and painted','legacy_ar','كبس ودهان'),
     jsonb_build_object('key','counter','label_ar','كونتر','label_en','Blockboard','legacy_ar','كونتر'),
     jsonb_build_object('key','recommend','label_ar','رشّح لي','label_en','Recommend for me','legacy_ar','رشّح لي')
   ), 130),
  ('room.finish_look', 'room', 'single', 'الشكل', 'Look',
   jsonb_build_array(
     jsonb_build_object('key','solid_color','label_ar','لون سادة','label_en','Solid colour','legacy_ar','لون سادة'),
     jsonb_build_object('key','wood_grain','label_ar','خشابي','label_en','Wood grain','legacy_ar','خشابي'),
     jsonb_build_object('key','recommend','label_ar','رشّح لي','label_en','Recommend for me','legacy_ar','رشّح لي')
   ), 140),
  ('room.gloss', 'room', 'single', 'اللمعة', 'Gloss',
   jsonb_build_array(
     jsonb_build_object('key','matte','label_ar','مطفي','label_en','Matte','legacy_ar','مطفي'),
     jsonb_build_object('key','glossy','label_ar','لامع','label_en','Glossy','legacy_ar','لامع'),
     jsonb_build_object('key','semi_gloss','label_ar','نص لمعة','label_en','Semi-gloss','legacy_ar','نص لمعة'),
     jsonb_build_object('key','recommend','label_ar','رشّح لي','label_en','Recommend for me','legacy_ar','رشّح لي')
   ), 150),
  ('room.top_cabinets', 'room', 'single', 'العلوي', 'Upper cabinets',
   jsonb_build_array(
     jsonb_build_object('key','to_ceiling','label_ar','لحد السقف','label_en','Up to the ceiling','legacy_ar','لحد السقف'),
     jsonb_build_object('key','normal','label_ar','عادي','label_en','Standard','legacy_ar','عادي'),
     jsonb_build_object('key','none','label_ar','من غير','label_en','None','legacy_ar','من غير')
   ), 160),
  -- الرخامة: الشاشة بتقول «مش داخل التسعير حاليًا» — ده كلام واجهة، مش مخزّن.
  ('room.countertop', 'room', 'single', 'الرخامة', 'Countertop',
   jsonb_build_array(
     jsonb_build_object('key','granite','label_ar','جرانيت','label_en','Granite','legacy_ar','جرانيت'),
     jsonb_build_object('key','marble','label_ar','رخام','label_en','Marble','legacy_ar','رخام'),
     jsonb_build_object('key','quartz','label_ar','كوارتز','label_en','Quartz','legacy_ar','كوارتز'),
     jsonb_build_object('key','recommend','label_ar','رشّح لي','label_en','Recommend for me','legacy_ar','رشّح لي')
   ), 170),
  ('room.appliances_exist', 'room', 'single', 'الأجهزة موجودة؟', 'Do you have the appliances?',
   jsonb_build_array(
     jsonb_build_object('key','yes','label_ar','موجودة','label_en','I have them','legacy_ar','موجودة'),
     jsonb_build_object('key','no','label_ar','لسه','label_en','Not yet','legacy_ar','لسه')
   ), 180),
  ('room.kitchen_shape', 'room', 'single', 'شكل المطبخ', 'Kitchen shape',
   jsonb_build_array(
     jsonb_build_object('key','l_shape','label_ar','حرف L','label_en','L shape','legacy_ar','حرف L'),
     jsonb_build_object('key','u_shape','label_ar','حرف U','label_en','U shape','legacy_ar','حرف U'),
     jsonb_build_object('key','straight','label_ar','حرف واحد','label_en','Straight run','legacy_ar','حرف واحد'),
     jsonb_build_object('key','parallel','label_ar','متوازي','label_en','Parallel','legacy_ar','متوازي')
   ), 190),
  ('order.finish_time', 'order', 'single', 'متاح التشطيب إمتى؟', 'When can work start?',
   jsonb_build_array(
     jsonb_build_object('key','within_month','label_ar','خلال شهر','label_en','Within a month','legacy_ar','خلال شهر'),
     jsonb_build_object('key','one_to_three','label_ar','من شهر لـ٣ شهور','label_en','One to three months','legacy_ar','من شهر لـ٣ شهور'),
     jsonb_build_object('key','more_than_three','label_ar','أكتر من ٣ شهور','label_en','More than three months','legacy_ar','أكتر من ٣ شهور'),
     jsonb_build_object('key','undecided','label_ar','مش محدد','label_en','Not decided','legacy_ar','مش محدد')
   ), 200)
  -- «الدور» و«أسانسير» اتشالوا من الفلو (مكانهم كان صفحة الميزانية)، فمش
  -- ليهم تعريف هنا: مفيش أسئلة ميتة في الكتالوج.
on conflict (key) do nothing;

-- أجهزة أكتر من اللي في الكتالوج (نفس القائمة اللي في التصميم) --------------
update public.journey_question_defs d
   set options = d.options || jsonb_build_array(
         jsonb_build_object('key','microwave','label_ar','ميكروويف بيت لتحت','label_en','Under-counter microwave','legacy_ar','ميكروويف بيت لتحت'),
         jsonb_build_object('key','freezer_drawer','label_ar','درج الفريزر','label_en','Freezer drawer','legacy_ar','درج الفريزر'),
         jsonb_build_object('key','sink','label_ar','حوض','label_en','Sink','legacy_ar','حوض'),
         jsonb_build_object('key','under_sink_heater','label_ar','سخان تحت الحوض','label_en','Under-sink heater','legacy_ar','سخان تحت الحوض'),
         jsonb_build_object('key','washing_machine','label_ar','غسالة ملابس','label_en','Washing machine','legacy_ar','غسالة ملابس'),
         jsonb_build_object('key','water_filter','label_ar','فلتر مياه','label_en','Water filter','legacy_ar','فلتر مياه')
       )
 where d.key = 'room.appliances'
   and not exists (
     select 1 from jsonb_array_elements(d.options) o
      where o ->> 'key' = 'microwave'
   );

-- «فئة الخامة» بأسماء التصميم: متوسطة · عالية · رشّح لي ----------------------
-- المفاتيح زي ما هي، فالبيانات القديمة بتفضل مربوطة.
update public.journey_question_defs d
   set options = (
         select jsonb_agg(
                  case o ->> 'key'
                    when 'balanced' then o || '{"label_ar":"متوسطة","label_en":"Medium"}'::jsonb
                    when 'premium' then o || '{"label_ar":"عالية","label_en":"High"}'::jsonb
                    else o
                  end
                  order by ord)
           from jsonb_array_elements(d.options) with ordinality as t(o, ord)
       )
 where d.key = 'room.level';

-- تسجيل الميجريشن في السجل ------------------------------------------------
insert into supabase_migrations.schema_migrations (version, name, created_at)
values ('20270102000003', '20270102000003_journey_flow_questions', '2027-01-02T00:00:03+00')
on conflict (version) do nothing;
