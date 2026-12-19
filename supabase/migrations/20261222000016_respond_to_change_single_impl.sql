-- ---------------------------------------------------------------------------
-- respond_to_change: تنفيذ واحد بدل اتنين.
--
-- كان فيه نسختين: (p_change_id, p_accept) القديمة، و
-- (p_change_id, p_accept, p_note) اللي تطبيق العميل بيناديها. الاتنين كانوا
-- بينفذوا نفس الحالة بأنفسهم، فأي إصلاح لازم يتعمل مرتين.
--
-- مفيش أي دالة تانية في القاعدة بتنادي أي نسخة، وتطبيق العميل بينادي
-- النسخة التلاتية. النسخة القديمة اتسابت كـwrapper بس (سطر واحد) عشان أي
-- نداء قديم ما يتكسرش، والتنفيذ بقى في مكان واحد.
-- ---------------------------------------------------------------------------

begin;

create or replace function public.respond_to_change(
  p_change_id uuid,
  p_accept boolean
) returns json
language sql
security definer
set search_path to 'public'
as $function$
  select public.respond_to_change(p_change_id, p_accept, null::text);
$function$;

revoke execute on function public.respond_to_change(uuid, boolean) from anon, public;
grant execute on function public.respond_to_change(uuid, boolean) to authenticated;

commit;
