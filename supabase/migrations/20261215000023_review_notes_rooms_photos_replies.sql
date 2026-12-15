-- Migration: the technical review screen.
-- Adds the room/photo link + pin position to review notes, and the customer's
-- reply per note (draft -> sent). Extends get_order_review. Nothing is dropped
-- and the old keys of the RPC payload stay exactly as they are.

-- 1. A note can belong to a room and to one photo, and carry its pin position.
alter table public.order_review_notes
  add column if not exists room_id uuid
    references public.request_rooms (id) on delete set null,
  add column if not exists photo_id uuid
    references public.request_photos (id) on delete set null,
  add column if not exists pin_x numeric(5,4),
  add column if not exists pin_y numeric(5,4);

alter table public.order_review_notes
  drop constraint if exists review_notes_pin_check;
alter table public.order_review_notes
  add constraint review_notes_pin_check check (
    (pin_x is null or (pin_x >= 0 and pin_x <= 1)) and
    (pin_y is null or (pin_y >= 0 and pin_y <= 1)) and
    (pin_x is null or photo_id is not null));

create index if not exists review_notes_room_idx
  on public.order_review_notes (review_id, room_id);
create index if not exists review_notes_photo_idx
  on public.order_review_notes (photo_id);

-- 2. One customer reply per note. Draft = the customer saved it, sent = the
--    technician can see it.
create table if not exists public.order_review_note_replies (
  id uuid primary key default gen_random_uuid(),
  note_id uuid not null unique
    references public.order_review_notes (id) on delete cascade,
  customer_id uuid not null references public.profiles (id),
  body_ar text not null,
  state text not null default 'draft' check (state in ('draft', 'sent')),
  saved_at timestamptz not null default now(),
  sent_at timestamptz
);

create index if not exists review_replies_customer_idx
  on public.order_review_note_replies (customer_id, state);

alter table public.order_review_note_replies enable row level security;

-- العميل: بيقرا ويكتب ردوده هو بس، ومابيعدّلش إلا وهو لسه مسودة.
create policy reply_select_own on public.order_review_note_replies
  for select to authenticated
  using (customer_id = auth.uid());

create policy reply_insert_own on public.order_review_note_replies
  for insert to authenticated
  with check (
    customer_id = auth.uid()
    and exists (
      select 1
      from public.order_review_notes n
      join public.order_reviews rv on rv.id = n.review_id
      join public.requests r on r.id = rv.request_id
      where n.id = note_id and r.customer_id = auth.uid()));

create policy reply_update_own on public.order_review_note_replies
  for update to authenticated
  using (customer_id = auth.uid())
  with check (customer_id = auth.uid());

-- الفني: بيشوف الردود المبعوتة بس، وعلى المراجعات اللي هو كاتبها.
create policy reply_technician_read on public.order_review_note_replies
  for select to authenticated
  using (
    state = 'sent'
    and exists (
      select 1
      from public.order_review_notes n
      join public.order_reviews rv on rv.id = n.review_id
      where n.id = note_id and rv.reviewer_id = auth.uid()));

-- 3. حفظ رد على ملاحظة (مسودة). التعديل بيرجّعها مسودة تاني لحد ما تتبعت.
create or replace function public.save_review_note_reply(
  p_note_id uuid, p_body text)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_customer uuid;
  v_row public.order_review_note_replies;
begin
  if auth.uid() is null then
    raise exception 'not_authenticated';
  end if;
  if p_body is null or length(trim(p_body)) = 0 then
    raise exception 'empty_reply';
  end if;

  select r.customer_id into v_customer
  from public.order_review_notes n
  join public.order_reviews rv on rv.id = n.review_id
  join public.requests r on r.id = rv.request_id
  where n.id = p_note_id;

  if v_customer is null then
    raise exception 'not_found';
  end if;
  if v_customer <> auth.uid() then
    raise exception 'not_your_request';
  end if;

  insert into public.order_review_note_replies
    (note_id, customer_id, body_ar, state, saved_at)
  values (p_note_id, auth.uid(), trim(p_body), 'draft', now())
  on conflict (note_id) do update
    set body_ar = excluded.body_ar,
        state = 'draft',
        saved_at = now(),
        sent_at = null
  returning * into v_row;

  return json_build_object(
    'id', v_row.id, 'body', v_row.body_ar,
    'state', v_row.state, 'saved_at', v_row.saved_at);
end $$;
revoke all on function public.save_review_note_reply(uuid, text) from public, anon;
grant execute on function public.save_review_note_reply(uuid, text) to authenticated;

-- 4. إرسال كل الردود المسودة بتاعة الطلب مرة واحدة.
create or replace function public.send_review_replies(p_request_id uuid)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_count int;
begin
  perform public._assert_owns_request(p_request_id);

  update public.order_review_note_replies r
     set state = 'sent', sent_at = now()
    from public.order_review_notes n
    join public.order_reviews rv on rv.id = n.review_id
   where r.note_id = n.id
     and rv.request_id = p_request_id
     and r.customer_id = auth.uid()
     and r.state = 'draft';

  get diagnostics v_count = row_count;
  return json_build_object('sent', v_count);
end $$;
revoke all on function public.send_review_replies(uuid) from public, anon;
grant execute on function public.send_review_replies(uuid) to authenticated;

-- 5. get_order_review: نفس المفاتيح القديمة (review / changes /
--    turnaround_hours) وبس عليها أضفنا general_notes / rooms / conversation_id.
create or replace function public.get_order_review(p_request_id uuid)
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

  -- ملاحظات على الطلب كله (من غير أوضة ومن غير صورة).
  select coalesce(jsonb_agg(jsonb_build_object(
      'id', n.id, 'position', n.position, 'body', n.body_ar,
      'reply', case when r.id is null then null else jsonb_build_object(
        'id', r.id, 'body', r.body_ar, 'state', r.state) end)
      order by n.position), '[]'::jsonb)
    into v_general
  from public.order_review_notes n
  left join public.order_review_note_replies r on r.note_id = n.id
  where n.review_id = v_review.id
    and n.room_id is null and n.photo_id is null;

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
          and n.room_id = rr.id and n.photo_id is null
      ), '[]'::jsonb),
      'photos', coalesce((
        select jsonb_agg(jsonb_build_object(
          'id', p.id, 'storage_path', p.storage_path, 'sort', p.sort,
          'comments', coalesce((
            select jsonb_agg(jsonb_build_object(
              'id', n.id, 'body', n.body_ar,
              'pin_x', n.pin_x, 'pin_y', n.pin_y,
              'reply', case when r.id is null then null else jsonb_build_object(
                'id', r.id, 'body', r.body_ar, 'state', r.state) end)
              order by n.position)
            from public.order_review_notes n
            left join public.order_review_note_replies r on r.note_id = n.id
            where n.photo_id = p.id
          ), '[]'::jsonb))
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
revoke execute on function public.get_order_review(uuid) from public, anon;
grant execute on function public.get_order_review(uuid) to authenticated;
