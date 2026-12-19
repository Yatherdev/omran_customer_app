-- ---------------------------------------------------------------------------
-- وحدات الطلب لشاشة الموظف.
--
-- الملاحظة الداخلية (`staff_note_ar`) المفروض ما تكونش مقروءة للعميل، لكن
-- تطبيق الموظفين بيقراها من الجدول مباشرة والعميل والموظف ليهم نفس الدور.
-- الدالة دي بترجّع نفس اللي شاشة الوحدة بتقراه، وبتتأكد الأول إن اللي
-- بينادي موظف. بعد ما التطبيق يتحول عليها نقدر نسحب قراءة العمود من
-- الجدول من غير ما نكسر شاشة الموظف.
-- ---------------------------------------------------------------------------

begin;

create or replace function public.staff_unit_rooms(p_request_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_staff() then
    raise exception 'forbidden';
  end if;

  return coalesce((
    select jsonb_agg(jsonb_build_object(
             'id', rr.id,
             'sort', rr.sort,
             'category_id', rr.category_id,
             'room_key', rr.room_key,
             'notes_ar', rr.notes_ar,
             'staff_note_ar', rr.staff_note_ar,
             'place_ready', rr.place_ready,
             'name_ar', c.name_ar,
             'categories', jsonb_build_object('name_ar', c.name_ar)
           ) order by rr.sort)
      from public.request_rooms rr
      left join public.categories c on c.id = rr.category_id
     where rr.request_id = p_request_id
  ), '[]'::jsonb);
end $$;

revoke all on function public.staff_unit_rooms(uuid) from public, anon;
grant execute on function public.staff_unit_rooms(uuid) to authenticated;

commit;
