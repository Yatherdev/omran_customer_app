-- Orders are no longer assigned to a single employee.
--
-- The assign_request_staff trigger picked the least-loaded active staff member
-- on every submit and wrote assigned_staff_id + assigned_expert_id. submit_request
-- ran a second, different query for the same job. Neither value is read by any
-- filter in the staff app: employee_repository.dart reads every submitted order
-- and uses staff_first_action_at to tell «جديد» from «المنتهى».
--
-- Existing values are left untouched: nothing reads them, so there is no
-- backfill and no cleanup update.
-- NOTE: numbered ...014 in this repo (the phases doc called it ...015;
-- ...010-...012 were already taken). The required_photos_missing check from
-- 20261208000035_submit_request_v2 is preserved; only the expert auto-assign
-- is removed (that IS the distribution being dropped).

drop trigger if exists trg_assign_request_staff on public.requests;
drop function if exists public.assign_request_staff();
drop index if exists public.requests_home_idx;

create or replace function public.submit_request(p_request_id uuid)
returns public.requests
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.requests;
begin
  select * into v_req
  from public.requests
  where id = p_request_id
  for update;

  if not found then
    raise exception 'request_not_found';
  end if;
  if v_req.customer_id is distinct from auth.uid() then
    raise exception 'not_request_owner';
  end if;
  if not (
    (v_req.draft and v_req.status = 'draft')
    or v_req.status = 'rejected'
  ) then
    raise exception 'request_already_submitted';
  end if;
  if v_req.category_id is null then
    raise exception 'category_required';
  end if;

  if exists (
    select 1
    from public.category_photo_slots s
    where s.category_id = v_req.category_id
      and s.required
      and not exists (
        select 1
        from public.request_photos p
        where p.request_id = v_req.id
          and p.slot_key = s.key
      )
  ) then
    raise exception 'required_photos_missing';
  end if;

  perform public.allow_status_change('submit_request');

  update public.requests
  set status = 'submitted',
      draft = false,
      rejection_reason = null,
      submitted_at = now()
  where id = p_request_id
  returning * into v_req;

  -- Request conversation for chat (C10). Idempotent.
  insert into public.conversations (type, request_id, customer_id, status)
  select 'request', v_req.id, v_req.customer_id, 'open'
  where not exists (
    select 1 from public.conversations
    where request_id = v_req.id and type = 'request'
  );

  return v_req;
end;
$$;

grant execute on function public.submit_request(uuid) to authenticated;
