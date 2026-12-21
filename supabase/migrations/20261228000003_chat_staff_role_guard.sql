-- ============================================================================
-- المحادثات حسب الدور: مين من الموظفين يقدر يقرا ويكتب شات العملاء.
--
-- المشكلة: سياسات conversations/messages كانت بـis_staff() بس (20261205000008
-- سطر 369 و393)، فدور «الإنتاج» و«مسؤول الموارد» كانوا بيقدروا يقرأوا كل
-- محادثات العملاء ويكتبوا فيها من الـAPI، وكمان السياسة كانت FOR ALL يعني
-- UPDATE وDELETE — أي موظف يقدر يمسح رسالة أو محادثة ويمسح معاها السجل.
--
-- القرار (omran-staff-roles-and-order-rules): الموظف هو الدور الوحيد اللي
-- بيرد على العملاء، والمدير بيتفرج، والإنتاج مسؤوليته أوامر التصنيع،
-- ومسؤول الموارد مسؤوليته الكتالوج. فالشات للأدوار الإدارية/الخدمية بس.
--
-- مفيش تغيير على ناحية العميل: كل سياسات العميل زي ما هي.
-- ============================================================================

-- ١) مساعد: هل الموظف الحالي من الأدوار اللي ليها شات؟
create or replace function public.staff_can_chat()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.staff_roles sr
    join public.staff_members sm on sm.profile_id = sr.staff_id
    where sr.staff_id = auth.uid()
      and sm.is_active
      and sr.role in ('owner', 'management', 'expert', 'customer_service')
  );
$$;

revoke all on function public.staff_can_chat() from public, anon;
grant execute on function public.staff_can_chat() to authenticated;

-- ٢) conversations: قراءة/إضافة/تحديث للأدوار المسموحة، ومن غير حذف.
drop policy if exists conversations_staff on public.conversations;
drop policy if exists conversations_staff_select on public.conversations;
drop policy if exists conversations_staff_insert on public.conversations;
drop policy if exists conversations_staff_update on public.conversations;

create policy conversations_staff_select on public.conversations
  for select to authenticated
  using (public.staff_can_chat());

create policy conversations_staff_insert on public.conversations
  for insert to authenticated
  with check (public.staff_can_chat());

create policy conversations_staff_update on public.conversations
  for update to authenticated
  using (public.staff_can_chat())
  with check (public.staff_can_chat());

-- ٣) messages: قراءة وإضافة بس. الرسايل مش بتتعدل ومش بتتمسح من التطبيق.
drop policy if exists messages_staff on public.messages;
drop policy if exists messages_staff_select on public.messages;
drop policy if exists messages_staff_insert on public.messages;

create policy messages_staff_select on public.messages
  for select to authenticated
  using (public.staff_can_chat());

create policy messages_staff_insert on public.messages
  for insert to authenticated
  with check (public.staff_can_chat());

-- ٤) نفس الحارس على الـRPCs: مفيش كتابة شات من دور مش مسموح.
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
  v_is_staff boolean := public.staff_can_chat();
begin
  select * into v_c from public.conversations where id = p_conversation_id;
  if v_c.id is null then raise exception 'not_found'; end if;

  if v_c.customer_id is distinct from auth.uid() and not v_is_staff then
    raise exception 'forbidden';
  end if;
  if p_internal and not v_is_staff then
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

  update public.conversations set updated_at = now() where id = p_conversation_id;
  return v_id;
end;
$$;
revoke all on function public.send_chat_message(uuid, text, text, text, text, boolean) from public, anon;
grant execute on function public.send_chat_message(uuid, text, text, text, text, boolean) to authenticated;

create or replace function public.close_conversation(
  p_conversation_id uuid, p_reason text default null
) returns void language plpgsql security definer set search_path = public as $$
declare v_c public.conversations;
begin
  if not public.staff_can_chat() then raise exception 'forbidden'; end if;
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

-- ٥) تعليم التسليم والمقروء: نفس الحارس بدل is_staff().
create or replace function public.mark_conversation_delivered(p_conversation_id uuid)
returns void language plpgsql security definer set search_path = public as $$
declare v_c public.conversations;
begin
  select * into v_c from public.conversations where id = p_conversation_id;
  if v_c.id is null then raise exception 'not_found'; end if;
  if v_c.customer_id is distinct from auth.uid()
     and not public.staff_can_chat() then
    raise exception 'forbidden';
  end if;
  update public.messages m set delivered_at = now()
   where m.conversation_id = p_conversation_id
     and m.sender_id is distinct from auth.uid()
     and m.delivered_at is null;
end;
$$;
revoke all on function public.mark_conversation_delivered(uuid) from public, anon;
grant execute on function public.mark_conversation_delivered(uuid) to authenticated;

create or replace function public.mark_conversation_read(p_conversation_id uuid)
returns void
language plpgsql security definer set search_path = public as $$
declare
  v_c public.conversations;
  v_uid uuid := auth.uid();
begin
  select * into v_c from public.conversations where id = p_conversation_id;
  if v_c.id is null then raise exception 'not_found'; end if;
  if v_c.customer_id is distinct from v_uid and not public.staff_can_chat() then
    raise exception 'forbidden';
  end if;

  update public.messages set read_at = now(), delivered_at = coalesce(delivered_at, now())
   where conversation_id = p_conversation_id
     and sender_id is distinct from v_uid
     and read_at is null;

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
