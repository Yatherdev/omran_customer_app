-- Request journey v2 (master build prompt): photos-first flow.
-- Additive only: new columns, new tables, seeds. No drops, no truncates.
--
-- NOTE on categories: the prompt assumes the 8 customer sections already
-- exist. The live catalog still holds the 10 legacy rows, so this migration
-- hides every legacy row via customer_visible and seeds the 8 sections the
-- prompt defines. Old requests keep their stored category_id/name.

-- ---------------------------------------------------------------------------
-- 1. requests: journey-v2 columns (all nullable)
-- ---------------------------------------------------------------------------
alter table public.requests
  add column if not exists level text
    check (level in ('economy', 'balanced', 'premium', 'recommend')),
  add column if not exists place_ready text
    check (place_ready in ('ready', 'finishing')),
  add column if not exists budget_band text
    check (budget_band in ('lowest', 'medium', 'higher', 'undecided')),
  add column if not exists needs text[],
  add column if not exists priorities text[];

-- ---------------------------------------------------------------------------
-- 2. categories.customer_visible: customer queries filter on it.
--    Legacy rows stay (old requests still render their stored name).
-- ---------------------------------------------------------------------------
alter table public.categories
  add column if not exists customer_visible boolean not null default true;

update public.categories set customer_visible = false;

insert into public.categories (name_ar, sort, customer_visible)
select v.name_ar, v.sort, true
from (values
  ('المطبخ', 1),
  ('غرفة نوم ودريسنج', 2),
  ('غرفة أطفال', 3),
  ('ركنة أو أنتريه', 4),
  ('سفرة', 5),
  ('وحدة تليفزيون', 6),
  ('فرش أثاث كامل', 7),
  ('فرش كامل بدون مطبخ', 8)
) as v(name_ar, sort)
where not exists (
  select 1 from public.categories c where c.name_ar = v.name_ar
);

-- request_photos.slot_key is already nullable (free photos use null).

-- ---------------------------------------------------------------------------
-- 3. category_field_defs: per-section measurement fields
-- ---------------------------------------------------------------------------
create table if not exists public.category_field_defs (
  id uuid primary key default gen_random_uuid(),
  category_id uuid not null references public.categories (id) on delete cascade,
  field_key text not null,
  label_ar text not null,
  hint_ar text,
  required boolean not null default false,
  sort int not null default 0,
  unique (category_id, field_key)
);

alter table public.category_field_defs enable row level security;

create policy category_field_defs_select on public.category_field_defs
  for select to authenticated using (true);

create policy category_field_defs_write on public.category_field_defs
  for all to authenticated
  using (public.has_permission('manage_catalog'))
  with check (public.has_permission('manage_catalog'));

-- ---------------------------------------------------------------------------
-- 4. request_field_values: one row per answered field per request
-- ---------------------------------------------------------------------------
create table if not exists public.request_field_values (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.requests (id) on delete cascade,
  field_key text not null,
  label_ar text not null,
  value_cm numeric,
  source text not null default 'unknown'
    check (source in ('measured', 'estimated', 'unknown')),
  sort int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (request_id, field_key)
);

alter table public.request_field_values enable row level security;

create policy request_field_values_customer on public.request_field_values
  for all to authenticated
  using (public.owns_request(request_id))
  with check (public.owns_request(request_id));

create policy request_field_values_staff_select on public.request_field_values
  for select to authenticated
  using (public.can_view_request(request_id));

-- ---------------------------------------------------------------------------
-- 5. request_rooms: bundle sections («فرش أثاث كامل» / «بدون مطبخ»)
-- ---------------------------------------------------------------------------
create table if not exists public.request_rooms (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.requests (id) on delete cascade,
  category_id uuid not null references public.categories (id),
  sort int not null default 0,
  created_at timestamptz not null default now(),
  unique (request_id, category_id)
);

alter table public.request_rooms enable row level security;

create policy request_rooms_customer on public.request_rooms
  for all to authenticated
  using (public.owns_request(request_id))
  with check (public.owns_request(request_id));

create policy request_rooms_staff_select on public.request_rooms
  for select to authenticated
  using (public.can_view_request(request_id));

-- ---------------------------------------------------------------------------
-- 6. Seeds: field defs for the sections that have direct fields.
--    Bundle sections («فرش أثاث كامل» / «بدون مطبخ») have no direct fields —
--    each picked room runs its own section's fields.
--    «أسئلة الخبير» are informational captions, not stored fields.
-- ---------------------------------------------------------------------------
insert into public.category_field_defs
  (category_id, field_key, label_ar, hint_ar, required, sort)
select c.id, s.field_key, s.label_ar, s.hint_ar, s.required, s.sort
from public.categories c
join (values
  -- المطبخ
  ('المطبخ', 'walls', 'الحوائط', 'أطول حائط في المطبخ', true, 1),
  ('المطبخ', 'ceiling_height', 'ارتفاع السقف', 'بعد التشطيب', true, 2),
  ('المطبخ', 'depth', 'العمق', 'أقصى عمق للوحدة', true, 3),
  ('المطبخ', 'marble', 'الرخام', 'اختياري · تقدر تختاره بعد كده', false, 4),
  -- غرفة نوم ودريسنج
  ('غرفة نوم ودريسنج', 'wall_width', 'عرض الحائط', 'الحائط اللي عليه الدولاب', true, 1),
  ('غرفة نوم ودريسنج', 'wardrobe_length', 'طول الدولاب', null, true, 2),
  ('غرفة نوم ودريسنج', 'wardrobe_depth', 'عمق الدولاب', null, true, 3),
  ('غرفة نوم ودريسنج', 'bed_size', 'مقاس المرتبة', null, true, 4),
  ('غرفة نوم ودريسنج', 'ceiling_height', 'ارتفاع السقف', null, false, 5),
  -- غرفة أطفال
  ('غرفة أطفال', 'wall_width', 'عرض الحائط', null, true, 1),
  ('غرفة أطفال', 'storage_depth', 'عمق التخزين', null, true, 2),
  ('غرفة أطفال', 'bed_size', 'مقاس السرير', null, true, 3),
  ('غرفة أطفال', 'ceiling_height', 'ارتفاع السقف', null, false, 4),
  -- ركنة أو أنتريه
  ('ركنة أو أنتريه', 'walls_area', 'مساحة الحوائط', null, true, 1),
  ('ركنة أو أنتريه', 'needed_area', 'المساحة اللازمة', null, true, 2),
  -- سفرة
  ('سفرة', 'table_length', 'طول الطربيزة', null, true, 1),
  ('سفرة', 'table_width', 'عرض الطربيزة', null, true, 2),
  ('سفرة', 'movement_area', 'مساحة الحركة', null, false, 3),
  -- وحدة تليفزيون
  ('وحدة تليفزيون', 'shelf_width', 'عرض المكتبة', null, true, 1),
  ('وحدة تليفزيون', 'depth', 'العمق', null, true, 2),
  ('وحدة تليفزيون', 'height', 'الارتفاع', null, true, 3)
) as s(category_name, field_key, label_ar, hint_ar, required, sort)
  on s.category_name = c.name_ar
where c.customer_visible;
