-- أوضة واحدة لكل طلب — على مستوى القاعدة.
--
-- القرار (أحمد): كل أوضة في طلب لوحدها. التطبيق بقى بيختار أوضة واحدة بس،
-- لكن القاعدة كانت لسه بتسمح بأكتر من صف في request_rooms لنفس الطلب، وأي
-- مسار تاني (موظف، سكربت، نداء مباشر للدالة) كان يقدر يضيف أوضة تانية.
--
-- الإصلاح: تريجر BEFORE INSERT بيرفض أي صف جديد لو الطلب عنده أوضة بالفعل،
-- بكود 'one_room_per_request'. التريجر على الإدخال بس، فالبيانات الموجودة
-- ما بتتنفحصش وما بتتكسرش: طلب قديم فيه أوضتين بيفضل زي ما هو، وأي حفظ عليه
-- بيمشي على مسار التحديث (save_journey_rooms بتحدّث الصفوف الموجودة بالـ
-- (category_id, room_key)) فما بيصطدمش بالتريجر.
--
-- قفل صف الطلب جوه التريجر بيمنع التسابق: طلبين بيضيفوا أوضة في نفس اللحظة
-- ما بيمرّوش الاتنين. save_journey_rooms نفسها بتحجز صف الطلب بنفس الترتيب،
-- فمفيش ديدلوك.

create or replace function public._one_room_per_request()
returns trigger
language plpgsql
security definer
set search_path = public
as $function$
begin
  -- نفس قفل الدالة اللي بتكتب: بيمنع إدخالين متزامنين لنفس الطلب.
  perform 1 from public.requests where id = new.request_id for update;

  if exists (
    select 1 from public.request_rooms where request_id = new.request_id
  ) then
    raise exception 'one_room_per_request';
  end if;

  return new;
end;
$function$;

drop trigger if exists request_rooms_one_per_request on public.request_rooms;

create trigger request_rooms_one_per_request
before insert on public.request_rooms
for each row
execute function public._one_room_per_request();
