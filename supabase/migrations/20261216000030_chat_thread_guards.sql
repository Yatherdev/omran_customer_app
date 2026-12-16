-- محادثة واحدة لكل طلب + حماية على تعليم التسليم.
--
-- 1) من غير قيد فريد، أي نداءين متزامنين لـensure_request_conversation
--    بيعملوا محادثتين لنفس الطلب، و.maybeSingle() بعدها بيرمي.
-- 2) mark_conversation_delivered كانت SECURITY DEFINER من غير أي فحص ملكية،
--    فأي مستخدم مسجل يقدر يعلّم رسايل محادثة مش بتاعته.

-- 1) تنظيف أي تكرار قديم قبل القيد: بنسيب أقدم محادثة لكل طلب.
with ranked as (
  select id,
         row_number() over (
           partition by request_id, type
           order by created_at, id
         ) as rn
  from public.conversations
  where request_id is not null
)
delete from public.conversations c
using ranked r
where c.id = r.id and r.rn > 1;

create unique index if not exists conversations_request_type_uniq
  on public.conversations (request_id, type)
  where request_id is not null;

-- 2) فتح المحادثة بأمان: لو اتعملت في نفس اللحظة، بنرجع اللي اتوجد.
create or replace function public.ensure_request_conversation(p_request_id uuid)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.requests;
  v_conv uuid;
begin
  select * into v_req from public.requests where id = p_request_id;
  if not found then
    raise exception 'request_not_found';
  end if;
  if v_req.customer_id is distinct from auth.uid()
     and not public.is_staff() then
    raise exception 'not_allowed';
  end if;

  select id into v_conv
  from public.conversations
  where request_id = p_request_id and type = 'request'
  limit 1;

  if v_conv is null then
    begin
      insert into public.conversations
        (type, request_id, customer_id, status)
      values ('request', p_request_id, v_req.customer_id, 'open')
      returning id into v_conv;
    exception when unique_violation then
      select id into v_conv
      from public.conversations
      where request_id = p_request_id and type = 'request'
      limit 1;
    end;
  end if;

  return v_conv;
end;
$$;

grant execute on function public.ensure_request_conversation(uuid) to authenticated;

-- 3) تعليم التسليم: نفس فحص mark_conversation_read بالظبط.
create or replace function public.mark_conversation_delivered(p_conversation_id uuid)
returns void language plpgsql security definer set search_path = public as $$
declare v_c public.conversations;
begin
  select * into v_c from public.conversations where id = p_conversation_id;
  if v_c.id is null then raise exception 'not_found'; end if;
  if v_c.customer_id is distinct from auth.uid() and not public.is_staff() then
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
