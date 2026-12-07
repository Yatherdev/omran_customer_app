-- ---------------------------------------------------------------------------
-- Quotation & payment flow — Stage 1: additive schema.
--
-- Mapping to the existing schema (real names win over the spec's roles):
--   orders            -> requests
--   workshop_offers   -> quote_versions (current version per quote)
--   workshop_offer_items -> quote_items (already exists, unchanged)
--   order_payments    -> new table order_payments (keyed to requests)
--   workshop_visits   -> bookings (extended, kind='workshop_visit')
--   app_config        -> existing app_config (jsonb values)
--
-- Everything below is additive: new tables, new nullable/defaulted columns,
-- new indexes, new policies, one new storage bucket, config seed rows.
-- ---------------------------------------------------------------------------

-- ---------------------------------------------------------------------------
-- quote_versions: document metadata for the printed quote sheet.
-- ---------------------------------------------------------------------------
alter table public.quote_versions
  add column if not exists offer_number text,
  add column if not exists issued_at timestamptz,
  add column if not exists deposit_percent int,
  add column if not exists deposit_egp numeric(12, 2),
  add column if not exists balance_egp numeric(12, 2);

-- ---------------------------------------------------------------------------
-- order_payments: deposit/balance obligations created by submit_order.
-- Money is numeric(12,2) to match the rest of the schema; the server rounds
-- once, half-up, when it computes the deposit from the config percent.
-- ---------------------------------------------------------------------------
create table public.order_payments (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.requests (id) on delete restrict,
  quote_version_id uuid references public.quote_versions (id) on delete set null,
  kind text not null check (kind in ('deposit', 'balance')),
  amount_egp numeric(12, 2) not null check (amount_egp > 0),
  method text check (method in ('vodafone_cash', 'instapay', 'cash_at_workshop')),
  deposit_percent int check (deposit_percent is null or deposit_percent between 0 and 100),
  state text not null default 'due'
    check (state in ('due', 'under_review', 'paid', 'rejected', 'cancelled')),
  reject_reason text,
  paid_at timestamptz,
  verified_by uuid references public.profiles (id),
  created_at timestamptz not null default now(),
  unique (request_id, kind)
);

alter table public.order_payments enable row level security;

create policy order_payments_select_own on public.order_payments
  for select to authenticated
  using (exists (
    select 1 from public.requests r
    where r.id = request_id and r.customer_id = auth.uid()));
create policy order_payments_select_staff on public.order_payments
  for select to authenticated
  using (public.is_staff());

create index order_payments_request_idx on public.order_payments (request_id);
create index order_payments_state_idx on public.order_payments (state);

-- ---------------------------------------------------------------------------
-- payment_proofs: transfer screenshots. Many per payment (retries never
-- rewrite a rejected proof). Path convention: {auth_uid}/{request_id}/{uuid}.jpg
-- ---------------------------------------------------------------------------
create table public.payment_proofs (
  id uuid primary key default gen_random_uuid(),
  payment_id uuid not null references public.order_payments (id) on delete restrict,
  storage_path text not null,
  reference text,
  state text not null default 'under_review'
    check (state in ('under_review', 'approved', 'rejected')),
  reject_reason text,
  reviewed_by uuid references public.profiles (id),
  reviewed_at timestamptz,
  created_at timestamptz not null default now()
);

alter table public.payment_proofs enable row level security;

create policy payment_proofs_select_own on public.payment_proofs
  for select to authenticated
  using (exists (
    select 1 from public.order_payments p
    join public.requests r on r.id = p.request_id
    where p.id = payment_id and r.customer_id = auth.uid()));
create policy payment_proofs_select_staff on public.payment_proofs
  for select to authenticated
  using (public.is_staff());

create index payment_proofs_payment_idx on public.payment_proofs (payment_id);
create index payment_proofs_state_idx on public.payment_proofs (state);

-- ---------------------------------------------------------------------------
-- bookings: add payment link + booking code for workshop visits.
-- One active booking per slot: partial unique index on scheduled_at.
-- ---------------------------------------------------------------------------
alter table public.bookings
  add column if not exists payment_id uuid references public.order_payments (id) on delete set null,
  add column if not exists code text;

create unique index if not exists bookings_visit_slot_uniq
  on public.bookings (scheduled_at)
  where kind = 'workshop_visit' and status in ('requested', 'confirmed');

-- ---------------------------------------------------------------------------
-- Storage: private bucket for transfer proofs.
-- Path convention: {auth_uid}/{request_id}/{uuid}.jpg
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public)
values ('payment-proofs', 'payment-proofs', false)
on conflict (id) do nothing;

create policy payment_proofs_storage_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'payment-proofs'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy payment_proofs_storage_select on storage.objects
  for select to authenticated
  using (
    bucket_id = 'payment-proofs'
    and (
      (storage.foldername(name))[1] = auth.uid()::text
      or public.is_staff()
    )
  );

-- ---------------------------------------------------------------------------
-- app_config seeds: the ten quotation-flow keys. Every value is a
-- TODO-OWNER placeholder so a forgotten row is visible, never silent.
-- Values are jsonb strings (the column type); numbers stay strings here and
-- are parsed by the functions.
-- ---------------------------------------------------------------------------
insert into public.app_config (key, value) values
  ('payment_vodafone_number',      '"TODO-OWNER: 01000000000"'),
  ('payment_instapay_address',     '"TODO-OWNER: omran@instapay"'),
  ('payment_workshop_address_ar',  '"TODO-OWNER: عنوان الورشة"'),
  ('payment_workshop_hours_ar',    '"TODO-OWNER: من 10 ص لـ 10 م"'),
  ('payment_deposit_percent',      '"40"'),
  ('payment_proof_hold_hours',     '"24"'),
  ('payment_visit_slot_minutes',   '"30"'),
  ('quote_terms_ar',               '"TODO-OWNER: نص شروط التنفيذ والاستبدال"'),
  ('payment_support_whatsapp',     '"TODO-OWNER: 01000000000"'),
  ('quote_valid_days',             '"14"')
on conflict (key) do nothing;
