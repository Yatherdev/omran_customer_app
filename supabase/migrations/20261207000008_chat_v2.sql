-- Stage 3: Amazon-style customer chat.
-- Adds receipts, topic, rating, closed_at, client_msg_id (idempotency),
-- send/read/deliver RPCs usable by BOTH apps, chat-media bucket.

-- ---------------------------------------------------------------------------
-- 1. Columns
-- ---------------------------------------------------------------------------
alter table public.messages
  add column if not exists delivered_at timestamptz,
  add column if not exists read_at timestamptz,
  add column if not exists client_msg_id text;

-- idempotent send: one client_msg_id per conversation
create unique index if not exists messages_client_msg_uniq
  on public.messages (conversation_id, client_msg_id)
  where client_msg_id is not null;

alter table public.conversations
  add column if not exists topic text
    check (topic in ('payment','change_request','delivery','complaint','other')
           or topic is null),
  add column if not exists rating smallint check (rating between 1 and 5),
  add column if not exists rated_at timestamptz,
  add column if not exists closed_at timestamptz;

-- ---------------------------------------------------------------------------
-- 2. Bucket for chat attachments.
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('chat-media', 'chat-media', false, 20971520,
        array['image/jpeg','image/png','image/webp','image/heic',
              'application/pdf'])
on conflict (id) do nothing;

-- path convention: <conversation_id>/<uuid>-<filename>
create policy chat_media_customer_insert on storage.objects
  for insert to authenticated
  with check (bucket_id = 'chat-media'
    and (storage.foldername(name))[1] in (
      select c.id::text from public.conversations c
      where c.customer_id = auth.uid()));
create policy chat_media_customer_read on storage.objects
  for select to authenticated
  using (bucket_id = 'chat-media' and (
    (storage.foldername(name))[1] in (
      select c.id::text from public.conversations c
      where c.customer_id = auth.uid())
    or public.is_staff()));
create policy chat_media_staff_all on storage.objects
  for all to authenticated
  using (bucket_id = 'chat-media' and public.is_staff())
  with check (bucket_id = 'chat-media' and public.is_staff());

-- ---------------------------------------------------------------------------
-- 3. send_chat_message — idempotent, works for customer AND staff.
--    Customer: must own the conversation. Staff: any conversation.
--    System/internal kinds are staff-only.
-- ---------------------------------------------------------------------------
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
begin
  select * into v_c from public.conversations where id = p_conversation_id;
  if v_c.id is null then raise exception 'not_found'; end if;

  if v_c.customer_id is distinct from auth.uid() and not public.is_staff() then
    raise exception 'forbidden';
  end if;
  if p_internal and not public.is_staff() then
    raise exception 'forbidden';
  end if;
  if p_kind not in ('text','image','file','quote_card','minutes','system') then
    raise exception 'bad_kind';
  end if;
  if p_kind in ('text','quote_card','minutes','system') and p_body is null then
    raise exception 'body_required';
  end if;
  if p_kind in ('image','file') and p_media_path is null then
    raise exception 'media_required';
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
  values (p_conversation_id, auth.uid(), p_kind, p_body, p_media_path,
          p_internal, p_client_msg_id)
  returning id into v_id;

  -- keep conversation activity fresh
  update public.conversations set updated_at = now() where id = p_conversation_id;
  return v_id;
end;
$$;
revoke all on function public.send_chat_message(uuid, text, text, text, text, boolean) from public, anon;
grant execute on function public.send_chat_message(uuid, text, text, text, text, boolean) to authenticated;

-- ---------------------------------------------------------------------------
-- 4. Receipts.
--    delivered: recipient's app opened the conversation (messages fetch).
--    read:      recipient viewed the messages (explicit mark_read).
-- ---------------------------------------------------------------------------
create or replace function public.mark_conversation_delivered(p_conversation_id uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  update public.messages m set delivered_at = now()
   from public.conversations c
   where m.conversation_id = c.id
     and c.id = p_conversation_id
     and m.sender_id is distinct from auth.uid()
     and m.delivered_at is null;
end;
$$;
revoke all on function public.mark_conversation_delivered(uuid) from public, anon;
grant execute on function public.mark_conversation_delivered(uuid) to authenticated;

create or replace function public.mark_conversation_read(p_conversation_id uuid)
returns void language plpgsql security definer set search_path = public as $$
declare v_c public.conversations;
begin
  select * into v_c from public.conversations where id = p_conversation_id;
  if v_c.id is null then raise exception 'not_found'; end if;
  if v_c.customer_id is distinct from auth.uid() and not public.is_staff() then
    raise exception 'forbidden';
  end if;
  update public.messages set read_at = now(), delivered_at = coalesce(delivered_at, now())
   where conversation_id = p_conversation_id
     and sender_id is distinct from auth.uid()
     and read_at is null;
end;
$$;
revoke all on function public.mark_conversation_read(uuid) from public, anon;
grant execute on function public.mark_conversation_read(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 5. Topic + close + rating.
-- ---------------------------------------------------------------------------
create or replace function public.set_conversation_topic(
  p_conversation_id uuid, p_topic text
) returns void language plpgsql security definer set search_path = public as $$
declare v_c public.conversations;
begin
  select * into v_c from public.conversations where id = p_conversation_id;
  if v_c.id is null then raise exception 'not_found'; end if;
  if v_c.customer_id is distinct from auth.uid() then
    raise exception 'forbidden';
  end if;
  if p_topic not in ('payment','change_request','delivery','complaint','other') then
    raise exception 'bad_topic';
  end if;
  update public.conversations set topic = p_topic where id = p_conversation_id;
end;
$$;
revoke all on function public.set_conversation_topic(uuid, text) from public, anon;
grant execute on function public.set_conversation_topic(uuid, text) to authenticated;

-- staff closes a conversation: status + closed_at + system message
create or replace function public.close_conversation(
  p_conversation_id uuid, p_reason text default null
) returns void language plpgsql security definer set search_path = public as $$
declare v_c public.conversations;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  update public.conversations
     set status = 'closed', closed_at = now(), updated_at = now()
   where id = p_conversation_id returning * into v_c;
  if v_c.id is null then raise exception 'not_found'; end if;
  insert into public.messages
    (conversation_id, sender_id, kind, body, internal)
  values (p_conversation_id, auth.uid(), 'system',
          'تم إغلاق المحادثة' || coalesce(' — ' || p_reason, ''), false);
end;
$$;
revoke all on function public.close_conversation(uuid, text) from public, anon;
grant execute on function public.close_conversation(uuid, text) to authenticated;

-- customer rates a closed conversation (1-5)
create or replace function public.rate_conversation(
  p_conversation_id uuid, p_rating int
) returns void language plpgsql security definer set search_path = public as $$
declare v_c public.conversations;
begin
  select * into v_c from public.conversations where id = p_conversation_id;
  if v_c.id is null then raise exception 'not_found'; end if;
  if v_c.customer_id is distinct from auth.uid() then
    raise exception 'forbidden';
  end if;
  if v_c.status <> 'closed' then raise exception 'not_closed'; end if;
  if p_rating not between 1 and 5 then raise exception 'bad_rating'; end if;
  if v_c.rated_at is not null then raise exception 'already_rated'; end if;
  update public.conversations
     set rating = p_rating, rated_at = now()
   where id = p_conversation_id;
end;
$$;
revoke all on function public.rate_conversation(uuid, int) from public, anon;
grant execute on function public.rate_conversation(uuid, int) to authenticated;
