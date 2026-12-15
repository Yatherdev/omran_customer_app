-- طلبات إعادة تعيين الرقم السري للموظفين.
-- الرقم السري نفسه مابيتخزنش هنا ولا بيتقرا في أي مكان: المدير بيعيّن واحد جديد
-- عن طريق admin_update_staff، والتطبيق مايقولش ولا مرة إن القديم يتعرض.
create table if not exists public.staff_password_reset_requests (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles (id) on delete cascade,
  requested_by uuid references public.profiles (id),
  reason text,
  status text not null default 'open'
    check (status in ('open', 'resolved', 'cancelled')),
  created_at timestamptz not null default now(),
  resolved_at timestamptz,
  resolved_by uuid references public.profiles (id)
);

-- طلب مفتوح واحد بس لكل موظف.
create unique index if not exists staff_reset_one_open
  on public.staff_password_reset_requests (profile_id)
  where status = 'open';

create index if not exists staff_reset_status_idx
  on public.staff_password_reset_requests (status, created_at desc);

alter table public.staff_password_reset_requests enable row level security;

-- الموظف بيقرا طلبه هو.
create policy reset_select_own on public.staff_password_reset_requests
  for select to authenticated
  using (profile_id = auth.uid() or requested_by = auth.uid());

-- المدير والأونر بيقراوا كل الطلبات.
create policy reset_select_managers on public.staff_password_reset_requests
  for select to authenticated
  using (public.has_role('owner') or public.has_role('management'));

-- الموظف بيسجّل طلب لنفسه بس (من داخل التطبيق بعد الدخول).
create policy reset_insert_own on public.staff_password_reset_requests
  for insert to authenticated
  with check (profile_id = auth.uid() and requested_by = auth.uid());

-- الحل للمدير/الأونر بس.
create policy reset_update_managers on public.staff_password_reset_requests
  for update to authenticated
  using (public.has_role('owner') or public.has_role('management'))
  with check (public.has_role('owner') or public.has_role('management'));

-- الطلب من شاشة الدخول (من غير جلسة): بيدوّر على البروفايل بالإيميل
-- وبيرجّع نفس الرد دايماً، عشان محدش يعرف مين موظف ومين لأ.
create or replace function public.request_password_reset(p_email text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_profile uuid;
begin
  if p_email is null or btrim(p_email) = '' then
    return jsonb_build_object('ok', true);
  end if;

  select id into v_profile from public.profiles
   where lower(email) = lower(btrim(p_email))
   limit 1;

  if v_profile is not null then
    insert into public.staff_password_reset_requests
      (profile_id, requested_by, reason)
    values (v_profile, v_profile, 'طلب من شاشة الدخول')
    on conflict do nothing;
  end if;

  return jsonb_build_object('ok', true);
end $$;
revoke all on function public.request_password_reset(text) from public;
grant execute on function public.request_password_reset(text) to anon, authenticated;

-- المدير بيحل الطلب: بيعيّن رقم سري جديد ويقفل الطلب في خطوة واحدة.
create or replace function public.resolve_password_reset(
  p_request_id uuid, p_new_password text)
returns jsonb
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_profile uuid;
begin
  if not (public.has_role('owner') or public.has_role('management')) then
    raise exception 'forbidden';
  end if;
  if p_new_password is null or length(p_new_password) < 8 then
    raise exception 'password_too_short';
  end if;

  select profile_id into v_profile
  from public.staff_password_reset_requests
  where id = p_request_id and status = 'open';
  if v_profile is null then
    raise exception 'not_found';
  end if;

  -- نفس تغيير الباسورد الموجود في admin_update_staff.
  update auth.users
     set encrypted_password = extensions.crypt(p_new_password, extensions.gen_salt('bf')),
         updated_at = now()
   where id = v_profile;

  update public.staff_password_reset_requests
     set status = 'resolved', resolved_at = now(), resolved_by = auth.uid()
   where id = p_request_id;

  return jsonb_build_object('ok', true);
end $$;
revoke all on function public.resolve_password_reset(uuid, text) from public, anon;
grant execute on function public.resolve_password_reset(uuid, text) to authenticated;

-- الريال تايم للمدير (آمن على إعادة التشغيل).
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and tablename = 'staff_password_reset_requests'
  ) then
    alter publication supabase_realtime add table public.staff_password_reset_requests;
  end if;
end $$;
