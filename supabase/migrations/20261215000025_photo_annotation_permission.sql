-- Orders are no longer assigned (20261214000014), so assigned_expert_id is
-- null on every new order and an expert could never annotate a photo.
-- Allow an expert on an unassigned order while it is still in review.
create or replace function public.add_photo_annotation(
  p_photo_id uuid,
  p_x double precision,
  p_y double precision,
  p_text text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req_id uuid;
  v_assigned uuid;
  v_status public.request_status;
begin
  select p.request_id, r.assigned_expert_id, r.status
    into v_req_id, v_assigned, v_status
  from public.request_photos p
  join public.requests r on r.id = p.request_id
  where p.id = p_photo_id;
  if v_req_id is null then
    raise exception 'photo_not_found';
  end if;

  if not (
    public.has_role('management')
    or public.has_role('owner')
    or public.has_role('customer_service')
    or (public.has_role('expert') and v_assigned = auth.uid())
    or (public.has_role('expert') and v_assigned is null
        and v_status in ('submitted', 'in_review', 'awaiting_customer'))
  ) then
    raise exception 'not_allowed';
  end if;

  if p_x is null or p_y is null
     or p_x < 0 or p_x > 1 or p_y < 0 or p_y > 1 then
    raise exception 'bad_position';
  end if;

  update public.request_photos
  set annotations = annotations || jsonb_build_array(jsonb_build_object(
        'id', gen_random_uuid()::text,
        'x', p_x,
        'y', p_y,
        'text', btrim(p_text),
        'created_by', auth.uid()::text,
        'created_at', now()::text
      ))
  where id = p_photo_id;
end;
$$;
grant execute on function public.add_photo_annotation(uuid, double precision, double precision, text)
  to authenticated;
