# Omran Backend Contract

The single source of truth for the customer app (built) and the staff app
(to be built). Both apps talk to the same Supabase project. **No customer-app
logic may need to change for the staff app to work** — everything below is
already in the database.

Authority order: this file describes what exists in
`supabase/migrations/`. If they disagree, the migration wins — fix this file.

---

## 1. Actors & identity

| Actor | `profiles.kind` | `staff_members` row | Roles (`staff_roles.role`) |
|---|---|---|---|
| Customer | `customer` | none | — |
| Staff | `staff` | `is_active = true` | owner, management, expert, customer_service, carpenter, workshop_worker, resources |

- `public.is_staff()` — active staff member (SECURITY DEFINER).
- `public.has_role(role)` / `public.has_permission(permission)` — role/permission checks.
- `public.my_app_kind()` → `'staff' | 'customer' | 'none'`. **Each app must
  call this after login and refuse the other kind** (staff app: require
  `'staff'`; customer app may add the same check later — currently customers
  simply have no staff rows).
- Staff accounts are created **only** by the `create-staff` Edge Function
  (owner JWT required, service role). File:
  `supabase/functions/create-staff/index.ts`. Deploy with
  `supabase functions deploy create-staff`.

Permission seeds live in `20261205000001_base_identity.sql`
(`role_permissions`). Key ones: `issue_quote`, `record_payment`,
`manage_contracts`, `handle_complaints`, `manage_staff`, `view_financials`.

---

## 2. Order status machine

`requests.status` is enum `public.request_status`:

```
draft → submitted → in_review → awaiting_customer → quoted
      → negotiating → verification_requested → awaiting_contract
      → contracted → in_production → ready_for_delivery
      → delivered → closed
                          ↘ cancelled (from most pre-contract states)
```

### `transition_request_status(p_request_id, p_to, p_reason)` → status

- **Caller:** staff only (`is_staff()`).
- **Allowed transitions** (enforced in SQL, anything else raises
  `bad_transition`):

| From | To |
|---|---|
| submitted | in_review, awaiting_customer, cancelled |
| in_review | awaiting_customer, quoted, cancelled |
| awaiting_customer | in_review, quoted, cancelled |
| quoted | negotiating, awaiting_contract, in_review, cancelled |
| negotiating | quoted, awaiting_contract, cancelled |
| verification_requested | awaiting_contract, quoted, cancelled |
| awaiting_contract | contracted, cancelled |
| contracted | in_production, cancelled |
| in_production | ready_for_delivery, cancelled |
| ready_for_delivery | delivered |
| delivered | closed |
| closed / cancelled | terminal |

- Writes `requests.status`, inserts `request_status_history`
  (from/to/changed_by/reason — insert-only), and inserts a **customer
  notification** (`request_<to>`) with Arabic `title_ar`/`body_ar`.
- Customer-initiated transitions use dedicated RPCs instead
  (`submit_request`, `cancel_request`, `quote_respond`, `sign_contract`,
  `submit_order`, `submit_order_review`) — they are not part of this machine.

---

## 3. Staff inbox — `tasks`

`tasks` is the staff work queue. Columns: `type`, `title`, `request_id`,
`priority` (low/normal/high), `status` (open/in_progress/done/cancelled),
`due_at` (SLA), `assignee_id`, `payload`, `created_by`.

**Triggers auto-create tasks** (migration `20261207000004`):

| Event (table) | task.type | priority | SLA |
|---|---|---|---|
| request → `submitted` | `new_request` | high | 4h |
| `payment_proofs` insert | `payment_proof` | high | 24h |
| customer `messages` insert | `chat_message` | normal | 12h |
| `complaints` insert | `complaint_opened` | high | 12h |
| `bookings` insert | `booking_requested` | normal | 24h |
| `order_contracts.signed_at` set | `contract_signed` | high | 24h |
| `deliveries.rating` set | `delivery_rated` | low | 72h |
| `order_change_requests` → accepted/declined | `change_answered` | normal | 24h |
| request → `delivered` | `delivery_done` | normal | 48h |

Staff RPCs: `staff_list_tasks(p_status, p_limit)` → setof tasks;
`staff_close_task(p_task_id)` → done.

---

## 4. Customer notifications — `notifications`

Columns: `user_id`, `type`, `payload` (jsonb with `title_ar`, `body_ar`,
`request_id`/`conversation_id`/`complaint_id`/`booking_id`/`payment_id`),
`read_at`, `created_at`. Customers read own rows only (RLS
`notifications_own`); writes happen **only** inside SECURITY DEFINER
functions/triggers — never direct inserts.

### Automatic notifications (triggers)

| Trigger | notification.type | When |
|---|---|---|
| `quote_versions.status → sent` | `quote_sent` | staff sends quote |
| `order_contracts` insert | `contract_issued` | contract generated |
| `order_payments.state → paid/rejected` | `payment_paid` / `payment_rejected` | payment verified |
| `order_stages` insert | `stage_added` | production stage logged |
| staff `messages` insert | `chat_reply` | agent replies in chat |
| `complaints.status` change (by staff) | `complaint_update` | complaint progresses |

### Via `transition_request_status`

`request_in_review`, `request_awaiting_customer`, `request_quoted`,
`request_negotiating`, `request_awaiting_contract`, `request_contracted`,
`request_in_production`, `request_ready_for_delivery`,
`request_delivered`, `request_closed`, `request_cancelled`.

### Via staff RPCs

`booking_confirmed` / `booking_cancelled` (`staff_confirm_booking`),
`expert_assigned` (`staff_assign_expert`).

FCM push: **stub** — when Firebase exists, one Edge Function reads
`notifications` (and `devices.fcm_token`) and sends. No schema change needed.

> **Status:** dormant. The customer app currently shows no notification UI
> (no inbox, badges, or FCM). Triggers keep writing rows so the feature can
> be enabled later without backend changes. Customers still see every update
> in-app via normal reads + Realtime (§5).

---

## 5. Realtime

`supabase_realtime` publication includes: `requests`, `messages`,
`conversations`, `order_payments`, `order_stages`, `notifications`, `tasks`,
`complaints`, `bookings`, `deliveries`.

Both apps subscribe for live updates; notifications/tasks drive badges.

---

## 6. Staff RPCs (all check `is_staff()` + permission in SQL)

| RPC | Permission | Does |
|---|---|---|
| `transition_request_status` | staff | §2 status machine + history + notify |
| `staff_save_quote(request_id, items jsonb, valid_until, payment_terms, warranty_terms)` → version_id | `issue_quote` | create/rewrite draft quote version + items, recompute totals |
| `staff_send_quote(version_id)` | `issue_quote` | draft → `sent`, notifies customer, moves request → `quoted` |
| `staff_set_item_check(item_id, 'availability'\|'feasibility', status, reason)` | staff | append check history + stamp `quote_items.*_status` |
| `staff_assign_expert(request_id, expert_id)` | `manage_staff` | set `requests.assigned_expert_id` + notify |
| `staff_confirm_booking(booking_id, confirm)` | staff | requested → confirmed/cancelled + notify |
| `staff_update_complaint(complaint_id, status)` | `handle_complaints` | open/in_progress/resolved/closed + notify via trigger |
| `staff_review_payment_proof(proof_id, approve, reason)` | `record_payment` | proof → approved/rejected; payment → paid/rejected |
| `staff_list_tasks(status, limit)` | staff | inbox query |
| `staff_close_task(task_id)` | staff | mark done |

`items` jsonb shape for `staff_save_quote`:
`[{kind, title, spec, qty, unit, unit_price}]` — kind ∈
material/accessory/finish/transport/installation/other.

---

## 7. Data ownership map (who writes → who reads)

| Data | Written by | Read by | Where it surfaces |
|---|---|---|---|
| `requests` + `request_status_history` | customer (`submit_request`), staff (`transition_request_status`) | both | order timeline, detail screen |
| `quotes`/`quote_versions`/`quote_items` | staff (`staff_save_quote`, `staff_send_quote`) | customer (sent only, RLS hides drafts) | quote document `/quote/:versionId` |
| `quote_item_costs` | staff only | **never customer** (RLS) | staff margin view |
| `availability_checks`/`feasibility_checks` | staff (`staff_set_item_check`) | customer via latest status on items | quote doc badges |
| `order_contracts` | staff (`issue_order_contract`), customer (`sign_contract`) | customer | `/order/:id/contract` |
| `order_payments`/`payment_proofs` | system + customer (proof upload), staff (`staff_review_payment_proof`) | both | payment flow screens |
| `order_stages`/`order_stage_photos` | staff (`create_order_stage`, `update_order_stage`) | customer | `/order/:id/production` |
| `order_reviews`/`order_review_notes`/`order_change_requests` | staff (`issue_order_contract` flow), customer (`respond_to_change`, `submit_order_review`) | both | review screen |
| `bookings` | customer (`book_workshop_visit`), staff (`staff_confirm_booking`) | both | visit screens |
| `deliveries` | staff (delivery record), customer (`submitDelivery` rating/signature) | both | `/request/:id/delivery` |
| `complaints` | customer (insert), staff (`staff_update_complaint`) | both | complaint screens |
| `conversations`/`messages` | both | both | chat screens |
| `notifications` | triggers/RPCs only | owner only | notifications screen |
| `tasks` | triggers/RPCs | staff only | staff inbox |
| `app_config` | **owner only** — `has_role('owner')` (migration 06) | authenticated read | payment/contract/bootstrap screens |

---

## 8. Chat rules

Customer + staff share `conversations` / `messages`. All writes go through
RPCs (SECURITY DEFINER) — never direct inserts from clients.

### RPCs

| RPC | Caller | Purpose |
|---|---|---|
| `ensure_request_conversation(p_request_id)` | customer | get-or-create the order conversation |
| `send_chat_message(p_conversation_id, p_body, p_kind, p_media_path, p_client_msg_id, p_internal)` | both | send; **idempotent** on `client_msg_id` (retry-safe); **text only** — `kind` ∈ text/quote_card/minutes/system, any `image`/`file` or non-null `p_media_path` raises `attachments_disabled`; body required; raises `conversation_closed` on a closed conversation; `internal=true` = staff-only note (RLS hides from customer) |
| `mark_conversation_delivered(p_conversation_id)` | recipient | incoming → delivered |
| `mark_conversation_read(p_conversation_id)` | recipient | incoming → read (`read_at` on messages) **and** the caller's own `chat_reply` notifications for that conversation → read |
| `set_conversation_topic(p_conversation_id, p_topic)` | customer | quick-reply topic (payment/change/delivery/complaint/other) |
| `close_conversation(p_conversation_id, p_reason)` | staff | status→closed, `closed_at`, system message |
| `rate_conversation(p_conversation_id, p_rating)` | customer | 1–5, only when closed, once |

### Columns the staff app reuses

`conversations`: `topic`, `status` (open/waiting_customer/waiting_staff/
resolved/closed), `assigned_to`, `sla_due_at`, `rating`, `rated_at`,
`closed_at`, `handled_by`, `handler_name`.
`messages`: `kind`, `body`, `media_path` (chat-media bucket — legacy rows only;
the apps neither send nor display attachments), `internal`, `client_msg_id`,
`delivered_at`, `read_at`, `payload`.

Chat is text-only by Ahmed's decision: no images, no files, no attachments on
either side. `messages_customer_insert` (the direct-insert fallback) allows
`kind='text'` with `media_path is null` in an open conversation only.

### Trigger behaviour (migration 09)

- Customer message → one open `chat_message` task per conversation
  (dedupe via `payload->>'conversation_id'`), status→`waiting_staff`.
- Staff message → status→`waiting_customer` + `chat_reply` notification.
- `kind='system'` and `internal=true` messages change **nothing**.

### Realtime

`messages` + `conversations` are realtime-enabled; typing indicator uses
channel **presence** (no table).

---

## 9. First owner account & staff provisioning

There are no seed users — the database ships empty. To create the first
owner (one-time, run in the Supabase SQL editor as `postgres`):

```sql
-- 1. auth user (password set by you)
insert into auth.users (id, instance_id, aud, role, email,
  encrypted_password, email_confirmed_at, created_at, updated_at,
  raw_user_meta_data, raw_app_meta_data)
values (gen_random_uuid(), '00000000-0000-0000-0000-000000000000',
  'authenticated', 'authenticated', 'owner@yourdomain.com',
  crypt('STRONG_PASSWORD', gen_salt('bf')), now(), now(), now(),
  '{"full_name":"Owner","kind":"staff"}'::jsonb,
  '{"provider":"email","providers":["email"]}'::jsonb)
returning id;  -- copy this uuid

-- 2. profile + staff membership + owner role (replace <UUID>)
insert into public.staff_members (profile_id, is_active)
  values ('<UUID>', true);
insert into public.staff_roles (staff_id, role)
  values ('<UUID>', 'owner');
```

`handle_new_user` creates the profile row automatically on auth signup;
if you inserted via SQL, upsert `public.profiles (id, kind, full_name)`
with `kind = 'staff'`.

**Deploy the staff-provisioning function** (once, needs Supabase CLI login):

```bash
supabase link --project-ref clmrgubicedylcdreqpc
supabase functions deploy create-staff
```

After that, the owner calls `POST /functions/v1/create-staff` with their
JWT to create every other staff account (expert, customer_service, …).
Nobody else can — the function rejects non-owner callers.

## 10. Bootstrap config & app gates

The customer app reads these `app_config` keys at startup (authenticated
select, cached per session):

| key | type | effect when set |
|---|---|---|
| `maintenance_mode` | bool | app shows maintenance screen instead of UI |
| `maintenance_message_ar` | text | message on that screen (Arabic) |
| `min_customer_app_build` | int | builds older than this see "update required" |

`get_public_config()` additionally exposes payment/quote keys to the app:
`payment_vodafone_number`, `payment_instapay_address`,
`payment_workshop_address_ar`, `payment_workshop_hours_ar`,
`payment_deposit_percent`, `payment_proof_hold_hours`,
`payment_visit_slot_minutes`, `quote_terms_ar`,
`payment_support_whatsapp`, `quote_valid_days`. Empty values are handled
in-app (sections hide or show a polite fallback).

## 11. Known gaps for the staff app

- `create-staff` Edge Function must be deployed (`supabase functions deploy`).
- `devices.fcm_token` exists; FCM sender Edge Function pending Firebase project.
- Staff app needs its own screens for: inbox (tasks), request pipeline,
  quote editor, stage logger, payment review, complaint queue, chat console.
- `get_order_*` RPCs are customer-facing; staff equivalents can reuse the
  same tables with `is_staff()` policies (most already allow staff select).

---

## 12. Staff-app additions (migrations 17–22)

Additive only; nothing above changed. Written for the staff app spec.

| Migration | Adds | Screens it unblocks |
|---|---|---|
| `20261207000017_request_warranty_months.sql` | `requests.warranty_months smallint` check in `(6,12,24,36,48,60)`, null until the employee picks it on the quote | E-09…E-11, E-14/15, E-19/20, M-20/23/25/45–48, P-08–P-10 |
| `20261207000018_delivery_unpaid_review.sql` | `deliveries`: `recorded_by`, `outstanding_amount_egp`, `unpaid_authoriser`, `unpaid_reason`, `manager_flag`, `review_requested_at`, `review_requested_by`, `reviewed_by`, `review_notes`, `decided_by`, `decision` (`approved`/`refused`), `decided_at`; check: authoriser+reason required when a balance is unpaid. RPCs: `staff_request_delivery_review(delivery_id, outstanding, authoriser, reason)` (`record_payment`), `staff_review_unpaid_delivery(delivery_id, notes)` (`view_financials`, manager notes only), `staff_decide_unpaid_delivery(delivery_id, decision, reason)` (`record_payment`, employee's final word) | M-45, M-46, P-08, P-09 |
| `20261207000019_order_refunds.sql` | `order_refunds(id, payment_id → order_payments, amount_egp, reason, created_by, created_at)`; RLS: read owner+management, write owner only | M-31 |
| `20261207000020_late_penalty_config.sql` | `app_config.late_penalty_percent_per_week = 1` (insert on conflict do nothing) | M-55, contract terms |
| `20261207000021_request_distribution.sql` | `requests.staff_first_action_at`; `assign_request_staff` trigger (least-loaded active staff, `employee_code` tie-break, sets `assigned_staff_id`+`assigned_expert_id` on insert / draft→submitted); `stamp_staff_first_action` trigger (first staff UPDATE stamps it — the home-list exit); `staff_release_untouched_orders(staff_id)` (`manage_staff`) clears assignee on untouched orders | E-01…E-04 distribution, «المنتهى», M-51/53 deactivate |
| `20261207000022_booking_slots.sql` | `workshop_working_hours(weekday, opens_at, closes_at, slot_minutes, capacity_per_slot)` seeded Sat–Thu 09:00–18:00 / 45min / 2 per slot; `workshop_day_exceptions(day, reason, is_closed, …hours)`; `get_free_booking_slots(date, kind)`; `book_slot(request_id, kind, starts_at)` — advisory-locked, fails when full, visit/measurement only | M-37…M-40, customer visit booking |
| `20261207000023_stage_display_names.sql` | `production_stage_defs.name_ar` (not null) seeded: في الورشة · قيد التصنيع · التشطيب · التجميع · التسليم. Keys unchanged; renames are data updates, never screen changes | P-01…P-07, E-18, M-34…M-36 |

Notes:

- `staff_record_delivery(uuid, signature_path, warranty_months)` is
  unchanged; the unpaid-balance fields are written afterwards through
  `staff_request_delivery_review`.
- `production_stage_defs` gained `name_ar` (migration 23): stage screens
  read display names from the table, never hardcode them.
- `app_config.contract_warranty_months` stays in place, unused by the
  staff flow (per-order `requests.warranty_months` wins).

---

## 13. Staff unit screens (20261216000001 + 20261216000002)

Additive only; nothing above changed. Two files, applied in order:

1. **File A — `20261216000001_staff_unit_screens.sql`** (before the staff unit
   screens ship): new nullable columns `request_photos.room_id`,
   `request_material_choices.room_id`, `quote_items.room_id` (all
   `uuid references request_rooms(id) on delete set null` + indexes), new
   columns `request_rooms.notes_ar` / `request_rooms.staff_note_ar`, a
   data-preserving backfill that links rows only on single-unit orders, and
   three functions:
   - `send_photo_annotations(p_photo_id uuid)` — staff only; stamps
     `sent_at`/`sent_by` on every pin of a photo that has none.
   - `request_photo_annotations(p_request_id uuid)` — the single pin read
     path: staff see every pin of the request, the request's own customer
     sees only pins with `sent_at`, anyone else sees nothing. Returns
     `[{photo_id, annotations: [...]}]`.
   - `get_order_review_v2(p_request_id uuid)` — a verbatim copy of
     `get_order_review` except each photo's `annotations` holds only sent
     pins (`where t.a ? 'sent_at'`). Same keys, same shape.

2. **File B — `20261216000002_hide_photo_annotations_column.sql`** (applied
   only after both apps read pins through the functions above): revokes
   `select` on `request_photos` from `authenticated`/`anon` and re-grants
   every column except `annotations`. App clients can no longer read the
   pins column directly — `request_photo_annotations` or
   `get_order_review_v2` is the only way.

Pins live inside `request_photos.annotations` as jsonb objects
`{id, x, y, text, created_by, created_at, reply?, replied_at?, sent_at?,
sent_by?}`; `x`/`y` are relative 0…1 coordinates. Every new column is
nullable with no default — no existing row is rewritten, and the backfill
touches only orders with exactly one `request_rooms` row.
