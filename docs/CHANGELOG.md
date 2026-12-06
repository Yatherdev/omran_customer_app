# Changelog

## Unreleased

### Added
- Single-app layout (owner request): the customer app lives at the repo root. `lib/` is layered as `core/` (env, errors, routes, formatters), `data/` (models, repositories, Supabase, local DB), `presentation/` (theme, brand widgets, shared components, features). `supabase/` for the backend. The earlier `packages/` split was removed.
- Design system in `lib/presentation/`: color/type/spacing tokens (`AppColors`, `AppText`, `AppSpacing`, `AppRadius`), `buildAppTheme()`, Noto Sans Arabic + Noto Kufi Arabic fonts (bundled, OFL), `Wordmark`/`AppIcon` brand widgets, `AppButton`, `AppCard`, `AppChip`, `PhotoSlot`, `CategoryCard`/`FactoryCard`/`ColorSwatchTile`, empty/error/skeleton/offline states, `AppBottomNav`.
- Widget tests + first golden (`test/goldens/core_components.png`).
- dev/prod Android flavors (`com.woodco.omran` / `.dev`), minSdk 26, targetSdk 36, env templates, CI workflow.
- Docs scaffolds: `SCREEN_STATUS.md`, `OPEN_QUESTIONS.md`, `adr/`, `runbooks/`.
- Spec pack copied to `docs/spec/`; UI PDF to `docs/design/` with rendered page images and extracted text.

### Added (backend)
- `supabase/migrations/20261205000001_base_identity.sql`: profiles, staff_members, staff_roles, role_permissions, user_permissions, `has_permission`/`is_staff`/`has_role` helpers, append-only `audit_logs` + `audit_row()` trigger, `app_config`, `feature_flags`, `devices`, `facilities`. RLS on all tables; pgTAP skeleton in `supabase/tests/0001_base.sql` (runs once a dev project exists).

### Decisions (see docs/adr)
- 001: single-app layout, layered `lib/` = core/data/presentation (supersedes the monorepo proposal).
- 002: plain Riverpod providers instead of `riverpod_generator` (simpler, same result).
- Logo wordmark and app icon implemented as Flutter widgets (SVG assets not provided).
- `supabase/migrations/20261205000002_catalog.sql`: categories (10 seeded), category_photo_slots (kitchen=5), manufacturers, material_colors (approve_catalog guard), material_costs (STRICT view), suppliers, catalog_imports(+rows). Applied to dev project.
- `supabase/migrations/20261205000003_requests.sql`: requests, request_photos, request_material_choices, request_status_history (append-only via trigger). Status changes blocked for direct client writes; `guard_request_status` + `allow_status_change` (revoked from clients).
- Auth flow: `core/env.dart` (dart-define config), `data/auth_repository.dart`, router with auth redirect, C1 welcome, C2 phone+OTP+profile screens, home shell with bottom nav.

### Added (UI/perf + execution phase)
- C3 home rebuilt per PDF p15: greeting, current-request card, «اطلب بالقسم» shortcuts, gradient «اعرف التكلفة» brand card with light wordmark.
- C4 categories as rectangular row cards (thumbnail + name + chevron) with 5-step progress bar and signed catalog images.
- حسابي hub: membership-style gradient profile card with growth-ring motif; refined group labels/rows; AccountCard border+shadow.
- Typography fix: all hardcoded TextStyle replaced with AppText tokens (bundled Noto fonts everywhere).
- Perf: shared AppImage (CachedNetworkImage) replaces Image.network across photo/catalog surfaces; address sheet scrollable under keyboard.
- Migration 0011 (pending apply): production_stages, production_photos, payments, bookings, change_requests, deliveries, complaints.request_id + TK- ticket numbers.
- New screens: C14 production tracking, C20 stage photos, C13 payments, C11 booking, C21 change request, C15 delivery/rating/warranty, C22 material alternatives, C23 order-linked complaint.
- Request detail gains status-gated actions for the execution phase.

### Added (owner feedback round)
- `supabase/migrations/20261205000006_request_rejected_status.sql`: `rejected` added to `request_status`.
- `supabase/migrations/20261205000007_work_type_slots_reject.sql`: `requests.work_type`/`work_subtype`/`rejection_reason`, `category_photo_slots.hint_ar`, per-category component slots (only one required photo slot each; custom design uses an inspiration slot), `manufacturers.kind` gains `fabric`, `reject_request` RPC for staff, `submit_request` allows resubmission from `rejected` and requires a work type.
- C24: work-type picker (counter/upholstery/painting) with free-text paint subtype; painting skips C25-C27; slot hints shown per category.
- C25: `fabric` (قماش) kind filter. C26/C27: explicit "التالي: التفاصيل" next-step buttons.
- C28: work type row, material-choice delete, materials section hidden for painting.
- C19 `طلباتي` (current/drafts/completed tabs) + request detail screen with expert rejection reason and resubmit.
- C4 title changed to «اعملها بكام؟» per owner (overrides the retired-line rule; flagged for owner confirmation).

### Added (B7-B9 quotes/chat/contract)
- `supabase/migrations/20261205000008_quotes_chat_contracts.sql`: quotes/quote_versions/quote_items + `quote_item_costs` (STRICT - staff-only cost/margin), insert-only `availability_checks`/`feasibility_checks`, `verification_requests`, conversations/messages (internal notes hidden from customers by RLS), contracts with frozen flag, tasks, notifications, `quote_respond`/`request_verification`/`contract_approve`/`reply_photo_annotation` RPCs. Customer reads only non-draft versions of own quotes.
- `supabase/migrations/20261205000009_chat_entry.sql`: `ensure_request_conversation` RPC.
- `data/quote_repository.dart`, `data/chat_repository.dart`; models for QuoteVersion/QuoteItem/Contract/Conversation/ChatMessage/PhotoAnnotation.
- Screens: C7 quote (accept/reject/ask change), C8 availability request, C12 contract, C18 expert notes (numbered pins + reply), C10 conversations tab + chat screen; request-detail action buttons wired to all of them.
