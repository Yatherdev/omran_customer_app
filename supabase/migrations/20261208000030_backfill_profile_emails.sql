-- Backfill profiles.email from auth.users for accounts created before
-- admin_create_staff started writing it (staff + customers alike).
--
-- Apply with: supabase db push   (or paste into the SQL Editor).

update public.profiles p
   set email = u.email
  from auth.users u
 where u.id = p.id
   and p.email is null
   and u.email is not null;
