-- ---------------------------------------------------------------------------
-- إيقاف خامة أو مصنع بدل ما يتمسح.
--
-- `status` و`approval_status` مقفولين بتريجر ومش بتوع الإيقاف، فبنضيف عمود
-- مستقل لكل جدول. العميل بيشوف المفعّل بس، والستاف بيشوف الكل. المصنع
-- الموقوف بتختفي خاماته من عند العميل كمان.
-- ---------------------------------------------------------------------------

begin;

alter table public.manufacturers
  add column if not exists is_active boolean not null default true;

alter table public.material_colors
  add column if not exists is_active boolean not null default true;

drop policy if exists manufacturers_select on public.manufacturers;
create policy manufacturers_select on public.manufacturers
  for select using (public.is_staff() or is_active);

drop policy if exists material_colors_select on public.material_colors;
create policy material_colors_select on public.material_colors
  for select using (
    public.is_staff()
    or (
      is_active
      and exists (
        select 1 from public.manufacturers m
         where m.id = material_colors.manufacturer_id
           and m.is_active
      )
    )
  );

commit;
