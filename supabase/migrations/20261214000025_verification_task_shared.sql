-- request_verification created its task for assigned_expert_id only. Orders are
-- no longer assigned (20261214000014), so the column is always null and the
-- task was silently never created; no employee was told anything either.
--
-- The task is now shared (no assignee: every employee sees it, per the owner's
-- decision) and every employee who can act on the order gets a notification.
-- The rest of the function is unchanged: the customer is still the only caller,
-- and the two guards (version must be 'sent', no open verification) stay.

create or replace function public.request_verification(p_version_id uuid)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_v public.quote_versions;
  v_req public.requests;
  v_id uuid;
begin
  select * into v_v
  from public.quote_versions
  where id = p_version_id
  for update;
  if not found then
    raise exception 'version_not_found';
  end if;

  select r.* into v_req
  from public.quotes q
  join public.requests r on r.id = q.request_id
  where q.id = v_v.quote_id;

  if v_req.customer_id is distinct from auth.uid() then
    raise exception 'not_request_owner';
  end if;
  if v_v.status <> 'sent' then
    raise exception 'version_not_open';
  end if;
  if exists (
    select 1 from public.verification_requests vr
    where vr.quote_version_id = p_version_id
      and vr.status in ('pending', 'in_progress')
  ) then
    raise exception 'verification_already_pending';
  end if;

  insert into public.verification_requests
    (quote_version_id, requested_by)
  values (p_version_id, auth.uid())
  returning id into v_id;

  -- مهمة مشتركة: من غير مالك، كل الموظفين بيشوفوها.
  insert into public.tasks (request_id, title, priority, payload)
  values (
    v_req.id,
    'مراجعة طلب تأكيد نهائي لعرض سعر',
    'high',
    jsonb_build_object('request_id', v_req.id, 'verification_id', v_id)
  );

  perform public._notify_request_staff(
    v_req.id,
    'verification_requested',
    'العميل طلب تحقق نهائي',
    'راجع عرض السعر ورد على العميل.');

  perform public.allow_status_change('customer requested final verification');
  update public.requests set status = 'verification_requested' where id = v_req.id;

  return v_id;
end;
$$;

grant execute on function public.request_verification(uuid) to authenticated;
