-- ============================================================================
-- قراءة المحادثة بتقفل إشعاراتها.
--
-- المشكلة: كل رد من الفريق بيعمل إشعار chat_reply (trigger _notify_chat_reply).
-- العميل بيفتح المحادثة والرسايل بتتعلّم مقروءة، لكن الإشعار نفسه بيفضل
-- «مقروءش»، فجرس الإشعارات في الهوم بيفضل فيه رقم بعد ما العميل شاف الرد
-- وردّ عليه — رقم مش حقيقي.
--
-- الإصلاح: mark_conversation_read بتعلّم كمان إشعارات القارئ نفسه اللي
-- بتخص المحادثة دي. بتلمس إشعارات صاحب النداء بس (user_id = auth.uid()).
-- ============================================================================

create or replace function public.mark_conversation_read(p_conversation_id uuid)
returns void
language plpgsql security definer set search_path = public as $$
declare
  v_c public.conversations;
  v_uid uuid := auth.uid();
begin
  select * into v_c from public.conversations where id = p_conversation_id;
  if v_c.id is null then raise exception 'not_found'; end if;
  if v_c.customer_id is distinct from v_uid and not public.is_staff() then
    raise exception 'forbidden';
  end if;

  update public.messages set read_at = now(), delivered_at = coalesce(delivered_at, now())
   where conversation_id = p_conversation_id
     and sender_id is distinct from v_uid
     and read_at is null;

  -- إشعارات الرد على المحادثة دي بقت مقروءة معاها.
  update public.notifications n
     set read_at = now()
   where n.user_id = v_uid
     and n.read_at is null
     and n.type = 'chat_reply'
     and n.payload->>'conversation_id' = p_conversation_id::text;
end;
$$;

revoke all on function public.mark_conversation_read(uuid) from public, anon;
grant execute on function public.mark_conversation_read(uuid) to authenticated;
