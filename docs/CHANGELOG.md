# Changelog

## Unreleased

### Added
- Single-app layout (owner request): the customer app lives at the repo root with `lib/` organized as `ui/` (design system), `core/`, `features/`, `data/`; `supabase/` for the backend. The earlier `packages/` split was removed.
- Design system in `lib/ui/`: color/type/spacing tokens, Omran theme, Noto Sans Arabic + Noto Kufi Arabic fonts (bundled, OFL), `OmranWordmark`/`OmranAppIcon` brand widgets, buttons, app bar, card, chips, photo slot, category/factory/color cards, empty/error/skeleton/offline states, bottom nav.
- Widget tests + first golden (`test/goldens/core_components.png`).
- dev/prod Android flavors (`com.woodco.omran` / `.dev`), minSdk 26, targetSdk 36, env templates, CI workflow.
- Docs scaffolds: `SCREEN_STATUS.md`, `OPEN_QUESTIONS.md`, `adr/`, `runbooks/`.
- Spec pack copied to `docs/spec/`; UI PDF to `docs/design/` with rendered page images and extracted text.

### Decisions (see docs/adr)
- 001: single-app layout, feature-first `lib/` (supersedes the monorepo proposal).
- 002: plain Riverpod providers instead of `riverpod_generator` (simpler, same result).
- Logo wordmark and app icon implemented as Flutter widgets (SVG assets not provided).
