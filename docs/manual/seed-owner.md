# Seed the owner account manually

The migration that used to seed the manager account
(`20261208000026_seed_manager_account.sql`) was removed because it stored a
password in the repository. Create the account yourself from the Supabase
dashboard instead.

## 1. Create the auth user

Supabase Dashboard → **Authentication → Users → Add user**:

- Email: the owner's email (e.g. `yather.dev@gmail.com`)
- Password: choose a strong password — **do not commit it anywhere**
- Check **Auto Confirm User** so the account is usable immediately

## 2. Link profile + staff membership

In **SQL Editor**, replace `'<uid>'` with the new user's id (copy it from the
Users table) and run:

```sql
insert into public.profiles (id, full_name, kind)
values ('<uid>', 'Yather', 'staff')
on conflict (id) do update set kind = 'staff';

insert into public.staff_members (profile_id, is_active)
values ('<uid>', true)
on conflict (profile_id) do update set is_active = true;

insert into public.staff_roles (staff_id, role)
values ('<uid>', 'owner')
on conflict do nothing;
```

## 3. Verify

Sign in to the staff app with the new credentials. The owner role unlocks the
manager screens.

## Note on the existing account

The live database already contains the previously seeded account
(`yather.dev@gmail.com`). **The owner must change its password himself** from
the dashboard (Authentication → Users → select user → send password recovery,
or update the password directly). No code change is needed for this.
