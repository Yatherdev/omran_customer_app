-- reject_request gated experts on assigned_expert_id = auth.uid(), which is
-- always null now that orders are not assigned. Any permitted expert can send
-- a request back with a customer-visible reason. Nothing else changes: the
-- order is not cancelled, it becomes 'rejected' and the customer can fix it
-- and submit again.

create or replace function public.reject_request(
  p_request_id uuid,
  p_reason text
)
returns public.requests
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.requests;
begin
  select * into v_req
  from public.requests
  where id = p_request_id
  for update;

  if not found then
    raise exception 'request_not_found';
  end if;

  if not (
    public.has_role('management')
    or public.has_role('owner')
    or public.has_role('customer_service')
    or public.has_role('expert')
  ) then
    raise exception 'not_allowed';
  end if;

  if v_req.status in (
    'contracted', 'in_production', 'ready_for_delivery',
    'delivered', 'closed', 'cancelled'
  ) then
    raise exception 'cannot_reject_at_this_stage';
  end if;

  perform public.allow_status_change(p_reason);

  update public.requests
  set status = 'rejected',
      rejection_reason = nullif(btrim(p_reason), '')
  where id = p_request_id
  returning * into v_req;

  return v_req;
end;
$$;

grant execute on function public.reject_request(uuid, text) to authenticated;
