# Changelog

## Unreleased

### Added
- Monorepo scaffold: `apps/customer`, `packages/omran_core`, `packages/omran_ui`, `packages/omran_data`, `supabase/`, `docs/`.
- Dart pub workspaces (native, replaces Melos: melos 8 conflicts with drift_dev on Dart 3.9), Flutter lints, dev/prod Android flavors (`com.woodco.omran` / `.dev`), minSdk 26, targetSdk 36.
- `tools/check.sh` runs analyze/format/test across all workspace members; CI uses it.
- Env templates (`env/*.example.json`, `env/dev.ci.json`), CI workflow (analyze, format, test, debug APK).
- Docs scaffolds: `SCREEN_STATUS.md`, `OPEN_QUESTIONS.md`, `adr/`, `runbooks/`.
- Spec pack copied to `docs/spec/`; UI PDF to `docs/design/` with rendered page images and extracted text.

### Decisions (see docs/adr)
- 001: monorepo layout per architecture prompt.
- 002: plain Riverpod providers instead of `riverpod_generator` (simpler, same result).
- Customer app only for now; staff app deferred but schema/contracts built upfront.
- Logo wordmark and app icon implemented as Flutter widgets (SVG assets not provided).
