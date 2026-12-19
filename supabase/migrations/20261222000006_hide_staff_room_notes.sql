-- ---------------------------------------------------------------------------
-- ملاحظة الموظف الداخلية على الوحدة (`request_rooms.staff_note_ar`) ما بقتش
-- مقروءة من الجدول. تطبيق الموظفين بيقراها من `staff_unit_rooms` (اللي
-- بتتأكد إن اللي بينادي موظف)، والعميل بياخد الأعمدة اللي شاشته بتقراها بس.
-- ---------------------------------------------------------------------------

begin;

revoke select on public.request_rooms from authenticated;
revoke select on public.request_rooms from anon;

grant select (id, request_id, category_id, room_key, sort, notes_ar, place_ready)
  on public.request_rooms to authenticated;

commit;
