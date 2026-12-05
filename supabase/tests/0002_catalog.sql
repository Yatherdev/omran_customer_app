-- pgTAP tests for catalog schema RLS.
-- Requires fixtures: run with test users per role (see supabase/seed).

begin;
select plan(10);

select has_table('public', 'categories', 'categories exists');
select has_table('public', 'category_photo_slots', 'photo slots exist');
select has_table('public', 'manufacturers', 'manufacturers exists');
select has_table('public', 'material_colors', 'material_colors exists');
select has_table('public', 'material_costs', 'material_costs exists');
select has_table('public', 'suppliers', 'suppliers exists');
select has_table('public', 'catalog_imports', 'catalog_imports exists');
select has_table('public', 'catalog_import_rows', 'catalog_import_rows exists');

select ok((select relrowsecurity from pg_class where oid = 'public.material_colors'::regclass), 'material_colors RLS');
select ok((select relrowsecurity from pg_class where oid = 'public.material_costs'::regclass), 'material_costs RLS');

-- seed checks
select is((select count(*)::int from public.categories), 10, 'ten categories seeded');
select is((
  select count(*)::int from public.category_photo_slots s
  join public.categories c on c.id = s.category_id
  where c.name_ar = 'مطابخ'), 5, 'kitchen has 5 slots');

select * from finish();
rollback;
