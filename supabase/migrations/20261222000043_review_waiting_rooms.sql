-- حالة الانتظار في get_order_review_v2 بترجّع الأوض والصور.
--
-- كان الفرع بيرجّع 'rooms': [] لما مفيش مراجعة، مع إن الأوض والصور موجودة في
-- الطلب من أول ما العميل يبعته. الشاشة بتحسب «إيه اللي وصلنا منك» من rooms،
-- فكانت بتقرا ٠ قطعة و٠ صورة (والصفر العربي-هندي شكله نقطة)، والهيدر كان
-- بيقول «قطعة واحدة · ٠ صور».
--
-- التغيير هنا في فرع الانتظار بس: نفس شكل الفرع التاني (room_id، name، sort،
-- notes، photos بـid/storage_path/sort/annotations)، والفرق الوحيد إن مفيش
-- مراجعة فمفيش ملاحظات ولا تعليقات. الفرع التاني زي ما هو بالحرف.
create or replace function public.get_order_review_v2(p_request_id uuid)
returns json
language plpgsql
security definer
set search_path to 'public'
as $function$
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
    -- الأوض اللي في الطلب، وصورها، بنفس شكل الفرع التاني.
    select coalesce(jsonb_agg(room_json order by sort), '[]'::jsonb)
      into v_rooms
    from (
      select rr.sort, jsonb_build_object(
        'room_id', rr.id,
        'name', coalesce(c.name_ar, 'بدون قسم'),
        'sort', rr.sort,
        'notes', '[]'::jsonb,
        'photos', coalesce((
          select jsonb_agg(jsonb_build_object(
            'id', p.id, 'storage_path', p.storage_path, 'sort', p.sort,
            'annotations', '[]'::jsonb)
            order by p.sort, p.created_at)
          from public.request_photos p
          where p.request_id = p_request_id
            and (p.room_id = rr.id
                 or (p.room_id is null and p.room_index = rr.sort))
        ), '[]'::jsonb)
      ) as room_json
      from public.request_rooms rr
      left join public.categories c on c.id = rr.category_id
      where rr.request_id = p_request_id
    ) t;

    return json_build_object(
      'review', null,
      'changes', '[]'::jsonb,
      'general_notes', '[]'::jsonb,
      'rooms', v_rooms,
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
      'name', coalesce(c.name_ar, 'بدون قسم'),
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
          -- ٢-٣: الربط بمعرّف الأوضة مش بترتيبها. room_index احتياطي
          -- للصور القديمة اللي اتسجلت قبل ما العميل يكتب room_id.
          and (p.room_id = rr.id
               or (p.room_id is null and p.room_index = rr.sort))
      ), '[]'::jsonb)
    ) as room_json
    from public.request_rooms rr
    -- ٢-٤: أوضة من غير قسم تفضل ظاهرة بدل ما تختفي.
    left join public.categories c on c.id = rr.category_id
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
end $function$;

revoke execute on function public.get_order_review_v2(uuid) from public, anon;
grant execute on function public.get_order_review_v2(uuid) to authenticated;
