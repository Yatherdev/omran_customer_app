-- Migration: the manager area can actually see and do its job.
--
-- management had no view_margin (margins screen empty), no audit_logs read
-- (log screen empty) and no refund insert (refund screen read-only).

-- 1. Margins.
insert into public.role_permissions (role, permission) values
  ('management', 'view_margin')
on conflict do nothing;

-- 2. Audit log: owner and management read.
drop policy if exists audit_logs_owner_select on public.audit_logs;
create policy audit_logs_manager_select on public.audit_logs
  for select to authenticated
  using (public.has_role('owner') or public.has_role('management'));

-- 3. Refunds: owner and management may record one, always in their own name.
drop policy if exists order_refunds_insert on public.order_refunds;
create policy order_refunds_insert on public.order_refunds
  for insert to authenticated
  with check (
    (public.has_role('owner') or public.has_role('management'))
    and created_by = auth.uid()
  );
