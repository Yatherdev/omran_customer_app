-- Migration: submitting a review opens the order for the customer.
--
-- submit_order_review wrote the review rows but never moved the request, so
-- the customer app never showed the review step. The order now moves to
-- 'awaiting_customer' through the one state machine (history + notification).

create or replace function public.submit_order_review(
  p_request_id uuid, p_notes_ar text[], p_change jsonb)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_round int;
  v_review_id uuid;
  v_note text;
  v_i int := 0;
  v_status public.request_status;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  if not exists (select 1 from public.requests where id = p_request_id) then
    raise exception 'not_found';
  end if;

  select coalesce(max(round), 0) + 1 into v_round
    from public.order_reviews where request_id = p_request_id;

  insert into public.order_reviews (request_id, round, reviewer_id)
    values (p_request_id, v_round, auth.uid())
    returning id into v_review_id;

  foreach v_note in array p_notes_ar loop
    v_i := v_i + 1;
    insert into public.order_review_notes (review_id, position, body_ar)
      values (v_review_id, v_i, v_note);
  end loop;

  if p_change is not null and p_change <> '{}'::jsonb then
    if exists (select 1 from public.order_change_requests
               where request_id = p_request_id and state = 'pending') then
      raise exception 'change_already_pending';
    end if;
    insert into public.order_change_requests
      (request_id, review_id, from_ar, to_ar, saving_egp)
    values (
      p_request_id, v_review_id,
      p_change ->> 'from_ar', p_change ->> 'to_ar',
      nullif(p_change ->> 'saving_egp', '')::int
    );
  end if;

  -- المراجعة بتفتح الطلب على العميل: يقرأ ويوافق على التغييرات.
  select status into v_status from public.requests
   where id = p_request_id for update;
  if v_status in ('submitted', 'in_review', 'awaiting_customer') then
    perform public.transition_request_status(
      p_request_id, 'awaiting_customer', 'مراجعة الفريق');
  end if;

  return json_build_object('review_id', v_review_id, 'round', v_round);
end $$;
revoke execute on function public.submit_order_review(uuid, text[], jsonb)
  from public, anon;
grant execute on function public.submit_order_review(uuid, text[], jsonb)
  to authenticated;
