-- ============================================================================
-- محادثة «كلمنا من غير طلب» + تقييم بالكلام من غير نجوم
--
-- ١) ensure_general_conversation كانت متنادية من التطبيق ومش موجودة في أي
--    ميجريشن (بس revoke/grant في 20261222000014)، فكارت «كلمنا من غير طلب»
--    بيفشل عند كل ضغطة. بنضيف الدالة + قيد فريد يمنع تكرار المحادثة.
--
-- ٢) سياسة deliveries_update_own كانت بتشترط rating is not null، فالعميل اللي
--    بيكتب تعليق من غير نجوم بيترفض الـupdate ويشوف «حصلت مشكلة». بنسمح
--    بتعليق من غير نجوم، وبنفضل نمنع تعديل أي عمود تاني (الترجر بيحرس ده).
-- ============================================================================

-- ١) محادثة عامة واحدة لكل عميل.
create unique index if not exists conversations_general_uniq
  on public.conversations (customer_id)
  where type = 'general';

create or replace function public.ensure_general_conversation()
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_conv uuid;
begin
  if v_uid is null then
    raise exception 'not_authenticated';
  end if;

  select id into v_conv
  from public.conversations
  where customer_id = v_uid and type = 'general'
  limit 1;

  if v_conv is null then
    begin
      insert into public.conversations (type, customer_id, status)
      values ('general', v_uid, 'open')
      returning id into v_conv;
    exception when unique_violation then
      select id into v_conv
      from public.conversations
      where customer_id = v_uid and type = 'general'
      limit 1;
    end;
  end if;

  return v_conv;
end;
$$;

revoke all on function public.ensure_general_conversation() from public, anon;
grant execute on function public.ensure_general_conversation() to authenticated;

-- ٢) التقييم: نجوم، أو تعليق، أو الاتنين.
drop policy if exists deliveries_update_own on public.deliveries;
create policy deliveries_update_own on public.deliveries
  for update to authenticated
  using (customer_id = auth.uid() and rating is null)
  with check (customer_id = auth.uid()
              and (rating is not null or review is not null));
