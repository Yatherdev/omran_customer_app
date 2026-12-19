-- مصفوفة الصلاحيات: التطبيق بيقراها من القاعدة مش من جدول مكتوب في الكود.
--
-- الحقيقة موجودة أصلًا: `role_permissions` (الدور ← الصلاحية) و`has_permission()`
-- اللي كل الدوال بتحرس بيها. الناقص إن التطبيق معندوش طريقة يقرا بيها، فكان
-- ماسك نسخة من المصفوفة في الكود — ونسخة بتفرق عن القاعدة أول ما الصلاحيات
-- تتغير من شاشة المدير.
--
-- الدالتين دول بيقروا نفس المصدر اللي has_permission بيحرس بيه، وبنفس استثناء
-- المالك (المالك عنده كل الصلاحيات الموجودة، حتى اللي لسه ما اتحطّتش في صفه).

create or replace function public.staff_my_permissions()
returns text[]
language sql
stable
security definer
set search_path = public
as $function$
  select case
    when exists (
      select 1
      from public.staff_roles sr
      join public.staff_members sm on sm.profile_id = sr.staff_id
      where sr.staff_id = auth.uid()
        and sr.role = 'owner'
        and sm.is_active
    ) then (
      select coalesce(array_agg(distinct rp.permission order by rp.permission), '{}')
      from public.role_permissions rp
    )
    else (
      select coalesce(array_agg(distinct rp.permission order by rp.permission), '{}')
      from public.staff_roles sr
      join public.staff_members sm on sm.profile_id = sr.staff_id
      join public.role_permissions rp on rp.role = sr.role
      where sr.staff_id = auth.uid()
        and sm.is_active
    )
  end;
$function$;

-- المصفوفة كاملة لشاشة المدير (نفس شرط الكتابة على الجدول: manage_staff).
create or replace function public.staff_permission_matrix()
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $function$
declare
  v_roles text[];
  v_perms text[];
begin
  if not public.has_permission('manage_staff') then
    raise exception 'forbidden: manage_staff required' using errcode = '42501';
  end if;

  select coalesce(array_agg(distinct role order by role), '{}')
    into v_roles
    from public.role_permissions;

  select coalesce(array_agg(distinct permission order by permission), '{}')
    into v_perms
    from public.role_permissions;

  return jsonb_build_object(
    'roles', to_jsonb(v_roles),
    'permissions', to_jsonb(v_perms),
    'grants', coalesce((
      select jsonb_object_agg(role, perms)
      from (
        select role, jsonb_agg(permission order by permission) as perms
        from public.role_permissions
        group by role
      ) g
    ), '{}'::jsonb)
  );
end;
$function$;

-- للموظفين بس: صاحب الجلسة لازم يكون موظف نشط. الدالتين مش للعميل.
revoke execute on function public.staff_my_permissions() from public, anon;
revoke execute on function public.staff_permission_matrix() from public, anon;
grant execute on function public.staff_my_permissions() to authenticated, service_role;
grant execute on function public.staff_permission_matrix() to authenticated, service_role;
