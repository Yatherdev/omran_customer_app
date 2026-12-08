-- Migration 0023 (staff spec M7): displayed names of the production stages.
-- The five stage keys never change; screens read the display name from
-- production_stage_defs.name_ar instead of hardcoding it. A rename is a
-- data change (one row at a time), never a screen change.

alter table public.production_stage_defs
  add column if not exists name_ar text;

update public.production_stage_defs set name_ar = v.name
from (values
  ('in_workshop', 'في الورشة'),
  ('manufacturing', 'قيد التصنيع'),
  ('finishing', 'التشطيب'),
  ('assembly', 'التجميع'),
  ('handover', 'التسليم')
) as v(key, name)
where production_stage_defs.key = v.key
  and production_stage_defs.name_ar is null;

alter table public.production_stage_defs
  alter column name_ar set not null;
