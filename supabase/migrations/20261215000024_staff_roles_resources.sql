-- admin_create_staff accepts 'resources' but the check constraint on
-- staff_roles.role never included it, so creating a resources account fails.
alter table public.staff_roles drop constraint if exists staff_roles_role_check;
alter table public.staff_roles
  add constraint staff_roles_role_check check (role in (
    'owner', 'management', 'expert', 'customer_service',
    'carpenter', 'workshop_worker', 'resources'));
