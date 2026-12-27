-- مصفوفة الأدوار: مصدر واحد للحقيقة، في الريبو، ومطابقة للقاعدة الحيّة.
--
-- المشكلة اللي بيقفلها الملف ده: مصفوفة الصلاحيات كانت موجودة في القاعدة
-- الحيّة بس (staff_permission_defs و staff_acting_role و الدوال بتاعتهم)،
-- ومفيش ولا migration بيعيد بناءها؛ وrole_permissions كانت متظبطة بإيد
-- مش من الريبو، فقاعدة جديدة من الريبو كانت بتطلع مصفوفة تانية خالص.
--
-- النموذج اللي المالك حدده (٢٧ ديسمبر ٢٠٢٦):
--   * المالك والإدارة: بيشوفوا كل حاجة، ومايعملوش أي إجراء على الطلب.
--     المالك سايب له إدارة النظام بس (الموظفين والصلاحيات والإعدادات).
--   * الخبير: كل إجراء على العميل والطلب — تسعير، عرض، عقد، مراجعة إثبات
--     دفع، وإغلاق الطلب.
--   * النجار: مستقل في الإنتاج — بيحرّك مراحله وبيسجّل التسليم بنفسه،
--     والخبير بيقرا المعلومة دي بس.
--   * الموارد: الكتالوج والخامات والمصنّعين، ومش بيدخل على الطلبات.
--
-- has_permission() بيسيب استثناء المالك زي ما هو، لأن سياسات RLS بتقرا
-- بيه؛ اللي بيتغيّر إن staff_my_permissions() بقى يرجّع صفوف role_permissions
-- الحقيقية للمالك كمان، فالواجهة بقت ماشية على المصفوفة بالحرف.

-- ---------------------------------------------------------------------------
-- ١) الجداول اللي كانت في القاعدة الحيّة بس
-- ---------------------------------------------------------------------------
create table if not exists public.staff_permission_defs (
  permission text primary key,
  section    text not null,
  label_ar   text not null,
  position   integer not null default 100
);

insert into public.staff_permission_defs (permission, section, label_ar, position) values
  ('view_all_orders',        'الطلبات',   'يشوف كل الطلبات',            10),
  ('view_own_queue',         'الطلبات',   'يشوف طابور قسمه',            20),
  ('review_order',           'الطلبات',   'يراجع الطلب',                30),
  ('request_inspection',     'الطلبات',   'يطلب معاينة',                40),
  ('assign_expert',          'الطلبات',   'يوزّع الخبير',               50),
  ('close_order',            'الطلبات',   'يقفل الطلب',                 60),
  ('confirm_booking',        'الحجوزات',  'يأكد الميعاد',               70),
  ('reschedule_booking',     'الحجوزات',  'يغيّر الميعاد',              80),
  ('cancel_booking',         'الحجوزات',  'يلغي الحجز',                 90),
  ('complete_booking',       'الحجوزات',  'يتمّم الحجز',               100),
  ('issue_quote',            'العروض',    'يعمل عرض سعر',              110),
  ('edit_quote',             'العروض',    'يعدّل عرض السعر',           120),
  ('send_quote',             'العروض',    'يرسل عرض السعر',            130),
  ('approve_discount',       'العروض',    'يعتمد خصم',                 140),
  ('view_margin',            'العروض',    'يشوف الهامش',               150),
  ('view_purchase_price',    'العروض',    'يشوف سعر الشراء',           160),
  ('record_payment',         'الفلوس',    'يسجّل دفعة',                170),
  ('approve_payment_proof',  'الفلوس',    'يعتمد إثبات دفع',           180),
  ('delivery_outstanding',   'الفلوس',    'قرار التسليم برصيد ناقص',   190),
  ('manage_warranty',        'الفلوس',    'يدير الضمان',               200),
  ('manage_contracts',       'الفلوس',    'يدير العقود',               210),
  ('view_financials',        'الفلوس',    'يشوف الأرقام المالية',      220),
  ('view_all_customers',     'الناس',     'يشوف كل العملاء',           230),
  ('handle_complaints',      'الناس',     'يتعامل مع الشكاوى',         240),
  ('manage_catalog',         'الموارد',   'يدير الكتالوج',             250),
  ('manage_manufacturers',   'الموارد',   'يدير المصنّعين',            260),
  ('approve_catalog',        'الموارد',   'يعتمد الكتالوج',            270),
  ('manage_production',      'الإنتاج',   'يدير الإنتاج',              280),
  ('transition_order_stage', 'الإنتاج',   'يحرّك مرحلة التنفيذ',       290),
  ('publish_stage_photos',   'الإنتاج',   'ينشر صور المراحل',          300),
  ('manage_staff',           'الإعدادات', 'يدير الموظفين',             310),
  ('manage_permissions',     'الإعدادات', 'يعدّل الصلاحيات',           320),
  ('manage_pricing_policies','الإعدادات', 'يدير سياسات التسعير',       330),
  ('manage_feature_flags',   'الإعدادات', 'يدير مفاتيح التشغيل',       340),
  ('issue_contract',         'الفلوس',    'يصدر العقد',                215)
on conflict (permission) do update
  set section = excluded.section,
      label_ar = excluded.label_ar,
      position = excluded.position;

create table if not exists public.staff_acting_role (
  profile_id uuid primary key references public.profiles(id) on delete cascade,
  role       text not null check (role in ('management', 'expert', 'carpenter', 'resources')),
  set_at     timestamptz not null default now()
);

alter table public.staff_permission_defs enable row level security;
alter table public.staff_acting_role enable row level security;

drop policy if exists staff_permission_defs_read on public.staff_permission_defs;
create policy staff_permission_defs_read on public.staff_permission_defs
  for select using (public.is_staff());

drop policy if exists staff_acting_role_read on public.staff_acting_role;
create policy staff_acting_role_read on public.staff_acting_role
  for select using (profile_id = auth.uid());

-- الكتابة على الجدولين من الدوال بس (security definer).
revoke insert, update, delete on public.staff_permission_defs from anon, authenticated;
revoke insert, update, delete on public.staff_acting_role from anon, authenticated;

-- ---------------------------------------------------------------------------
-- ٢) الدوال
-- ---------------------------------------------------------------------------
create or replace function public.staff_set_acting_role(p_role text)
returns text
language plpgsql
security definer
set search_path = 'public'
as $function$
begin
  if not public.has_role('owner') then
    raise exception 'forbidden' using errcode = '42501';
  end if;

  if p_role is null then
    delete from public.staff_acting_role where profile_id = auth.uid();
    return null;
  end if;

  if p_role not in ('management', 'expert', 'carpenter', 'resources') then
    raise exception 'bad_role';
  end if;

  insert into public.staff_acting_role (profile_id, role, set_at)
  values (auth.uid(), p_role, now())
  on conflict (profile_id) do update
    set role = excluded.role, set_at = now();

  return p_role;
end;
$function$;

-- صلاحيات الموظف: صفوف role_permissions بتاعته، أو بتاعة الدور اللي بيمثّله.
-- المالك بقى زيه زي أي دور: اللي في صفه بس. (has_permission لسه بيفتح له
-- القراءة في RLS، لكن الواجهة ماشية على المصفوفة.)
create or replace function public.staff_my_permissions()
returns text[]
language plpgsql
stable
security definer
set search_path = 'public'
as $function$
declare
  v_acting_role text;
  v_perms text[];
begin
  begin
    select ar.role into v_acting_role
      from public.staff_acting_role ar
      join public.staff_members sm on sm.profile_id = ar.profile_id
     where ar.profile_id = auth.uid()
       and sm.is_active
     limit 1;
  exception when others then
    v_acting_role := null;
  end;

  if v_acting_role is not null then
    select coalesce(array_agg(distinct rp.permission order by rp.permission), '{}')
      into v_perms
      from public.role_permissions rp
     where rp.role = v_acting_role;
    return coalesce(v_perms, '{}');
  end if;

  select coalesce(array_agg(distinct rp.permission order by rp.permission), '{}')
    into v_perms
  from public.staff_roles sr
  join public.staff_members sm on sm.profile_id = sr.staff_id
  join public.role_permissions rp on rp.role = sr.role
  where sr.staff_id = auth.uid()
    and sm.is_active;

  return coalesce(v_perms, '{}');
end;
$function$;

create or replace function public.staff_permission_matrix()
returns jsonb
language plpgsql
stable
security definer
set search_path = 'public'
as $function$
declare
  v_roles text[] := array['owner', 'management', 'expert', 'carpenter',
                          'resources'];
begin
  if not public.has_permission('manage_staff')
     and not public.has_permission('manage_permissions') then
    raise exception 'forbidden: manage_staff required' using errcode = '42501';
  end if;

  return jsonb_build_object(
    'roles', to_jsonb(v_roles),
    'defs', coalesce((
      select jsonb_agg(jsonb_build_object(
               'permission', d.permission,
               'section', d.section,
               'label_ar', d.label_ar,
               'position', d.position) order by d.position, d.permission)
      from public.staff_permission_defs d), '[]'::jsonb),
    'grants', coalesce((
      select jsonb_object_agg(role, perms)
      from (
        select rp.role, jsonb_agg(rp.permission order by rp.permission) as perms
        from public.role_permissions rp
        group by rp.role
      ) g), '{}'::jsonb)
  );
end;
$function$;

create or replace function public.staff_set_role_permission(p_role text, p_permission text, p_allowed boolean)
returns void
language plpgsql
security definer
set search_path = 'public'
as $function$
begin
  if not public.has_permission('manage_permissions')
     and not public.has_permission('manage_staff') then
    raise exception 'forbidden' using errcode = '42501';
  end if;

  if p_role = 'owner' then
    raise exception 'owner_locked' using errcode = '42501';
  end if;

  if p_role not in ('management', 'expert', 'carpenter', 'resources') then
    raise exception 'bad_role';
  end if;

  if not exists (select 1 from public.staff_permission_defs d
                  where d.permission = p_permission) then
    raise exception 'unknown_permission';
  end if;

  if p_allowed then
    insert into public.role_permissions (role, permission)
    values (p_role, p_permission)
    on conflict do nothing;
  else
    delete from public.role_permissions
     where role = p_role and permission = p_permission;
  end if;
end;
$function$;

revoke execute on function public.staff_my_permissions() from public, anon;
revoke execute on function public.staff_permission_matrix() from public, anon;
revoke execute on function public.staff_set_acting_role(text) from public, anon;
revoke execute on function public.staff_set_role_permission(text, text, boolean) from public, anon;
grant execute on function public.staff_my_permissions() to authenticated, service_role;
grant execute on function public.staff_permission_matrix() to authenticated, service_role;
grant execute on function public.staff_set_acting_role(text) to authenticated, service_role;
grant execute on function public.staff_set_role_permission(text, text, boolean) to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- ٣) المصفوفة نفسها
-- ---------------------------------------------------------------------------
delete from public.role_permissions
 where role in ('owner', 'management', 'expert', 'carpenter', 'resources');

insert into public.role_permissions (role, permission) values
  -- المالك: بيشوف كل حاجة. الإجراءات الوحيدة اللي فاضلة له إدارة النظام
  -- (الموظفين والصلاحيات والإعدادات) — مفيش أي إجراء على الطلب.
  ('owner', 'view_all_orders'),
  ('owner', 'view_all_customers'),
  ('owner', 'view_financials'),
  ('owner', 'view_margin'),
  ('owner', 'view_purchase_price'),
  ('owner', 'delivery_outstanding'),
  ('owner', 'manage_staff'),
  ('owner', 'manage_permissions'),
  ('owner', 'manage_pricing_policies'),
  ('owner', 'manage_feature_flags'),

  -- الإدارة: قراءة بس. صفر مفاتيح إجراء.
  ('management', 'view_all_orders'),
  ('management', 'view_all_customers'),
  ('management', 'view_financials'),
  ('management', 'view_margin'),
  ('management', 'delivery_outstanding'),

  -- الخبير: كل إجراء على العميل والطلب.
  ('expert', 'view_own_queue'),
  ('expert', 'view_all_orders'),
  ('expert', 'view_financials'),
  ('expert', 'view_margin'),
  ('expert', 'delivery_outstanding'),
  ('expert', 'review_order'),
  ('expert', 'request_inspection'),
  ('expert', 'confirm_booking'),
  ('expert', 'reschedule_booking'),
  ('expert', 'cancel_booking'),
  ('expert', 'complete_booking'),
  ('expert', 'issue_quote'),
  ('expert', 'edit_quote'),
  ('expert', 'send_quote'),
  ('expert', 'approve_discount'),
  ('expert', 'record_payment'),
  ('expert', 'approve_payment_proof'),
  ('expert', 'manage_warranty'),
  ('expert', 'manage_contracts'),
  ('expert', 'issue_contract'),
  ('expert', 'close_order'),
  ('expert', 'handle_complaints'),

  -- النجار: الإنتاج بس. بيحرّك مراحله وبيسجّل التسليم بنفسه.
  ('carpenter', 'view_own_queue'),
  ('carpenter', 'manage_production'),
  ('carpenter', 'publish_stage_photos'),
  ('carpenter', 'transition_order_stage'),

  -- الموارد: الكتالوج والخامات والمصنّعين.
  ('resources', 'manage_catalog'),
  ('resources', 'manage_manufacturers')
on conflict (role, permission) do nothing;

-- ---------------------------------------------------------------------------
-- ٤) الحراّس اللي كانت بتقفل خطوتين على صاحبها
-- ---------------------------------------------------------------------------
-- طلب مراجعة التسليم برصيد ناقص: النجار بيسجّل التسليم، فهو اللي بيطلب
-- المراجعة (manage_production). الخبير بيمرّر الطلب برضه لو حصل.
create or replace function public.staff_request_delivery_review(
  p_delivery_id uuid,
  p_outstanding_amount_egp numeric,
  p_unpaid_authoriser uuid,
  p_unpaid_reason text
)
returns void
language plpgsql
security definer
set search_path = 'public'
as $function$
declare
  v_d public.deliveries;
begin
  if not (public.has_permission('manage_production')
          or public.has_permission('record_payment')) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  select * into v_d from public.deliveries where id = p_delivery_id;
  if not found then raise exception 'not_found'; end if;
  if coalesce(p_outstanding_amount_egp, 0) <= 0 then
    raise exception 'no_outstanding';
  end if;
  if p_unpaid_authoriser is null or p_unpaid_reason is null then
    raise exception 'authoriser_and_reason_required';
  end if;
  update public.deliveries set
    outstanding_amount_egp = p_outstanding_amount_egp,
    unpaid_authoriser = p_unpaid_authoriser,
    unpaid_reason = p_unpaid_reason,
    review_requested_at = now(),
    review_requested_by = auth.uid(),
    manager_flag = true
  where id = p_delivery_id;
end;
$function$;

-- مراجعة التسليم برصيد ناقص: بقت للخبير (record_payment) — الإدارة قراءة بس.
create or replace function public.staff_review_unpaid_delivery(p_delivery_id uuid, p_notes text)
returns void
language plpgsql
security definer
set search_path = 'public'
as $function$
declare
  v_d public.deliveries;
begin
  if not public.has_permission('record_payment') then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  select * into v_d from public.deliveries where id = p_delivery_id;
  if not found then raise exception 'not_found'; end if;
  if not v_d.manager_flag then raise exception 'not_pending_review'; end if;
  update public.deliveries set
    reviewed_by = auth.uid(),
    review_notes = p_notes,
    manager_flag = false
  where id = p_delivery_id;
end;
$function$;
