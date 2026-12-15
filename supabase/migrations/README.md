# Migrations

Apply files in filename order against the dev project:

```bash
python tools/db.py supabase/migrations/XXXX_name.sql
```

## Known issue: duplicate version 20261208000036

`20261208000036_retire_no_kitchen_bundle.sql` and
`20261208000036_staff_request_media_all.sql` share a version number. Both are
already applied, so renaming them would make Supabase re-run them. Leave them
as they are until the next `supabase db reset` on a fresh environment, then
rename the second one to `20261208000036b_staff_request_media_all.sql`.

## app_config values: one owner

`20261214000011` and `20261214000016` seeded the same keys with
`do update set value = excluded.value`. `20261214000026` is the single place
that carries the approved values from now on, and it uses `do nothing` so it
never overwrites a value the owner changed from the manager settings screen.
`quote_terms_ar` (the 19-item terms) stays in `20261214000016` only.

Rule for any future value: a new migration in the same shape (`do nothing`), or
the manager settings screen. Never edit an applied migration, never use
`do update` for owner values.
