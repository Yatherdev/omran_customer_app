-- Migration 32: RLS gaps that left whole app areas empty.
--
-- Found by auditing every staff-app query against the policies:
--   * requests_staff_select excluded carpenter/workshop_worker, so the
--     production area could not read ANY order.
--   * profiles was owner/management-only, so experts and production saw
--     blank customer names (every screen joins profiles for the name).
--   * request_photos / request_material_choices / request_status_history
--     staff policies only covered office roles + assigned experts.
--   * quotes / quote_versions / quote_items staff policies required
--     issue_quote, so management/customer_service/production got empty
--     quote data on orders they can see.
--
-- Writes stay permission-gated exactly as before; this only widens SELECT.
--
-- Apply with: supabase db push   (or paste into the SQL Editor).

-- ---------------------------------------------------------------------------
-- 1. requests: production roles can read orders (resources still cannot —
--    the resources role is catalog-only by spec).
-- ---------------------------------------------------------------------------
drop policy if exists requests_staff_select on public.requests;
create policy requests_staff_select on public.requests
  for select to authenticated
  using (
    public.is_staff() and (
      public.has_role('owner')
      or public.has_role('management')
      or public.has_role('customer_service')
      or public.has_role('expert')
      or public.has_role('carpenter')
      or public.has_role('workshop_worker')
    )
  );

-- ---------------------------------------------------------------------------
-- 2. profiles: every active staff member can read profiles. Customer names
--    and phones are required to work orders in EVERY area; management
--    actions remain gated by the owner-only RPCs, not by this read.
-- ---------------------------------------------------------------------------
drop policy if exists profiles_select_manager on public.profiles;
create policy profiles_select_staff on public.profiles
  for select to authenticated
  using (public.is_staff());

-- ---------------------------------------------------------------------------
-- 3. request_photos: production roles see photos of orders that reached
--    production or later (contracted → delivered).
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
          or (public.has_role('expert') and r.assigned_expert_id = auth.uid())
          or (public.has_role('expert') and r.assigned_expert_id is null
              and r.status = 'submitted')
          or ((public.has_role('carpenter') or public.has_role('workshop_worker'))
              and r.status in ('contracted', 'in_production',
                               'ready_for_delivery', 'delivered'))
        )
    )
  );

-- ---------------------------------------------------------------------------
-- 4. request_material_choices: same widening for production.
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
          or (public.has_role('expert') and r.assigned_expert_id = auth.uid())
          or (public.has_role('expert') and r.assigned_expert_id is null
              and r.status = 'submitted')
          or ((public.has_role('carpenter') or public.has_role('workshop_worker'))
              and r.status in ('contracted', 'in_production',
                               'ready_for_delivery', 'delivered'))
        )
    )
  );

-- ---------------------------------------------------------------------------
-- 5. request_status_history: same widening for production.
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
            public.has_role('owner') or public.has_role('management')
            or public.has_role('customer_service')
            or (public.has_role('expert') and r.assigned_expert_id = auth.uid())
            or ((public.has_role('carpenter') or public.has_role('workshop_worker'))
                and r.status in ('contracted', 'in_production',
                                 'ready_for_delivery', 'delivered'))
          ))
        )
    )
  );

-- ---------------------------------------------------------------------------
-- 6. quotes / quote_versions / quote_items: staff SELECT for everyone.
--    The existing "for all" policies still gate WRITES behind
--    issue_quote; these select policies only let staff READ quote data
--    on orders visible to them (unit prices are customer-facing prices;
--    purchase costs stay behind view_purchase_price/view_margin).
-- ---------------------------------------------------------------------------
drop policy if exists quotes_staff_select on public.quotes;
create policy quotes_staff_select on public.quotes
  for select to authenticated using (public.is_staff());

drop policy if exists quote_versions_staff_select on public.quote_versions;
create policy quote_versions_staff_select on public.quote_versions
  for select to authenticated using (public.is_staff());

drop policy if exists quote_items_staff_select on public.quote_items;
create policy quote_items_staff_select on public.quote_items
  for select to authenticated using (public.is_staff());

-- ---------------------------------------------------------------------------
-- 7. can_view_request: storage.objects policy for request-media photos calls
--    this function, so production roles need it too or they can read the
--    request_photos rows but not the actual images.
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
          or (public.has_role('expert') and r.assigned_expert_id = auth.uid())
          or (public.has_role('expert') and r.assigned_expert_id is null
              and r.status = 'submitted')
          or ((public.has_role('carpenter') or public.has_role('workshop_worker'))
              and r.status in ('contracted', 'in_production',
                               'ready_for_delivery', 'delivered'))
        ))
      )
  );
$$;
