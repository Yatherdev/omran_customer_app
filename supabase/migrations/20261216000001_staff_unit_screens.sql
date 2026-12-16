-- Additive only: room links, per-unit notes, a pin "sent" mark, filtered pin read
-- paths, and a customer-safe copy of get_order_review. No drop, no rename,
-- no type change, no data loss.

begin;

-- (b) per-unit notes
alter table public.request_rooms
  add column if not exists notes_ar text;
alter table public.request_rooms
  add column if not exists staff_note_ar text;

comment on column public.request_rooms.notes_ar
  is 'Customer note for this unit, written in the request journey.';
comment on column public.request_rooms.staff_note_ar
  is 'Internal staff note for this unit. Never shown to the customer.';

-- (a) which unit a photo belongs to
alter table public.request_photos
  add column if not exists room_id uuid references public.request_rooms(id) on delete set null;
create index if not exists request_photos_room_id_idx
  on public.request_photos (room_id);
comment on column public.request_photos.room_id
  is 'The unit (request_rooms row) this photo belongs to. Null = not linked; the staff app shows those photos on the first unit.';

-- (b) which unit a material/colour choice belongs to
alter table public.request_material_choices
  add column if not exists room_id uuid references public.request_rooms(id) on delete set null;
create index if not exists request_material_choices_room_id_idx
  on public.request_material_choices (room_id);

-- (c) which unit a quote line prices
alter table public.quote_items
  add column if not exists room_id uuid references public.request_rooms(id) on delete set null;
create index if not exists quote_items_room_id_idx
  on public.quote_items (room_id);
comment on column public.quote_items.room_id
  is 'The unit this line prices. Null = order-level line (transport, installation, discount).';

-- ---- data-preserving backfill: single-unit orders only ----
-- An order with exactly one unit is unambiguous, so its existing rows are linked.
-- Multi-unit orders stay null on purpose: guessing would attach a photo or a price
-- to the wrong unit.
update public.request_photos p
set room_id = r.id
from public.request_rooms r
where p.room_id is null
  and r.request_id = p.request_id
  and (select count(*) from public.request_rooms r2 where r2.request_id = p.request_id) = 1;

update public.request_material_choices mc
set room_id = r.id
from public.request_rooms r
where mc.room_id is null
  and r.request_id = mc.request_id
  and (select count(*) from public.request_rooms r2 where r2.request_id = mc.request_id) = 1;

update public.quote_items qi
set room_id = r.id
from public.quote_versions qv
join public.quotes q on q.id = qv.quote_id
join public.request_rooms r on r.request_id = q.request_id
where qi.version_id = qv.id
  and qi.room_id is null
  and (select count(*) from public.request_rooms r2 where r2.request_id = q.request_id) = 1;

-- (d) mark every pin of a photo as sent. Staff only. Already-sent pins keep their stamp.
create or replace function public.send_photo_annotations(p_photo_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_annotations jsonb;
  v_result jsonb;
begin
  if not public.is_staff() then
    raise exception 'not_staff' using errcode = '42501';
  end if;

  select coalesce(annotations, '[]'::jsonb) into v_annotations
  from public.request_photos where id = p_photo_id;

  if v_annotations is null then
    raise exception 'photo_not_found' using errcode = '22023';
  end if;

  select coalesce(jsonb_agg(
           case
             when a ? 'sent_at' then a
             else a || jsonb_build_object(
                        'sent_at', to_char(now() at time zone 'utc', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'),
                        'sent_by', auth.uid()::text)
           end
           order by ord), '[]'::jsonb)
    into v_result
  from jsonb_array_elements(v_annotations) with ordinality as t(a, ord);

  update public.request_photos set annotations = v_result where id = p_photo_id;

  return v_result;
end;
$$;

-- (d) the single read path for pins: staff see every pin of the request, the
-- request's own customer sees only the sent ones, anyone else sees nothing.
create or replace function public.request_photo_annotations(p_request_id uuid)
returns jsonb
language sql
security definer
stable
set search_path = public
as $$
  select coalesce(jsonb_agg(
           jsonb_build_object('photo_id', p.id, 'annotations', x.filtered)
           order by p.sort, p.created_at), '[]'::jsonb)
  from public.request_photos p
  join public.requests r on r.id = p.request_id
  cross join lateral (
    select coalesce(jsonb_agg(t.a order by t.ord), '[]'::jsonb) as filtered
    from jsonb_array_elements(coalesce(p.annotations, '[]'::jsonb))
         with ordinality as t(a, ord)
    where public.is_staff() or (t.a ? 'sent_at')
  ) x
  where p.request_id = p_request_id
    and (public.is_staff() or r.customer_id = auth.uid());
$$;

revoke all on function public.send_photo_annotations(uuid) from public;
revoke all on function public.request_photo_annotations(uuid) from public, anon;
grant execute on function public.send_photo_annotations(uuid) to authenticated;
grant execute on function public.request_photo_annotations(uuid) to authenticated;

-- (d) customer-safe copy of get_order_review: same keys, same shape, same order.
-- Only difference: each photo's "annotations" holds sent pins only.
create or replace function public.get_order_review_v2(p_request_id uuid)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_review public.order_reviews;
  v_reviewer public.profiles;
  v_notes jsonb;
  v_general jsonb;
  v_rooms jsonb;
  v_changes jsonb;
  v_conversation uuid;
begin
  perform public._assert_owns_request(p_request_id);

  select id into v_conversation from public.conversations
    where request_id = p_request_id and customer_id = auth.uid()
    order by created_at limit 1;

  select * into v_review from public.order_reviews
    where request_id = p_request_id
    order by round desc limit 1;

  if not found then
    return json_build_object(
      'review', null,
      'changes', '[]'::jsonb,
      'general_notes', '[]'::jsonb,
      'rooms', '[]'::jsonb,
      'conversation_id', v_conversation,
      'turnaround_hours', public._config_text('quote_turnaround_hours'));
  end if;

  select * into v_reviewer from public.profiles where id = v_review.reviewer_id;

  -- الشكل المسطح القديم — شاشة متابعة الطلب بتقرا منه.
  select coalesce(jsonb_agg(jsonb_build_object(
      'id', n.id, 'position', n.position, 'body', n.body_ar)
      order by n.position), '[]'::jsonb)
    into v_notes
  from public.order_review_notes n where n.review_id = v_review.id;

  -- ملاحظات على الطلب كله (من غير أوضة).
  select coalesce(jsonb_agg(jsonb_build_object(
      'id', n.id, 'position', n.position, 'body', n.body_ar,
      'reply', case when r.id is null then null else jsonb_build_object(
        'id', r.id, 'body', r.body_ar, 'state', r.state) end)
      order by n.position), '[]'::jsonb)
    into v_general
  from public.order_review_notes n
  left join public.order_review_note_replies r on r.note_id = n.id
  where n.review_id = v_review.id
    and n.room_id is null;

  -- الأوض: كل أوضة في الطلب ومعاها ملاحظاتها وصورها وتعليقات كل صورة.
  select coalesce(jsonb_agg(room_json order by sort), '[]'::jsonb)
    into v_rooms
  from (
    select rr.sort, jsonb_build_object(
      'room_id', rr.id,
      'name', c.name_ar,
      'sort', rr.sort,
      'notes', coalesce((
        select jsonb_agg(jsonb_build_object(
          'id', n.id, 'position', n.position, 'body', n.body_ar,
          'reply', case when r.id is null then null else jsonb_build_object(
            'id', r.id, 'body', r.body_ar, 'state', r.state) end)
          order by n.position)
        from public.order_review_notes n
        left join public.order_review_note_replies r on r.note_id = n.id
        where n.review_id = v_review.id
          and n.room_id = rr.id
      ), '[]'::jsonb),
      'photos', coalesce((
        select jsonb_agg(jsonb_build_object(
          'id', p.id, 'storage_path', p.storage_path, 'sort', p.sort,
          'annotations', (
            select coalesce(jsonb_agg(t.a order by t.ord), '[]'::jsonb)
            from jsonb_array_elements(coalesce(p.annotations, '[]'::jsonb))
                 with ordinality as t(a, ord)
            where t.a ? 'sent_at'
          ))
          order by p.sort, p.created_at)
        from public.request_photos p
        where p.request_id = p_request_id
          and p.room_index = rr.sort
      ), '[]'::jsonb)
    ) as room_json
    from public.request_rooms rr
    join public.categories c on c.id = rr.category_id
    where rr.request_id = p_request_id
  ) t;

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
      'reviewer_id', v_review.reviewer_id,
      'reviewer_name', coalesce(v_reviewer.full_name, ''),
      'reviewer_role', coalesce(v_reviewer.kind::text, 'staff'),
      'notes', v_notes),
    'general_notes', v_general,
    'rooms', v_rooms,
    'changes', v_changes,
    'conversation_id', v_conversation,
    'turnaround_hours', public._config_text('quote_turnaround_hours'));
end $$;
revoke execute on function public.get_order_review_v2(uuid) from public, anon;
grant execute on function public.get_order_review_v2(uuid) to authenticated;

commit;
