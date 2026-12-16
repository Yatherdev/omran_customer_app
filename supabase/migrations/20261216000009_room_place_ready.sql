-- ---------------------------------------------------------------------------
-- جاهزية المكان بقت على مستوى الأوضة، مش على الطلب كله.
--
-- المشكلة: requests.place_ready عمود واحد للطلب كله. في الفرش الكامل، أوضة
-- «لسه بيتشطب» كانت بتلغي «جاهز» بتاعة أوضة تانية، واللي بيوصل للورشة هو آخر
-- قيمة اتكتبت بس — يعني معلومة غلط عن باقي الأوض.
--
-- الحل: العمود على request_rooms (صف لكل أوضة، زي المقاسات في
-- request_field_values). الاختيارات أربعة زي البريف:
--   ready             = المكان جاهز للقياس
--   finishing         = لسه بيتشطب
--   under_construction = تحت الإنشاء
--   design_only       = تصميم بس
--
-- requests.place_ready بيفضل موجود للقراءة القديمة بس (طلبات اتكتبت قبل
-- الميجريشن ده)؛ التطبيق مابيكتبهوش خلاص لما يكون فيه أوضة.
--
-- آمن للتشغيل أكتر من مرة: add column if not exists + drop constraint قبل الإضافة.
-- ---------------------------------------------------------------------------

alter table public.request_rooms
  add column if not exists place_ready text;

alter table public.request_rooms
  drop constraint if exists request_rooms_place_ready_check;
alter table public.request_rooms
  add constraint request_rooms_place_ready_check
  check (
    place_ready is null
    or place_ready in ('ready', 'finishing', 'under_construction', 'design_only')
  );

comment on column public.request_rooms.place_ready is
  'مكان الأوضة جاهز إمتى: ready | finishing | under_construction | design_only. Null = لسه ما اتسألش.';

-- نقل القيمة القديمة للطلبات اللي ليها أوضة واحدة بس — مفيش لبس في إنها بتاعة
-- الأوضة دي. الطلبات اللي فيها أكتر من أوضة القيمة القديمة عليها مش بتنقل
-- (مش معروف هي بتاعة أنهي أوضة)، والعميل بيتسأل من جديد في شاشة المكان.
update public.request_rooms r
   set place_ready = q.place_ready
  from public.requests q
 where r.request_id = q.id
   and r.place_ready is null
   and q.place_ready in ('ready', 'finishing')
   and (
     select count(*)
       from public.request_rooms x
      where x.request_id = q.id
   ) = 1;

-- فحص قبل التطبيق (قراءة بس، ما بيغيّرش حاجة) — بيبيّن الطلبات اللي القيمة
-- القديمة عليها مش هتتنقل:
--   select q.id, q.place_ready, count(r.*) as rooms
--     from public.requests q
--     join public.request_rooms r on r.request_id = q.id
--    where q.place_ready is not null
--    group by 1, 2
--   having count(*) > 1;

-- ملاحظة: RLS على request_rooms فيها سياسة for all للعميل صاحب الطلب
-- (request_rooms_customer / owns_request)، فالعميل بيقدر يكتب العمود الجديد
-- من غير أي سياسة زيادة.
