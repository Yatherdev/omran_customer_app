-- إغلاق الطلب: الدالة اللي تطبيق الموظفين بينادي عليها + مفتاح الصلاحية.
--
-- المشكلة اللي الميجريشن بتحلها: التطبيق بينادي `staff_close_order` من زرار
-- «اقفل الطلب»، والدالة دي مكانتش موجودة في أي ميجريشن، ومفتاح `close_order`
-- مكانش في role_permissions — يعني الزرار كان ميت مرتين (لا صلاحية ولا دالة).
--
-- القاعدة هي الحكم (نفس اللي الشاشة بتقوله): الإغلاق بعد التسليم بس، والرصيد
-- لازم يبقى صفر، ومفيش شكوى مفتوحة. أي شرط ناقص بيرجع كود خطأ مفهوم.

insert into public.role_permissions (role, permission) values
  ('owner', 'close_order'),
  ('management', 'close_order')
on conflict (role, permission) do nothing;

create or replace function public.staff_close_order(p_request_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.requests;
  v_total numeric := 0;
  v_paid numeric := 0;
  v_balance numeric := 0;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  if not public.has_permission('close_order') then
    raise exception 'forbidden_permission';
  end if;

  select * into v_req from public.requests where id = p_request_id;
  if not found then raise exception 'not_found'; end if;
  if v_req.status = 'closed' then raise exception 'already_closed'; end if;
  if v_req.status <> 'delivered' then raise exception 'not_delivered'; end if;

  -- الإجمالي: العقد لو موجود (هو الملزم)، وإلا العرض المعتمد.
  select coalesce(
           (select oc.total_egp::numeric from public.order_contracts oc
             where oc.request_id = p_request_id),
           (select qv.total
              from public.quotes q
              join public.quote_versions qv on qv.id = q.current_version_id
             where q.request_id = p_request_id),
           0
         )
    into v_total;

  select coalesce(sum(p.amount), 0)
    into v_paid
    from public.payments p
   where p.request_id = p_request_id
     and p.status = 'paid';

  v_balance := v_total - v_paid;
  if v_balance > 0.5 then raise exception 'balance_open'; end if;

  if exists (
    select 1 from public.complaints c
     where c.customer_id = v_req.customer_id
       and c.status in ('open', 'in_progress')
       and (
         c.order_number = v_req.order_number
         or (v_req.order_number is null and c.order_number is null)
       )
  ) then
    raise exception 'complaint_open';
  end if;

  -- الحالة بتتغير من المسار الواحد المسموح (بيسمح delivered → closed).
  perform public._transition_request_status(
    p_request_id, 'closed', 'إغلاق الطلب بعد التسليم');
end;
$$;

revoke all on function public.staff_close_order(uuid) from public, anon;
grant execute on function public.staff_close_order(uuid) to authenticated;
