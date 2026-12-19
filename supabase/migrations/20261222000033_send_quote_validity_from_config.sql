-- صلاحية العرض: مصدر واحد — app_config.quote_valid_days.
--
-- المشكلة: staff_send_quote كانت بتحط valid_until = current_date + 7 بالهاردكود،
-- بينما شاشة «تم الإرسال» عند العميل بتقرا quote_valid_days من الإعدادات
-- (دلوقتي ١٥) وبتوعد العميل بـ١٥ يوم. النتيجة: العميل بيقرا ١٥ يوم والعرض
-- نفسه بينتهي بعد ٧، وتاريخ الانتهاء اللي في رأس العرض بيخالف الوعد.
--
-- الإصلاح: الدالة بتقرا المدة من app_config وقت الإرسال، وبترجع لـ١٥ لو المفتاح
-- مش موجود أو قيمته مش رقم صحيح موجب. كده شاشة العميل والنص ورأس العرض كلهم
-- على رقم واحد، والمدير يقدر يغيّر المدة من الإعدادات من غير نشر.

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

  -- المدة من الإعدادات. أي قيمة مش رقم صحيح موجب بترجع للافتراضي ١٥.
  begin
    v_days := nullif(btrim(public._config_text('quote_valid_days')), '')::int;
  exception
    when others then
      v_days := null;
  end;
  if v_days is null or v_days <= 0 then
    v_days := 15;
  end if;

  -- Issue: number, date, and the configured validity window.
  update public.quote_versions
     set status = 'sent',
         offer_number = coalesce(offer_number, public._next_offer_number()),
         issued_at = now(),
         valid_until = current_date + v_days
   where id = p_version_id;

  select status into v_status from public.requests where id = v_rid for update;
  if v_status in ('submitted', 'in_review', 'awaiting_customer',
                  'quoted', 'negotiating', 'verification_requested') then
    perform public.transition_request_status(v_rid, 'quoted', 'عرض سعر');
  end if;
end;
$function$;
