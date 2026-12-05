# supabase/

Backend for Omran. One project per environment (dev, prod). No local stack on the dev machine (no Docker); migrations are applied to the hosted dev project via Supabase CLI.

- `migrations/` - forward-only SQL, timestamped. Never edit an applied migration.
- `functions/` - Edge Functions (Deno/TypeScript), one folder per function.
- `tests/` - pgTAP RLS and constraint tests.
- `seed/` - dev seed data only.

Dev project: clmrgubicedylcdreqpc (eu-west-1). App keys live in `env/dev.json` (gitignored).

Apply migrations (no Docker needed):

```sh
export SUPABASE_DB_PASSWORD=...   # owner keeps this
python tools/db.py supabase/migrations/<file>.sql
```

`tools/db.py` connects through the transaction pooler. Never commit the DB password.
