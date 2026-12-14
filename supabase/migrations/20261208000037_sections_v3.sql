-- Sections v3: split «غرفة نوم ودريسنج» into دريسنج + أوضة نوم, add «أخرى».
-- The old combined category is hidden, not deleted (historical requests).
-- New request columns for the merged materials screen and the door-swing step.

update public.categories set customer_visible = false
where name_ar = 'غرفة نوم ودريسنج';

insert into public.categories (name_ar, sort, customer_visible)
select v.name_ar, v.sort, true
from (values
  ('فرش أثاث كامل', 1),
  ('المطبخ', 2),
  ('دريسنج', 3),
  ('أوضة نوم', 4),
  ('غرفة أطفال', 5),
  ('ركنة أو أنتريه', 6),
  ('سفرة', 7),
  ('وحدة تليفزيون', 8),
  ('أخرى', 9)
) as v(name_ar, sort)
where not exists (
  select 1 from public.categories c where c.name_ar = v.name_ar
);

update public.categories c set sort = v.sort
from (values
  ('فرش أثاث كامل', 1), ('المطبخ', 2), ('دريسنج', 3), ('أوضة نوم', 4),
  ('غرفة أطفال', 5), ('ركنة أو أنتريه', 6), ('سفرة', 7),
  ('وحدة تليفزيون', 8), ('أخرى', 9)
) as v(name_ar, sort)
where c.name_ar = v.name_ar;

alter table public.requests
  add column if not exists style text,
  add column if not exists door_swing text;
