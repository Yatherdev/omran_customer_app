-- Every order carried an empty address: requests.area_text was read by both
-- apps and written by neither. The customer's address now lives on the
-- profile (mandatory at sign-up) and is copied onto the order at submit time,
-- so the workshop always sees the address that was current when the order was
-- sent. An address already on the order is never overwritten.
-- NOTE: the required_photos_missing check from 20261208000035 is preserved.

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
