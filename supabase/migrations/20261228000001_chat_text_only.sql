-- ============================================================================
-- الشات نصي بس (قرار أحمد) — منع المرفقات من القاعدة كمان، مش من الشاشة بس.
--
-- ١) send_chat_message كانت بتقبل kind = image/file مع p_media_path، فالتطبيق
--    (أو أي نداء مباشر للـRPC) يقدر يبعت صورة أو ملف، والموظف بقى مش بيعرضهم
--    خالص — يعني العميل كان بيبعت حاجة محدش شايفها. بقت ترفض أي مرفق.
-- ٢) سياسة messages_customer_insert كانت بتسمح بإدخال مباشر بـkind صورة/ملف
--    من غير أي مسار RPC. بقت نص بس ومن غير media_path.
-- ٣) إرسال في محادثة مقفولة: الشاشة بتمنعه، والقاعدة كانت بتسمح. بقت ترفض.
-- ============================================================================

-- ١) الإرسال: نص بس، ومفيش محادثة مقفولة.
create or replace function public.send_chat_message(
  p_conversation_id uuid,
  p_body text default null,
  p_kind text default 'text',
  p_media_path text default null,
  p_client_msg_id text default null,
  p_internal boolean default false
) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_c public.conversations;
  v_id uuid;
  v_kind text := coalesce(p_kind, 'text');
begin
  select * into v_c from public.conversations where id = p_conversation_id;
  if v_c.id is null then raise exception 'not_found'; end if;

  if v_c.customer_id is distinct from auth.uid() and not public.is_staff() then
    raise exception 'forbidden';
  end if;
  if p_internal and not public.is_staff() then
    raise exception 'forbidden';
  end if;

  -- نص بس: أي مرفق مرفوض في القاعدة.
  if v_kind not in ('text','quote_card','minutes','system') then
    raise exception 'attachments_disabled';
  end if;
  if p_media_path is not null and btrim(p_media_path) <> '' then
    raise exception 'attachments_disabled';
  end if;
  if p_body is null or btrim(p_body) = '' then
    raise exception 'body_required';
  end if;

  if v_c.status = 'closed' then
    raise exception 'conversation_closed';
  end if;

  -- idempotent: same client_msg_id returns the existing row
  if p_client_msg_id is not null then
    select id into v_id from public.messages
     where conversation_id = p_conversation_id
       and client_msg_id = p_client_msg_id;
    if v_id is not null then return v_id; end if;
  end if;

  insert into public.messages
    (conversation_id, sender_id, kind, body, media_path, internal,
     client_msg_id)
  values (p_conversation_id, auth.uid(), v_kind, btrim(p_body), null,
          p_internal, p_client_msg_id)
  returning id into v_id;

  -- keep conversation activity fresh
  update public.conversations set updated_at = now() where id = p_conversation_id;
  return v_id;
end;
$$;
revoke all on function public.send_chat_message(uuid, text, text, text, text, boolean) from public, anon;
grant execute on function public.send_chat_message(uuid, text, text, text, text, boolean) to authenticated;

-- ٢) الإدخال المباشر من العميل: نص بس.
drop policy if exists messages_customer_insert on public.messages;
create policy messages_customer_insert on public.messages
  for insert to authenticated
  with check (
    sender_id = auth.uid()
    and not internal
    and kind = 'text'
    and media_path is null
    and exists (
      select 1 from public.conversations c
      where c.id = conversation_id
        and c.customer_id = auth.uid()
        and c.status <> 'closed'
    )
  );
