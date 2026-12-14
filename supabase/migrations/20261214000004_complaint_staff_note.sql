-- Migration: a complaint the staff can actually answer.
--
-- p_note was accepted by staff_update_complaint and thrown away, so a
-- resolved complaint reached the customer with no explanation. The expert
-- also had no handle_complaints permission, though the employee area shows
-- the complaint queue.

alter table public.complaints
  add column if not exists staff_note text,
  add column if not exists staff_note_at timestamptz;

create or replace function public.staff_update_complaint(
  p_complaint_id uuid, p_status text, p_note text default null
) returns void language plpgsql security definer set search_path = public as $$
declare
  v_note text := nullif(btrim(coalesce(p_note, '')), '');
begin
  if not (public.is_staff() and public.has_permission('handle_complaints')) then
    raise exception 'forbidden';
  end if;
  if p_status not in ('open', 'in_progress', 'resolved') then
    raise exception 'bad_status';
  end if;
  if p_status = 'resolved' and v_note is null then
    raise exception 'note_required';
  end if;
  update public.complaints
     set status = p_status,
         staff_note = coalesce(v_note, staff_note),
         staff_note_at = case when v_note is not null then now()
                              else staff_note_at end,
         resolved_at = case when p_status = 'resolved' then now()
                            else resolved_at end,
         resolved_by = case when p_status = 'resolved' then auth.uid()
                            else resolved_by end
   where id = p_complaint_id;
end;
$$;
revoke all on function public.staff_update_complaint(uuid, text, text)
  from public, anon;
grant execute on function public.staff_update_complaint(uuid, text, text)
  to authenticated;

-- my_complaints: return the staff reply to the customer.
create or replace function public.my_complaints()
returns json
language plpgsql
security definer
set search_path = public
as $$
begin
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', c.id, 'ticket_no', c.ticket_no, 'kind', c.kind,
      'order_number', c.order_number, 'request_id', c.request_id,
      'description', c.description,
      'staff_note', c.staff_note, 'staff_note_at', c.staff_note_at,
      'status',
        case when c.status = 'resolved'
                  and c.resolved_at < now() - interval '3 days'
             then 'closed' else c.status end,
      'created_at', c.created_at, 'resolved_at', c.resolved_at
    ) order by c.created_at desc)
    from public.complaints c where c.customer_id = auth.uid()
  ), '[]'::jsonb);
end;
$$;
revoke all on function public.my_complaints() from public, anon;
grant execute on function public.my_complaints() to authenticated;

-- The employee who owns the customer handles his complaint.
insert into public.role_permissions (role, permission) values
  ('expert', 'handle_complaints')
on conflict do nothing;
