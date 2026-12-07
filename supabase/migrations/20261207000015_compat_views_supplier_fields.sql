-- Decision pass 5: compatibility views + supplier-reply field removal.
-- The parallel execution tables were dropped empty in 20261207000003;
-- these read-only views keep the old names working for any reader.

create or replace view public.production_stages as
select
  id,
  request_id,
  stage_key as key,
  happened_on as happened_at,
  note_ar as note,
  created_at,
  created_by
from public.order_stages;

create or replace view public.production_photos as
select
  p.id,
  s.request_id,
  p.stage_id,
  p.position,
  p.storage_path,
  p.created_at
from public.order_stage_photos p
join public.order_stages s on s.id = p.stage_id;

revoke all on public.production_stages from public, anon;
revoke all on public.production_photos from public, anon;
grant select on public.production_stages to authenticated;
grant select on public.production_photos to authenticated;

-- Supplier reply fields on availability_checks: availability is set by the
-- employee; supplier_id/supplier_reply_path no longer exist.
alter table public.availability_checks
  drop column if exists supplier_id,
  drop column if exists supplier_reply_path;
