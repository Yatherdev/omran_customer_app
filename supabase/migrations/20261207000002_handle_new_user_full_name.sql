-- Auth v2: the signup form collects الاسم and sends it as
-- raw_user_meta_data.full_name; the trigger now stores it so the profile
-- step (/profile) is only needed when the name is genuinely missing
-- (e.g. OAuth sign-in with no name claim).
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, kind, phone, full_name)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'kind', 'customer'),
    coalesce(new.phone, new.raw_user_meta_data ->> 'phone'),
    nullif(trim(coalesce(new.raw_user_meta_data ->> 'full_name', '')), '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;
