-- Migration: the customer's material choices follow the same read rule as the
-- request itself (see 20261214000001_staff_photo_visibility).

drop policy if exists request_choices_staff_select on public.request_material_choices;
create policy request_choices_staff_select on public.request_material_choices
  for select to authenticated
  using (public.is_staff() and public.can_view_request(request_id));
