-- Migration: notifications work in both directions.
--
-- 1. Customers could read their notifications but never mark them read
--    (select-only RLS, no RPC).
-- 2. Nothing ever wrote a notification for a staff member, though the staff
--    app has a notifications screen, and a quote acceptance told nobody.
--
-- NOTE: notifications.id is bigint identity, so p_ids is bigint[] not uuid[].

-- ---------------------------------------------------------------------------
-- 1. mark_notifications_read — own rows only.
-- ---------------------------------------------------------------------------
create or replace function public.mark_notifications_read(p_ids bigint[] default null)
returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  v_n int;
begin
  if auth.uid() is null then raise exception 'forbidden'; end if;
  update public.notifications
     set read_at = now()
   where user_id = auth.uid()
     and read_at is null
     and (p_ids is null or id = any(p_ids));
  get diagnostics v_n = row_count;
  return v_n;
end;
$$;
revoke all on function public.mark_notifications_read(bigint[]) from public, anon;
grant execute on function public.mark_notifications_read(bigint[]) to authenticated;

-- ---------------------------------------------------------------------------
-- 2. Helper: notify the staff member who owns the order.
-- ---------------------------------------------------------------------------
create or replace function public._notify_request_staff(
  p_request_id uuid, p_type text, p_title text, p_body text
) returns void
language plpgsql security definer set search_path = public as $$
declare
  v_staff uuid;
  v_no text;
begin
  select coalesce(r.assigned_staff_id, r.assigned_expert_id), r.order_number
    into v_staff, v_no
    from public.requests r where r.id = p_request_id;
  if v_staff is null then return; end if;
  perform public._notify(v_staff, p_type,
    jsonb_build_object('request_id', p_request_id, 'order_number', v_no,
                       'title_ar', p_title, 'body_ar', p_body));
end;
$$;

-- ---------------------------------------------------------------------------
-- 3. Customer accepted the quote -> task + notification for the employee.
-- ---------------------------------------------------------------------------
create or replace function public._notify_staff_quote_accepted()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_rid uuid;
begin
  if new.status = 'accepted' and coalesce(old.status, '') <> 'accepted' then
    select q.request_id into v_rid from public.quotes q where q.id = new.quote_id;
    if v_rid is null then return new; end if;
    perform public._staff_task('quote_accepted',
      'العميل قبل عرض السعر', v_rid, 'high', 24);
    perform public._notify_request_staff(v_rid, 'quote_accepted',
      'العميل قبل عرض السعر', 'اتأكد من العربون وابعت العقد.');
  end if;
  return new;
end;
$$;
drop trigger if exists trg_notify_staff_quote_accepted on public.quote_versions;
create trigger trg_notify_staff_quote_accepted
  after update of status on public.quote_versions
  for each row execute function public._notify_staff_quote_accepted();

-- ---------------------------------------------------------------------------
-- 4. Customer signed the contract -> notification (the task already exists).
-- ---------------------------------------------------------------------------
create or replace function public._notify_staff_contract_signed()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.signed_at is not null and old.signed_at is null then
    perform public._notify_request_staff(new.request_id,
      'contract_signed_by_customer', 'العميل وقّع العقد',
      'انقل الطلب للتصنيع.');
  end if;
  return new;
end;
$$;
drop trigger if exists trg_notify_staff_contract_signed on public.order_contracts;
create trigger trg_notify_staff_contract_signed
  after update on public.order_contracts
  for each row execute function public._notify_staff_contract_signed();

-- ---------------------------------------------------------------------------
-- 5. Customer uploaded a payment proof -> notification (the task exists).
-- ---------------------------------------------------------------------------
create or replace function public._notify_staff_payment_proof()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_rid uuid;
begin
  select p.request_id into v_rid
    from public.order_payments p where p.id = new.payment_id;
  if v_rid is null then return new; end if;
  perform public._notify_request_staff(v_rid, 'payment_proof_received',
    'إثبات دفع جديد', 'راجع التحويل واعتمده أو ارفضه.');
  return new;
end;
$$;
drop trigger if exists trg_notify_staff_payment_proof on public.payment_proofs;
create trigger trg_notify_staff_payment_proof
  after insert on public.payment_proofs
  for each row execute function public._notify_staff_payment_proof();
