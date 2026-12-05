# ADR 001: Single-app layout, feature-first lib/

## Context
The architecture prompt proposed a Melos monorepo (`apps/`, `packages/`). The owner reviewed it and asked for a normal single-app structure instead: everything reachable from one `lib/` folder, organized cleanly.

## Decision
One Flutter app at the repo root (the customer app). `lib/` is organized as:

```
lib/
  main.dart
  ui/         # design system: tokens, theme, brand widgets, shared components
  core/       # env, errors, routes, formatters, feature flags
  features/   # one folder per feature (auth, home, request, quotes, ...)
  data/       # repositories, models, Supabase client, local DB, storage queue
```

`supabase/` stays for migrations, Edge Functions and tests. The staff app will be a separate repo/folder later if needed; the DB contract is already fixed.

## Alternatives
- Monorepo with shared packages: rejected by owner (too fragmented).
- Everything flat in lib/: rejected, features would tangle.

## Consequences
- Simple `flutter` commands, no workspace tooling.
- Shared code between the two future apps would need extraction later; the contract (schema/RLS) lives in `supabase/` so this is acceptable for now.
