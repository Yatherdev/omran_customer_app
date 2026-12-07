-- Fix chat flow triggers: system messages and internal staff notes must not
-- change conversation status, create staff tasks, or notify the customer.

create or replace function public._task_on_chat_message()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_c public.conversations; v_is_staff boolean;
begin
  -- system messages and internal staff notes never move the conversation.
  if new.kind = 'system' or coalesce(new.internal, false) then
    return new;
  end if;
  select * into v_c from public.conversations where id = new.conversation_id;
  v_is_staff := public.is_staff() or exists (
    select 1 from public.staff_members sm
    where sm.profile_id = new.sender_id and sm.is_active);
  -- sender_id is the writer; for customer messages create/refresh a task.
  if v_c.customer_id = new.sender_id and not v_is_staff then
    -- one open task per conversation, not one per message
    if not exists (
      select 1 from public.tasks t
      where t.type = 'chat_message' and t.status = 'open'
        and t.payload->>'conversation_id' = v_c.id::text
    ) then
      insert into public.tasks (type, title, request_id, priority, due_at,
                                payload)
      values ('chat_message', 'رسالة جديدة من عميل', v_c.request_id,
              'normal', now() + interval '12 hours',
              jsonb_build_object('request_id', v_c.request_id,
                                 'conversation_id', v_c.id));
    else
      update public.tasks set updated_at = now()
       where type = 'chat_message' and status = 'open'
         and payload->>'conversation_id' = v_c.id::text;
    end if;
    update public.conversations set status = 'waiting_staff',
      updated_at = now() where id = v_c.id;
  elsif v_is_staff then
    update public.conversations set status = 'waiting_customer',
      updated_at = now() where id = v_c.id;
  end if;
  return new;
end;
$$;

create or replace function public._notify_chat_reply()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_c public.conversations; v_is_staff boolean;
begin
  if new.kind = 'system' or coalesce(new.internal, false) then
    return new;
  end if;
  select * into v_c from public.conversations where id = new.conversation_id;
  v_is_staff := public.is_staff() or exists (
    select 1 from public.staff_members sm
    where sm.profile_id = new.sender_id and sm.is_active);
  if v_is_staff and v_c.customer_id is not null then
    perform public._notify(v_c.customer_id, 'chat_reply',
      jsonb_build_object('conversation_id', v_c.id,
        'request_id', v_c.request_id,
        'title_ar', 'رد جديد من فريقنا',
        'body_ar', left(coalesce(new.body, ''), 120)));
  end if;
  return new;
end;
$$;
