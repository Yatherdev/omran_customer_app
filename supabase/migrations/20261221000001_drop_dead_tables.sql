-- Phase 0 — database cleanup
-- Drops seven verified-dead tables (0 rows, 0 code references in either app),
-- the unused requests.journey_mode column, and the TODO-OWNER placeholder
-- app_config key workshop_city_ar.

begin;

drop table if exists public.supplier_materials;
drop table if exists public.suppliers;
drop table if exists public.facilities;
drop table if exists public.devices;
drop table if exists public.favorites;
drop table if exists public.user_permissions;
drop table if exists public.workshop_day_exceptions;

alter table public.requests drop column if exists journey_mode;

delete from public.app_config where key = 'workshop_city_ar';

commit;
