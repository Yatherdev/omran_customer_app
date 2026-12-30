-- ---------------------------------------------------------------------------
-- دخول الموظفين: مفيش إيميل بيتسرّب، فيه حد للمحاولات، والحساب الموقوف
-- مبيوصلش لجلسة أصلًا.
--
-- ١) staff_login_email كانت بترجّع إيميل أي موظف من اسم المستخدم لأي حد معاه
--    المفتاح العام، من غير دخول: وقود تصيّد. وكانت بترجّع null للاسم المش
--    موجود، فبقت كمان أداة تعرف بيها مين موظف ومين لأ. التطبيق الحالي بيحسب
--    الإيميل بنفسه (username@staff.omran.app) ومش بينادي الدالة، فمفيش أي
--    نداء بيتأثر. الدالة بتفضل موجودة (عشان أي نسخة قديمة لسه بتنده عليها
--    متقعش) بس جسمها بقى القاعدة المعلنة نفسها: نفس الرد لأي اسم، من غير
--    قراءة أي صف، ومفيش إيميل حقيقي بيرجع منها أبدًا. والتنفيذ مسحوب من
--    anon وauthenticated.
--
-- ٢) staff_login_guard: حد للمحاولات قبل الدخول — ٨ محاولات للاسم في ربع
--    ساعة، و٣٠ محاولة من نفس الـIP. بتتسجل في staff_login_attempts، والجدول
--    عليه RLS من غير أي policy: محدش بيقراه غير الدوال اللي تحت.
--
-- ٣) staff_login_reset: بعد دخول ناجح بيمسح محاولات صاحب الجلسة بس.
--
-- ٤) الحساب الموقوف: trigger على staff_members.is_active بيحط
--    auth.users.banned_until = 'infinity' عند الإيقاف وبيرجّعه null عند
--    التفعيل. سيرفر المصادقة بيرفض الدخول للحساب الموقوف قبل ما يصدر جلسة، فمفيش
--    توكن بيطلع لحساب موقوف (قبل كده كان بيدخل ويقفل عليه بعدين).
--
-- مفيش أي تغيير في شكل الدخول: الموظف بيكتب اسمه وكلمة السر ويدخل.
-- ---------------------------------------------------------------------------

-- ---------------------------------------------------------------------------
-- ٠) لازم يكون سيرفر المصادقة شايل عمود الحظر، وإلا مفيش طريقة نرفض بيها الدخول.
-- ---------------------------------------------------------------------------
do $$
begin
  if not exists (
    select 1 from information_schema.columns
     where table_schema = 'auth' and table_name = 'users'
       and column_name = 'banned_until'
  ) then
    raise exception 'auth.users.banned_until مش موجود — راجع نسخة سيرفر المصادقة قبل الميجريشن دي';
  end if;
end $$;

-- ---------------------------------------------------------------------------
-- ١) staff_login_email: جسم محايد ومفيش تنفيذ من بره
-- ---------------------------------------------------------------------------
create or replace function public.staff_login_email(p_username text)
returns text
language sql
immutable
as $function$
  -- القاعدة المعلنة في التطبيق نفسه: اسم المستخدم → إيميل النطاق الثابت.
  -- نفس الرد للاسم الموجود وللمش موجود، فمفيش أي معلومة عن مين له حساب.
  select case
           when btrim(coalesce(p_username, '')) = '' then null
           when position('@' in btrim(p_username)) > 0 then lower(btrim(p_username))
           else lower(btrim(p_username)) || '@staff.omran.app'
         end;
$function$;

comment on function public.staff_login_email(text) is
  'قاعدة معلنة: اسم المستخدم → إيميل النطاق الثابت. مفيش قراءة لبيانات أي حساب، ومفيش تنفيذ من anon.';

revoke execute on function public.staff_login_email(text) from public;
revoke execute on function public.staff_login_email(text) from anon;
revoke execute on function public.staff_login_email(text) from authenticated;
grant execute on function public.staff_login_email(text) to service_role;

-- ---------------------------------------------------------------------------
-- ٢) جدول المحاولات + الدالة اللي بتحدها
-- ---------------------------------------------------------------------------
create table if not exists public.staff_login_attempts (
  id bigint generated always as identity primary key,
  username text not null,
  client_ip text,
  at timestamptz not null default now()
);

comment on table public.staff_login_attempts is
  'محاولات دخول الموظفين، عشان حد المحاولات. RLS من غير policies: الدوال بس بتقرا وتكتب.';

alter table public.staff_login_attempts enable row level security;

-- على سوبابيز الجداول الجديدة بتاخد صلاحيات anon/authenticated افتراضيًا؛
-- الجدول ده للدوال بس (security definer)، فمفيش صلاحية مباشرة لأي دور عميل.
revoke all on table public.staff_login_attempts from anon, authenticated;

create index if not exists staff_login_attempts_username_at_idx
  on public.staff_login_attempts (username, at desc);
create index if not exists staff_login_attempts_ip_at_idx
  on public.staff_login_attempts (client_ip, at desc);

create or replace function public.staff_login_guard(p_username text)
returns void
language plpgsql
security definer
set search_path = public
as $function$
declare
  v_user constant text := lower(btrim(coalesce(p_username, '')));
  v_window constant interval := interval '15 minutes';
  v_user_limit constant integer := 8;
  v_ip_limit constant integer := 30;
  v_ip text;
  v_hits integer;
begin
  -- الاسم الفاضي مش محاولة: الشاشة نفسها مش بتبعت غير لما الاتنين يتكتبوا.
  if v_user = '' then
    return;
  end if;

  -- الـIP من هيدرز الطلب لو موجودة (PostgREST بيحطها). لو مش موجودة أو مش
  -- JSON بنكمل من غير حد IP — الحد بالاسم شغال في كل الأحوال.
  begin
    v_ip := nullif(
      btrim(split_part(
        coalesce(current_setting('request.headers', true), '{}')::json ->> 'x-forwarded-for',
        ',', 1)),
      '');
  exception when others then
    v_ip := null;
  end;

  -- تنظيف قديم عشان الجدول مي كبرش.
  delete from public.staff_login_attempts where at < now() - interval '1 day';

  select count(*) into v_hits
    from public.staff_login_attempts
   where username = v_user and at > now() - v_window;
  if v_hits >= v_user_limit then
    raise exception 'too_many_attempts' using errcode = 'P0001';
  end if;

  if v_ip is not null then
    select count(*) into v_hits
      from public.staff_login_attempts
     where client_ip = v_ip and at > now() - v_window;
    if v_hits >= v_ip_limit then
      raise exception 'too_many_attempts' using errcode = 'P0001';
    end if;
  end if;

  insert into public.staff_login_attempts (username, client_ip)
  values (v_user, v_ip);
end;
$function$;

revoke execute on function public.staff_login_guard(text) from public;
grant execute on function public.staff_login_guard(text) to anon, authenticated, service_role;

-- بعد دخول ناجح: صاحب الجلسة بيمسح محاولاته هو بس.
create or replace function public.staff_login_reset()
returns void
language plpgsql
security definer
set search_path = public
as $function$
declare
  v_user text;
begin
  select lower(sm.username) into v_user
    from public.staff_members sm
   where sm.profile_id = auth.uid()
   limit 1;
  if v_user is null then
    return;
  end if;
  delete from public.staff_login_attempts where username = v_user;
end;
$function$;

revoke execute on function public.staff_login_reset() from public, anon;
grant execute on function public.staff_login_reset() to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- ٣) الحساب الموقوف: مفيش جلسة بتطلع له
-- ---------------------------------------------------------------------------
create or replace function public._sync_staff_login_ban()
returns trigger
language plpgsql
security definer
set search_path = public
as $function$
begin
  if new.is_active is not distinct from old.is_active then
    return new;
  end if;

  if new.is_active then
    update auth.users
       set banned_until = null
     where id = new.profile_id
       and banned_until is not null;
  else
    update auth.users
       set banned_until = 'infinity'
     where id = new.profile_id
       and (banned_until is null or banned_until < 'infinity');
  end if;

  return new;
end;
$function$;

revoke execute on function public._sync_staff_login_ban() from public, anon, authenticated;

drop trigger if exists staff_members_login_ban on public.staff_members;
create trigger staff_members_login_ban
  after update of is_active on public.staff_members
  for each row execute function public._sync_staff_login_ban();

-- الموقوفين الحاليين: بندخلهم في نفس الحالة مرة واحدة.
update auth.users u
   set banned_until = 'infinity'
  from public.staff_members sm
 where sm.profile_id = u.id
   and sm.is_active = false
   and (u.banned_until is null or u.banned_until < 'infinity');

-- ---------------------------------------------------------------------------
-- الحراسة: الدالة القديمة مبتنفذش من anon، والجدول مفتوح للقراءة لأي حد.
-- ---------------------------------------------------------------------------
do $$
declare
  v_anon boolean;
begin
  select coalesce(array_to_string(p.proacl, ',') like '%anon=X%', false)
    into v_anon
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname = 'staff_login_email'
   limit 1;

  if coalesce(v_anon, false) then
    raise exception 'staff_login_email لسه متاحة لـanon';
  end if;

  if has_table_privilege('anon', 'public.staff_login_attempts', 'select') then
    raise exception 'staff_login_attempts مقروءة لـanon';
  end if;
end $$;
