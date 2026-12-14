-- The review step could never be closed by the customer.
--
-- submit_order_review moves the order to 'awaiting_customer'
-- (20261214000003). Nothing moved it back out: respond_to_change recorded the
-- change decision without touching the status, and a review with notes only
-- had no customer action at all.
--
-- The decline now carries a written note that reaches the staff. The order is
-- never cancelled by a decline.

-- ---------------------------------------------------------------------------
-- 0. The customer's note on a declined change.
-- ---------------------------------------------------------------------------
alter table public.order_change_requests
  add column if not exists decided_note text;

-- ---------------------------------------------------------------------------
-- 1. Shared: leave 'awaiting_customer' and tell the staff.
-- ---------------------------------------------------------------------------
create or replace function public._close_review_step(p_request_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_status public.request_status;
begin
  select status into v_status
  from public.requests
  where id = p_request_id
  for update;

  if v_status is distinct from 'awaiting_customer' then
    return;
  end if;

  perform public.allow_status_change('مراجعة الفريق');

  update public.requests
     set status = 'in_review', updated_at = now()
   where id = p_request_id;

  perform public._notify_request_staff(
    p_request_id,
    'review_settled',
    'العميل خلّص المراجعة',
    'تقدر تكتب عرض السعر دلوقتي.');
end;
$$;

revoke all on function public._close_review_step(uuid) from public, anon;

-- ---------------------------------------------------------------------------
-- 2. Customer approves a review that has no pending change request.
-- ---------------------------------------------------------------------------
create or replace function public.customer_approve_review(p_request_id uuid)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_status public.request_status;
begin
  if auth.uid() is null then
    raise exception 'not_authenticated';
  end if;

  select status into v_status
  from public.requests
  where id = p_request_id
    and customer_id = auth.uid()
  for update;

  if v_status is null then
    raise exception 'not_found';
  end if;
  if v_status <> 'awaiting_customer' then
    raise exception 'not_waiting_for_customer';
  end if;
  if exists (
    select 1 from public.order_change_requests
    where request_id = p_request_id and state = 'pending'
  ) then
    raise exception 'change_pending';
  end if;

  perform public._close_review_step(p_request_id);

  return json_build_object('status', 'in_review');
end;
$$;

revoke all on function public.customer_approve_review(uuid) from public, anon;
grant execute on function public.customer_approve_review(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 3. The change decision also closes the step, and a decline carries the
--    customer's note to the staff. p_note is optional, so the existing
--    two-argument caller keeps working.
-- ---------------------------------------------------------------------------
create or replace function public.respond_to_change(
  p_change_id uuid, p_accept boolean, p_note text default null)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v public.order_change_requests;
  v_note text := nullif(btrim(coalesce(p_note, '')), '');
begin
  select * into v from public.order_change_requests
    where id = p_change_id for update;
  if not found then raise exception 'not_found'; end if;
  perform public._assert_owns_request(v.request_id);
  if v.state <> 'pending' then
    return json_build_object('state', v.state);
  end if;

  update public.order_change_requests
    set state = case when p_accept then 'accepted' else 'declined' end,
        decided_at = now(),
        decided_by = auth.uid(),
        decided_note = case when p_accept then null else v_note end
    where id = p_change_id;

  insert into public.notifications (user_id, type, payload)
  values (
    (select customer_id from public.requests where id = v.request_id),
    'change_decision',
    jsonb_build_object(
      'request_id', v.request_id, 'change_id', p_change_id,
      'accepted', p_accept,
      'title', case when p_accept then 'تم قبول التعديل'
                    else 'تم رفض التعديل' end,
      'body', case when p_accept
        then 'الورشة هتبعتلك عرض سعر جديد.'
        else 'الطلب هيفضل على المقاس الأصلي.' end)
  );

  -- الرفض بملاحظة: الملاحظة بتوصل للموظفين، والطلب مش بيتلغى.
  if not p_accept then
    perform public._notify_request_staff(
      v.request_id,
      'change_declined',
      'العميل رفض التعديل',
      coalesce(v_note, 'من غير ملاحظة.'));
  end if;

  perform public._close_review_step(v.request_id);

  return json_build_object(
    'state', case when p_accept then 'accepted' else 'declined' end);
end $$;
revoke execute on function public.respond_to_change(uuid, boolean, text)
  from public, anon;
grant execute on function public.respond_to_change(uuid, boolean, text)
  to authenticated;
