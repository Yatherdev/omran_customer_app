-- Staff visibility is decided by role, not by who an order was assigned to.
--
-- Four read paths still answered "can this employee see this order?" with
-- assigned_expert_id = auth.uid(). With assignment removed (20261214000015)
-- that column is always null, so an expert would fall through to the
-- "assigned_expert_id is null and status = 'submitted'" branch and lose sight
-- of every order past 'submitted'. Staff notifications had the same shape:
-- one recipient, and none at all when nobody was assigned.
--
-- Apply BEFORE 20261214000015, in the same deploy.
-- NOTE: numbered ...013 in this repo (the phases doc called it ...019;
-- ...010-...012 were already taken by earlier migrations).

-- ---------------------------------------------------------------------------
-- 1. request_photos: any expert reads photos, other roles as before.
-- ---------------------------------------------------------------------------
drop policy if exists request_photos_staff_select on public.request_photos;
create policy request_photos_staff_select on public.request_photos
  for select to authenticated
  using (
    public.is_staff() and exists (
      select 1 from public.requests r
      where r.id = request_id
        and (
          public.has_role('owner')
          or public.has_role('management')
          or public.has_role('customer_service')
          or public.has_role('expert')
          or ((public.has_role('carpenter') or public.has_role('workshop_worker'))
              and r.status in ('contracted', 'in_production',
                               'ready_for_delivery', 'delivered'))
        )
    )
  );

-- ---------------------------------------------------------------------------
-- 2. request_material_choices: same.
-- ---------------------------------------------------------------------------
drop policy if exists request_choices_staff_select on public.request_material_choices;
create policy request_choices_staff_select on public.request_material_choices
  for select to authenticated
  using (
    public.is_staff() and exists (
      select 1 from public.requests r
      where r.id = request_id
        and (
          public.has_role('owner')
          or public.has_role('management')
          or public.has_role('customer_service')
          or public.has_role('expert')
          or ((public.has_role('carpenter') or public.has_role('workshop_worker'))
              and r.status in ('contracted', 'in_production',
                               'ready_for_delivery', 'delivered'))
        )
    )
  );

-- ---------------------------------------------------------------------------
-- 3. request_status_history: same.
-- ---------------------------------------------------------------------------
drop policy if exists request_status_history_select on public.request_status_history;
create policy request_status_history_select on public.request_status_history
  for select to authenticated
  using (
    exists (
      select 1 from public.requests r
      where r.id = request_id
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
    )
  );

-- ---------------------------------------------------------------------------
-- 4. can_view_request: storage objects follow the same rule as the rows.
--    The production branch stays exactly as it was.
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
-- 5. Staff notifications reach every employee who can act on the order,
--    instead of one assigned person. Same signature, so every existing
--    caller (quote accepted, payment proof, review settled) keeps working.
-- ---------------------------------------------------------------------------
create or replace function public._notify_request_staff(
  p_request_id uuid, p_type text, p_title text, p_body text
) returns void
language plpgsql security definer set search_path = public as $$
declare
  v_no text;
begin
  select r.order_number into v_no
    from public.requests r
   where r.id = p_request_id;

  if v_no is null then
    return;
  end if;

  insert into public.notifications (user_id, type, payload)
  select distinct sm.profile_id, p_type,
         jsonb_build_object(
           'request_id', p_request_id,
           'order_number', v_no,
           'title_ar', p_title,
           'body_ar', p_body)
    from public.staff_members sm
    join public.staff_roles sr on sr.staff_id = sm.profile_id
   where sm.is_active
     and sr.role in ('owner', 'management', 'customer_service', 'expert');
end;
$$;
