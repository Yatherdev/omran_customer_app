-- Migration: staff photo/measurement visibility.
--
-- The employee board shows every submitted order to every expert, but
-- can_view_request() and request_photos_staff_select only allowed the
-- ASSIGNED expert. An expert therefore saw the order with zero photos,
-- zero measurements and zero rooms.
--
-- Read only. Writes keep their existing permission gates, and the
-- 'resources' role still sees no requests at all.

-- ---------------------------------------------------------------------------
-- 1. can_view_request: office roles see any request they can list.
--    Production roles keep the contracted-and-later window.
-- ---------------------------------------------------------------------------
create or replace function public.can_view_request(p_request_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.requests r
    where r.id = p_request_id
      and (
        r.customer_id = auth.uid()
        or (public.is_staff() and (
          public.has_role('owner')
          or public.has_role('management')
          or public.has_role('customer_service')
          or public.has_role('expert')
          or ((public.has_role('carpenter') or public.has_role('workshop_worker'))
              and r.status in ('contracted', 'in_production',
                               'ready_for_delivery', 'delivered'))
        ))
      )
  );
$$;

-- ---------------------------------------------------------------------------
-- 2. request_photos: whoever can view the request can see its photos.
--    (request_field_values and request_rooms already use can_view_request,
--     so step 1 widens them too.)
-- ---------------------------------------------------------------------------
drop policy if exists request_photos_staff_select on public.request_photos;
create policy request_photos_staff_select on public.request_photos
  for select to authenticated
  using (public.is_staff() and public.can_view_request(request_id));
