-- إصلاح ٣: الشكوى الجديدة بتبعت إشعار للموظفين المعنيين.
--
-- trg_task_complaint بيعمل task في قايمة المهام، و_notify_complaint_update
-- بيبعت للعميل لما حالته تتغير — لكن الشكوى الجديدة نفسها ما كانتش بتوصل
-- إشعار in-app لحد، فالموظف بيكتشفها لما يفتح قايمة الشكاوى بس.
--
-- الإشعار بيروح لكل موظف نشط عنده صلاحية handle_complaints (المالك والمدير
-- وخبير وخدمة العملاء حاليًا) — نفس مين بيشوف الشكاوى أصلًا.

create or replace function public._notify_staff_complaint()
returns trigger
language plpgsql
security definer
set search_path = public
as $function$
declare
  v_staff uuid;
begin
  for v_staff in
    select distinct sm.profile_id
      from public.staff_members sm
      join public.staff_roles sr on sr.staff_id = sm.profile_id
      join public.role_permissions rp on rp.role = sr.role
     where sm.is_active
       and rp.permission = 'handle_complaints'
  loop
    perform public._notify(
      v_staff,
      'complaint_created',
      jsonb_build_object(
        'complaint_id', new.id,
        'request_id', new.request_id,
        'ticket_no', new.ticket_no,
        'title_ar', 'شكوى جديدة',
        'body_ar', coalesce('شكوى ' || new.ticket_no || ' — ', 'شكوى جديدة — ')
          || coalesce(nullif(btrim(new.kind), ''), 'بدون تصنيف')
      ));
  end loop;
  return new;
end;
$function$;

revoke execute on function public._notify_staff_complaint() from public, anon;

drop trigger if exists trg_notify_staff_complaint on public.complaints;
create trigger trg_notify_staff_complaint
  after insert on public.complaints
  for each row execute function public._notify_staff_complaint();
