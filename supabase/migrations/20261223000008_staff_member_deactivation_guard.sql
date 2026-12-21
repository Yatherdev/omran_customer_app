-- حماية إيقاف حساب موظف: مفيش إيقاف لآخر مالك، ومفيش إيقاف للنفس.
--
-- المشكلة: إيقاف الموظف في التطبيق update مباشر على staff_members.is_active،
-- والحماية الوحيدة هي RLS (`has_permission('manage_staff')`). يعني أي حساب
-- عنده الصلاحية دي يقدر يوقف المالك — ولو ده آخر مالك، النظام بيتقفل على
-- الكل ومحدش يقدر يرجّعه من التطبيق.
--
-- الإصلاح: trigger على staff_members قبل أي update بيقلّل is_active:
--   * `cannot_deactivate_self` — اللي بيعمل الإيقاف هو نفس الحساب.
--   * `last_owner` — الحساب عليه دور owner وهو آخر مالك نشط.
--
-- الحالات اللي مش بتتأثر: التفعيل (false → true)، وأي update تاني،
-- و service_role (auth.uid() فاضي) عشان أعمال الصيانة.

create or replace function public._guard_staff_deactivation()
returns trigger
language plpgsql
security definer
set search_path = public
as $fn$
declare
  v_me uuid := auth.uid();
  v_is_owner boolean;
  v_active_owners int;
begin
  if not (old.is_active and not new.is_active) then
    return new;
  end if;

  if v_me is not null and v_me = old.profile_id then
    raise exception 'cannot_deactivate_self: مش من حقك توقف حسابك إنت.'
      using errcode = '42501';
  end if;

  select exists (
    select 1 from public.staff_roles
     where staff_id = old.profile_id and role = 'owner'
  ) into v_is_owner;

  if v_is_owner then
    select count(*)
      into v_active_owners
      from public.staff_members sm
      join public.staff_roles sr on sr.staff_id = sm.profile_id
     where sr.role = 'owner'
       and sm.is_active
       and sm.profile_id <> old.profile_id;

    if v_active_owners = 0 then
      raise exception 'last_owner: ده آخر مالك نشط — إيقافه بيقفل النظام على الكل.'
        using errcode = '42501';
    end if;
  end if;

  return new;
end;
$fn$;

drop trigger if exists staff_members_deactivation_guard on public.staff_members;
create trigger staff_members_deactivation_guard
  before update of is_active on public.staff_members
  for each row execute function public._guard_staff_deactivation();
