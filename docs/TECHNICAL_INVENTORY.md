# Omran Customer App — Technical Inventory

Read from the code as of commit `HEAD` (post order-journey work). App root: `G:\Depi Project\omran`, Flutter package at repo root (`lib/`), Supabase project with migrations in `supabase/migrations/` (16 files, `20261205000001` → `20261206000016`). Language: Dart/Flutter, Riverpod + GoRouter, Arabic RTL.

---

## 1. Screens and routes

All routes are declared in `lib/presentation/app.dart` (`routerProvider`, ~line 82). Bottom nav has 4 tabs (`lib/presentation/features/home/home_shell.dart`): `/home`, `/requests`, `/chat`, `/account`.

| Route | Screen (file) |
|---|---|
| `/`, `/welcome` | `features/auth/welcome_screen.dart` |
| `/phone` | `features/auth/phone_screen.dart` |
| `/email` | `features/auth/email_screen.dart` |
| `/otp` | `features/auth/otp_screen.dart` |
| `/profile` | `features/auth/profile_screen.dart` |
| `/categories` | `features/request/category_screen.dart` |
| `/request/:id` | `features/requests/detail/request_detail_screen.dart` (tracking screen) |
| `/request/:id/quote-doc` | `features/requests/detail/quote_doc_resolver.dart` (fallback resolver → quote doc) |
| `/request/:id/photos` | `features/request/photo_slots_screen.dart` |
| `/request/:id/factory` | `features/request/factory_screen.dart` |
| `/request/:id/catalog/:makerId` | `features/request/catalog_screen.dart` |
| `/request/:id/color/:colorId` | `features/request/color_detail_screen.dart` |
| `/request/:id/details` | `features/request/details_screen.dart` |
| `/request/:id/summary` | `features/request/summary_screen.dart` |
| `/request/:id/sent` | `features/request/sent_screen.dart` |
| `/request/:id/place-photos` | `features/request/place_photos_screen.dart` |
| `/request/:id/guided-camera` | `features/request/guided_camera_screen.dart` |
| `/request/:id/review` | `features/request/photo_review_screen.dart` |
| `/request/:id/quote` | `features/quote/quote_screen.dart` |
| `/request/:id/quote/availability` | `features/quote/availability_screen.dart` |
| `/request/:id/contract` | `features/contract/contract_screen.dart` (old contract screen) |
| `/request/:id/notes` | `features/expert_notes/expert_notes_screen.dart` |
| `/request/:id/production` | `features/execution/production_screen.dart` |
| `/request/:id/production/photos` | `features/execution/production_screen.dart` (`ProductionPhotosScreen`) |
| `/request/:id/payments` | `features/execution/payments_screen.dart` |
| `/request/:id/book` | `features/execution/booking_screen.dart` |
| `/request/:id/change` | `features/execution/change_request_screen.dart` |
| `/request/:id/delivery` | `features/execution/delivery_screen.dart` |
| `/request/:id/alternatives` | `features/execution/alternatives_screen.dart` |
| `/quote/:versionId` | `features/quote_doc/quote_document_screen.dart` (S1 quote doc + PNG/PDF export) |
| `/pay/:requestId/vodafone` `/pay/:requestId/instapay` | `features/payment_flow/transfer_screen.dart` |
| `/pay/:requestId/proof?payment=` | `features/payment_flow/proof_screens.dart` (`PaymentProofScreen`) |
| `/pay/:requestId/review` | `features/payment_flow/proof_screens.dart` (`ProofReviewScreen`) |
| `/visit/:requestId` `/visit/:requestId/done` | `features/payment_flow/visit_screen.dart`, `visit_confirmed_screen.dart` |
| `/chat/:conversationId` | `features/chat/chat_screen.dart` |
| `/chat` (tab) | `features/chat/conversations_screen.dart` |
| `/account/details` `/account/addresses` `/account/language` | `features/account/account_details_screen.dart`, `addresses_screen.dart`, `language_screen.dart` |
| `/account/favorites` `/account/warranties` `/account/notifications` | `features/account/favorites_screen.dart`, `warranties_screen.dart`, `notifications_screen.dart` |
| `/account/complaint?kind=&request=` | `features/account/complaint_screen.dart` |
| `/account/about` | `features/account/about_legal_screens.dart` |
| `/account/legal/replacement` `/account/legal/terms` `/account/legal/privacy` | same file, `LegalScreen` with hardcoded headings |
| `/order/:id/receipt` | `features/journey/order_receipt_screen.dart` (NEW) |
| `/order/:id/review` | `features/journey/order_review_screen.dart` (NEW) |
| `/order/:id/contract` | `features/journey/order_contract_screen.dart` (NEW) |
| `/order/:id/production` | `features/journey/order_production_screen.dart` (NEW) |

Also: `lib/presentation/component_gallery.dart` (dev gallery, not routed).

---

## 2. Database tables

All in `public` schema, Supabase Postgres. "Customer writes" = allowed by RLS for `customer_id = auth.uid()`; "staff writes" = `public.is_staff()` or role/permission checks; "function only" = no direct customer write policy.

### Identity / staff / config (migration 00001)
- `profiles(id uuid PK→auth.users, kind text CHECK('customer','staff'), full_name, phone, area, email, birth_date, language default 'ar', notification_prefs jsonb)` — auto-created by trigger `handle_new_user` on `auth.users` insert. Customer reads/updates own row only.
- `staff_members(profile_id PK→profiles, employee_code, is_active)`
- `staff_roles(staff_id, role, PK(staff_id,role))` — roles: `owner, management, expert, customer_service, carpenter, workshop_worker`
- `role_permissions(role, permission, PK)` — seeded perms incl. `view_purchase_price`, `view_margin`, `manage_catalog`, `approve_catalog`
- `user_permissions(user_id, permission)`
- `audit_logs`, `app_config(key PK, value jsonb)`, `feature_flags(key PK, value bool)`, `devices(id, profile_id, platform CHECK(android/ios/web), fcm_token unique)`, `facilities(id, name, is_active)`
- `app_config` keys seeded: `min_customer_app_build`, `min_staff_app_build`, `maintenance_mode`, `maintenance_message_ar`, `expected_response_hours`, `payment_instructions_ar` (00001); `workshop_phone` (00010); `payment_vodafone_number`, `payment_instapay_address`, `payment_workshop_address_ar`, `payment_workshop_hours_ar`, `payment_deposit_percent` (`"40"`), `payment_proof_hold_hours`, `payment_visit_slot_minutes`, `quote_terms_ar`, `payment_support_whatsapp`, `quote_valid_days` (00013); `workshop_name_ar`, `workshop_city_ar`, `quote_turnaround_hours`, `contract_warranty_months`, `contract_replacement_days`, `contract_lead_days` (00015). Most values are `"TODO-OWNER: ..."` placeholders in the repo.

### Catalog (migration 00002)
- `categories(id, name_ar, image_path, sort, active)` — 10 seeded Arabic categories.
- `category_photo_slots(id, category_id→categories, key, label_ar, required, max_photos, sort)` — kitchen gets 5 slots, others 1 generic.
- `manufacturers(id, name, kind CHECK(countertop/mdf/veneer/acrylic/other), logo_path, price_tier 1-3, catalog_year, status CHECK(draft/approved/retired))`
- `material_colors(id, manufacturer_id→manufacturers, code, name_ar, swatch_image_path, hex, thickness_mm, sheet_size, finish, texture, tech_specs jsonb, approval_status CHECK(draft/approved/retired/discontinued))` — customers see `approved` only; writes need `manage_catalog`; approval changes need `approve_catalog` (trigger `enforce_color_approval`).
- `material_costs(id, color_id XOR manufacturer_id, unit, purchase_price numeric(12,2), valid_from)` — staff-only via `view_purchase_price`.
- `suppliers(id, name, contact)`, `supplier_materials(supplier_id, color_id, notes)` — staff-only.
- `catalog_imports(id, manufacturer_id, file_path, status CHECK(uploaded/parsed/in_review/approved/failed), stats jsonb, created_by)`, `catalog_import_rows(id, import_id, raw jsonb, mapped jsonb, issue, accepted)` — staff-only.

### Requests (migration 00003 + alters 00007/00010/00015)
- `requests(id, customer_id→profiles, category_id→categories, facility_id→facilities, status request_status, assigned_expert_id→profiles, assigned_staff_id→profiles (added 00015), draft bool, size_mode CHECK(approx/exact), width_cm, depth_cm, height_cm, budget_min, budget_max, area_text, lat, lng, floor smallint, has_elevator bool, notes, work_type text, work_subtype text, rejection_reason text, order_number text (added 00015, unique when set, backfilled `OM-XXXXXX`), submitted_at, created_at, updated_at, created_by)`
- `request_photos(id, request_id→requests, slot_key, kind CHECK(reference/place/expert_request), storage_path, thumb_path, note, annotations jsonb, sort, uploaded_by)`
- `request_material_choices(id, request_id, request_photo_id, manufacturer_id, color_id, note, sample_requested bool)`
- `request_status_history(id bigint identity, request_id, from_status, to_status, changed_by, reason)`

### Quotes / chat / contracts (migration 00008 + alter 00013)
- `quotes(id, request_id unique→requests, current_version_id→quote_versions, created_by)`
- `quote_versions(id, quote_id→quotes, version_no, status CHECK(draft/sent/accepted/rejected/expired/superseded), valid_until date, payment_terms, warranty_terms, subtotal, transport, installation, total numeric, change_reason, change_summary jsonb, customer_response CHECK(accepted/rejected/change_requested), responded_at, offer_number, issued_at, deposit_percent, deposit_egp, balance_egp (last four added 00013))`
- `quote_items(id, version_id→quote_versions, kind CHECK(material/accessory/finish/transport/installation/other), title, spec jsonb, color_id, thickness_mm, qty, unit, unit_price, line_total, availability_status CHECK(7 values), feasibility_status CHECK(6 values), sort)`
- `quote_item_costs` — staff-only cost/margin (never customer-visible).
- `availability_checks(id, quote_item_id, status (same 7), reason, supplier_id, supplier_reply_path, checked_by, checked_at)`
- `feasibility_checks(id, quote_item_id, status (same 6), reason, checked_by, checked_at)`
- `verification_requests(id, quote_version_id, requested_by, status CHECK(pending/in_progress/resolved/cancelled), resolved_at)`
- `conversations(id, type CHECK(general/request/quote/complaint/visit/after_sales), request_id, quote_version_id, customer_id, assigned_to, status CHECK(open/waiting_customer/waiting_staff/resolved/closed), sla_due_at)`
- `messages(id, conversation_id, sender_id, kind CHECK(text/image/file/quote_card/minutes/system), body, media_path, payload jsonb, internal bool)` — `internal` = staff-only notes.
- `conversation_transfers(id, conversation_id, from_staff, to_staff, reason)`
- `contracts(id, quote_version_id unique, status CHECK(draft/sent/approved_electronically/signed_in_person/cancelled), document_path, approval_method CHECK(otp/in_person), approved_at, frozen bool, template_version, created_by)` — frozen rows immutable via trigger `guard_contract_freeze`.
- `tasks(id, facility_id, assignee_id, request_id, title, due_at, status CHECK(open/in_progress/done/cancelled), priority CHECK(low/normal/high), created_by)` — staff queue.
- `notifications(id bigint, user_id→profiles, type text, payload jsonb, read_at)`

### Account area (migration 00010)
- `customer_addresses(id, customer_id, label default 'البيت', city, street, landmark, is_default, sort)` — customer CRUD own.
- `favorites(id, customer_id, item_key, title, image_path, payload jsonb, unique(customer_id,item_key))`
- `warranties(id, customer_id, product_name, order_ref, purchased_at, expires_at)` — customer SELECT only; writes staff/order flow.
- `complaints(id, customer_id, kind, order_number, description, photo_paths jsonb, status CHECK(open/in_progress/resolved/closed), request_id, ticket_no)` — customer inserts `open` only; `ticket_no` auto `TK-XXXXXX` via trigger.

### Execution phase (migration 00011)
- `production_stages(id, request_id, name_ar, status CHECK(pending/active/done/delayed), sort, completed_at, eta, customer_note, delay_reason)`
- `production_photos(id, request_id, stage_id, storage_path, caption, sort)`
- `payments(id, request_id, label, amount numeric(12,2), due_date, status CHECK(paid/due/upcoming/overdue), paid_at, receipt_path, sort)` — contract payment schedule.
- `bookings(id, request_id, customer_id, kind CHECK(workshop_visit/expert_meeting), scheduled_at, status CHECK(requested/confirmed/done/cancelled), note, payment_id, code)` — customer inserts `requested` only.
- `change_requests(id, request_id, customer_id, description, photo_paths jsonb, price_impact, duration_days, status CHECK(pending_quote/quoted/approved/rejected/applied), staff_note)` — customer inserts `pending_quote`.
- `deliveries(id, request_id unique, customer_id, delivered_at, signature_path, rating 1-5, review, warranty_months, warranty_start, warranty_end)` — customer can insert and update only `rating` when null.

### Quotation flow (migrations 00012–00014)
- `order_payments(id, request_id, quote_version_id, kind CHECK(deposit/balance), amount_egp numeric(12,2), method CHECK(vodafone_cash/instapay/cash_at_workshop), deposit_percent, state CHECK(due/under_review/paid/rejected/cancelled), reject_reason, paid_at, verified_by)` — unique(request_id,kind). Written only by RPCs (`submit_order`, `verify_payment_proof`).
- `payment_proofs(id, payment_id→order_payments, storage_path, reference, state CHECK(under_review/approved/rejected), reject_reason, reviewed_by, reviewed_at)`
- `cancel_request` RPC (00012): customer cancels only pre-contract statuses.
- RPCs (00014): `get_quote`, `submit_order`, `submit_payment_proof`, `get_visit_slots`, `book_workshop_visit`, `cancel_workshop_visit`, `verify_payment_proof`, `get_public_config`, `quote_respond`, `contract_approve`, `request_verification`, `reject_request`, `submit_request`, `ensure_request_conversation`, `add_photo_annotation`, `reply_photo_annotation`, `delete_my_account`.

### Order journey (migrations 00015–00016, NEW)
- `production_stage_defs(key PK, position unique)` — 5 seeded: `in_workshop, manufacturing, finishing, assembly, handover`.
- `order_reviews(id, request_id, round, reviewer_id→profiles, reviewed_at)` unique(request_id,round).
- `order_review_notes(id, review_id→order_reviews, position, body_ar)`.
- `order_change_requests(id, request_id, review_id→order_reviews, from_ar, to_ar, saving_egp int, state CHECK(pending/accepted/declined), decided_at, decided_by)` — partial unique: one pending per request.
- `order_stages(id, request_id, stage_key→production_stage_defs, happened_on date, note_ar, created_by)` unique(request_id,stage_key).
- `order_stage_photos(id, stage_id→order_stages, position, storage_path)` — max 6 enforced in `create_order_stage`.
- `order_contracts(id, request_id unique, quote_version_id→quote_versions, contract_number, issued_at, total_egp, deposit_egp, balance_egp int, product_line_ar, lead_days, delivery_date, warranty_months, replacement_days, terms_ar, signed_at, signed_by, signature_name_ar, signature_device, signature_hash)` — frozen-at-issue snapshot.
- Customer RPCs: `get_order_receipt`, `get_order_review`, `get_order_contract`, `get_order_stages`, `get_order_journey`, `respond_to_change`, `sign_contract`.
- Staff RPCs: `submit_order_review`, `issue_order_contract`, `create_order_stage`, `update_order_stage`, `delete_order_stage_photo` (all check `is_staff()`).

---

## 3. Statuses / enums

| Enum | Values | Lives in |
|---|---|---|
| `request_status` (PG enum, 00003; `rejected` added 00006) | draft, submitted, in_review, awaiting_customer, quoted, negotiating, verification_requested, awaiting_contract, contracted, in_production, ready_for_delivery, delivered, closed, cancelled, rejected | `requests.status` |
| Dart `RequestStatus` (`lib/core/enums.dart`) | same 15 values | mirrors DB |
| `AvailabilityStatus` | available_in_catalog, available_in_stock, available_from_supplier, pending_verification, unavailable, discontinued, alternative_suggested | `quote_items.availability_status`, `availability_checks.status` |
| `FeasibilityStatus` | feasible, feasible_with_conditions, requires_technical_review, requires_design_modification, not_feasible_current_capabilities, pending_approval | `quote_items.feasibility_status`, `feasibility_checks.status` |
| `WorkType` (Dart) | counter, upholstery, painting | `requests.work_type` |
| staff `role` | owner, management, expert, customer_service, carpenter, workshop_worker | `staff_roles.role` |
| profile `kind` | customer, staff | `profiles.kind` |
| conversation `type` / `status` | general/request/quote/complaint/visit/after_sales ; open/waiting_customer/waiting_staff/resolved/closed | `conversations` |
| message `kind` | text/image/file/quote_card/minutes/system | `messages.kind` |
| contract `status` | draft/sent/approved_electronically/signed_in_person/cancelled | `contracts.status` |
| order_payment `state` / `kind` / `method` | due/under_review/paid/rejected/cancelled ; deposit/balance ; vodafone_cash/instapay/cash_at_workshop | `order_payments` |
| payment_proof `state` | under_review/approved/rejected | `payment_proofs.state` |
| booking `kind`/`status` | workshop_visit/expert_meeting ; requested/confirmed/done/cancelled | `bookings` |
| change_request `status` (00011) | pending_quote/quoted/approved/rejected/applied | `change_requests` |
| order_change_request `state` | pending/accepted/declined | `order_change_requests` |
| production_stage `status` | pending/active/done/delayed | `production_stages` |
| payment (schedule) `status` | paid/due/upcoming/overdue | `payments` |
| delivery | rating 1–5 check | `deliveries.rating` |
| complaint `status` | open/in_progress/resolved/closed | `complaints` |
| catalog_import `status` | uploaded/parsed/in_review/approved/failed | `catalog_imports` |
| color `approval_status` | draft/approved/retired/discontinued | `material_colors` |
| manufacturer `status` / `kind` | draft/approved/retired ; countertop/mdf/veneer/acrylic/other | `manufacturers` |
| verification_request `status` | pending/in_progress/resolved/cancelled | `verification_requests` |
| task `status`/`priority` | open/in_progress/done/cancelled ; low/normal/high | `tasks` |

Journey timeline (UI-only, `features/requests/detail/journey_timeline.dart`): 5 stages استلام الطلب / مراجعة الفريق / عرض السعر / توقيع العقد / الإنتاج والتسليم derived from `requests.status`.

---

## 4. Permission / role checks

Enforced in SQL (`supabase/migrations`), not in Dart:
- `public.is_staff()` — base staff check (profile kind / staff_members).
- `public.has_role(role)` / `public.has_permission(permission)` — used in RLS policies and RPC guards.
- `public.owns_request(id)`, `public.can_view_request(id)` (customer OR staff with role scoping: owner/management/customer_service see all; expert sees assigned, or unassigned `submitted`), `public.is_request_assignee`, `public.owns_quote_version`.
- RLS highlights: `requests` customer all-own + staff select by role + expert update own-assigned; `request_photos`, `request_material_choices`, `request_status_history` follow request ownership; `material_costs` requires `view_purchase_price`; catalog writes require `manage_catalog`; `material_colors` approval requires `approve_catalog`; `contracts`/`quote_item_costs` staff-only; all journey tables (00015) customer SELECT own-order only, writes staff-only or via definer RPCs; `order-stage-photos` storage insert restricted to `{auth.uid()}/` prefix.
- Client-side guards: `canCancelRequest(status)` in `detail/cancel_button.dart` (pre-contract only), `submit_request`/`cancel_request` RPCs enforce server-side.

---

## 5. Uploads (storage buckets)

All private; clients use `createSignedUrl(path, 3600)` via `catalogRepositoryProvider.signedUrl` / `CatalogRepository`.

| Bucket | Path convention | Written by | Read by |
|---|---|---|---|
| `request-media` (15MB, jpeg/png/webp/heic) | `{request_id}/{file}` | customer (`request_photos` upload in `request_repository.dart`, `account_repository.dart`, `execution_repository.dart`) and staff | `requestPhotosProvider` (detail photos card, receipt first photo via `get_order_receipt`), photo viewer, chat images |
| `payment-proofs` | `{auth_uid}/{request_id}/{uuid}.jpg` | customer (`payment_repository.dart` `submitPaymentProof`) | staff review (`verify_payment_proof`), `ProofReviewScreen` |
| `order-stage-photos` (added 00015) | `{auth_uid}/{order_id}/{stage_key}/{uuid}.jpg` | staff via `create_order_stage` paths | `OrderProductionScreen` stage photo rail (signed URLs) |
| `stage-media`, `contracts`, `receipts`, `quotes`, `catalog-private`, `catalog-media` | declared in 00004/00013 | staff-side flows (not exercised by customer app code) | catalog swatches (`catalog-media` select for all authed) |

Deletes: `request_photos` row delete also removes storage object (`request_repository.dart` ~line 147); `delete_order_stage_photo` removes row + object.

---

## 6. Data flow: staff→customer and customer→staff

**Staff/admin writes → customer reads:**
- Quote: `quote_versions`/`quote_items` rows (staff-side quoting) → `get_quote` RPC → `QuoteDocumentScreen` (`/quote/:versionId`), quote card in detail, `get_order_journey` cost block.
- `order_reviews` + `order_review_notes` + `order_change_requests` (staff `submit_order_review`) → `get_order_review` → `OrderReviewScreen`.
- `order_contracts` (staff `issue_order_contract`) → `get_order_contract` → `OrderContractScreen`; signature written by customer `sign_contract`.
- `order_stages` + `order_stage_photos` (staff `create_order_stage`) → `get_order_stages`/`get_order_journey` → `OrderProductionScreen` + timeline dates.
- `production_stages`/`production_photos` (staff) → `ProductionScreen`, `ProductionPhotosScreen` (execution folder, older parallel system).
- `payments` schedule rows → `PaymentsScreen`; `bookings` (staff confirms) → `BookingScreen`/visit screens; `deliveries` → `DeliveryScreen` (rating/review/warranty dates).
- `conversations`/`messages` (staff replies, `internal` notes hidden) → `ConversationsScreen`/`ChatScreen`; `conversation_transfers` staff-side.
- `warranties` rows (staff/order flow) → `WarrantiesScreen` (read-only for customer).
- `app_config` values (staff-edited) → `get_public_config`, transfer/visit screens, journey screens (turnaround hours, workshop name/city hardcoded fallback in contract screen UI: 'وود للأثاث والتصنيع' literal).
- `request_status_history` (written by `submit_request`, `reject_request`, `sign_contract`, status triggers) → shown in detail/sent screens.
- `notifications` rows (payload jsonb) → `NotificationsScreen`.

**Customer writes → staff reads:**
- `requests` draft + `submit_request` RPC → staff request queue (`requests_staff_select`); photos `request_photos` → staff review.
- `request_material_choices` (manufacturer/color picks, `sample_requested`) → staff.
- `messages` (sender_id=customer) → staff chat.
- `order_payments`/`payment_proofs` via `submit_order`/`submit_payment_proof` → staff `verify_payment_proof`.
- `bookings` insert `requested` → staff confirms slot.
- `change_requests` insert `pending_quote` → staff quotes change.
- `deliveries` insert + rating update → staff.
- `complaints` insert `open` + `photo_paths` → staff.
- `customer_addresses`, `favorites`, `profiles` updates → account area (staff may read profiles).
- `respond_to_change` writes `order_change_requests.state` + `notifications` row → staff sees decision.
- `sign_contract` writes `order_contracts` signature fields + `request_status_history` note → staff.
- `verification_requests` via `request_verification` RPC → staff queue + creates `tasks` row for `assigned_expert_id`.
- `quote_respond` sets `customer_response` on `quote_versions` → staff.

---

## 7. Notifications / messages sent by the app

- `notifications` insert: only in `respond_to_change` (00016) — payload `{request_id, change_id, accepted, title, body}` to the customer. `NotificationsScreen` reads the table; no push/FCM send code found in `lib/` (`devices.fcm_token` table exists but no sender in app).
- `tasks` insert: `request_verification` RPC inserts a task 'مراجعة طلب تأكيد نهائي لعرض سعر' for `assigned_expert_id` (staff queue, not customer-visible).
- In-app messages: `messages` rows via `ChatRepository` (text/image/etc.); `ensure_request_conversation` RPC opens/creates the request conversation.
- `request_status_history.reason` entries are the audit trail ('تم توقيع العقد إلكترونيًا' from `sign_contract`).
- Snackbars/toasts are local UI only (`showAppToast`, `SnackBar`).

---

## 8. Gaps: prompts vs. code

**In prompts/specs but NOT in code:**
- Full ARB localization: spec R5 demands ARB keys; app has no `.arb` files or `gen-l10n` — all UI strings are hardcoded Arabic literals (app is Arabic-only in practice despite `localeProvider` supporting 'en').
- Staff-side UI for journey (section 9 of the journey prompt: 'أضف مرحلة' / 'راجع الطلب' / 'جهّز العقد' forms) — explicitly out of customer app scope; only the RPCs exist. No staff app code in this repo.
- Edge Functions / push notification delivery (FCM tokens stored in `devices`, nothing sends).
- `app_config` TODO-OWNER values still placeholders in DB seeds.
- Quote sheet export uses raster bands (PNG→PDF), not vector text — per earlier spec.
- Old parallel execution screens (`features/execution/*`, `features/contract/contract_screen.dart`, `features/quote/quote_screen.dart`) still routed and reachable from action buttons — they read `production_stages`/`payments`/`deliveries`/`contracts`, a different data model than the new journey tables.

**In code but NOT (clearly) in prompts:**
- `component_gallery.dart` dev screen.
- `request_detail_variants` preview screen was removed earlier; account 'about' legal screens use hardcoded headings.
- `delivery_screen.dart` rating flow writes `deliveries.rating` — customer-facing review exists outside journey spec.
- `complaints.ticket_no` auto-generation, `customer_addresses`, `favorites`, `warranties` account pages.
- `WorkType.painting` + `paintTierLabel` helper.
- `photo annotations` (`add_photo_annotation`, `reply_photo_annotation` RPCs) for expert↔customer markup on photos.
