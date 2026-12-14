-- Retire «فرش كامل بدون مطبخ»: the approved design has seven sections.
-- The row stays in the database (historical requests may reference it);
-- customers simply stop seeing it via customer_visible = false.

update public.categories
set customer_visible = false
where name_ar = 'فرش كامل بدون مطبخ';
