-- Migration: get_order_review returns the review notes again.
--
-- 20261207000014 kept review notes internal and returned only the change
-- requests, but the customer app (order review screen + the "مراجعة فنية"
-- journey row) reads review.notes to show the team's written feedback.
-- Same shape as the 14 version plus notes inside the review object.

create or replace function public.get_order_review(p_request_id uuid)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_review public.order_reviews;
  v_reviewer public.profiles;
  v_changes jsonb;
  v_notes jsonb;
begin
  perform public._assert_owns_request(p_request_id);

  select * into v_review from public.order_reviews
    where request_id = p_request_id
    order by round desc limit 1;

  if not found then
    return json_build_object('review', null, 'changes', '[]'::jsonb);
  end if;

  select * into v_reviewer from public.profiles where id = v_review.reviewer_id;

  select coalesce(jsonb_agg(jsonb_build_object(
      'id', n.id, 'position', n.position, 'body', n.body_ar
    ) order by n.position), '[]'::jsonb)
    into v_notes
  from public.order_review_notes n where n.review_id = v_review.id;

  select coalesce(jsonb_agg(jsonb_build_object(
      'id', c.id, 'from', c.from_ar, 'to', c.to_ar,
      'saving_egp', c.saving_egp, 'state', c.state,
      'decided_at', c.decided_at, 'created_at', c.created_at
    ) order by c.created_at), '[]'::jsonb)
    into v_changes
  from public.order_change_requests c
  where c.request_id = p_request_id;

  return json_build_object(
    'review', jsonb_build_object(
      'id', v_review.id, 'round', v_review.round,
      'reviewed_at', v_review.reviewed_at,
      'reviewer_name', coalesce(v_reviewer.full_name, ''),
      'reviewer_role', coalesce(v_reviewer.kind::text, 'staff'),
      'notes', v_notes
    ),
    'changes', v_changes,
    'turnaround_hours', public._config_text('quote_turnaround_hours')
  );
end $$;
revoke execute on function public.get_order_review(uuid) from public, anon;
grant execute on function public.get_order_review(uuid) to authenticated;
