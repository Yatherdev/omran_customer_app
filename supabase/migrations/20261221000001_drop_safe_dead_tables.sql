-- Phase 0, migration 1 of 4 — drop tables with zero dependents.
--
-- Only objects verified to have no inbound foreign keys, no function/policy
-- readers and no code references in either app:
--   devices               — FCM token table superseded; nothing reads it
--   favorites             — feature removed; nothing reads it
--   supplier_materials    — child of suppliers; goes before suppliers itself
--
-- Deliberately NOT dropped here (handled by later migrations):
--   facilities, suppliers         — still referenced by FK columns
--   user_permissions              — still read by has_permission()
--   workshop_day_exceptions       — still read by get_free_booking_slots()
--
-- Also from phase 0.3: requests.journey_mode (0 writers/readers in either
-- repo) and the TODO-OWNER placeholder app_config.workshop_city_ar.

begin;

drop table if exists public.devices;
drop table if exists public.favorites;
drop table if exists public.supplier_materials;

alter table public.requests drop column if exists journey_mode;

delete from public.app_config where key = 'workshop_city_ar';

commit;
