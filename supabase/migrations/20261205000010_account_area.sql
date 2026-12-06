-- Account area (حسابي): profile extras, saved addresses, favorites,
-- warranties, complaints, account deletion, workshop contact config.

-- ---------------------------------------------------------------------------
-- profiles: extra customer-editable fields
-- ---------------------------------------------------------------------------
alter table public.profiles
  add column email text,
  add column birth_date date,
  add column language text not null default 'ar'
    check (language in ('ar', 'en')),
  add column notification_prefs jsonb not null default '{}'::jsonb;

-- ---------------------------------------------------------------------------
-- customer_addresses: max 5 per customer, exactly one default.
-- ---------------------------------------------------------------------------
create table public.customer_addresses (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.profiles (id) on delete cascade,
  label text not null default 'البيت',
  city text not null,
  street text not null,
  landmark text,
  is_default boolean not null default false,
  sort int not null default 0,
  created_at timestamptz not null default now()
);

alter table public.customer_addresses enable row level security;

create policy addresses_own on public.customer_addresses
  for all to authenticated
  using (customer_id = auth.uid())
  with check (customer_id = auth.uid());

-- ---------------------------------------------------------------------------
-- favorites: saved products/items. Generic payload so the product catalog
-- can evolve without schema changes.
-- ---------------------------------------------------------------------------
create table public.favorites (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.profiles (id) on delete cascade,
  item_key text not null,
  title text,
  image_path text,
  payload jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  unique (customer_id, item_key)
);

alter table public.favorites enable row level security;

create policy favorites_own on public.favorites
  for all to authenticated
  using (customer_id = auth.uid())
  with check (customer_id = auth.uid());

-- ---------------------------------------------------------------------------
-- warranties: registered per purchased product/order.
-- ---------------------------------------------------------------------------
create table public.warranties (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.profiles (id) on delete cascade,
  product_name text not null,
  order_ref text,
  purchased_at date,
  expires_at date,
  created_at timestamptz not null default now()
);

alter table public.warranties enable row level security;

create policy warranties_own on public.warranties
  for select to authenticated
  using (customer_id = auth.uid());
-- Writes come from staff/order flow, not the customer app.
create policy warranties_staff on public.warranties
  for all to authenticated
  using (public.is_staff())
  with check (public.is_staff());

-- ---------------------------------------------------------------------------
-- complaints: customer support tickets with optional photos.
-- ---------------------------------------------------------------------------
create table public.complaints (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.profiles (id) on delete cascade,
  kind text not null,
  order_number text,
  description text not null,
  photo_paths jsonb not null default '[]'::jsonb,
  status text not null default 'open'
    check (status in ('open', 'in_progress', 'resolved', 'closed')),
  created_at timestamptz not null default now()
);

alter table public.complaints enable row level security;

create policy complaints_own on public.complaints
  for select to authenticated
  using (customer_id = auth.uid());
create policy complaints_insert_own on public.complaints
  for insert to authenticated
  with check (customer_id = auth.uid() and status = 'open');
create policy complaints_staff on public.complaints
  for all to authenticated
  using (public.is_staff())
  with check (public.is_staff());

-- ---------------------------------------------------------------------------
-- delete_my_account: closes the auth user (cascades to profile and all
-- customer rows). Refuses while the customer has a non-terminal request.
-- ---------------------------------------------------------------------------
create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if exists (
    select 1 from public.requests r
    where r.customer_id = auth.uid()
      and r.status not in ('delivered', 'closed', 'cancelled', 'rejected')
  ) then
    raise exception 'open_orders';
  end if;
  delete from auth.users where id = auth.uid();
end;
$$;

revoke all on function public.delete_my_account() from public;
grant execute on function public.delete_my_account() to authenticated;

-- ---------------------------------------------------------------------------
-- workshop contact: single runtime config read by واتساب / اتصل بينا.
-- ---------------------------------------------------------------------------
insert into public.app_config (key, value) values
  ('workshop_phone', '""')
on conflict (key) do nothing;
