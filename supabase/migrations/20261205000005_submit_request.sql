-- submit_request: customer-facing RPC that replaces the submit-request
-- Edge Function for now (same contract: draft -> submitted, expert
-- round-robin assignment, status history via trigger).
-- An Edge Function wrapper can be added later for push notifications.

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
  if not v_req.draft or v_req.status <> 'draft' then
    raise exception 'request_already_submitted';
  end if;
  if v_req.category_id is null then
    raise exception 'category_required';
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
  select sm.profile_id into v_expert
  from public.staff_members sm
  join public.staff_roles sr on sr.staff_id = sm.profile_id
  where sr.role = 'expert'
    and sm.is_active
  order by (
    select count(*)
    from public.requests r
    where r.assigned_expert_id = sm.profile_id
      and r.status not in ('closed', 'cancelled', 'delivered')
  ), sm.profile_id
  limit 1;

  -- The status guard trigger requires this marker for non-service callers.
  perform public.allow_status_change('submit_request');

  update public.requests
  set status = 'submitted',
      draft = false,
      assigned_expert_id = coalesce(v_expert, assigned_expert_id),
      submitted_at = now()
  where id = p_request_id
  returning * into v_req;

  return v_req;
end;
$$;

grant execute on function public.submit_request(uuid) to authenticated;
