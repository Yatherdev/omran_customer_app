-- Migration 24 (staff spec): add the 'resources' role value.
-- مسؤول الموارد manages the catalog (materials, colors, manufacturers)
-- and nothing else: no orders, no customers, no money, no margins.
-- Idempotent: constraint swap is guarded, permission seeds use
-- on conflict do nothing.

alter table public.staff_roles
  drop constraint if exists staff_roles_role_check;
alter table public.staff_roles
  add constraint staff_roles_role_check check (role in (
    'owner', 'management', 'expert', 'customer_service',
    'carpenter', 'workshop_worker', 'resources'
  ));

alter table public.role_permissions
  drop constraint if exists role_permissions_role_check;
alter table public.role_permissions
  add constraint role_permissions_role_check check (role in (
    'owner', 'management', 'expert', 'customer_service',
    'carpenter', 'workshop_worker', 'resources'
  ));

insert into public.role_permissions (role, permission) values
  ('resources', 'manage_catalog'),
  ('resources', 'view_purchase_price')
on conflict do nothing;
