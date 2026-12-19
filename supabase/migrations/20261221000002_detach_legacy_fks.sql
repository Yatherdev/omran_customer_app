-- Phase 0, migration 2 of 4 — detach the last foreign keys pointing at the
-- legacy facilities/suppliers tables so they can be dropped in migration 4.
--
-- Inbound FKs found (verified against every migration file):
--   requests.facility_id  -> public.facilities   (20261205000003:16)
--   tasks.facility_id     -> public.facilities   (20261205000008:236)
--
-- Nothing reads either column: no function body references facility_id, and
-- neither app selects it (staff app reads tasks but only
-- request_id/title/status/due_at/created_at).
--
-- Suppliers needed no detach here: its only remaining inbound FK was
-- supplier_materials.supplier_id, removed with the table in migration 1;
-- availability_checks.supplier_id was already dropped in
-- 20261207000015_compat_views_supplier_fields.sql. The statements below are
-- kept anyway as idempotent no-ops so this migration is safe in any order.

begin;

alter table public.requests drop column if exists facility_id;
alter table public.tasks    drop column if exists facility_id;

alter table public.availability_checks
  drop column if exists supplier_id,
  drop column if exists supplier_reply_path;

commit;
