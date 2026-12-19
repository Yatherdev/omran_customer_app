-- تعديل الضمان اليدوي: نفس مدى التسليم (٦ إلى ٦٠ شهر).
--
-- staff_record_delivery بيرفض أي مدة برّه المدى ده، لكن staff_set_warranty
-- كان بيقبل أي رقم (الجدول نفسه بيسمح ١ إلى ١٢٠)، فكان ممكن موظف يخلّي
-- ضمان قسم شهر واحد بعد ما التسليم سجّل ٦٠. الاتنين بقوا على نفس القاعدة.

create or replace function public.staff_set_warranty(
  p_warranty_id uuid,
  p_months int default null,
  p_starts_on date default null,
  p_note_ar text default null
) returns public.order_warranties
language plpgsql
security definer
set search_path = public
as $$
declare
  v public.order_warranties;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  select * into v from public.order_warranties where id = p_warranty_id for update;
  if not found then raise exception 'not_found'; end if;

  v.months := coalesce(p_months, v.months);
  if v.months is null or v.months < 6 or v.months > 60 then
    raise exception 'warranty_months_out_of_range';
  end if;
  v.starts_on := coalesce(p_starts_on, v.starts_on);
  v.ends_on := (v.starts_on + make_interval(months => v.months))::date;
  v.note_ar := coalesce(p_note_ar, v.note_ar);

  update public.order_warranties
     set months = v.months,
         starts_on = v.starts_on,
         ends_on = v.ends_on,
         note_ar = v.note_ar,
         updated_at = now()
   where id = p_warranty_id
  returning * into v;

  return v;
end;
$$;
revoke all on function public.staff_set_warranty(uuid, int, date, text) from public, anon;
grant execute on function public.staff_set_warranty(uuid, int, date, text) to authenticated;
