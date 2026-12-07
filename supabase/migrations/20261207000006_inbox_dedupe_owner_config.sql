-- Item 4: app_config writable by owner only (was manage_staff = owner+management).
drop policy if exists app_config_write on public.app_config;
create policy app_config_write on public.app_config
  for all to authenticated
  using (public.has_role('owner'))
  with check (public.has_role('owner'));

-- Item 6: one open chat task per conversation, not one per message.
create or replace function public._task_on_chat_message()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_c public.conversations; v_is_staff boolean;
begin
  select * into v_c from public.conversations where id = new.conversation_id;
  v_is_staff := public.is_staff() or exists (
    select 1 from public.staff_members sm
    where sm.profile_id = new.sender_id and sm.is_active);
  if v_c.customer_id = new.sender_id and not v_is_staff then
    -- reuse the open task for this conversation if one exists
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
