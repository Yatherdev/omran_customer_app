-- ---------------------------------------------------------------------------
-- cancel_request: customer cancels their own request while it is still
-- pre-contract. Blocked once contracted/production/delivery started.
-- ---------------------------------------------------------------------------
create or replace function public.cancel_request(p_request_id uuid)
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

  if v_req.customer_id <> auth.uid() then
    raise exception 'not_allowed';
  end if;

  if v_req.status in (
    'contracted', 'in_production', 'ready_for_delivery',
    'delivered', 'closed', 'cancelled'
  ) then
    raise exception 'cannot_cancel_at_this_stage';
  end if;

  perform public.allow_status_change('customer_cancel');

  update public.requests
  set status = 'cancelled'
  where id = p_request_id
  returning * into v_req;

  return v_req;
end;
$$;

revoke execute on function public.cancel_request(uuid) from public, anon;
grant execute on function public.cancel_request(uuid) to authenticated;
