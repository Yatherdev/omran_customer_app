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
