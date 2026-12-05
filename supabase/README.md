# supabase/

Backend for Omran. One project per environment (dev, prod). No local stack on the dev machine (no Docker); migrations are applied to the hosted dev project via Supabase CLI.

- `migrations/` - forward-only SQL, timestamped. Never edit an applied migration.
- `functions/` - Edge Functions (Deno/TypeScript), one folder per function.
- `tests/` - pgTAP RLS and constraint tests.
- `seed/` - dev seed data only.

Setup (owner provides project URL + keys):

```sh
npm i -g supabase
supabase login
supabase link --project-ref <dev-project-ref>
supabase db push
```
