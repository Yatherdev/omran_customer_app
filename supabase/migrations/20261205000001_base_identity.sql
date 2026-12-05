-- Base schema: identity, roles, permissions, audit, config, flags, devices, facilities.
-- Contract: docs/spec/03_ARCHITECTURE_PROMPT.txt sections 4.1-4.4 and
-- docs/spec/04_INTEGRATION_CONTRACT.txt. RLS on every table.

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------------
-- profiles: 1:1 with auth.users
-- ---------------------------------------------------------------------------
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  kind text not null check (kind in ('customer', 'staff')),
  full_name text,
  phone text,
  area text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

-- A user reads and updates only their own profile.
create policy profiles_select_own on public.profiles
  for select to authenticated using (id = auth.uid());
create policy profiles_update_own on public.profiles
  for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

-- Auto-create a profile when an auth user signs up. kind comes from
-- raw_user_meta_data->>'kind' (set by the app at signup), default customer.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, kind, phone)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'kind', 'customer'),
    coalesce(new.phone, new.raw_user_meta_data ->> 'phone')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------------
-- Staff: members, roles, permissions
-- ---------------------------------------------------------------------------
create table public.staff_members (
  profile_id uuid primary key references public.profiles (id) on delete cascade,
  employee_code text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.staff_members enable row level security;

create table public.staff_roles (
  staff_id uuid not null references public.staff_members (profile_id) on delete cascade,
  role text not null check (role in (
    'owner', 'management', 'expert', 'customer_service',
    'carpenter', 'workshop_worker'
  )),
  created_at timestamptz not null default now(),
  primary key (staff_id, role)
);

alter table public.staff_roles enable row level security;

create table public.role_permissions (
  role text not null check (role in (
    'owner', 'management', 'expert', 'customer_service',
    'carpenter', 'workshop_worker'
  )),
  permission text not null,
  primary key (role, permission)
);

alter table public.role_permissions enable row level security;

create table public.user_permissions (
  user_id uuid not null references public.profiles (id) on delete cascade,
  permission text not null,
  primary key (user_id, permission)
);

alter table public.user_permissions enable row level security;

-- Permission keys at launch (architecture 4.1).
insert into public.role_permissions (role, permission) values
  ('owner', 'view_purchase_price'),
  ('owner', 'view_margin'),
  ('owner', 'manage_catalog'),
  ('owner', 'approve_catalog'),
  ('owner', 'manage_pricing_policies'),
  ('owner', 'issue_quote'),
  ('owner', 'approve_discount'),
  ('owner', 'record_payment'),
  ('owner', 'manage_contracts'),
  ('owner', 'view_financials'),
  ('owner', 'view_all_customers'),
  ('owner', 'manage_staff'),
  ('owner', 'publish_stage_photos'),
  ('owner', 'handle_complaints'),
  ('owner', 'grant_compensation'),
  ('owner', 'manage_feature_flags'),
  ('management', 'view_financials'),
  ('management', 'manage_staff'),
  ('management', 'manage_pricing_policies'),
  ('management', 'approve_discount'),
  ('management', 'manage_catalog'),
  ('management', 'approve_catalog'),
  ('management', 'record_payment'),
  ('management', 'manage_contracts'),
  ('management', 'publish_stage_photos'),
  ('management', 'handle_complaints'),
  ('expert', 'issue_quote'),
  ('expert', 'manage_catalog'),
  ('customer_service', 'handle_complaints');

-- ---------------------------------------------------------------------------
-- Security helper functions (SECURITY DEFINER, pinned search_path)
-- ---------------------------------------------------------------------------
create or replace function public.is_staff()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.staff_members sm
    where sm.profile_id = auth.uid() and sm.is_active
  );
$$;

create or replace function public.has_role(p_role text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.staff_roles sr
    join public.staff_members sm on sm.profile_id = sr.staff_id
    where sr.staff_id = auth.uid()
      and sr.role = p_role
      and sm.is_active
  );
$$;

create or replace function public.has_permission(p_permission text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.staff_roles sr
    join public.staff_members sm on sm.profile_id = sr.staff_id,
         public.role_permissions rp
    where sr.staff_id = auth.uid()
      and sm.is_active
      and rp.role = sr.role
      and rp.permission = p_permission
  )
  or exists (
    select 1 from public.user_permissions up
    where up.user_id = auth.uid() and up.permission = p_permission
  )
  or public.has_role('owner');
$$;

-- ---------------------------------------------------------------------------
-- RLS policies for staff/permission tables
-- ---------------------------------------------------------------------------
-- Staff can read their own membership/roles. Role-permission mapping is
-- readable by staff (needed for UI hints); writes are owner/management only.
create policy staff_members_select on public.staff_members
  for select to authenticated
  using (profile_id = auth.uid() or public.is_staff());
create policy staff_members_write on public.staff_members
  for all to authenticated
  using (public.has_permission('manage_staff'))
  with check (public.has_permission('manage_staff'));

create policy staff_roles_select on public.staff_roles
  for select to authenticated
  using (staff_id = auth.uid() or public.is_staff());
create policy staff_roles_write on public.staff_roles
  for all to authenticated
  using (public.has_permission('manage_staff'))
  with check (public.has_permission('manage_staff'));

create policy role_permissions_select on public.role_permissions
  for select to authenticated using (public.is_staff());
create policy role_permissions_write on public.role_permissions
  for all to authenticated
  using (public.has_permission('manage_staff'))
  with check (public.has_permission('manage_staff'));

create policy user_permissions_select on public.user_permissions
  for select to authenticated
  using (user_id = auth.uid() or public.has_permission('manage_staff'));
create policy user_permissions_write on public.user_permissions
  for all to authenticated
  using (public.has_permission('manage_staff'))
  with check (public.has_permission('manage_staff'));

-- ---------------------------------------------------------------------------
-- Audit log: append-only. Inserts happen only via triggers (SECURITY DEFINER
-- functions bypass RLS as table owner); no direct insert/update/delete.
-- ---------------------------------------------------------------------------
create table public.audit_logs (
  id bigint generated always as identity primary key,
  actor_id uuid,
  action text not null,
  table_name text not null,
  row_id text,
  diff jsonb,
  created_at timestamptz not null default now()
);

alter table public.audit_logs enable row level security;
-- No policies: nobody reads or writes audit_logs directly except owner
-- through a dedicated policy added in a later migration if needed.
create policy audit_logs_owner_select on public.audit_logs
  for select to authenticated using (public.has_role('owner'));

create or replace function public.audit_row()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_old jsonb;
  v_new jsonb;
begin
  v_old := case when tg_op in ('UPDATE', 'DELETE') then to_jsonb(old) end;
  v_new := case when tg_op in ('INSERT', 'UPDATE') then to_jsonb(new) end;

  insert into public.audit_logs (actor_id, action, table_name, row_id, diff)
  values (
    auth.uid(),
    tg_op,
    tg_table_name,
    coalesce(
      (v_new ->> 'id')::text,
      (v_old ->> 'id')::text
    ),
    jsonb_build_object('old', v_old, 'new', v_new)
  );
  return coalesce(new, old);
end;
$$;

-- Attach audit triggers to business tables as they are created in later
-- migrations via: create trigger <table>_audit after insert or update or
-- delete on public.<table> for each row execute function public.audit_row();

-- ---------------------------------------------------------------------------
-- app_config: owner-managed runtime config (contract section 6).
-- ---------------------------------------------------------------------------
create table public.app_config (
  key text primary key,
  value jsonb not null
);

alter table public.app_config enable row level security;

-- Everyone authenticated can read config; only manage_staff can write.
create policy app_config_select on public.app_config
  for select to authenticated using (true);
create policy app_config_write on public.app_config
  for all to authenticated
  using (public.has_permission('manage_staff'))
  with check (public.has_permission('manage_staff'));

insert into public.app_config (key, value) values
  ('min_customer_app_build', '0'),
  ('min_staff_app_build', '0'),
  ('maintenance_mode', 'false'),
  ('maintenance_message_ar', '""'),
  ('expected_response_hours', '""'),
  ('payment_instructions_ar', '""');

-- ---------------------------------------------------------------------------
-- feature_flags: owner-editable flags (contract + architecture 3).
-- ---------------------------------------------------------------------------
create table public.feature_flags (
  key text primary key,
  value boolean not null default false,
  updated_by uuid references public.profiles (id),
  updated_at timestamptz not null default now()
);

alter table public.feature_flags enable row level security;

create policy feature_flags_select on public.feature_flags
  for select to authenticated using (true);
create policy feature_flags_write on public.feature_flags
  for all to authenticated
  using (public.has_permission('manage_feature_flags'))
  with check (public.has_permission('manage_feature_flags'));

insert into public.feature_flags (key, value) values
  ('indicative_range_enabled', false),
  ('recolor_preview_enabled', false),
  ('ai_review_enabled', false),
  ('online_payments_enabled', false),
  ('home_visit_enabled', false);

-- ---------------------------------------------------------------------------
-- devices: FCM tokens per user.
-- ---------------------------------------------------------------------------
create table public.devices (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  platform text not null check (platform in ('android', 'ios', 'web')),
  fcm_token text not null unique,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.devices enable row level security;

create policy devices_own on public.devices
  for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- ---------------------------------------------------------------------------
-- facilities: one row at launch; every operational table carries facility_id.
-- ---------------------------------------------------------------------------
create table public.facilities (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

alter table public.facilities enable row level security;

create policy facilities_select on public.facilities
  for select to authenticated using (true);
create policy facilities_write on public.facilities
  for all to authenticated
  using (public.has_permission('manage_staff'))
  with check (public.has_permission('manage_staff'));

insert into public.facilities (name) values ('main');

-- ---------------------------------------------------------------------------
-- updated_at maintenance
-- ---------------------------------------------------------------------------
create or replace function public.touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger profiles_touch before update on public.profiles
  for each row execute function public.touch_updated_at();
create trigger staff_members_touch before update on public.staff_members
  for each row execute function public.touch_updated_at();
create trigger devices_touch before update on public.devices
  for each row execute function public.touch_updated_at();
