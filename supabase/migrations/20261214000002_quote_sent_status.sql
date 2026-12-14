-- Migration: sending a quote actually moves the order to 'quoted'.
--
-- 1. The state machine did not allow submitted -> quoted, and
--    staff_send_quote swallowed the failure, so the first quote of a new
--    order left the request in 'submitted'.
-- 2. staff_send_quote now transitions explicitly for every pre-contract
--    status and lets a real error surface instead of hiding it.
--
-- NOTE: adapted to the CURRENT machine — transition_request_status goes
-- through the allow_status_change guard trigger (which writes
-- request_status_history itself), so we keep that mechanism and only add
-- the missing edge.

-- ---------------------------------------------------------------------------
-- 1. transition_request_status — same machine, one extra edge.
-- ---------------------------------------------------------------------------
create or replace function public.transition_request_status(
  p_request_id uuid,
  p_to public.request_status,
  p_reason text default null
) returns public.request_status
language plpgsql security definer set search_path = public as $$
declare
  v_from public.request_status;
  v_allowed boolean;
  v_title text;
  v_body text;
begin
  if not public.is_staff() then
    raise exception 'forbidden';
  end if;

  select status into v_from from public.requests
   where id = p_request_id for update;
  if v_from is null then raise exception 'not_found'; end if;
  if v_from = p_to then return v_from; end if;

  v_allowed := case v_from
    when 'submitted' then p_to in ('in_review','awaiting_customer','quoted','cancelled')
    when 'in_review' then p_to in ('awaiting_customer','quoted','cancelled')
    when 'awaiting_customer' then p_to in ('in_review','quoted','cancelled')
    when 'quoted' then p_to in ('negotiating','awaiting_contract','in_review','cancelled')
    when 'negotiating' then p_to in ('quoted','awaiting_contract','cancelled')
    when 'verification_requested' then p_to in ('awaiting_contract','quoted','cancelled')
    when 'awaiting_contract' then p_to in ('contracted','cancelled')
    when 'contracted' then p_to in ('in_production','cancelled')
    when 'in_production' then p_to in ('ready_for_delivery','cancelled')
    when 'ready_for_delivery' then p_to = 'delivered'
    when 'delivered' then p_to = 'closed'
    else false
  end;
  if not v_allowed then
    raise exception 'bad_transition: % -> %', v_from, p_to;
  end if;

  -- unlock the guard trigger; it records request_status_history itself
  perform public.allow_status_change(p_reason);
  update public.requests set status = p_to, updated_at = now()
   where id = p_request_id;

  v_title := case p_to
    when 'in_review' then 'طلبك تحت المراجعة'
    when 'awaiting_customer' then 'مطلوب رد منك'
    when 'quoted' then 'عرض سعر جديد'
    when 'negotiating' then 'فريقنا بيتفاوض على التفاصيل'
    when 'awaiting_contract' then 'العقد جاهز للمراجعة'
    when 'contracted' then 'تم توقيع العقد'
    when 'in_production' then 'طلبك بدأ التنفيذ'
    when 'ready_for_delivery' then 'طلبك جاهز للتسليم'
    when 'delivered' then 'تم تسليم طلبك'
    when 'closed' then 'تم إغلاق الطلب'
    when 'cancelled' then 'تم إلغاء الطلب'
    else 'تحديث على طلبك'
  end;
  v_body := case p_to
    when 'ready_for_delivery' then 'تقدر تحجز موعد استلام من صفحة الطلب.'
    when 'delivered' then 'أكد الاستلام وسجّل تقييمك للمنتج.'
    when 'closed' then 'شكراً لتعاملك معنا.'
    else coalesce(p_reason, '')
  end;
  perform public._notify(public._request_customer(p_request_id),
    'request_' || p_to::text,
    jsonb_build_object('request_id', p_request_id,
                       'title_ar', v_title, 'body_ar', v_body,
                       'from_status', v_from::text, 'to_status', p_to::text));

  if p_to = 'delivered' then
    perform public._staff_task('delivery_done',
      'تسليم طلب — تأكيد الإغلاق', p_request_id, 'normal', 48);
  end if;

  return p_to;
end;
$$;
revoke all on function public.transition_request_status(uuid, public.request_status, text) from public, anon;
grant execute on function public.transition_request_status(uuid, public.request_status, text) to authenticated;

-- ---------------------------------------------------------------------------
-- 2. staff_send_quote — explicit transition, no swallowed exception.
--    A revised offer after the contract/production does not move the order
--    back; every pre-contract status does.
-- ---------------------------------------------------------------------------
create or replace function public.staff_send_quote(p_version_id uuid)
returns void language plpgsql security definer set search_path = public as $$
declare
  v_rid uuid;
  v_status public.request_status;
begin
  if not (public.is_staff() and public.has_permission('issue_quote')) then
    raise exception 'forbidden';
  end if;
  update public.quote_versions set status = 'sent'
   where id = p_version_id and status = 'draft';
  if not found then raise exception 'not_draft'; end if;
  select q.request_id into v_rid from public.quote_versions v
    join public.quotes q on q.id = v.quote_id where v.id = p_version_id;

  select status into v_status from public.requests where id = v_rid for update;
  if v_status in ('submitted', 'in_review', 'awaiting_customer',
                  'quoted', 'negotiating', 'verification_requested') then
    perform public.transition_request_status(v_rid, 'quoted', 'عرض سعر');
  end if;
end;
$$;
revoke all on function public.staff_send_quote(uuid) from public, anon;
grant execute on function public.staff_send_quote(uuid) to authenticated;
