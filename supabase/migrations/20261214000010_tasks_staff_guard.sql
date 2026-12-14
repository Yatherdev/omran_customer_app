-- staff_list_tasks ran SECURITY DEFINER with no is_staff() check and was
-- granted to authenticated: any signed-in account, including a customer,
-- could read every staff task. Same result shape, one guard added.

create or replace function public.staff_list_tasks(
  p_status text default 'open', p_limit int default 100
) returns setof public.tasks
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not public.is_staff() then
    raise exception 'forbidden';
  end if;
  return query
    select * from public.tasks
     where (p_status is null or status = p_status)
     order by case priority when 'high' then 0
                            when 'normal' then 1
                            else 2 end,
              created_at desc
     limit least(p_limit, 500);
end;
$$;
revoke all on function public.staff_list_tasks(text, int) from public, anon;
grant execute on function public.staff_list_tasks(text, int) to authenticated;
