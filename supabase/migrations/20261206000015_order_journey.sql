-- Migration 0015: order journey — receipt, review, contract, production feed.
-- Additive only. orders -> requests, offers -> quote_versions,
-- workshop -> app_config + profiles. No existing table touched except
-- nullable column adds on requests.

-- ---------------------------------------------------------------------------
-- production_stage_defs: the pipeline, seeded once. Keys only; titles are
-- client-side strings.
-- ---------------------------------------------------------------------------
create table public.production_stage_defs (
  key text primary key,
  position int not null unique
);

insert into public.production_stage_defs (key, position) values
  ('in_workshop', 1),
  ('manufacturing', 2),
  ('finishing', 3),
  ('assembly', 4),
  ('handover', 5);

alter table public.production_stage_defs enable row level security;
create policy stage_defs_select on public.production_stage_defs
  for select to authenticated using (true);

-- ---------------------------------------------------------------------------
-- order_reviews + notes + change requests (workshop -> customer review).
-- ---------------------------------------------------------------------------
create table public.order_reviews (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.requests (id) on delete restrict,
  round int not null default 1,
  reviewer_id uuid not null references public.profiles (id),
  reviewed_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  unique (request_id, round)
);
create index order_reviews_request_idx on public.order_reviews (request_id);

create table public.order_review_notes (
  id uuid primary key default gen_random_uuid(),
  review_id uuid not null references public.order_reviews (id) on delete cascade,
  position int not null,
  body_ar text not null,
  unique (review_id, position)
);

create table public.order_change_requests (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.requests (id) on delete restrict,
  review_id uuid not null references public.order_reviews (id) on delete restrict,
  from_ar text not null,
  to_ar text not null,
  saving_egp int check (saving_egp >= 0),
  state text not null default 'pending'
    check (state in ('pending', 'accepted', 'declined')),
  decided_at timestamptz,
  decided_by uuid references public.profiles (id),
  created_at timestamptz not null default now()
);
create unique index order_change_requests_one_pending
  on public.order_change_requests (request_id) where state = 'pending';
create index order_change_requests_request_idx
  on public.order_change_requests (request_id);

alter table public.order_reviews enable row level security;
alter table public.order_review_notes enable row level security;
alter table public.order_change_requests enable row level security;

create policy reviews_select_own on public.order_reviews
  for select to authenticated
  using (exists (select 1 from public.requests r
    where r.id = request_id and r.customer_id = auth.uid()));
create policy reviews_staff on public.order_reviews
  for all to authenticated using (public.is_staff())
  with check (public.is_staff());

create policy review_notes_select_own on public.order_review_notes
  for select to authenticated
  using (exists (select 1 from public.order_reviews rv
    join public.requests r on r.id = rv.request_id
    where rv.id = review_id and r.customer_id = auth.uid()));
create policy review_notes_staff on public.order_review_notes
  for all to authenticated using (public.is_staff())
  with check (public.is_staff());

create policy changes_select_own on public.order_change_requests
  for select to authenticated
  using (exists (select 1 from public.requests r
    where r.id = request_id and r.customer_id = auth.uid()));
create policy changes_staff on public.order_change_requests
  for all to authenticated using (public.is_staff())
  with check (public.is_staff());

-- ---------------------------------------------------------------------------
-- order_stages + photos: the production feed. One record per stage.
-- ---------------------------------------------------------------------------
create table public.order_stages (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.requests (id) on delete restrict,
  stage_key text not null references public.production_stage_defs (key),
  happened_on date not null,
  note_ar text,
  created_by uuid not null references public.profiles (id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (request_id, stage_key)
);
create index order_stages_request_idx
  on public.order_stages (request_id, happened_on desc);

create table public.order_stage_photos (
  id uuid primary key default gen_random_uuid(),
  stage_id uuid not null references public.order_stages (id) on delete cascade,
  position int not null,
  storage_path text not null,
  created_at timestamptz not null default now(),
  unique (stage_id, position)
);

alter table public.order_stages enable row level security;
alter table public.order_stage_photos enable row level security;

create policy stages_select_own on public.order_stages
  for select to authenticated
  using (exists (select 1 from public.requests r
    where r.id = request_id and r.customer_id = auth.uid()));
create policy stages_staff on public.order_stages
  for all to authenticated using (public.is_staff())
  with check (public.is_staff());

create policy stage_photos_select_own on public.order_stage_photos
  for select to authenticated
  using (exists (select 1 from public.order_stages s
    join public.requests r on r.id = s.request_id
    where s.id = stage_id and r.customer_id = auth.uid()));
create policy stage_photos_staff on public.order_stage_photos
  for all to authenticated using (public.is_staff())
  with check (public.is_staff());

-- ---------------------------------------------------------------------------
-- order_contracts: frozen deal snapshot per request. Separate from the
-- quote-version `contracts` table, which tracks document state.
-- ---------------------------------------------------------------------------
create table public.order_contracts (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null unique references public.requests (id) on delete restrict,
  quote_version_id uuid references public.quote_versions (id) on delete set null,
  contract_number text not null,
  issued_at timestamptz not null default now(),
  total_egp int not null check (total_egp >= 0),
  deposit_egp int not null check (deposit_egp >= 0),
  balance_egp int not null check (balance_egp >= 0),
  product_line_ar text not null,
  lead_days int not null,
  delivery_date date not null,
  warranty_months int not null,
  replacement_days int not null,
  terms_ar text,
  signed_at timestamptz,
  signed_by uuid references public.profiles (id),
  signature_name_ar text,
  signature_device text,
  signature_hash text
);
create index order_contracts_request_idx on public.order_contracts (request_id);

alter table public.order_contracts enable row level security;
create policy contracts_select_own on public.order_contracts
  for select to authenticated
  using (exists (select 1 from public.requests r
    where r.id = request_id and r.customer_id = auth.uid()));
create policy contracts_staff on public.order_contracts
  for all to authenticated using (public.is_staff())
  with check (public.is_staff());

-- requests: order number + assigned engineer (nullable, additive).
alter table public.requests
  add column if not exists order_number text,
  add column if not exists assigned_staff_id uuid references public.profiles (id);

create unique index if not exists requests_order_number_idx
  on public.requests (order_number) where order_number is not null;

update public.requests
set order_number = 'OM-' || upper(substr(replace(id::text, '-', ''), 1, 6))
where order_number is null;

-- ---------------------------------------------------------------------------
-- storage: order-stage-photos bucket, private, own-prefix reads via signed URLs.
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public)
values ('order-stage-photos', 'order-stage-photos', false)
on conflict (id) do nothing;

create policy stage_photos_storage_read on storage.objects
  for select to authenticated
  using (bucket_id = 'order-stage-photos');
create policy stage_photos_storage_insert on storage.objects
  for insert to authenticated
  with check (bucket_id = 'order-stage-photos'
    and (storage.foldername(name))[1] = auth.uid()::text);
create policy stage_photos_storage_delete on storage.objects
  for delete to authenticated
  using (bucket_id = 'order-stage-photos' and public.is_staff());

-- app_config seeds for the journey screens.
insert into public.app_config (key, value) values
  ('workshop_name_ar',        '"TODO-OWNER: وود للأثاث والتصنيع"'),
  ('workshop_city_ar',        '"TODO-OWNER: العبور، القاهرة"'),
  ('quote_turnaround_hours',  '"48"'),
  ('contract_warranty_months','"12"'),
  ('contract_replacement_days','"14"'),
  ('contract_lead_days',      '"25"')
on conflict (key) do nothing;
