-- صلاحية العرض: اختيار الموظف بيتحترم، والافتراضي من الإعدادات.
--
-- القرار (أحمد، عبر التنسيق): لو الموظف حدّد «صالح حتى» على المسودة، الإرسال
-- بيسيبه زي ما هو — ممنوع نلغي اختياره بصمت. لو سابه فاضي، بيتحسب من
-- app_config.quote_valid_days (بافتراضي ١٥).
--
-- التاريخ اللي فات مش بيتصلح بصمت: الدالة بترفض الإرسال بـ'bad_date'
-- («التاريخ مش مقبول. اختار تاريخ تاني.» في خريطة الأخطاء في التطبيقين)،
-- لأن عرض بيبدأ منتهي أسوأ من رسالة واضحة للموظف.
--
-- اللي اتغيّر عن 20261222000033: السطر اللي كان بيحط valid_until دايمًا من
-- الإعدادات بقى بيحترم القيمة الموجودة، وضاف رفض التاريخ اللي فات.

create or replace function public.staff_send_quote(p_version_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $function$
declare
  v_rid uuid;
  v_status public.request_status;
  v_version public.quote_versions;
  v_items int;
  v_days int;
begin
  if not (public.is_staff() and public.has_permission('issue_quote')) then
    raise exception 'forbidden';
  end if;

  select * into v_version
  from public.quote_versions
  where id = p_version_id
  for update;

  if not found then
    raise exception 'not_found';
  end if;
  if v_version.status <> 'draft' then
    raise exception 'not_draft';
  end if;

  select count(*) into v_items
  from public.quote_items
  where version_id = p_version_id;
  if v_items = 0 then
    raise exception 'quote_has_no_items';
  end if;
  if coalesce(v_version.total, 0) <= 0 then
    raise exception 'quote_total_is_zero';
  end if;

  select q.request_id into v_rid
  from public.quote_versions v
  join public.quotes q on q.id = v.quote_id
  where v.id = p_version_id;

  -- المدة الافتراضية من الإعدادات. أي قيمة مش رقم صحيح موجب بترجع لـ١٥.
  begin
    v_days := nullif(btrim(public._config_text('quote_valid_days')), '')::int;
  exception
    when others then
      v_days := null;
  end;
  if v_days is null or v_days <= 0 then
    v_days := 15;
  end if;

  -- تاريخ اختاره الموظف وعدّى: نرفض بدل ما نغيّره من غير ما يعرف.
  if v_version.valid_until is not null and v_version.valid_until < current_date then
    raise exception 'bad_date';
  end if;

  -- Issue: number, date, and validity — اختيار الموظف لو موجود، وإلا الإعداد.
  update public.quote_versions
     set status = 'sent',
         offer_number = coalesce(offer_number, public._next_offer_number()),
         issued_at = now(),
         valid_until = coalesce(valid_until, current_date + v_days)
   where id = p_version_id;

  select status into v_status from public.requests where id = v_rid for update;
  if v_status in ('submitted', 'in_review', 'awaiting_customer',
                  'quoted', 'negotiating', 'verification_requested') then
    perform public.transition_request_status(v_rid, 'quoted', 'عرض سعر');
  end if;
end;
$function$;
