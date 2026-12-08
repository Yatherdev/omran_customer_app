-- Migration 0019 (staff spec M3): order_refunds.
-- Refunds are manager-only, each tied to a paid payment, and every row is
-- written with created_by so the audit trail keeps the actor's name.

create table if not exists public.order_refunds (
  id uuid primary key default gen_random_uuid(),
  payment_id uuid not null references public.order_payments (id) on delete restrict,
  amount_egp numeric(12, 2) not null check (amount_egp > 0),
  reason text not null,
  created_by uuid not null references public.profiles (id),
  created_at timestamptz not null default now()
);

create index if not exists order_refunds_payment_idx
  on public.order_refunds (payment_id);

alter table public.order_refunds enable row level security;

drop policy if exists order_refunds_select on public.order_refunds;
create policy order_refunds_select on public.order_refunds
  for select to authenticated
  using (public.has_role('owner') or public.has_role('management'));

drop policy if exists order_refunds_insert on public.order_refunds;
create policy order_refunds_insert on public.order_refunds
  for insert to authenticated
  with check (public.has_role('owner') and created_by = auth.uid());

drop policy if exists order_refunds_update on public.order_refunds;
create policy order_refunds_update on public.order_refunds
  for update to authenticated
  using (public.has_role('owner'))
  with check (public.has_role('owner'));

drop policy if exists order_refunds_delete on public.order_refunds;
create policy order_refunds_delete on public.order_refunds
  for delete to authenticated
  using (public.has_role('owner'));
