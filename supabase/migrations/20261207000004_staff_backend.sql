-- Stage 2: one connected customer/staff backend.
-- Status machine + staff inbox (tasks) + customer notifications + staff RPCs
-- + realtime. Every role check lives in SQL.

-- ---------------------------------------------------------------------------
-- 0. tasks: add type + payload so it works as the staff inbox.
-- ---------------------------------------------------------------------------
alter table public.tasks
  add column if not exists type text not null default 'general',
  add column if not exists payload jsonb not null default '{}'::jsonb;

create index if not exists tasks_request_idx on public.tasks (request_id);
create index if not exists tasks_status_idx on public.tasks (status)
  where status = 'open';

-- ---------------------------------------------------------------------------
-- 1. Helpers
-- ---------------------------------------------------------------------------
create or replace function public._notify(
  p_user uuid, p_type text, p_payload jsonb
) returns void
language plpgsql security definer set search_path = public as $$
begin
  insert into public.notifications (user_id, type, payload)
  values (p_user, p_type, coalesce(p_payload, '{}'::jsonb));
end;
$$;

create or replace function public._staff_task(
  p_type text, p_title text, p_request_id uuid,
  p_priority text default 'normal', p_hours int default 24
) returns void
language plpgsql security definer set search_path = public as $$
begin
  insert into public.tasks (type, title, request_id, priority, due_at,
                            payload)
  values (p_type, p_title, p_request_id, p_priority,
          now() + make_interval(hours => p_hours),
          jsonb_build_object('request_id', p_request_id));
end;
$$;

create or replace function public._request_customer(p_request_id uuid)
returns uuid language sql stable security definer set search_path = public as $$
  select customer_id from public.requests where id = p_request_id;
$$;

-- ---------------------------------------------------------------------------
-- 2. transition_request_status — the one order status machine (staff only).
-- ---------------------------------------------------------------------------
create or replace function public.transition_request_status(
  p_request_id uuid,
  p_to public.request_status,
  p_reason text default null
) returns public.request_status
language plpgsql security definer set search_path = public as $$
declare
  v_from public.request_status;
  v_allowed boolean;
  v_title text;
  v_body text;
begin
  if not public.is_staff() then
    raise exception 'forbidden';
  end if;

  select status into v_from from public.requests
   where id = p_request_id for update;
  if v_from is null then raise exception 'not_found'; end if;
  if v_from = p_to then return v_from; end if;

  v_allowed := case v_from
    when 'submitted' then p_to in ('in_review','awaiting_customer','cancelled')
    when 'in_review' then p_to in ('awaiting_customer','quoted','cancelled')
    when 'awaiting_customer' then p_to in ('in_review','quoted','cancelled')
    when 'quoted' then p_to in ('negotiating','awaiting_contract','in_review','cancelled')
    when 'negotiating' then p_to in ('quoted','awaiting_contract','cancelled')
    when 'verification_requested' then p_to in ('awaiting_contract','quoted','cancelled')
    when 'awaiting_contract' then p_to in ('contracted','cancelled')
    when 'contracted' then p_to in ('in_production','cancelled')
    when 'in_production' then p_to in ('ready_for_delivery','cancelled')
    when 'ready_for_delivery' then p_to = 'delivered'
    when 'delivered' then p_to = 'closed'
    else false
  end;
  if not v_allowed then
    raise exception 'bad_transition: % -> %', v_from, p_to;
  end if;

  update public.requests set status = p_to, updated_at = now()
   where id = p_request_id;
  insert into public.request_status_history
    (request_id, from_status, to_status, changed_by, reason)
  values (p_request_id, v_from, p_to, auth.uid(), p_reason);

  -- Customer-facing Arabic notification per target status.
  v_title := case p_to
    when 'in_review' then 'طلبك تحت المراجعة'
    when 'awaiting_customer' then 'مطلوب رد منك'
    when 'quoted' then 'عرض سعر جديد'
    when 'negotiating' then 'فريقنا بيتفاوض على التفاصيل'
    when 'awaiting_contract' then 'العقد جاهز للمراجعة'
    when 'contracted' then 'تم توقيع العقد'
    when 'in_production' then 'طلبك بدأ التنفيذ'
    when 'ready_for_delivery' then 'طلبك جاهز للتسليم'
    when 'delivered' then 'تم تسليم طلبك'
    when 'closed' then 'تم إغلاق الطلب'
    when 'cancelled' then 'تم إلغاء الطلب'
    else 'تحديث على طلبك'
  end;
  v_body := case p_to
    when 'ready_for_delivery' then 'تقدر تحجز موعد استلام من صفحة الطلب.'
    when 'delivered' then 'أكد الاستلام وسجّل تقييمك للمنتج.'
    when 'closed' then 'شكراً لتعاملك معنا.'
    else coalesce(p_reason, '')
  end;
  perform public._notify(public._request_customer(p_request_id),
    'request_' || p_to::text,
    jsonb_build_object('request_id', p_request_id,
                       'title_ar', v_title, 'body_ar', v_body,
                       'from_status', v_from::text, 'to_status', p_to::text));

  -- Staff inbox: customer-facing milestones also create a task where useful.
  if p_to = 'delivered' then
    perform public._staff_task('delivery_done',
      'تسليم طلب — تأكيد الإغلاق', p_request_id, 'normal', 48);
  end if;

  return p_to;
end;
$$;
revoke all on function public.transition_request_status(uuid, public.request_status, text) from public, anon;
grant execute on function public.transition_request_status(uuid, public.request_status, text) to authenticated;

-- ---------------------------------------------------------------------------
-- 3. Customer -> staff inbox triggers (tasks).
-- ---------------------------------------------------------------------------
create or replace function public._task_on_request_submitted()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.status = 'submitted' and (tg_op = 'INSERT' or old.status is distinct from 'submitted') then
    perform public._staff_task('new_request', 'طلب جديد من عميل', new.id, 'high', 4);
  end if;
  return new;
end;
$$;
drop trigger if exists trg_task_request_submitted on public.requests;
create trigger trg_task_request_submitted
  after insert or update of status on public.requests
  for each row execute function public._task_on_request_submitted();

create or replace function public._task_on_payment_proof()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_rid uuid;
begin
  select request_id into v_rid from public.order_payments where id = new.payment_id;
  perform public._staff_task('payment_proof', 'إثبات تحويل بانتظار المراجعة', v_rid, 'high', 24);
  return new;
end;
$$;
drop trigger if exists trg_task_payment_proof on public.payment_proofs;
create trigger trg_task_payment_proof
  after insert on public.payment_proofs
  for each row execute function public._task_on_payment_proof();

create or replace function public._task_on_chat_message()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_c public.conversations; v_is_staff boolean;
begin
  select * into v_c from public.conversations where id = new.conversation_id;
  v_is_staff := public.is_staff() or exists (
    select 1 from public.staff_members sm
    where sm.profile_id = new.sender_id and sm.is_active);
  -- sender_id is the writer; for customer messages create/refresh a task.
  if v_c.customer_id = new.sender_id and not v_is_staff then
    perform public._staff_task('chat_message', 'رسالة جديدة من عميل',
      v_c.request_id, 'normal', 12);
    update public.conversations set status = 'waiting_staff',
      updated_at = now() where id = v_c.id;
  elsif v_is_staff then
    update public.conversations set status = 'waiting_customer',
      updated_at = now() where id = v_c.id;
  end if;
  return new;
end;
$$;
drop trigger if exists trg_chat_message_flow on public.messages;
create trigger trg_chat_message_flow
  after insert on public.messages
  for each row execute function public._task_on_chat_message();

create or replace function public._task_on_complaint()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  perform public._staff_task('complaint_opened', 'شكوى جديدة', null, 'high', 12);
  return new;
end;
$$;
drop trigger if exists trg_task_complaint on public.complaints;
create trigger trg_task_complaint
  after insert on public.complaints
  for each row execute function public._task_on_complaint();

create or replace function public._task_on_booking()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  perform public._staff_task('booking_requested', 'طلب حجز موعد', new.request_id, 'normal', 24);
  return new;
end;
$$;
drop trigger if exists trg_task_booking on public.bookings;
create trigger trg_task_booking
  after insert on public.bookings
  for each row execute function public._task_on_booking();

create or replace function public._task_on_contract_signed()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.signed_at is not null and old.signed_at is null then
    perform public._staff_task('contract_signed', 'تم توقيع العقد', new.request_id, 'high', 24);
  end if;
  return new;
end;
$$;
drop trigger if exists trg_task_contract_signed on public.order_contracts;
create trigger trg_task_contract_signed
  after update on public.order_contracts
  for each row execute function public._task_on_contract_signed();

create or replace function public._task_on_delivery_rated()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.rating is not null and (old.rating is null or old.rating is distinct from new.rating) then
    perform public._staff_task('delivery_rated', 'تقييم تسليم جديد', new.request_id, 'low', 72);
  end if;
  return new;
end;
$$;
drop trigger if exists trg_task_delivery_rated on public.deliveries;
create trigger trg_task_delivery_rated
  after insert or update on public.deliveries
  for each row execute function public._task_on_delivery_rated();

create or replace function public._task_on_change_answered()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.state in ('accepted','declined') and old.state = 'pending' then
    perform public._staff_task('change_answered',
      'رد العميل على تغيير مقترح', new.request_id, 'normal', 24);
  end if;
  return new;
end;
$$;
drop trigger if exists trg_task_change_answered on public.order_change_requests;
create trigger trg_task_change_answered
  after update on public.order_change_requests
  for each row execute function public._task_on_change_answered();

-- ---------------------------------------------------------------------------
-- 4. Staff -> customer notification triggers.
-- ---------------------------------------------------------------------------
create or replace function public._notify_quote_sent()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_rid uuid; v_cust uuid;
begin
  if new.status = 'sent' and (tg_op = 'INSERT' or old.status is distinct from 'sent') then
    select q.request_id into v_rid from public.quotes q
     where q.id = (select quote_id from public.quote_versions where id = new.id);
    v_cust := public._request_customer(v_rid);
    perform public._notify(v_cust, 'quote_sent',
      jsonb_build_object('request_id', v_rid, 'version_id', new.id,
        'title_ar', 'عرض سعر جديد',
        'body_ar', 'عرض السعر بتاع طلبك جاهز للمراجعة.'));
  end if;
  return new;
end;
$$;
drop trigger if exists trg_notify_quote_sent on public.quote_versions;
create trigger trg_notify_quote_sent
  after insert or update of status on public.quote_versions
  for each row execute function public._notify_quote_sent();

create or replace function public._notify_contract_issued()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  perform public._notify(public._request_customer(new.request_id), 'contract_issued',
    jsonb_build_object('request_id', new.request_id,
      'title_ar', 'العقد جاهز',
      'body_ar', 'عقد طلبك اتجهز — راجعه ووقّعه من التطبيق.'));
  return new;
end;
$$;
drop trigger if exists trg_notify_contract on public.order_contracts;
create trigger trg_notify_contract
  after insert on public.order_contracts
  for each row execute function public._notify_contract_issued();

create or replace function public._notify_payment_state()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_t text; v_b text;
begin
  if new.state is distinct from old.state then
    v_t := case new.state
      when 'paid' then 'تم استلام دفعتك' when 'rejected' then 'فيه مشكلة في الدفعة'
      else null end;
    if v_t is not null then
      v_b := case new.state
        when 'paid' then 'تم تأكيد الدفعة — شكراً لك.'
        else 'سبب الرفض: ' || coalesce(new.reject_reason, 'غير محدد') end;
      perform public._notify(public._request_customer(new.request_id),
        'payment_' || new.state,
        jsonb_build_object('request_id', new.request_id, 'payment_id', new.id,
          'title_ar', v_t, 'body_ar', v_b));
    end if;
  end if;
  return new;
end;
$$;
drop trigger if exists trg_notify_payment on public.order_payments;
create trigger trg_notify_payment
  after update of state on public.order_payments
  for each row execute function public._notify_payment_state();

create or replace function public._notify_stage_added()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_def text;
begin
  v_def := case new.stage_key
    when 'in_workshop' then 'في الورشة'
    when 'manufacturing' then 'مرحلة التصنيع'
    when 'finishing' then 'مرحلة التشطيب'
    when 'assembly' then 'مرحلة التركيب'
    when 'handover' then 'التسليم'
    else new.stage_key end;
  perform public._notify(public._request_customer(new.request_id), 'stage_added',
    jsonb_build_object('request_id', new.request_id, 'stage_key', new.stage_key,
      'title_ar', 'تحديث الإنتاج',
      'body_ar', v_def || ' — ' || coalesce(new.note_ar, '')));
  return new;
end;
$$;
drop trigger if exists trg_notify_stage on public.order_stages;
create trigger trg_notify_stage
  after insert on public.order_stages
  for each row execute function public._notify_stage_added();

create or replace function public._notify_chat_reply()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_c public.conversations; v_is_staff boolean;
begin
  select * into v_c from public.conversations where id = new.conversation_id;
  v_is_staff := public.is_staff() or exists (
    select 1 from public.staff_members sm
    where sm.profile_id = new.sender_id and sm.is_active);
  if v_is_staff and v_c.customer_id is not null then
    perform public._notify(v_c.customer_id, 'chat_reply',
      jsonb_build_object('conversation_id', v_c.id,
        'request_id', v_c.request_id,
        'title_ar', 'رد جديد من فريقنا',
        'body_ar', left(coalesce(new.body, ''), 120)));
  end if;
  return new;
end;
$$;
drop trigger if exists trg_notify_chat_reply on public.messages;
create trigger trg_notify_chat_reply
  after insert on public.messages
  for each row execute function public._notify_chat_reply();

create or replace function public._notify_complaint_update()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_t text;
begin
  if new.status is distinct from old.status and public.is_staff() then
    v_t := case new.status
      when 'in_progress' then 'شكواك قيد المتابعة'
      when 'resolved' then 'تم حل شكواك'
      when 'closed' then 'تم إغلاق الشكوى'
      else 'تحديث على شكواك' end;
    perform public._notify(new.customer_id, 'complaint_update',
      jsonb_build_object('complaint_id', new.id,
        'title_ar', v_t, 'body_ar', 'تابع التفاصيل من صفحة الشكاوى.'));
  end if;
  return new;
end;
$$;
drop trigger if exists trg_notify_complaint on public.complaints;
create trigger trg_notify_complaint
  after update of status on public.complaints
  for each row execute function public._notify_complaint_update();

-- ---------------------------------------------------------------------------
-- 5. Staff RPCs.
-- ---------------------------------------------------------------------------
-- Assign / reassign the expert on a request.
create or replace function public.staff_assign_expert(
  p_request_id uuid, p_expert_id uuid
) returns void language plpgsql security definer set search_path = public as $$
begin
  if not (public.is_staff() and public.has_permission('manage_staff')) then
    raise exception 'forbidden';
  end if;
  if not exists (select 1 from public.staff_members sm
                 where sm.profile_id = p_expert_id and sm.is_active) then
    raise exception 'not_staff';
  end if;
  update public.requests set assigned_expert_id = p_expert_id,
    updated_at = now() where id = p_request_id;
  perform public._notify(public._request_customer(p_request_id),
    'expert_assigned',
    jsonb_build_object('request_id', p_request_id,
      'title_ar', 'تم تعيين خبير لطلبك',
      'body_ar', 'فريقناعيّن خبير يتابع معاك التفاصيل.'));
end;
$$;
revoke all on function public.staff_assign_expert(uuid, uuid) from public, anon;
grant execute on function public.staff_assign_expert(uuid, uuid) to authenticated;

-- Save a quote draft (create or replace items of a version).
create or replace function public.staff_save_quote(
  p_request_id uuid,
  p_items jsonb,               -- [{kind,title,spec,qty,unit,unit_price}]
  p_valid_until date default null,
  p_payment_terms text default null,
  p_warranty_terms text default null
) returns uuid language plpgsql security definer set search_path = public as $$
declare
  v_quote uuid; v_ver uuid; v_subtotal numeric := 0; v_item jsonb;
  v_i int := 0;
begin
  if not (public.is_staff() and public.has_permission('issue_quote')) then
    raise exception 'forbidden';
  end if;
  select id into v_quote from public.quotes where request_id = p_request_id;
  if v_quote is null then
    insert into public.quotes (request_id) values (p_request_id)
    returning id into v_quote;
  end if;
  -- reuse the latest draft version or create one
  select id into v_ver from public.quote_versions
   where quote_id = v_quote and status = 'draft'
   order by version_no desc limit 1;
  if v_ver is null then
    insert into public.quote_versions
      (quote_id, version_no, status, valid_until, payment_terms, warranty_terms)
    values (v_quote,
      coalesce((select max(version_no) from public.quote_versions
                where quote_id = v_quote), 0) + 1,
      'draft', p_valid_until, p_payment_terms, p_warranty_terms)
    returning id into v_ver;
  else
    update public.quote_versions set valid_until = p_valid_until,
      payment_terms = p_payment_terms, warranty_terms = p_warranty_terms
     where id = v_ver;
    delete from public.quote_items where version_id = v_ver;
  end if;

  for v_item in select * from jsonb_array_elements(p_items) loop
    v_i := v_i + 1;
    insert into public.quote_items
      (version_id, kind, title, spec, qty, unit, unit_price,
       line_total, sort)
    values (v_ver,
      coalesce(v_item->>'kind','other'), v_item->>'title',
      coalesce(v_item->'spec','{}'::jsonb),
      coalesce((v_item->>'qty')::numeric,1), v_item->>'unit',
      coalesce((v_item->>'unit_price')::numeric,0),
      coalesce((v_item->>'qty')::numeric,1) *
        coalesce((v_item->>'unit_price')::numeric,0), v_i);
    v_subtotal := v_subtotal + coalesce((v_item->>'qty')::numeric,1) *
      coalesce((v_item->>'unit_price')::numeric,0);
  end loop;

  update public.quote_versions set subtotal = v_subtotal, total = v_subtotal
   where id = v_ver;
  update public.quotes set current_version_id = v_ver where id = v_quote;
  return v_ver;
end;
$$;
revoke all on function public.staff_save_quote(uuid, jsonb, date, text, text) from public, anon;
grant execute on function public.staff_save_quote(uuid, jsonb, date, text, text) to authenticated;

-- Send a quote version to the customer.
create or replace function public.staff_send_quote(p_version_id uuid)
returns void language plpgsql security definer set search_path = public as $$
declare v_rid uuid;
begin
  if not (public.is_staff() and public.has_permission('issue_quote')) then
    raise exception 'forbidden';
  end if;
  update public.quote_versions set status = 'sent'
   where id = p_version_id and status = 'draft';
  if not found then raise exception 'not_draft'; end if;
  select q.request_id into v_rid from public.quote_versions v
    join public.quotes q on q.id = v.quote_id where v.id = p_version_id;
  -- move the request to quoted when the machine allows it
  begin
    perform public.transition_request_status(v_rid, 'quoted', 'عرض سعر');
  exception when others then null;
  end;
end;
$$;
revoke all on function public.staff_send_quote(uuid) from public, anon;
grant execute on function public.staff_send_quote(uuid) to authenticated;

-- Availability / feasibility check on one quote item (latest row wins).
create or replace function public.staff_set_item_check(
  p_quote_item_id uuid,
  p_kind text,               -- 'availability' | 'feasibility'
  p_status text,
  p_reason text default null
) returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  if p_kind = 'availability' then
    insert into public.availability_checks
      (quote_item_id, status, reason, checked_by)
    values (p_quote_item_id, p_status, p_reason, auth.uid());
    update public.quote_items set availability_status = p_status
     where id = p_quote_item_id;
  elsif p_kind = 'feasibility' then
    insert into public.feasibility_checks
      (quote_item_id, status, reason, checked_by)
    values (p_quote_item_id, p_status, p_reason, auth.uid());
    update public.quote_items set feasibility_status = p_status
     where id = p_quote_item_id;
  else
    raise exception 'bad_kind';
  end if;
end;
$$;
revoke all on function public.staff_set_item_check(uuid, text, text, text) from public, anon;
grant execute on function public.staff_set_item_check(uuid, text, text, text) to authenticated;

-- Confirm / cancel a workshop visit booking.
create or replace function public.staff_confirm_booking(
  p_booking_id uuid, p_confirm boolean
) returns void language plpgsql security definer set search_path = public as $$
declare v_b public.bookings;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  update public.bookings set status = case when p_confirm then 'confirmed' else 'cancelled' end
   where id = p_booking_id returning * into v_b;
  if v_b.id is null then raise exception 'not_found'; end if;
  perform public._notify(v_b.customer_id, 'booking_' || v_b.status,
    jsonb_build_object('booking_id', v_b.id, 'request_id', v_b.request_id,
      'title_ar', case when p_confirm then 'تم تأكيد موعدك' else 'تم إلغاء الموعد' end,
      'body_ar', 'موعد: ' || v_b.scheduled_at::text));
end;
$$;
revoke all on function public.staff_confirm_booking(uuid, boolean) from public, anon;
grant execute on function public.staff_confirm_booking(uuid, boolean) to authenticated;

-- Update a complaint (status only; ticket number stays stable).
create or replace function public.staff_update_complaint(
  p_complaint_id uuid, p_status text
) returns void language plpgsql security definer set search_path = public as $$
begin
  if not (public.is_staff() and public.has_permission('handle_complaints')) then
    raise exception 'forbidden';
  end if;
  if p_status not in ('open','in_progress','resolved','closed') then
    raise exception 'bad_status';
  end if;
  update public.complaints set status = p_status where id = p_complaint_id;
end;
$$;
revoke all on function public.staff_update_complaint(uuid, text) from public, anon;
grant execute on function public.staff_update_complaint(uuid, text) to authenticated;

-- Verify / reject a payment proof (staff).
create or replace function public.staff_review_payment_proof(
  p_proof_id uuid, p_approve boolean, p_reason text default null
) returns void language plpgsql security definer set search_path = public as $$
declare v_p public.payment_proofs; v_pay public.order_payments;
begin
  if not (public.is_staff() and public.has_permission('record_payment')) then
    raise exception 'forbidden';
  end if;
  update public.payment_proofs set state = case when p_approve then 'approved' else 'rejected' end,
    reject_reason = p_reason, reviewed_by = auth.uid(), reviewed_at = now()
   where id = p_proof_id and state = 'under_review'
   returning * into v_p;
  if v_p.id is null then raise exception 'not_under_review'; end if;
  select * into v_pay from public.order_payments where id = v_p.payment_id;
  if p_approve then
    update public.order_payments set state = 'paid', paid_at = now(),
      verified_by = auth.uid() where id = v_pay.id;
  else
    update public.order_payments set state = 'rejected',
      reject_reason = p_reason where id = v_pay.id;
  end if;
end;
$$;
revoke all on function public.staff_review_payment_proof(uuid, boolean, text) from public, anon;
grant execute on function public.staff_review_payment_proof(uuid, boolean, text) to authenticated;

-- Staff inbox: open tasks, newest first.
create or replace function public.staff_list_tasks(
  p_status text default 'open', p_limit int default 100
) returns setof public.tasks language sql stable security definer
set search_path = public as $$
  select * from public.tasks
   where (p_status is null or status = p_status)
   order by case priority when 'high' then 0 when 'normal' then 1 else 2 end,
            created_at desc
   limit least(p_limit, 500);
$$;
revoke all on function public.staff_list_tasks(text, int) from public, anon;
grant execute on function public.staff_list_tasks(text, int) to authenticated;

create or replace function public.staff_close_task(p_task_id uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  update public.tasks set status = 'done', updated_at = now()
   where id = p_task_id and status = 'open';
end;
$$;
revoke all on function public.staff_close_task(uuid) from public, anon;
grant execute on function public.staff_close_task(uuid) to authenticated;

-- App-kind gate: staff apps call this after login; customers get 'customer'.
create or replace function public.my_app_kind()
returns text language sql stable security definer set search_path = public as $$
  select case
    when exists (select 1 from public.staff_members sm
                 where sm.profile_id = auth.uid() and sm.is_active)
      then 'staff'
    when exists (select 1 from public.profiles p where p.id = auth.uid())
      then 'customer'
    else 'none' end;
$$;
revoke all on function public.my_app_kind() from public, anon;
grant execute on function public.my_app_kind() to authenticated;

-- ---------------------------------------------------------------------------
-- 6. Realtime on the shared tables.
-- ---------------------------------------------------------------------------
do $$
declare t text;
begin
  foreach t in array array[
    'requests','messages','conversations','order_payments','order_stages',
    'notifications','tasks','complaints','bookings','deliveries'
  ] loop
    begin
      execute format('alter publication supabase_realtime add table public.%I', t);
    exception when others then null;  -- already member or publication missing
    end;
  end loop;
end $$;
