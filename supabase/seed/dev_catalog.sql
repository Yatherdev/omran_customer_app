-- Dev seed: sample manufacturers + approved colors so the customer flow
-- (C25-C27) is testable end to end. NOT for production.
-- session_replication_role disables triggers/RLS for this seed session only;
-- the approve_catalog guard stays enforced for real app users.
-- Idempotent: seed manufacturers are deleted first (colors cascade).

set session_replication_role = replica;

delete from public.manufacturers
where name in ('مصنع النيل', 'مصنع دلتا', 'مصنع ألفا');

insert into public.manufacturers (name, kind, price_tier, catalog_year, status)
values
  ('مصنع النيل', 'countertop', 2, 2026, 'approved'),
  ('مصنع دلتا', 'mdf', 1, 2026, 'approved'),
  ('مصنع ألفا', 'veneer', 3, 2026, 'approved');

insert into public.material_colors
  (manufacturer_id, code, name_ar, hex, thickness_mm, finish, texture,
   approval_status)
select m.id, v.code, v.name_ar, v.hex, v.thickness_mm, v.finish, v.texture,
       'approved'
from public.manufacturers m
cross join (values
  ('NL-1100', 'بيج رملي', '#D9C7A7', 38, 'مطفي', 'خشب'),
  ('NL-1113', 'بلوط دافئ', '#A9743C', 38, 'لامع', 'خشب'),
  ('NL-1126', 'جوز', '#6B4A2F', 38, 'مطفي', 'خشب'),
  ('NL-1139', 'أبيض ثلجي', '#F2EFE9', 20, 'مطفي', 'سادة'),
  ('NL-1152', 'رمادي حجري', '#8E8E8E', 20, 'مطفي', 'رخام'),
  ('NL-1165', 'فحمي', '#3A3A3A', 20, 'مطفي', 'سادة')
) as v(code, name_ar, hex, thickness_mm, finish, texture)
where m.name = 'مصنع النيل';

insert into public.material_colors
  (manufacturer_id, code, name_ar, hex, thickness_mm, finish, texture,
   approval_status)
select m.id, v.code, v.name_ar, v.hex, v.thickness_mm, v.finish, v.texture,
       'approved'
from public.manufacturers m
cross join (values
  ('DL-2201', 'أبيض ناصع', '#FAFAF8', 18, 'مطفي', 'سادة'),
  ('DL-2202', 'بيج فاتح', '#E8DCC8', 18, 'مطفي', 'سادة'),
  ('DL-2203', 'رمادي فاتح', '#C9C9C9', 18, 'مطفي', 'سادة')
) as v(code, name_ar, hex, thickness_mm, finish, texture)
where m.name = 'مصنع دلتا';

insert into public.material_colors
  (manufacturer_id, code, name_ar, hex, thickness_mm, finish, texture,
   approval_status)
select m.id, v.code, v.name_ar, v.hex, v.thickness_mm, v.finish, v.texture,
       'approved'
from public.manufacturers m
cross join (values
  ('AL-3301', 'بلوط طبيعي', '#8A5B38', 18, 'لامع', 'خشب'),
  ('AL-3302', 'جوز شامخ', '#4A2F1D', 18, 'مطفي', 'خشب')
) as v(code, name_ar, hex, thickness_mm, finish, texture)
where m.name = 'مصنع ألفا';

set session_replication_role = origin;
