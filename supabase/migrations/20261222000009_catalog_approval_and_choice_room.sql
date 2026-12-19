-- ---------------------------------------------------------------------------
-- الكتالوج: العميل بيشوف المعتمد بس، والاختيار لازم يكون على أوضة.
--
-- ميجريشن 000007 خلت الشرط `is_active` لوحدها، فأي مصنع أو لون حالته
-- draft أو retired كان بيبان للعميل. الشرط بيرجع زي الأول (approved) ومعاه
-- is_active، والمصنع الموقوف بتختفي خاماته كمان.
--
-- واختيار الخامة لازم يتربط بصف أوضة: صف من غير room_id الستاف مش هيشوفه،
-- فالاختيار ده مايتسجلش.
-- ---------------------------------------------------------------------------

begin;

drop policy if exists manufacturers_select on public.manufacturers;
create policy manufacturers_select on public.manufacturers
  for select using (
    public.is_staff() or (is_active and status = 'approved')
  );

drop policy if exists material_colors_select on public.material_colors;
create policy material_colors_select on public.material_colors
  for select using (
    public.is_staff()
    or (
      is_active
      and approval_status = 'approved'
      and exists (
        select 1 from public.manufacturers m
         where m.id = material_colors.manufacturer_id
           and m.is_active
           and m.status = 'approved'
      )
    )
  );

alter table public.request_material_choices
  drop constraint if exists request_material_choices_room_required;
alter table public.request_material_choices
  add constraint request_material_choices_room_required
  check (room_id is not null);

commit;
