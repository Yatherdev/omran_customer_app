-- Work type (counter / upholstery / painting), expert rejection with a
-- customer-visible reason, per-category photo slot hints, fabric kind
-- for upholstery catalogs, and resubmission after rejection.
-- Owner decision: work type is picked on the photo upload screen (C24);
-- painting requests skip the factory/color steps entirely.

-- ---------------------------------------------------------------------------
-- requests: work type + rejection reason
-- ---------------------------------------------------------------------------
alter table public.requests
  add column work_type text
    check (work_type in ('counter', 'upholstery', 'painting')),
  add column work_subtype text,
  add column rejection_reason text;

-- ---------------------------------------------------------------------------
-- photo slots: hint shown to the customer and stored for the expert
-- ---------------------------------------------------------------------------
alter table public.category_photo_slots
  add column hint_ar text;

-- ---------------------------------------------------------------------------
-- manufacturers: 'fabric' kind for upholstery (كبس) catalogs
-- ---------------------------------------------------------------------------
alter table public.manufacturers
  drop constraint manufacturers_kind_check;
alter table public.manufacturers
  add constraint manufacturers_kind_check
  check (kind in ('countertop', 'mdf', 'veneer', 'acrylic', 'fabric', 'other'));

-- ---------------------------------------------------------------------------
-- Photo slots per category, component-based. Only the "general" slot is
-- required (one required photo max, per C24 rule); everything else is
-- optional. Exception: custom design requires an inspiration/reference
-- photo instead of a "general shape" shot.
-- ---------------------------------------------------------------------------
delete from public.category_photo_slots;

insert into public.category_photo_slots
  (category_id, key, label_ar, hint_ar, required, max_photos, sort)
select c.id, s.key, s.label_ar, s.hint_ar, s.required, 5, s.sort
from public.categories c
join (values
  -- مطابخ
  ('مطابخ', 'general', 'شكل المطبخ العام',
   'صوّر المطبخ كله من زاوية واسعة عشان الخبير يشوف الشكل العام', true, 1),
  ('مطابخ', 'upper_cabinets', 'الدواليب العلوية',
   'لو فيه دواليب فوق صوّرها من تحت ومن قدام', false, 2),
  ('مطابخ', 'counter', 'الكونتر والرخام',
   'صوّر سطح الكونتر والرخام أو أي خامة موجودة', false, 3),
  ('مطابخ', 'lighting', 'الإضاءة والتفاصيل',
   'إضامات مميزة أو تفاصيل تصميم عايزها', false, 4),
  ('مطابخ', 'island', 'الجزيرة',
   'لو المطبخ فيه جزيرة صوّرها', false, 5),
  -- غرف نوم
  ('غرف نوم', 'general', 'شكل أوضة النوم العام',
   'صوّر الأوضة كلها من زاوية واسعة', true, 1),
  ('غرف نوم', 'bed', 'السرير',
   'صوّر السرير أو المكان المخصص له', false, 2),
  ('غرف نوم', 'wardrobe', 'الدولاب',
   'صوّر الدولاب أو الدولابات', false, 3),
  ('غرف نوم', 'dresser', 'الكومودينو',
   'صوّر الكومودينو أو أماكن التخزين الجانبية', false, 4),
  ('غرف نوم', 'lighting', 'الإضاءة والتفاصيل',
   'إضامات مميزة أو تفاصيل تصميم عايزها', false, 5),
  -- أطفال
  ('أطفال', 'general', 'شكل أوضة الأطفال العام',
   'صوّر الأوضة كلها من زاوية واسعة', true, 1),
  ('أطفال', 'bed', 'السرير',
   'صوّر السرير أو مكانه', false, 2),
  ('أطفال', 'wardrobe', 'الدولاب',
   'صوّر الدولاب', false, 3),
  ('أطفال', 'desk', 'المكتب',
   'صوّر المكتب أو مكانه', false, 4),
  -- دواليب
  ('دواليب', 'general', 'شكل الدولاب من بره',
   'صوّر الدولاب كامل من بره', true, 1),
  ('دواليب', 'doors', 'الأبواب والتفاصيل',
   'صوّر الأبواب والمفصلات والتفاصيل القريبة', false, 2),
  ('دواليب', 'interior', 'الداخل',
   'افتح الدولاب وصوّر التقسيمة الداخلية لو حابب', false, 3),
  -- سفرة
  ('سفرة', 'general', 'شكل السفرة العامة',
   'صوّر مكان السفرة كله', true, 1),
  ('سفرة', 'table', 'الترابيزة',
   'صوّر الترابيزة أو مكانها', false, 2),
  ('سفرة', 'chairs', 'الكراسي',
   'صوّر الكراسي لو عايز تشملها في الطلب', false, 3),
  -- أنتريهات وركنات
  ('أنتريهات وركنات', 'general', 'شكل الركنة أو الانتريه',
   'صوّر المكان من أكتر من زاوية', true, 1),
  ('أنتريهات وركنات', 'design', 'التصميم والخامات',
   'صوّر التفاصيل: النجارة، القماش، الإضاءة', false, 2),
  ('أنتريهات وركنات', 'wall', 'الحيطة والمقاس',
   'صوّر الحيطة اللي هيتركب عليها ومعاها شريط القياس لو متاح', false, 3),
  -- تلفزيون
  ('تلفزيون', 'general', 'شكل مكان التلفزيون',
   'صوّر المكان اللي هيتركب عليه', true, 1),
  ('تلفزيون', 'unit', 'الوحدة الحالية',
   'صوّر الكونسول أو الوحدة الموجودة دلوقتي', false, 2),
  ('تلفزيون', 'wall', 'الحيطة',
   'صوّر الحيطة والتفاصيل حوالينها', false, 3),
  -- تخزين
  ('تخزين', 'general', 'شكل مساحة التخزين',
   'صوّر المكان كله', true, 1),
  ('تخزين', 'shelves', 'الرفوف',
   'صوّر الرفوف أو أماكن التخزين الموجودة', false, 2),
  ('تخزين', 'interior', 'التقسيمة الداخلية',
   'صوّر جوه الرفوف لو عايز تقسيمة معينة', false, 3),
  -- مكتبي
  ('مكتبي', 'general', 'شكل المكتب',
   'صوّر المكتب كله', true, 1),
  ('مكتبي', 'desk', 'سطح المكتب',
   'صوّر سطح المكتب والدرج', false, 2),
  ('مكتبي', 'storage', 'التخزين',
   'صوّر الدولابات أو أماكن التخزين', false, 3),
  -- تصميم خاص
  ('تصميم خاص', 'inspiration', 'صور مرجعية أو منتج مشابه',
   'صوّر أي تصميم أو منتج شبيه للي في بالك', true, 1),
  ('تصميم خاص', 'details', 'تفاصيل الرغبة',
   'مقاسات تقريبية أو وصف للتفاصيل', false, 2),
  ('تصميم خاص', 'site', 'صور المكان',
   'لو التصميم هيتركب في مكان معين صوّره', false, 3)
) as s(category_name, key, label_ar, hint_ar, required, sort)
  on s.category_name = c.name_ar;

-- ---------------------------------------------------------------------------
-- reject_request: staff sends a request back with a customer-visible reason.
-- Allowed for the assigned expert, management, owner, customer service.
-- ---------------------------------------------------------------------------
create or replace function public.reject_request(
  p_request_id uuid,
  p_reason text
)
returns public.requests
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.requests;
begin
  select * into v_req
  from public.requests
  where id = p_request_id
  for update;

  if not found then
    raise exception 'request_not_found';
  end if;

  if not (
    public.has_role('management')
    or public.has_role('owner')
    or public.has_role('customer_service')
    or (public.has_role('expert') and v_req.assigned_expert_id = auth.uid())
  ) then
    raise exception 'not_allowed';
  end if;

  if v_req.status in (
    'contracted', 'in_production', 'ready_for_delivery',
    'delivered', 'closed', 'cancelled'
  ) then
    raise exception 'cannot_reject_at_this_stage';
  end if;

  perform public.allow_status_change(p_reason);

  update public.requests
  set status = 'rejected',
      rejection_reason = nullif(btrim(p_reason), '')
  where id = p_request_id
  returning * into v_req;

  return v_req;
end;
$$;

grant execute on function public.reject_request(uuid, text) to authenticated;

-- ---------------------------------------------------------------------------
-- submit_request: also allow resubmission from 'rejected' (customer fixed
-- photos/details and sends again). Requires a work type choice.
-- ---------------------------------------------------------------------------
create or replace function public.submit_request(p_request_id uuid)
returns public.requests
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.requests;
  v_expert uuid;
begin
  select * into v_req
  from public.requests
  where id = p_request_id
  for update;

  if not found then
    raise exception 'request_not_found';
  end if;
  if v_req.customer_id is distinct from auth.uid() then
    raise exception 'not_request_owner';
  end if;
  if not (
    (v_req.draft and v_req.status = 'draft')
    or v_req.status = 'rejected'
  ) then
    raise exception 'request_already_submitted';
  end if;
  if v_req.category_id is null then
    raise exception 'category_required';
  end if;
  if v_req.work_type is null then
    raise exception 'work_type_required';
  end if;

  -- Every required photo slot for the category needs at least one photo.
  if exists (
    select 1
    from public.category_photo_slots s
    where s.category_id = v_req.category_id
      and s.required
      and not exists (
        select 1
        from public.request_photos p
        where p.request_id = v_req.id
          and p.slot_key = s.key
      )
  ) then
    raise exception 'required_photos_missing';
  end if;

  -- Assign an expert: fewest open (non-closed) requests among active
  -- experts. Simple round-robin by load, per architecture 4.7.
  -- On resubmission keep the same expert when still assigned.
  if v_req.assigned_expert_id is null then
    select sm.profile_id into v_expert
    from public.staff_members sm
    join public.staff_roles sr on sr.staff_id = sm.profile_id
    where sr.role = 'expert'
      and sm.is_active
    order by (
      select count(*)
      from public.requests r
      where r.assigned_expert_id = sm.profile_id
        and r.status not in ('closed', 'cancelled', 'delivered', 'rejected')
    ), sm.profile_id
    limit 1;
  end if;

  -- The status guard trigger requires this marker for non-service callers.
  perform public.allow_status_change('submit_request');

  update public.requests
  set status = 'submitted',
      draft = false,
      assigned_expert_id = coalesce(v_expert, assigned_expert_id),
      rejection_reason = null,
      submitted_at = now()
  where id = p_request_id
  returning * into v_req;

  return v_req;
end;
$$;

grant execute on function public.submit_request(uuid) to authenticated;
