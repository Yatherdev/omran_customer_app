-- ---------------------------------------------------------------------------
-- 20261216000001 — Quote v2, part 1: schema.
--
-- The settled model this migration makes possible:
--   * A quote belongs to ONE unit/room, never to a whole order. A full
--     furnishing order can carry several quotes, one per room, each with its
--     own number and its own stamp.
--   * Each quote item (بند) carries its own pricing method, chosen freely by
--     the employee: per linear metre (qty × price × storeys), per square
--     metre, per unit, a flat amount, or anything else he types. The method is
--     free text; the arithmetic is always qty × unit_price × storeys so the
--     basis can be printed as a human line.
--   * Validity is exactly 7 days from issue (enforced in 20261216000002).
--   * Approving one quote cancels its siblings in the same order; nothing is
--     deleted, everything stays in the سجل with the number it was issued under.
--   * An edit after sending is refused. A revision is a NEW version with its
--     own number.
--
-- Additive and idempotent: safe to re-run.
-- ---------------------------------------------------------------------------

begin;

-- ---------------------------------------------------------------------------
-- 1. quotes: one quote per room, not one per order.
--
-- `request_id` was UNIQUE, which is what forced a whole order into a single
-- quote. Dropping it is the one breaking change in this migration: any code
-- that reads `quotes` by request_id with `.maybeSingle()` must now read a list
-- (see DEVIN_PROMPT.md, step 6).
-- ---------------------------------------------------------------------------
alter table public.quotes drop constraint if exists quotes_request_id_key;

alter table public.quotes
  add column if not exists room_key text not null default '',
  add column if not exists room_name text not null default '',
  add column if not exists request_room_id uuid
    references public.request_rooms (id) on delete set null;

comment on column public.quotes.room_key is
  'Normalised room name used to group quotes of the same room. Employee-typed; never generated automatically.';
comment on column public.quotes.room_name is
  'Room/unit this quote is for, exactly as the employee typed it (e.g. المطبخ). Printed on the document.';
comment on column public.quotes.request_room_id is
  'Optional link to the room row of a full-furnishing request.';

create index if not exists quotes_request_idx on public.quotes (request_id);
create index if not exists quotes_request_room_idx
  on public.quotes (request_id, room_key);

-- ---------------------------------------------------------------------------
-- 2. quote_versions: employee-entered terms + cancellation bookkeeping.
--
-- Everything here is typed by the employee. No defaults that read as policy:
-- null/empty means "the employee has not written it yet", and the document
-- prints a dash.
-- ---------------------------------------------------------------------------
alter table public.quote_versions
  add column if not exists pricing_confidence text,
  add column if not exists execution_period text,
  add column if not exists exclusions_ar text,
  add column if not exists superseded_by uuid
    references public.quote_versions (id) on delete set null,
  add column if not exists cancelled_reason text;

comment on column public.quote_versions.pricing_confidence is
  'confirmed = «تسعير مؤكد», estimate = «تقديري». Employee picks it; null = no badge.';
comment on column public.quote_versions.execution_period is
  'مدة التنفيذ, free text written by the employee (e.g. «٤٥ يوم من تاريخ التعاقد»).';
comment on column public.quote_versions.exclusions_ar is
  '«غير مشمول», free text written by the employee.';
comment on column public.quote_versions.superseded_by is
  'The version whose approval cancelled this one.';

-- Status gains 'cancelled': a sibling cancelled by an approval. It is NOT
-- deleted and it keeps its number, so it still prints from the سجل.
alter table public.quote_versions
  drop constraint if exists quote_versions_status_check;
alter table public.quote_versions
  add constraint quote_versions_status_check
  check (status in ('draft', 'sent', 'accepted', 'rejected',
                    'expired', 'superseded', 'cancelled'));

alter table public.quote_versions
  drop constraint if exists quote_versions_pricing_confidence_check;
alter table public.quote_versions
  add constraint quote_versions_pricing_confidence_check
  check (pricing_confidence is null
         or pricing_confidence in ('confirmed', 'estimate'));

-- ---------------------------------------------------------------------------
-- 3. quote_items: the pricing method, the printed basis, and storeys.
-- ---------------------------------------------------------------------------
alter table public.quote_items
  add column if not exists pricing_method text not null default '',
  add column if not exists basis_line text not null default '',
  add column if not exists storeys int not null default 1;

comment on column public.quote_items.pricing_method is
  'Free text: «بالمتر الطولي», «بالمتر المسطح», «بالوحدة», «مبلغ مباشر», or anything the employee types.';
comment on column public.quote_items.basis_line is
  'The short human line printed under the item name, e.g. «٤٢ متر طولي × ١٢٠٠ × ٢ دور». Employee-editable.';
comment on column public.quote_items.storeys is
  'عدد الأدوار, used only by the per-linear-metre method. Always >= 1.';

alter table public.quote_items
  drop constraint if exists quote_items_storeys_check;
alter table public.quote_items
  add constraint quote_items_storeys_check check (storeys >= 1);

-- A بند is not always a material: labour and counted units are their own kinds.
alter table public.quote_items
  drop constraint if exists quote_items_kind_check;
alter table public.quote_items
  add constraint quote_items_kind_check
  check (kind in ('material', 'accessory', 'finish', 'transport',
                  'installation', 'labour', 'unit', 'other'));

-- ---------------------------------------------------------------------------
-- 4. Helpers: room key, line total, offer number.
-- ---------------------------------------------------------------------------
create or replace function public._room_key(p_name text)
returns text
language sql
immutable
as $$
  select lower(btrim(regexp_replace(coalesce(p_name, ''), '[[:space:]]+', ' ', 'g')));
$$;

comment on function public._room_key(text) is
  'Trim + collapse spaces + lower. Only used to group quotes of the same room.';

-- The one place money arithmetic for a بند happens. qty × unit_price × storeys.
create or replace function public._quote_line_total(
  p_qty numeric,
  p_unit_price numeric,
  p_storeys int
)
returns numeric
language sql
immutable
as $$
  select round(
    coalesce(p_qty, 1)
    * coalesce(p_unit_price, 0)
    * coalesce(nullif(p_storeys, 0), 1),
    2);
$$;

-- Every quote document gets its own number, in the shape the approved sheet
-- prints: year/counter, e.g. «٢٦ / ٠٠١». The counter never reuses a number.
create sequence if not exists public.quote_number_seq start 1;

create or replace function public._next_offer_number()
returns text
language sql
volatile
security definer
set search_path = public
as $$
  select to_char(current_date, 'YY') || '/'
         || lpad(nextval('public.quote_number_seq')::text, 3, '0');
$$;

revoke all on function public._next_offer_number() from public, anon;
grant execute on function public._next_offer_number() to authenticated;

-- ---------------------------------------------------------------------------
-- 5. quote_materials: «الخامات المستخدمة» — written by the employee.
--
-- These are not the request's material choices and not the catalog: they are
-- the three columns the sheet prints (الخامة · الكود · النوع), typed by the
-- employee for this quote. No rows = the block does not print.
-- ---------------------------------------------------------------------------
create table if not exists public.quote_materials (
  id uuid primary key default gen_random_uuid(),
  version_id uuid not null references public.quote_versions (id) on delete cascade,
  name_ar text not null default '',
  code text not null default '',
  kind text not null default '',
  sort int not null default 0,
  created_at timestamptz not null default now()
);

alter table public.quote_materials enable row level security;

comment on column public.quote_materials.kind is
  'النوع, free text (معدن / حجر / خشب / MDF ...). Employee-typed.';

create index if not exists quote_materials_version_idx
  on public.quote_materials (version_id, sort);

drop policy if exists quote_materials_staff on public.quote_materials;
create policy quote_materials_staff on public.quote_materials
  for all to authenticated
  using (public.has_permission('issue_quote'))
  with check (public.has_permission('issue_quote'));

-- The customer reads the materials of a quote he is allowed to see, and only
-- once the quote left the drafts.
drop policy if exists quote_materials_customer on public.quote_materials;
create policy quote_materials_customer on public.quote_materials
  for select to authenticated
  using (exists (
    select 1 from public.quote_versions v
    where v.id = version_id
      and v.status <> 'draft'
      and public.owns_quote_version(v.id)));

-- ---------------------------------------------------------------------------
-- 6. Backfill a number for every offer issued before this migration.
--    Runs BEFORE the freeze guard is created, on purpose.
-- ---------------------------------------------------------------------------
update public.quote_versions v
   set offer_number = public._next_offer_number()
 where v.offer_number is null
   and v.status in ('sent', 'accepted', 'rejected', 'expired', 'superseded');

-- ---------------------------------------------------------------------------
-- 7. Freeze guards.
--
-- A quote that left the employee's hands is a document: its content can never
-- change. Status, customer response and cancellation bookkeeping may still
-- move; the money and the words may not. An edit = a new version with a new
-- number (staff_new_quote_version).
-- ---------------------------------------------------------------------------
create or replace function public.guard_quote_content_freeze()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if old.status <> 'draft' then
    if new.total             is distinct from old.total
       or new.subtotal       is distinct from old.subtotal
       or new.transport      is distinct from old.transport
       or new.installation   is distinct from old.installation
       or new.payment_terms  is distinct from old.payment_terms
       or new.warranty_terms is distinct from old.warranty_terms
       or new.execution_period   is distinct from old.execution_period
       or new.exclusions_ar      is distinct from old.exclusions_ar
       or new.pricing_confidence is distinct from old.pricing_confidence
       or new.valid_until    is distinct from old.valid_until
       or new.offer_number   is distinct from old.offer_number
       or new.issued_at      is distinct from old.issued_at then
      raise exception 'quote_locked';
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists quote_versions_content_freeze on public.quote_versions;
create trigger quote_versions_content_freeze
  before update on public.quote_versions
  for each row execute function public.guard_quote_content_freeze();

create or replace function public.guard_quote_item_freeze()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_version uuid;
  v_status text;
begin
  v_version := case tg_op
                 when 'DELETE' then old.version_id
                 else new.version_id
               end;

  select status into v_status from public.quote_versions where id = v_version;
  if v_status is null then
    raise exception 'version_not_found';
  end if;
  if v_status <> 'draft' then
    raise exception 'quote_locked';
  end if;

  return case tg_op when 'DELETE' then old else new end;
end;
$$;

drop trigger if exists quote_items_freeze on public.quote_items;
create trigger quote_items_freeze
  before insert or update or delete on public.quote_items
  for each row execute function public.guard_quote_item_freeze();

-- ---------------------------------------------------------------------------
-- 8. Config: the VAT note is a sentence, never an amount.
-- ---------------------------------------------------------------------------
insert into public.app_config (key, value)
values ('quote_vat_note_ar', '"الأسعار غير شاملة ضريبة القيمة المضافة (١٤٪) — تُضاف على الفاتورة عند الاعتماد."')
on conflict (key) do nothing;

-- The six lines the approved sheet prints under «الشروط والأحكام». They are
-- the owner's own wording from his approved document, held as data so the
-- document never hardcodes legal text. `do nothing`: an edited value stays.
insert into public.app_config (key, value)
values ('quote_terms_six_ar', '[
  "العرض ساري ٧ أيام من تاريخ الإصدار، ولا يُعتمد بعد انتهاء الصلاحية.",
  "التسعير التقديري يصبح نهائيًا بعد تأكيد المقاسات أو المعاينة النهائية.",
  "الموافقة على عرض واحد تُلغي باقي عروض الطلب فورًا.",
  "العرض لا يُعدَّل بعد الإرسال؛ أي تعديل يُصدر عرضًا جديدًا برقم جديد، ويبقى القديم محفوظًا في سجل الطلب.",
  "الاعتماد يُسجَّل بختم وتاريخ واسم من وافق.",
  "مدة التنفيذ من تاريخ الاعتماد، والمقدم عند التعاقد والباقي على دفعتين."
]'::jsonb)
on conflict (key) do nothing;

-- Validity is fixed at 7 days from issue (staff_send_quote). The seeded legacy
-- default was 14; only that untouched default is corrected here, so a value
-- the owner changed on purpose is left alone.
update public.app_config
   set value = '"7"'
 where key = 'quote_valid_days'
   and value = '"14"';

commit;
