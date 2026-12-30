-- ---------------------------------------------------------------------------
-- هيكل مصغّر من سوبابيز عشان اختبارات الدخول تشتغل على بوستجرس محلي.
-- مش بيتطبق على أي داتابيز حقيقية.
-- ---------------------------------------------------------------------------
create schema if not exists extensions;
create extension if not exists pgcrypto with schema extensions;

do $$
begin
  if not exists (select 1 from pg_roles where rolname = 'anon') then create role anon nologin; end if;
  if not exists (select 1 from pg_roles where rolname = 'authenticated') then create role authenticated nologin; end if;
  if not exists (select 1 from pg_roles where rolname = 'service_role') then create role service_role nologin bypassrls; end if;
end $$;

create schema if not exists auth;

create table if not exists auth.users (
  id uuid primary key,
  instance_id uuid,
  aud text,
  role text,
  email text,
  encrypted_password text,
  email_confirmed_at timestamptz,
  banned_until timestamptz,
  raw_app_meta_data jsonb,
  raw_user_meta_data jsonb,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

create or replace function auth.uid()
returns uuid
language sql
stable
as $$
  select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid;
$$;

create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  kind text not null default 'customer',
  full_name text,
  phone text,
  area text,
  email text,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

create table if not exists public.staff_members (
  profile_id uuid primary key references public.profiles (id) on delete cascade,
  employee_code text,
  is_active boolean not null default true,
  username text,
  created_at timestamptz default now()
);

create table if not exists public.staff_roles (
  staff_id uuid not null references public.profiles (id) on delete cascade,
  role text not null,
  primary key (staff_id, role)
);

grant usage on schema public to anon, authenticated, service_role;
grant select, insert, update, delete on all tables in schema public to authenticated;
grant select on all tables in schema public to anon;
grant all on all tables in schema public to service_role;
