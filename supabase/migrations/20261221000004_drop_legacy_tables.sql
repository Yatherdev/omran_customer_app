-- Phase 0, migration 4 of 4 — drop the legacy tables. RUN ONLY AFTER
-- migrations 1-3 have been applied:
--   migration 1 removed supplier_materials (suppliers' last inbound FK);
--   migration 2 removed requests.facility_id / tasks.facility_id;
--   migration 3 removed the last function readers (has_permission,
--   get_free_booking_slots).
--
--   facilities               — 0 rows (emptied by 20261207000011), no code
--                              reads facility_id anywhere in either app
--   suppliers                — 0 rows (emptied by 20261207000011), superseded
--                              by manufacturers; availability_checks.
--                              supplier_id already dropped in 20261207000015
--   user_permissions         — legacy per-user grants; live mechanism is
--                              role_permissions via has_permission()
--   workshop_day_exceptions  — day-level overrides; availability now uses
--                              workshop_working_hours only. Removed from the
--                              realtime publication automatically on drop.

drop table if exists public.user_permissions;
drop table if exists public.workshop_day_exceptions;
drop table if exists public.facilities;
drop table if exists public.suppliers;
