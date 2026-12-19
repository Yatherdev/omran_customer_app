-- ---------------------------------------------------------------------------
-- اسم الخبير المسؤول عن الطلب، لصاحب الطلب بس.
--
-- RLS على profiles بتسمح للعميل يقرا بروفايله هو بس (profiles_select_own)،
-- فاستعلام الاسم في قايمة المحادثات كان بيرجع فاضي، والشات بيفضل من غير اسم.
-- الدالة دي security definer وبتتحقق من can_view_request لكل طلب.
-- ---------------------------------------------------------------------------

begin;

create or replace function public.request_expert_names(p_request_ids uuid[])
returns table (request_id uuid, expert_name text)
language sql
security definer
set search_path to 'public'
as $function$
  select r.id,
         nullif(btrim(coalesce(p.full_name, '')), '')
    from public.requests r
    join public.profiles p on p.id = r.assigned_expert_id
   where r.id = any (p_request_ids)
     and public.can_view_request(r.id);
$function$;

revoke execute on function public.request_expert_names(uuid[]) from anon, public;
grant execute on function public.request_expert_names(uuid[]) to authenticated;

commit;
