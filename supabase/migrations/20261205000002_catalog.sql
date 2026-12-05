-- Catalog schema: categories, photo slots, manufacturers, colors, costs,
-- suppliers, catalog imports. Contract: architecture 4.3 items 2-3.

-- ---------------------------------------------------------------------------
-- categories + photo slots (customer reads; manage_catalog writes)
-- ---------------------------------------------------------------------------
create table public.categories (
  id uuid primary key default gen_random_uuid(),
  name_ar text not null,
  image_path text,
  sort int not null default 0,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.categories enable row level security;

create table public.category_photo_slots (
  id uuid primary key default gen_random_uuid(),
  category_id uuid not null references public.categories (id) on delete cascade,
  key text not null,
  label_ar text not null,
  required boolean not null default false,
  max_photos int not null default 5,
  sort int not null default 0,
  unique (category_id, key)
);

alter table public.category_photo_slots enable row level security;

create policy categories_select on public.categories
  for select to authenticated using (active or public.is_staff());
create policy categories_write on public.categories
  for all to authenticated
  using (public.has_permission('manage_catalog'))
  with check (public.has_permission('manage_catalog'));

create policy photo_slots_select on public.category_photo_slots
  for select to authenticated using (true);
create policy photo_slots_write on public.category_photo_slots
  for all to authenticated
  using (public.has_permission('manage_catalog'))
  with check (public.has_permission('manage_catalog'));

-- Ten categories per spec (PDF C4). Names as listed in 02_DESIGN_PROMPT 8.
insert into public.categories (name_ar, sort) values
  ('مطابخ', 1),
  ('غرف نوم', 2),
  ('أطفال', 3),
  ('دواليب', 4),
  ('سفرة', 5),
  ('أنتريهات وركنات', 6),
  ('تلفزيون', 7),
  ('تخزين', 8),
  ('مكتبي', 9),
  ('تصميم خاص', 10);

-- Kitchen slots exactly as C24 shows.
insert into public.category_photo_slots (category_id, key, label_ar, required, max_photos, sort)
select c.id, s.key, s.label_ar, s.required, s.max_photos, s.sort
from public.categories c
cross join (values
  ('general', 'شكل المطبخ العام', true, 5, 1),
  ('upper_cabinets', 'الدواليب العلوية', false, 5, 2),
  ('counter', 'الكونتر والرخام', false, 5, 3),
  ('lighting', 'الإضاءة والتفاصيل', false, 5, 4),
  ('island', 'الجزيرة', false, 5, 5)
) as s(key, label_ar, required, max_photos, sort)
where c.name_ar = 'مطابخ';

-- Minimal default slot set for the other categories (owner edits later,
-- see OPEN_QUESTIONS).
insert into public.category_photo_slots (category_id, key, label_ar, required, max_photos, sort)
select c.id, 'general', 'الشكل العام', true, 5, 1
from public.categories c
where c.name_ar <> 'مطابخ';

-- ---------------------------------------------------------------------------
-- manufacturers (material makers; never marketplace partners)
-- ---------------------------------------------------------------------------
create table public.manufacturers (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  kind text not null check (kind in ('countertop', 'mdf', 'veneer', 'acrylic', 'other')),
  logo_path text,
  price_tier smallint not null check (price_tier between 1 and 3),
  catalog_year int,
  status text not null default 'draft'
    check (status in ('draft', 'approved', 'retired')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.manufacturers enable row level security;

-- Customers see approved only; staff see all.
create policy manufacturers_select on public.manufacturers
  for select to authenticated
  using (status = 'approved' or public.is_staff());
create policy manufacturers_write on public.manufacturers
  for all to authenticated
  using (public.has_permission('manage_catalog'))
  with check (public.has_permission('manage_catalog'));

-- ---------------------------------------------------------------------------
-- material_colors
-- ---------------------------------------------------------------------------
create table public.material_colors (
  id uuid primary key default gen_random_uuid(),
  manufacturer_id uuid not null references public.manufacturers (id) on delete cascade,
  code text not null,
  name_ar text not null,
  swatch_image_path text,
  hex text,
  thickness_mm numeric,
  sheet_size text,
  finish text,
  texture text,
  tech_specs jsonb not null default '{}'::jsonb,
  approval_status text not null default 'draft'
    check (approval_status in ('draft', 'approved', 'retired', 'discontinued')),
  added_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (manufacturer_id, code)
);

alter table public.material_colors enable row level security;

create policy material_colors_select on public.material_colors
  for select to authenticated
  using (
    approval_status = 'approved'
    or public.is_staff()
  );
create policy material_colors_insert on public.material_colors
  for insert to authenticated
  with check (public.has_permission('manage_catalog'));
create policy material_colors_update on public.material_colors
  for update to authenticated
  using (public.has_permission('manage_catalog'))
  with check (public.has_permission('manage_catalog'));

-- Approval state changes require approve_catalog, not just manage_catalog.
create or replace function public.enforce_color_approval()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if tg_op = 'INSERT' then
    if new.approval_status <> 'draft'
       and not public.has_permission('approve_catalog') then
      raise exception 'approving colors requires approve_catalog';
    end if;
    return new;
  end if;
  if new.approval_status is distinct from old.approval_status
     and new.approval_status <> 'draft'
     and not public.has_permission('approve_catalog') then
    raise exception 'changing approval_status requires approve_catalog';
  end if;
  return new;
end;
$$;

create trigger material_colors_approval_guard
  before insert or update on public.material_colors
  for each row execute function public.enforce_color_approval();

-- ---------------------------------------------------------------------------
-- material_costs: STRICT - view_purchase_price only, never customers.
-- ---------------------------------------------------------------------------
create table public.material_costs (
  id uuid primary key default gen_random_uuid(),
  color_id uuid references public.material_colors (id) on delete cascade,
  manufacturer_id uuid references public.manufacturers (id) on delete cascade,
  unit text not null,
  purchase_price numeric(12, 2) not null check (purchase_price >= 0),
  valid_from date not null default current_date,
  created_at timestamptz not null default now(),
  check (num_nonnulls(color_id, manufacturer_id) = 1)
);

alter table public.material_costs enable row level security;

create policy material_costs_select on public.material_costs
  for select to authenticated
  using (public.has_permission('view_purchase_price'));
create policy material_costs_insert on public.material_costs
  for insert to authenticated
  with check (public.has_permission('view_purchase_price'));
create policy material_costs_update on public.material_costs
  for update to authenticated
  using (public.has_permission('view_purchase_price'))
  with check (public.has_permission('view_purchase_price'));

-- ---------------------------------------------------------------------------
-- suppliers + supplier_materials: internal only.
-- ---------------------------------------------------------------------------
create table public.suppliers (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  contact text,
  created_at timestamptz not null default now()
);

alter table public.suppliers enable row level security;

create table public.supplier_materials (
  id uuid primary key default gen_random_uuid(),
  supplier_id uuid not null references public.suppliers (id) on delete cascade,
  color_id uuid not null references public.material_colors (id) on delete cascade,
  notes text,
  unique (supplier_id, color_id)
);

alter table public.supplier_materials enable row level security;

create policy suppliers_select on public.suppliers
  for select to authenticated using (public.is_staff());
create policy suppliers_write on public.suppliers
  for all to authenticated
  using (public.has_permission('manage_catalog'))
  with check (public.has_permission('manage_catalog'));

create policy supplier_materials_select on public.supplier_materials
  for select to authenticated using (public.is_staff());
create policy supplier_materials_write on public.supplier_materials
  for all to authenticated
  using (public.has_permission('manage_catalog'))
  with check (public.has_permission('manage_catalog'));

-- ---------------------------------------------------------------------------
-- catalog_imports + rows (S20/S21 flow)
-- ---------------------------------------------------------------------------
create table public.catalog_imports (
  id uuid primary key default gen_random_uuid(),
  manufacturer_id uuid not null references public.manufacturers (id) on delete cascade,
  file_path text not null,
  status text not null default 'uploaded'
    check (status in ('uploaded', 'parsed', 'in_review', 'approved', 'failed')),
  stats jsonb not null default '{}'::jsonb,
  created_by uuid references public.profiles (id),
  created_at timestamptz not null default now()
);

alter table public.catalog_imports enable row level security;

create table public.catalog_import_rows (
  id uuid primary key default gen_random_uuid(),
  import_id uuid not null references public.catalog_imports (id) on delete cascade,
  raw jsonb not null,
  mapped jsonb,
  issue text,
  accepted boolean not null default false,
  created_at timestamptz not null default now()
);

alter table public.catalog_import_rows enable row level security;

create policy catalog_imports_select on public.catalog_imports
  for select to authenticated using (public.is_staff());
create policy catalog_imports_write on public.catalog_imports
  for all to authenticated
  using (public.has_permission('manage_catalog'))
  with check (public.has_permission('manage_catalog'));

create policy catalog_import_rows_select on public.catalog_import_rows
  for select to authenticated using (public.is_staff());
create policy catalog_import_rows_write on public.catalog_import_rows
  for all to authenticated
  using (public.has_permission('manage_catalog'))
  with check (public.has_permission('manage_catalog'));

-- ---------------------------------------------------------------------------
-- Audit triggers on business tables
-- ---------------------------------------------------------------------------
create trigger categories_audit after insert or update or delete on public.categories
  for each row execute function public.audit_row();
create trigger category_photo_slots_audit after insert or update or delete on public.category_photo_slots
  for each row execute function public.audit_row();
create trigger manufacturers_audit after insert or update or delete on public.manufacturers
  for each row execute function public.audit_row();
create trigger material_colors_audit after insert or update or delete on public.material_colors
  for each row execute function public.audit_row();
create trigger material_costs_audit after insert or update or delete on public.material_costs
  for each row execute function public.audit_row();
create trigger suppliers_audit after insert or update or delete on public.suppliers
  for each row execute function public.audit_row();
create trigger supplier_materials_audit after insert or update or delete on public.supplier_materials
  for each row execute function public.audit_row();
create trigger catalog_imports_audit after insert or update or delete on public.catalog_imports
  for each row execute function public.audit_row();
create trigger catalog_import_rows_audit after insert or update or delete on public.catalog_import_rows
  for each row execute function public.audit_row();

create trigger categories_touch before update on public.categories
  for each row execute function public.touch_updated_at();
create trigger manufacturers_touch before update on public.manufacturers
  for each row execute function public.touch_updated_at();
create trigger material_colors_touch before update on public.material_colors
  for each row execute function public.touch_updated_at();
