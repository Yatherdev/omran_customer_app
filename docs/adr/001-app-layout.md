# ADR 001: Single-app layout, layered lib/

## Context
The architecture prompt proposed a Melos monorepo (`apps/`, `packages/`). The owner asked for a normal single-app structure: everything reachable from one `lib/` folder, organized cleanly, with functional (non-branded) names.

## Decision
One Flutter app at the repo root (the customer app). `lib/` is layered:

```
lib/
  main.dart
  core/          # env, errors, routes, formatters, feature flags
  data/          # models, repositories, Supabase client, local DB, upload queue
  presentation/  # theme + tokens, brand widgets, shared components, features/
```

`supabase/` stays for migrations, Edge Functions and tests. Shared widgets use functional names (`AppButton`, `AppColors`, `CategoryCard`), no brand prefix.

## Alternatives
- Monorepo with shared packages: rejected by owner (too fragmented).
- Feature-first deep nesting: rejected by owner in favor of layers.

## Consequences
- Simple `flutter` commands, no workspace tooling.
- The staff app will be built later; shared code can be extracted then if needed. The DB contract lives in `supabase/`.
