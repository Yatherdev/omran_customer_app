-- حذف دورين مش مستخدمين: customer_service و workshop_worker.
--
-- السبب: مفيش أي عضو متسجّل على أي منهم، وشغلهم مغطى بدور الخبير اللي في
-- نفس المساحة وبصلاحيات أوسع. سايبينهم كان بيعمل أدوار في المصفوفة مالهاش
-- أي حد، ومسمّيات في التطبيق مالهاش شاشة.
--
-- الترتيب: نتأكد الأول إن مفيش حد على الدورين، وبعدين نشيل الصلاحيات،
-- وبعدين نضيّق القيود، وبعدين الدوال اللي جواها قايمة الأدوار.

do $$
begin
  if exists (
    select 1 from public.staff_roles
     where role in ('customer_service', 'workshop_worker')
  ) then
    raise exception 'staff_on_removed_roles: في عضو لسه على دور من الاتنين — وقفنا قبل أي حذف.';
  end if;
end $$;

delete from public.role_permissions
 where role in ('customer_service', 'workshop_worker');

alter table public.staff_roles
  drop constraint if exists staff_roles_role_check;
alter table public.staff_roles
  add constraint staff_roles_role_check
  check (role in ('owner', 'management', 'expert', 'carpenter', 'resources'));

alter table public.role_permissions
  drop constraint if exists role_permissions_role_check;
alter table public.role_permissions
  add constraint role_permissions_role_check
  check (role in ('owner', 'management', 'expert', 'carpenter', 'resources'));

-- admin_create_staff و admin_update_staff بيمسكوا قايمة الأدوار جواهم.
do $$
declare
  d text;
begin
  for d in
    select pg_get_functiondef(p.oid)
      from pg_proc p
      join pg_namespace n on n.oid = p.pronamespace
     where n.nspname = 'public'
       and p.proname in ('admin_create_staff', 'admin_update_staff')
  loop
    d := replace(d, '''customer_service'', ', '');
    d := replace(d, '''workshop_worker'', ', '');
    d := replace(d, '''customer_service'',', '');
    d := replace(d, '''workshop_worker'',', '');
    execute d;
  end loop;
end $$;
