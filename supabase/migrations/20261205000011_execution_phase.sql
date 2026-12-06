-- Migration 0011: execution-phase customer screens.
-- C11 bookings, C13 payments, C14/C20 production stages + photos,
-- C21 change requests, C15 delivery + rating + warranty, C23
-- order-linked complaints. Customer sees own-request rows only;
-- staff see everything. No cost/margin data anywhere.

-- ---------------------------------------------------------------------------
-- production_stages: manufacturing pipeline per request (C14).
-- ---------------------------------------------------------------------------
create table public.production_stages (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.requests (id) on delete cascade,
  name_ar text not null,
  status text not null default 'pending'
    check (status in ('pending', 'active', 'done', 'delayed')),
  sort int not null default 0,
  completed_at timestamptz,
  eta date,
  customer_note text,          -- e.g. «صور جديدة اليوم»
  delay_reason text,           -- customer-facing reason only
  created_at timestamptz not null default now()
);

alter table public.production_stages enable row level security;

create policy prod_stages_select_own on public.production_stages
  for select to authenticated
  using (exists (
    select 1 from public.requests r
    where r.id = request_id and r.customer_id = auth.uid()));
create policy prod_stages_select_staff on public.production_stages
  for select to authenticated
  using (public.is_staff());
create policy prod_stages_staff_write on public.production_stages
  for all to authenticated
  using (public.is_staff())
  with check (public.is_staff());

-- ---------------------------------------------------------------------------
-- production_photos: stage photos published after QC approval (C20).
-- ---------------------------------------------------------------------------
create table public.production_photos (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.requests (id) on delete cascade,
  stage_id uuid references public.production_stages (id) on delete cascade,
  storage_path text not null,
  caption text,
  sort int not null default 0,
  created_at timestamptz not null default now()
);

alter table public.production_photos enable row level security;

create policy prod_photos_select_own on public.production_photos
  for select to authenticated
  using (exists (
    select 1 from public.requests r
    where r.id = request_id and r.customer_id = auth.uid()));
create policy prod_photos_select_staff on public.production_photos
  for select to authenticated
  using (public.is_staff());
create policy prod_photos_staff_write on public.production_photos
  for all to authenticated
  using (public.is_staff())
  with check (public.is_staff());

create index prod_photos_request_idx on public.production_photos (request_id);
create index prod_stages_request_idx on public.production_stages (request_id);

-- ---------------------------------------------------------------------------
-- payments: contract payment schedule (C13). No card data ever.
-- ---------------------------------------------------------------------------
create table public.payments (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.requests (id) on delete cascade,
  label text not null,               -- e.g. «عند التعاقد»
  amount numeric(12, 2) not null check (amount >= 0),
  due_date date,
  status text not null default 'upcoming'
    check (status in ('paid', 'due', 'upcoming', 'overdue')),
  paid_at timestamptz,
  receipt_path text,                 -- staff-uploaded receipt image
  sort int not null default 0,
  created_at timestamptz not null default now()
);

alter table public.payments enable row level security;

create policy payments_select_own on public.payments
  for select to authenticated
  using (exists (
    select 1 from public.requests r
    where r.id = request_id and r.customer_id = auth.uid()));
create policy payments_select_staff on public.payments
  for select to authenticated
  using (public.is_staff());
create policy payments_staff_write on public.payments
  for all to authenticated
  using (public.is_staff())
  with check (public.is_staff());

create index payments_request_idx on public.payments (request_id);

-- ---------------------------------------------------------------------------
-- bookings: workshop visit or expert meeting (C11).
-- ---------------------------------------------------------------------------
create table public.bookings (
  id uuid primary key default gen_random_uuid(),
  request_id uuid references public.requests (id) on delete cascade,
  customer_id uuid not null references public.profiles (id) on delete cascade,
  kind text not null check (kind in ('workshop_visit', 'expert_meeting')),
  scheduled_at timestamptz not null,
  status text not null default 'requested'
    check (status in ('requested', 'confirmed', 'done', 'cancelled')),
  note text,
  created_at timestamptz not null default now()
);

alter table public.bookings enable row level security;

create policy bookings_select_own on public.bookings
  for select to authenticated
  using (customer_id = auth.uid());
create policy bookings_insert_own on public.bookings
  for insert to authenticated
  with check (customer_id = auth.uid() and status = 'requested');
create policy bookings_staff on public.bookings
  for all to authenticated
  using (public.is_staff())
  with check (public.is_staff());

create index bookings_customer_idx on public.bookings (customer_id);

-- ---------------------------------------------------------------------------
-- change_requests: post-contract changes with price/time impact (C21).
-- ---------------------------------------------------------------------------
create table public.change_requests (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.requests (id) on delete cascade,
  customer_id uuid not null references public.profiles (id) on delete cascade,
  description text not null,
  photo_paths jsonb not null default '[]'::jsonb,
  price_impact numeric(12, 2),
  duration_days int,
  status text not null default 'pending_quote'
    check (status in ('pending_quote', 'quoted', 'approved',
                      'rejected', 'applied')),
  staff_note text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.change_requests enable row level security;

create policy changes_select_own on public.change_requests
  for select to authenticated
  using (customer_id = auth.uid());
create policy changes_insert_own on public.change_requests
  for insert to authenticated
  with check (customer_id = auth.uid() and status = 'pending_quote');
create policy changes_staff on public.change_requests
  for all to authenticated
  using (public.is_staff())
  with check (public.is_staff());

create index changes_request_idx on public.change_requests (request_id);

-- ---------------------------------------------------------------------------
-- deliveries: handover signature, rating, warranty window (C15).
-- ---------------------------------------------------------------------------
create table public.deliveries (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null unique references public.requests (id) on delete cascade,
  customer_id uuid not null references public.profiles (id) on delete cascade,
  delivered_at timestamptz not null default now(),
  signature_path text,
  rating smallint check (rating between 1 and 5),
  review text,
  warranty_months int,
  warranty_start date,
  warranty_end date,
  created_at timestamptz not null default now()
);

alter table public.deliveries enable row level security;

create policy deliveries_select_own on public.deliveries
  for select to authenticated
  using (customer_id = auth.uid());
create policy deliveries_select_staff on public.deliveries
  for select to authenticated
  using (public.is_staff());
create policy deliveries_insert_own on public.deliveries
  for insert to authenticated
  with check (customer_id = auth.uid());
create policy deliveries_update_own on public.deliveries
  for update to authenticated
  using (customer_id = auth.uid() and rating is null)
  with check (customer_id = auth.uid() and rating is not null);
create policy deliveries_staff on public.deliveries
  for all to authenticated
  using (public.is_staff())
  with check (public.is_staff());

-- ---------------------------------------------------------------------------
-- complaints: link to a request + ticket number for C23 tracking.
-- ---------------------------------------------------------------------------
alter table public.complaints
  add column if not exists request_id uuid
    references public.requests (id) on delete set null;

create index if not exists complaints_request_idx
  on public.complaints (request_id);

-- Ticket number: TK-XXXX shown to the customer (spec C23).
alter table public.complaints
  add column if not exists ticket_no text;

update public.complaints
set ticket_no = 'TK-' || upper(substr(replace(id::text, '-', ''), 1, 6))
where ticket_no is null;

alter table public.complaints
  alter column ticket_no set default
    ('TK-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 6)));

create or replace function public.complaint_ticket_no()
returns trigger language plpgsql as $$
begin
  if new.ticket_no is null then
    new.ticket_no := 'TK-' || upper(substr(replace(new.id::text, '-', ''), 1, 6));
  end if;
  return new;
end $$;

drop trigger if exists complaints_ticket_no_trg on public.complaints;
create trigger complaints_ticket_no_trg
  before insert on public.complaints
  for each row execute function public.complaint_ticket_no();
