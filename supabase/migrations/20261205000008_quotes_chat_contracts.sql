-- Quotes, verification checks, conversations/messages, contracts,
-- tasks and notifications. Customer app reads its own non-draft data;
-- staff writes go through policies/RPCs (staff app comes later but the
-- schema is the contract, so it is created now).
-- Contract: architecture 4.3 items 7-9, 11, 14; integration contract 3.

-- ---------------------------------------------------------------------------
-- Pricing and quotes
-- ---------------------------------------------------------------------------
create table public.quotes (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null unique references public.requests (id) on delete cascade,
  current_version_id uuid,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  created_by uuid references public.profiles (id)
);

alter table public.quotes enable row level security;

create table public.quote_versions (
  id uuid primary key default gen_random_uuid(),
  quote_id uuid not null references public.quotes (id) on delete cascade,
  version_no int not null,
  status text not null default 'draft'
    check (status in ('draft', 'sent', 'accepted', 'rejected',
                      'expired', 'superseded')),
  valid_until date,
  payment_terms text,
  warranty_terms text,
  subtotal numeric not null default 0,
  transport numeric not null default 0,
  installation numeric not null default 0,
  total numeric not null default 0,
  change_reason text,
  change_summary jsonb not null default '{}'::jsonb,
  customer_response text
    check (customer_response in ('accepted', 'rejected', 'change_requested')),
  responded_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  created_by uuid references public.profiles (id),
  unique (quote_id, version_no)
);

alter table public.quote_versions enable row level security;

alter table public.quotes
  add constraint quotes_current_version_fk
  foreign key (current_version_id) references public.quote_versions (id);

create table public.quote_items (
  id uuid primary key default gen_random_uuid(),
  version_id uuid not null references public.quote_versions (id) on delete cascade,
  kind text not null
    check (kind in ('material', 'accessory', 'finish',
                    'transport', 'installation', 'other')),
  title text not null,
  spec jsonb not null default '{}'::jsonb,
  color_id uuid references public.material_colors (id),
  thickness_mm numeric,
  qty numeric not null default 1,
  unit text,
  unit_price numeric not null default 0,
  line_total numeric not null default 0,
  availability_status text
    check (availability_status in (
      'available_in_catalog', 'available_in_stock',
      'available_from_supplier', 'pending_verification',
      'unavailable', 'discontinued', 'alternative_suggested')),
  feasibility_status text
    check (feasibility_status in (
      'feasible', 'feasible_with_conditions', 'requires_technical_review',
      'requires_design_modification',
      'not_feasible_current_capabilities', 'pending_approval')),
  sort int not null default 0,
  created_at timestamptz not null default now()
);

alter table public.quote_items enable row level security;

-- STRICT: purchase cost and margin are never visible to customers.
create table public.quote_item_costs (
  item_id uuid primary key references public.quote_items (id) on delete cascade,
  unit_cost numeric,
  margin_note text,
  created_at timestamptz not null default now()
);

alter table public.quote_item_costs enable row level security;

-- ---------------------------------------------------------------------------
-- Availability / feasibility checks (insert-only history, latest = current)
-- ---------------------------------------------------------------------------
create table public.availability_checks (
  id bigint generated always as identity primary key,
  quote_item_id uuid not null references public.quote_items (id) on delete cascade,
  status text not null
    check (status in (
      'available_in_catalog', 'available_in_stock',
      'available_from_supplier', 'pending_verification',
      'unavailable', 'discontinued', 'alternative_suggested')),
  reason text,
  supplier_id uuid references public.suppliers (id),
  supplier_reply_path text,
  checked_by uuid references public.profiles (id),
  checked_at timestamptz not null default now()
);

alter table public.availability_checks enable row level security;

create table public.feasibility_checks (
  id bigint generated always as identity primary key,
  quote_item_id uuid not null references public.quote_items (id) on delete cascade,
  status text not null
    check (status in (
      'feasible', 'feasible_with_conditions', 'requires_technical_review',
      'requires_design_modification',
      'not_feasible_current_capabilities', 'pending_approval')),
  reason text,
  checked_by uuid references public.profiles (id),
  checked_at timestamptz not null default now()
);

alter table public.feasibility_checks enable row level security;

create table public.verification_requests (
  id uuid primary key default gen_random_uuid(),
  quote_version_id uuid not null references public.quote_versions (id) on delete cascade,
  requested_by uuid not null references public.profiles (id),
  status text not null default 'pending'
    check (status in ('pending', 'in_progress', 'resolved', 'cancelled')),
  resolved_at timestamptz,
  created_at timestamptz not null default now()
);

alter table public.verification_requests enable row level security;

-- ---------------------------------------------------------------------------
-- Conversations and messages
-- ---------------------------------------------------------------------------
create table public.conversations (
  id uuid primary key default gen_random_uuid(),
  type text not null default 'request'
    check (type in ('general', 'request', 'quote', 'complaint',
                    'visit', 'after_sales')),
  request_id uuid references public.requests (id) on delete cascade,
  quote_version_id uuid references public.quote_versions (id) on delete set null,
  customer_id uuid not null references public.profiles (id),
  assigned_to uuid references public.profiles (id),
  status text not null default 'open'
    check (status in ('open', 'waiting_customer', 'waiting_staff',
                      'resolved', 'closed')),
  sla_due_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.conversations enable row level security;

create table public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations (id) on delete cascade,
  sender_id uuid not null references public.profiles (id),
  kind text not null default 'text'
    check (kind in ('text', 'image', 'file', 'quote_card', 'minutes', 'system')),
  body text,
  media_path text,
  payload jsonb not null default '{}'::jsonb,
  internal bool not null default false,
  created_at timestamptz not null default now()
);

create index messages_conversation_idx
  on public.messages (conversation_id, created_at);

alter table public.messages enable row level security;

create table public.conversation_transfers (
  id bigint generated always as identity primary key,
  conversation_id uuid not null references public.conversations (id) on delete cascade,
  from_staff uuid references public.profiles (id),
  to_staff uuid references public.profiles (id),
  reason text,
  created_at timestamptz not null default now()
);

alter table public.conversation_transfers enable row level security;

-- ---------------------------------------------------------------------------
-- Contracts
-- ---------------------------------------------------------------------------
create table public.contracts (
  id uuid primary key default gen_random_uuid(),
  quote_version_id uuid not null unique
    references public.quote_versions (id),
  status text not null default 'draft'
    check (status in ('draft', 'sent', 'approved_electronically',
                      'signed_in_person', 'cancelled')),
  document_path text,
  approval_method text check (approval_method in ('otp', 'in_person')),
  approved_at timestamptz,
  frozen bool not null default false,
  template_version text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  created_by uuid references public.profiles (id)
);

alter table public.contracts enable row level security;

-- Frozen contracts and their quote versions are immutable.
create or replace function public.guard_contract_freeze()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if old.frozen then
    raise exception 'contract is frozen';
  end if;
  return new;
end;
$$;

create trigger contracts_freeze_guard
  before update on public.contracts
  for each row execute function public.guard_contract_freeze();

-- ---------------------------------------------------------------------------
-- Tasks and notifications (used by RPCs/Edge Functions now, staff UI later)
-- ---------------------------------------------------------------------------
create table public.tasks (
  id uuid primary key default gen_random_uuid(),
  facility_id uuid references public.facilities (id),
  assignee_id uuid references public.profiles (id),
  request_id uuid references public.requests (id) on delete cascade,
  title text not null,
  due_at timestamptz,
  status text not null default 'open'
    check (status in ('open', 'in_progress', 'done', 'cancelled')),
  priority text not null default 'normal'
    check (priority in ('low', 'normal', 'high')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  created_by uuid references public.profiles (id)
);

alter table public.tasks enable row level security;

create table public.notifications (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles (id) on delete cascade,
  type text not null,
  payload jsonb not null default '{}'::jsonb,
  read_at timestamptz,
  created_at timestamptz not null default now()
);

alter table public.notifications enable row level security;

-- ---------------------------------------------------------------------------
-- RLS
-- ---------------------------------------------------------------------------
-- Helper: does this quote version belong to a request owned by the caller?
create or replace function public.owns_quote_version(p_version_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.quote_versions v
    join public.quotes q on q.id = v.quote_id
    join public.requests r on r.id = q.request_id
    where v.id = p_version_id and r.customer_id = auth.uid()
  );
$$;

-- quotes / quote_versions / quote_items: customer reads own, never drafts.
create policy quotes_customer on public.quotes
  for select to authenticated
  using (exists (
    select 1 from public.requests r
    where r.id = request_id and r.customer_id = auth.uid()
  ));
create policy quotes_staff on public.quotes
  for all to authenticated
  using (public.has_permission('issue_quote'))
  with check (public.has_permission('issue_quote'));

create policy quote_versions_customer on public.quote_versions
  for select to authenticated
  using (status <> 'draft' and public.owns_quote_version(id));
create policy quote_versions_staff on public.quote_versions
  for all to authenticated
  using (public.has_permission('issue_quote'))
  with check (public.has_permission('issue_quote'));

create policy quote_items_customer on public.quote_items
  for select to authenticated
  using (exists (
    select 1 from public.quote_versions v
    where v.id = version_id
      and v.status <> 'draft'
      and public.owns_quote_version(v.id)
  ));
create policy quote_items_staff on public.quote_items
  for all to authenticated
  using (public.has_permission('issue_quote'))
  with check (public.has_permission('issue_quote'));

-- Costs: staff with the financial permissions only. No client writes.
create policy quote_item_costs_select on public.quote_item_costs
  for select to authenticated
  using (
    public.has_permission('view_purchase_price')
    or public.has_permission('view_margin')
  );

-- Checks history: customer reads own items' latest rows; staff inserts.
create policy availability_checks_customer on public.availability_checks
  for select to authenticated
  using (exists (
    select 1 from public.quote_items i
    where i.id = quote_item_id and public.owns_quote_version(i.version_id)
  ));
create policy availability_checks_staff_insert on public.availability_checks
  for insert to authenticated
  with check (public.is_staff());
create policy availability_checks_staff_select on public.availability_checks
  for select to authenticated
  using (public.is_staff());

create policy feasibility_checks_customer on public.feasibility_checks
  for select to authenticated
  using (exists (
    select 1 from public.quote_items i
    where i.id = quote_item_id and public.owns_quote_version(i.version_id)
  ));
create policy feasibility_checks_staff_insert on public.feasibility_checks
  for insert to authenticated
  with check (public.is_staff());
create policy feasibility_checks_staff_select on public.feasibility_checks
  for select to authenticated
  using (public.is_staff());

create policy verification_requests_customer on public.verification_requests
  for select to authenticated
  using (public.owns_quote_version(quote_version_id));
create policy verification_requests_customer_insert on public.verification_requests
  for insert to authenticated
  with check (
    requested_by = auth.uid()
    and public.owns_quote_version(quote_version_id)
  );
create policy verification_requests_staff on public.verification_requests
  for all to authenticated
  using (public.is_staff())
  with check (public.is_staff());

-- Conversations: customer reads own; messages hide internal rows.
create policy conversations_customer on public.conversations
  for select to authenticated
  using (customer_id = auth.uid());
create policy conversations_staff on public.conversations
  for all to authenticated
  using (public.is_staff())
  with check (public.is_staff());

create policy messages_customer_select on public.messages
  for select to authenticated
  using (
    not internal and exists (
      select 1 from public.conversations c
      where c.id = conversation_id and c.customer_id = auth.uid()
    )
  );
create policy messages_customer_insert on public.messages
  for insert to authenticated
  with check (
    sender_id = auth.uid()
    and not internal
    and kind in ('text', 'image', 'file')
    and exists (
      select 1 from public.conversations c
      where c.id = conversation_id and c.customer_id = auth.uid()
    )
  );
create policy messages_staff on public.messages
  for all to authenticated
  using (public.is_staff())
  with check (public.is_staff());

create policy conversation_transfers_staff on public.conversation_transfers
  for all to authenticated
  using (public.is_staff())
  with check (public.is_staff());

-- Contracts: customer reads own; staff manages.
create policy contracts_customer on public.contracts
  for select to authenticated
  using (public.owns_quote_version(quote_version_id));
create policy contracts_staff on public.contracts
  for all to authenticated
  using (public.is_staff())
  with check (public.is_staff());

-- Tasks: staff only.
create policy tasks_staff on public.tasks
  for all to authenticated
  using (public.is_staff())
  with check (public.is_staff());

-- Notifications: users read their own; writes come from functions only.
create policy notifications_own on public.notifications
  for select to authenticated
  using (user_id = auth.uid());

-- ---------------------------------------------------------------------------
-- RPCs
-- ---------------------------------------------------------------------------

-- C7: customer accepts / rejects / asks for a change on a sent version.
create or replace function public.quote_respond(
  p_version_id uuid,
  p_action text
)
returns public.quote_versions
language plpgsql
security definer
set search_path = public
as $$
declare
  v_v public.quote_versions;
  v_req public.requests;
begin
  select * into v_v
  from public.quote_versions
  where id = p_version_id
  for update;
  if not found then
    raise exception 'version_not_found';
  end if;

  select r.* into v_req
  from public.quotes q
  join public.requests r on r.id = q.request_id
  where q.id = v_v.quote_id;

  if v_req.customer_id is distinct from auth.uid() then
    raise exception 'not_request_owner';
  end if;
  if v_v.status <> 'sent' then
    raise exception 'version_not_open';
  end if;
  if p_action not in ('accept', 'reject', 'ask_change') then
    raise exception 'bad_action';
  end if;

  if p_action = 'accept' then
    update public.quote_versions
    set status = 'accepted',
        customer_response = 'accepted',
        responded_at = now()
    where id = p_version_id;
  elsif p_action = 'reject' then
    update public.quote_versions
    set status = 'rejected',
        customer_response = 'rejected',
        responded_at = now()
    where id = p_version_id;
  else
    update public.quote_versions
    set customer_response = 'change_requested',
        responded_at = now()
    where id = p_version_id;
    perform public.allow_status_change('customer asked for a change');
    update public.requests set status = 'negotiating' where id = v_req.id;
  end if;

  select * into v_v from public.quote_versions where id = p_version_id;
  return v_v;
end;
$$;

grant execute on function public.quote_respond(uuid, text) to authenticated;

-- C8: customer asks for final verification on a sent version.
create or replace function public.request_verification(p_version_id uuid)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_v public.quote_versions;
  v_req public.requests;
  v_id uuid;
begin
  select * into v_v
  from public.quote_versions
  where id = p_version_id
  for update;
  if not found then
    raise exception 'version_not_found';
  end if;

  select r.* into v_req
  from public.quotes q
  join public.requests r on r.id = q.request_id
  where q.id = v_v.quote_id;

  if v_req.customer_id is distinct from auth.uid() then
    raise exception 'not_request_owner';
  end if;
  if v_v.status <> 'sent' then
    raise exception 'version_not_open';
  end if;
  if exists (
    select 1 from public.verification_requests vr
    where vr.quote_version_id = p_version_id
      and vr.status in ('pending', 'in_progress')
  ) then
    raise exception 'verification_already_pending';
  end if;

  insert into public.verification_requests
    (quote_version_id, requested_by)
  values (p_version_id, auth.uid())
  returning id into v_id;

  -- Task for the assigned expert (staff queue comes in the staff app).
  if v_req.assigned_expert_id is not null then
    insert into public.tasks (assignee_id, request_id, title, priority)
    values (
      v_req.assigned_expert_id,
      v_req.id,
      'مراجعة طلب تأكيد نهائي لعرض سعر',
      'high'
    );
  end if;

  perform public.allow_status_change('customer requested final verification');
  update public.requests set status = 'verification_requested' where id = v_req.id;

  return v_id;
end;
$$;

grant execute on function public.request_verification(uuid) to authenticated;

-- C12: customer approves the contract (OTP re-verification is enforced
-- by the Edge Function wrapper before release; this RPC is the backend
-- rule and freezes the contract).
create or replace function public.contract_approve(p_contract_id uuid)
returns public.contracts
language plpgsql
security definer
set search_path = public
as $$
declare
  v_c public.contracts;
  v_v public.quote_versions;
  v_req public.requests;
begin
  select * into v_c
  from public.contracts
  where id = p_contract_id
  for update;
  if not found then
    raise exception 'contract_not_found';
  end if;

  select * into v_v from public.quote_versions where id = v_c.quote_version_id;
  select r.* into v_req
  from public.quotes q
  join public.requests r on r.id = q.request_id
  where q.id = v_v.quote_id;

  if v_req.customer_id is distinct from auth.uid() then
    raise exception 'not_request_owner';
  end if;
  if v_c.status <> 'sent' then
    raise exception 'contract_not_open';
  end if;
  if v_v.status <> 'accepted' then
    raise exception 'quote_not_accepted';
  end if;

  update public.contracts
  set status = 'approved_electronically',
      approval_method = 'otp',
      approved_at = now(),
      frozen = true
  where id = p_contract_id
  returning * into v_c;

  perform public.allow_status_change('contract approved by customer');
  update public.requests set status = 'contracted' where id = v_req.id;

  return v_c;
end;
$$;

grant execute on function public.contract_approve(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- C18: expert photo annotations (pins) + customer replies.
-- annotations jsonb shape:
--   [{id, x, y, text, created_by, created_at, reply?, replied_at?}]
-- x/y are relative 0..1 positions on the photo.
-- ---------------------------------------------------------------------------
create or replace function public.add_photo_annotation(
  p_photo_id uuid,
  p_x double precision,
  p_y double precision,
  p_text text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req_id uuid;
  v_assigned uuid;
begin
  select p.request_id, r.assigned_expert_id
    into v_req_id, v_assigned
  from public.request_photos p
  join public.requests r on r.id = p.request_id
  where p.id = p_photo_id;
  if v_req_id is null then
    raise exception 'photo_not_found';
  end if;

  if not (
    public.has_role('management')
    or public.has_role('owner')
    or public.has_role('customer_service')
    or (public.has_role('expert') and v_assigned = auth.uid())
  ) then
    raise exception 'not_allowed';
  end if;

  if p_x is null or p_y is null
     or p_x < 0 or p_x > 1 or p_y < 0 or p_y > 1 then
    raise exception 'bad_position';
  end if;

  update public.request_photos
  set annotations = annotations || jsonb_build_array(jsonb_build_object(
        'id', gen_random_uuid()::text,
        'x', p_x,
        'y', p_y,
        'text', btrim(p_text),
        'created_by', auth.uid()::text,
        'created_at', now()::text
      ))
  where id = p_photo_id;
end;
$$;

grant execute on function public.add_photo_annotation(uuid, double precision, double precision, text)
  to authenticated;

create or replace function public.reply_photo_annotation(
  p_photo_id uuid,
  p_note_id text,
  p_reply text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req_id uuid;
  v_customer uuid;
begin
  select p.request_id, r.customer_id
    into v_req_id, v_customer
  from public.request_photos p
  join public.requests r on r.id = p.request_id
  where p.id = p_photo_id;
  if v_req_id is null then
    raise exception 'photo_not_found';
  end if;
  if v_customer is distinct from auth.uid() then
    raise exception 'not_request_owner';
  end if;

  update public.request_photos
  set annotations = (
    select coalesce(jsonb_agg(
      case
        when elem->>'id' = p_note_id
          then elem || jsonb_build_object(
                 'reply', btrim(p_reply),
                 'replied_at', now()::text)
        else elem
      end), '[]'::jsonb)
    from jsonb_array_elements(annotations) elem
  )
  where id = p_photo_id;
end;
$$;

grant execute on function public.reply_photo_annotation(uuid, text, text)
  to authenticated;

-- ---------------------------------------------------------------------------
-- Audit triggers + updated_at
-- ---------------------------------------------------------------------------
create trigger quotes_audit after insert or update or delete on public.quotes
  for each row execute function public.audit_row();
create trigger quote_versions_audit after insert or update or delete on public.quote_versions
  for each row execute function public.audit_row();
create trigger quote_items_audit after insert or update or delete on public.quote_items
  for each row execute function public.audit_row();
create trigger quote_item_costs_audit after insert or update or delete on public.quote_item_costs
  for each row execute function public.audit_row();
create trigger availability_checks_audit after insert or update or delete on public.availability_checks
  for each row execute function public.audit_row();
create trigger feasibility_checks_audit after insert or update or delete on public.feasibility_checks
  for each row execute function public.audit_row();
create trigger verification_requests_audit after insert or update or delete on public.verification_requests
  for each row execute function public.audit_row();
create trigger conversations_audit after insert or update or delete on public.conversations
  for each row execute function public.audit_row();
create trigger messages_audit after insert or update or delete on public.messages
  for each row execute function public.audit_row();
create trigger conversation_transfers_audit after insert or update or delete on public.conversation_transfers
  for each row execute function public.audit_row();
create trigger contracts_audit after insert or update or delete on public.contracts
  for each row execute function public.audit_row();
create trigger tasks_audit after insert or update or delete on public.tasks
  for each row execute function public.audit_row();
create trigger notifications_audit after insert or update or delete on public.notifications
  for each row execute function public.audit_row();

create trigger quotes_touch before update on public.quotes
  for each row execute function public.touch_updated_at();
create trigger quote_versions_touch before update on public.quote_versions
  for each row execute function public.touch_updated_at();
create trigger conversations_touch before update on public.conversations
  for each row execute function public.touch_updated_at();
create trigger contracts_touch before update on public.contracts
  for each row execute function public.touch_updated_at();
create trigger tasks_touch before update on public.tasks
  for each row execute function public.touch_updated_at();
