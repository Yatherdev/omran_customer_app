-- submit_request must never require photos by slot_key.
--
-- The customer flow (the room camera and the room place screens) uploads every
-- photo with slot_key = null, while category_photo_slots carries 10 rows with
-- required = true across the 9 categories (20261205000007). The check could
-- therefore never pass, and every submit returned 'required_photos_missing'.
--
-- 20261214000014 and 20261214000020 both kept the check on purpose; this
-- migration removes it for good. It must not come back in any later version of
-- this function: slot_key is a UI grouping for the old photo-slots screen, not
-- a condition for accepting an order. If a category ever needs to require a
-- photo, that belongs in the app's own validation, not here.

create or replace function public.submit_request(p_request_id uuid)
returns public.requests
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.requests;
  v_area text;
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

  select nullif(btrim(p.area), '') into v_area
    from public.profiles p
   where p.id = v_req.customer_id;

  perform public.allow_status_change('submit_request');

  update public.requests
  set status = 'submitted',
      draft = false,
      rejection_reason = null,
      submitted_at = now(),
      area_text = coalesce(nullif(btrim(area_text), ''), v_area)
  where id = p_request_id
  returning * into v_req;

  insert into public.conversations (type, request_id, customer_id, status)
  select 'request', v_req.id, v_req.customer_id, 'open'
  where not exists (
    select 1 from public.conversations
    where request_id = v_req.id and type = 'request'
  );

  return v_req;
end;
$$;

grant execute on function public.submit_request(uuid) to authenticated;
