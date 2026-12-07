-- Decision pass 1: catalog pricing, approval-gating removal, feature_flags
-- removal, seed cleanup. Idempotent; no drops of tables or data columns.

-- ---------------------------------------------------------------------------
-- 1. Board price: public selling price + unit on material_colors.
--    purchase_price (material_costs) and unit_cost (quote_item_costs) stay
--    staff-only — their RLS already requires view_purchase_price/view_margin.
-- ---------------------------------------------------------------------------
alter table public.material_colors
  add column if not exists board_price numeric,
  add column if not exists price_unit text;

comment on column public.material_colors.board_price is
  'Public selling price shown in the customer catalog as a from-price.';
comment on column public.material_colors.price_unit is
  'Unit of board_price, e.g. sheet / m2 / piece.';

-- ---------------------------------------------------------------------------
-- 2. Approval gating removed: catalog edits publish immediately.
--    Columns approval_status / manufacturers.status stay (dormant) but no
--    longer gate visibility.
-- ---------------------------------------------------------------------------
drop policy if exists material_colors_select on public.material_colors;
create policy material_colors_select on public.material_colors
  for select to authenticated using (true);

drop policy if exists manufacturers_select on public.manufacturers;
create policy manufacturers_select on public.manufacturers
  for select to authenticated using (true);

-- Permissions that only existed for approval gating / the removed
-- feature_flags table.
delete from public.role_permissions
where permission in (
  'approve_catalog',
  'approve_discount',
  'grant_compensation',
  'manage_feature_flags'
);

-- ---------------------------------------------------------------------------
-- 3. feature_flags removed. The four auth flags move to app_config so
--    get_auth_flags() keeps working anon-safe.
-- ---------------------------------------------------------------------------
insert into public.app_config (key, value) values
  ('auth_phone_enabled', 'false'::jsonb),
  ('auth_email_enabled', 'true'::jsonb),
  ('auth_google_enabled', 'true'::jsonb),
  ('auth_facebook_enabled', 'true'::jsonb)
on conflict (key) do nothing;

create or replace function public.get_auth_flags()
returns json
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(jsonb_object_agg(key, value), '{}'::jsonb)
  from public.app_config
  where key in (
    'auth_phone_enabled',
    'auth_email_enabled',
    'auth_google_enabled',
    'auth_facebook_enabled'
  );
$$;
revoke execute on function public.get_auth_flags() from public;
grant execute on function public.get_auth_flags() to anon, authenticated;

-- feature_flags table stays (no drops) but is emptied — nothing reads it.
delete from public.feature_flags;

-- ---------------------------------------------------------------------------
-- 4. Seed cleanup: catalog content, imports and facilities were migration
--    seeds. The catalog is entered by hand through the staff app.
--    Kept: production_stage_defs (referenced by name in decisions),
--    role_permissions, app_config.
-- ---------------------------------------------------------------------------
delete from public.catalog_import_rows;
delete from public.catalog_imports;
delete from public.category_photo_slots;
delete from public.material_costs;
delete from public.supplier_materials;
delete from public.suppliers;
delete from public.material_colors;
delete from public.manufacturers;
delete from public.categories;
delete from public.facilities;
