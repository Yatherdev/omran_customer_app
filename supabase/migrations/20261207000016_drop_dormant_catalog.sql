-- Decision pass 6: catalog is entered by hand — remove the import pipeline
-- (rows emptied in 11). The catalog-private bucket stays: storage.buckets
-- cannot be deleted via SQL (protected); remove it from the dashboard or
-- Storage API if desired.
drop table if exists public.catalog_import_rows;
drop table if exists public.catalog_imports;
