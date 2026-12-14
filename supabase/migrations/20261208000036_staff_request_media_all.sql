-- Staff see ALL request media: orders are no longer split per expert,
-- so photo/material/history visibility must match requests_staff_select
-- (every staff role except resources).
--
-- can_view_request() also gates storage.objects (request-media bucket)
-- and the journey-v2 tables request_field_values / request_rooms, so
-- fixing it here fixes images AND measurements at once.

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
          or public.has_role('carpenter')
          or public.has_role('workshop_worker')
        ))
      )
  );
$$;

-- Delegate the remaining per-request staff policies to the same
-- function so they can never drift apart again.

drop policy if exists request_photos_staff_select on public.request_photos;
create policy request_photos_staff_select on public.request_photos
  for select to authenticated
  using (public.can_view_request(request_id));

drop policy if exists request_choices_staff_select on public.request_material_choices;
create policy request_choices_staff_select on public.request_material_choices
  for select to authenticated
  using (public.can_view_request(request_id));

drop policy if exists request_status_history_select on public.request_status_history;
create policy request_status_history_select on public.request_status_history
  for select to authenticated
  using (public.can_view_request(request_id));
