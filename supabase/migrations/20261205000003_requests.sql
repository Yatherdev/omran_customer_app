-- Customer requests: requests, photos, material choices, status history.
-- Contract: architecture 4.3 item 4, integration contract section 2.
-- Status changes happen ONLY through RPCs/Edge Functions (enforced by trigger).

create type public.request_status as enum (
  'draft', 'submitted', 'in_review', 'awaiting_customer', 'quoted',
  'negotiating', 'verification_requested', 'awaiting_contract',
  'contracted', 'in_production', 'ready_for_delivery', 'delivered',
  'closed', 'cancelled'
);

create table public.requests (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.profiles (id) on delete cascade,
  category_id uuid references public.categories (id),
  facility_id uuid references public.facilities (id),
  status public.request_status not null default 'draft',
  assigned_expert_id uuid references public.profiles (id),
  draft boolean not null default true,
  size_mode text check (size_mode in ('approx', 'exact')),
  width_cm numeric,
  depth_cm numeric,
  height_cm numeric,
  budget_min numeric,
  budget_max numeric,
  area_text text,
  lat double precision,
  lng double precision,
  floor smallint,
  has_elevator boolean,
  notes text,
  submitted_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  created_by uuid references public.profiles (id)
);

create index requests_customer_idx on public.requests (customer_id);
create index requests_status_idx on public.requests (status) where not draft;
create index requests_expert_idx on public.requests (assigned_expert_id);

alter table public.requests enable row level security;

create table public.request_photos (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.requests (id) on delete cascade,
  slot_key text,
  kind text not null default 'reference'
    check (kind in ('reference', 'place', 'expert_request')),
  storage_path text not null,
  thumb_path text,
  note text,
  annotations jsonb not null default '[]'::jsonb,
  sort int not null default 0,
  uploaded_by uuid references public.profiles (id),
  created_at timestamptz not null default now()
);

create index request_photos_request_idx on public.request_photos (request_id);

alter table public.request_photos enable row level security;

create table public.request_material_choices (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.requests (id) on delete cascade,
  request_photo_id uuid references public.request_photos (id) on delete set null,
  manufacturer_id uuid not null references public.manufacturers (id),
  color_id uuid not null references public.material_colors (id),
  note text,
  sample_requested boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.request_material_choices enable row level security;

-- Status history: insert-only, never updated or deleted.
create table public.request_status_history (
  id bigint generated always as identity primary key,
  request_id uuid not null references public.requests (id) on delete cascade,
  from_status public.request_status,
  to_status public.request_status not null,
  changed_by uuid references public.profiles (id),
  reason text,
  created_at timestamptz not null default now()
);

alter table public.request_status_history enable row level security;

-- ---------------------------------------------------------------------------
-- RLS
-- ---------------------------------------------------------------------------
-- Customers: own requests only. Staff visibility per contract section 3.
create policy requests_customer on public.requests
  for all to authenticated
  using (customer_id = auth.uid())
  with check (customer_id = auth.uid());

create policy requests_staff_select on public.requests
  for select to authenticated
  using (
    public.is_staff() and (
      public.has_role('owner')
      or public.has_role('management')
      or public.has_role('customer_service')
      or public.has_role('expert')
    )
  );

-- Experts may update only requests assigned to them; other staff roles
-- update through functions (service role) not direct table writes.
create policy requests_expert_update on public.requests
  for update to authenticated
  using (
    public.has_role('expert') and assigned_expert_id = auth.uid()
  )
  with check (
    public.has_role('expert') and assigned_expert_id = auth.uid()
  );

create policy request_photos_customer on public.request_photos
  for all to authenticated
  using (
    exists (
      select 1 from public.requests r
      where r.id = request_id and r.customer_id = auth.uid()
    )
  )
  with check (
    exists (
      select 1 from public.requests r
      where r.id = request_id and r.customer_id = auth.uid()
    )
  );

create policy request_photos_staff_select on public.request_photos
  for select to authenticated
  using (
    public.is_staff() and exists (
      select 1 from public.requests r
      where r.id = request_id
        and (
          public.has_role('owner')
          or public.has_role('management')
          or public.has_role('customer_service')
          or (public.has_role('expert') and r.assigned_expert_id = auth.uid())
          or (public.has_role('expert') and r.assigned_expert_id is null
              and r.status = 'submitted')
        )
    )
  );

create policy request_photos_staff_insert on public.request_photos
  for insert to authenticated
  with check (
    public.is_staff() and kind = 'expert_request'
    and exists (
      select 1 from public.requests r
      where r.id = request_id
        and (public.has_role('expert') or public.has_role('management')
             or public.has_role('owner'))
    )
  );

create policy request_choices_customer on public.request_material_choices
  for all to authenticated
  using (
    exists (
      select 1 from public.requests r
      where r.id = request_id and r.customer_id = auth.uid()
    )
  )
  with check (
    exists (
      select 1 from public.requests r
      where r.id = request_id and r.customer_id = auth.uid()
    )
  );

create policy request_choices_staff_select on public.request_material_choices
  for select to authenticated
  using (
    public.is_staff() and exists (
      select 1 from public.requests r
      where r.id = request_id
        and (
          public.has_role('owner')
          or public.has_role('management')
          or public.has_role('customer_service')
          or (public.has_role('expert') and r.assigned_expert_id = auth.uid())
          or (public.has_role('expert') and r.assigned_expert_id is null
              and r.status = 'submitted')
        )
    )
  );

create policy request_status_history_select on public.request_status_history
  for select to authenticated
  using (
    exists (
      select 1 from public.requests r
      where r.id = request_id
        and (
          r.customer_id = auth.uid()
          or (public.is_staff() and (
            public.has_role('owner') or public.has_role('management')
            or public.has_role('customer_service')
            or (public.has_role('expert') and r.assigned_expert_id = auth.uid())
          ))
        )
    )
  );

-- request_status_history is append-only: the audit trigger path runs as
-- SECURITY DEFINER (table owner) so no INSERT policy is needed for clients.
-- No update/delete policies exist.

-- ---------------------------------------------------------------------------
-- Status change guard: direct client updates cannot change status.
-- Edge functions (service role, auth.uid() is null) and RPCs that set
-- app.allow_status_change are allowed.
-- ---------------------------------------------------------------------------
create or replace function public.guard_request_status()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.status is distinct from old.status then
    if auth.uid() is not null
       and coalesce(current_setting('app.allow_status_change', true), '') <> 'on' then
      raise exception 'request status changes only through submit-request or staff functions';
    end if;
    -- record history on every status change
    insert into public.request_status_history
      (request_id, from_status, to_status, changed_by, reason)
    values (
      new.id, old.status, new.status,
      auth.uid(),
      nullif(current_setting('app.status_change_reason', true), '')
    );
  end if;
  return new;
end;
$$;

create trigger requests_status_guard
  before update on public.requests
  for each row execute function public.guard_request_status();

-- Helper for RPCs/Edge Functions: mark the transaction as allowed.
create or replace function public.allow_status_change(p_reason text default null)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  perform set_config('app.allow_status_change', 'on', true);
  perform set_config('app.status_change_reason', coalesce(p_reason, ''), true);
end;
$$;

-- Only callable inside SECURITY DEFINER RPCs/Edge Functions, never directly
-- by app users (otherwise a customer could flip statuses themselves).
revoke execute on function public.allow_status_change(text) from public, anon, authenticated;
grant execute on function public.allow_status_change(text) to service_role;

-- is_request_assignee helper (contract 4.1).
create or replace function public.is_request_assignee(p_request_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.requests r
    where r.id = p_request_id and r.assigned_expert_id = auth.uid()
  );
$$;

-- ---------------------------------------------------------------------------
-- Audit triggers + updated_at
-- ---------------------------------------------------------------------------
create trigger requests_audit after insert or update or delete on public.requests
  for each row execute function public.audit_row();
create trigger request_photos_audit after insert or update or delete on public.request_photos
  for each row execute function public.audit_row();
create trigger request_material_choices_audit after insert or update or delete on public.request_material_choices
  for each row execute function public.audit_row();
create trigger request_status_history_audit after insert or update or delete on public.request_status_history
  for each row execute function public.audit_row();

create trigger requests_touch before update on public.requests
  for each row execute function public.touch_updated_at();
create trigger request_material_choices_touch before update on public.request_material_choices
  for each row execute function public.touch_updated_at();
