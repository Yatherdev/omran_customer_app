-- ١) المصنع اتشال من الكتالوج (قرار أحمد: «موضوع المصنع لغيناه من زمان»).
--    مفيش حذف جدول ومفيش حذف صفوف — بس القيدين اللي بيمنعوا إضافة خامة
--    من غير مصنع وكود.
alter table public.material_colors
  alter column manufacturer_id drop not null;

alter table public.material_colors
  alter column code drop not null;

-- ٢) الضمان إجباري على كل طلب («اى طلب فى ضمان اجبارى»).
--    التسليم بيكتب مدة الضمان على الطلب نفسه، مش على صف التسليم بس —
--    عشان العقد وشاشة الضمان والطلب كله يشوفوا نفس الرقم.
create or replace function public._delivery_warranty_to_request()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.warranty_months is not null then
    update public.requests
       set warranty_months = new.warranty_months,
           updated_at = now()
     where id = new.request_id;
  end if;
  return new;
end;
$$;

drop trigger if exists deliveries_warranty_to_request on public.deliveries;

create trigger deliveries_warranty_to_request
  after insert on public.deliveries
  for each row execute function public._delivery_warranty_to_request();
