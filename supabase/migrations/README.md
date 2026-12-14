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
