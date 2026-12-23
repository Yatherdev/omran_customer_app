-- ============================================================================
-- إشعارات العميل: نص عربي حقيقي لكل نوع، إشعار واحد لكل حدث، وتجميع ردود
-- الشات بدل صف لكل رسالة.
--
-- المشاكل اللي الميجريشن ده بيقفلها:
--   1. خمسة أنواع (inspection_requested / inspection_needed / inspection_done /
--      measurements_saved / quote_final) كانت بتبعت من غير title_ar ولا body_ar،
--      فالشاشة كانت بترسمهم كلهم «تحديث على طلبك» من غير جسم.
--   2. نشر مرحلة واحدة كان بيكتب تلات إشعارات: trigger order_stages + إشعار
--      تغيير الحالة + إشعار stage_published.
--   3. كل رسالة من الستاف كانت بتعمل صف إشعار جديد.
--   4. نصوص فيها أرقام وتواريخ خام، وجمع مكسور («مع ١ صور»)، وأسباب داخلية
--      للورشة بتظهر للعميل («بدأ مرحلة إنتاج»)، وشرطات معلّقة لما الملاحظة فاضية.
--
-- كل التغييرات في الداتابيز بس — مفيش أي تغيير في شاشة أو ويدجت.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- ١) أدوات النص العربي: أرقام عربي-هندية، فواصل آلاف، فلوس، تواريخ، وجمع.
--    نفس شكل التطبيق: الأرقام عربي-هندية، فاصل الآلاف «,» (زي formatNumberAr)،
--    والفلوس بتنتهي بـ«ج.م» بعد مسافة غير قابلة للكسر.
-- ---------------------------------------------------------------------------
create or replace function public._ar_digits(p_n bigint)
returns text language sql immutable as $$
  select translate(p_n::text, '0123456789', '٠١٢٣٤٥٦٧٨٩');
$$;

create or replace function public._ar_group(p_n bigint)
returns text language plpgsql immutable as $$
declare
  v_digits text := p_n::text;
  v_out text := '';
  v_i int;
  v_len int;
begin
  v_len := length(v_digits);
  for v_i in 1..v_len loop
    if v_i > 1 and (v_len - v_i + 1) % 3 = 0 then
      v_out := v_out || ',';
    end if;
    v_out := v_out || substr(v_digits, v_i, 1);
  end loop;
  return v_out;
end;
$$;

-- مبلغ بالشكل اللي التطبيق بيرسمه: ٦٢,٠٠٠ ج.م
create or replace function public._ar_money(p_amount numeric)
returns text language plpgsql immutable as $$
begin
  if p_amount is null then return ''; end if;
  return U&'\2066'
         || translate(public._ar_group(round(p_amount)::bigint),
                      '0123456789', '٠١٢٣٤٥٦٧٨٩')
         || U&'\2069' || chr(160) || 'ج.م';
end;
$$;

-- «٧ ديسمبر ٢٠٢٦» — نفس [formatDateAr] في التطبيق، بمسافات غير قابلة للكسر.
create or replace function public._ar_date(p_d date)
returns text language plpgsql immutable as $$
declare
  v_months text[] := array['يناير','فبراير','مارس','أبريل','مايو','يونيو',
                           'يوليو','أغسطس','سبتمبر','أكتوبر','نوفمبر','ديسمبر'];
begin
  if p_d is null then return ''; end if;
  return public._ar_digits(extract(day from p_d)::bigint)
         || chr(160) || v_months[extract(month from p_d)::int]
         || chr(160) || public._ar_digits(extract(year from p_d)::bigint);
end;
$$;

-- «١٠:٠٠ ص»
create or replace function public._ar_time(p_t time)
returns text language plpgsql immutable as $$
declare
  v_h int;
begin
  if p_t is null then return ''; end if;
  v_h := extract(hour from p_t)::int % 12;
  if v_h = 0 then v_h := 12; end if;
  return public._ar_digits(v_h::bigint) || ':' ||
         lpad(public._ar_digits(extract(minute from p_t)::bigint), 2, '٠') ||
         ' ' || case when extract(hour from p_t)::int < 12 then 'ص' else 'م' end;
end;
$$;

-- جمع عربي سليم: ١ ← «صورة واحدة»، ٢ ← «صورتين»، ٣–١٠ ← «٣ صور»، ١١+ ← «١١ صورة».
create or replace function public._ar_count(
  p_n int, p_one text, p_two text, p_few text, p_many text
) returns text language plpgsql immutable as $$
begin
  if p_n is null or p_n <= 0 then return ''; end if;
  if p_n = 1 then return p_one; end if;
  if p_n = 2 then return p_two; end if;
  if p_n <= 10 then return public._ar_digits(p_n::bigint) || ' ' || p_few; end if;
  return public._ar_digits(p_n::bigint) || ' ' || p_many;
end;
$$;

create or replace function public._ar_photos(p_n int)
returns text language sql immutable as $$
  select public._ar_count(p_n, 'صورة واحدة', 'صورتين', 'صور', 'صورة');
$$;

create or replace function public._ar_messages(p_n int)
returns text language sql immutable as $$
  select public._ar_count(p_n, 'رسالة واحدة', 'رسالتين', 'رسائل', 'رسالة');
$$;

-- ---------------------------------------------------------------------------
-- ٢) نص افتراضي لكل نوع إشعار: مفيش نوع بيوصل من غير عنوان وجسم.
-- ---------------------------------------------------------------------------
create or replace function public._notification_text(p_type text, p_payload jsonb)
returns jsonb language plpgsql immutable as $$
declare
  v_title text;
  v_body text;
  v_note text;
  v_date date;
begin
  if p_payload ? 'title_ar' and p_payload ? 'body_ar' then
    return p_payload;
  end if;

  v_note := nullif(btrim(coalesce(p_payload->>'note', '')), '');
  begin
    v_date := (p_payload->>'date')::date;
  exception when others then
    v_date := null;
  end;

  case p_type
    when 'inspection_requested' then
      v_title := 'وصلنا طلب المعاينة';
      v_body := case when v_date is not null
                     then 'طلب المعاينة يوم ' || public._ar_date(v_date) || '. هنأكد الميعاد معاك في أقرب وقت.'
                     else 'هنأكد ميعاد المعاينة معاك في أقرب وقت.' end;
    when 'inspection_needed' then
      v_title := 'محتاجين نعاين المكان';
      v_body := coalesce(v_note, 'احجز ميعاد معاينة من صفحة الطلب، وبعدها بنبعت السعر النهائي.');
    when 'inspection_done' then
      v_title := 'خلصنا معاينة طلبك';
      v_body := 'بنحسب السعر النهائي على المقاسات اللي اتفقنا عليها، وهنبعتلك العرض.';
    when 'measurements_saved' then
      v_title := 'وصلتنا مقاساتك';
      v_body := 'بنحسب السعر على المقاسات دي، وهنبعتلك العرض في أقرب وقت.';
    when 'quote_final' then
      v_title := 'عرضك النهائي جاهز';
      v_body := 'افتح العرض واعتمده لو مناسب.';
    when 'stage_published' then
      v_title := 'مرحلة جديدة في طلبك';
      v_body := 'افتح طلبك عشان تشوف تفاصيل المرحلة.';
    when 'payment_due' then
      v_title := 'دفعة مستحقة على طلبك';
      v_body := 'فيه دفعة مستحقة على طلبك، افتح الطلب عشان تشوفها.';
    else
      v_title := 'تحديث على طلبك';
      v_body := 'افتح طلبك عشان تشوف التفاصيل.';
  end;

  return p_payload
         || jsonb_build_object(
              'title_ar', coalesce(nullif(p_payload->>'title_ar', ''), v_title),
              'body_ar',  coalesce(nullif(p_payload->>'body_ar', ''), v_body));
end;
$$;

-- ---------------------------------------------------------------------------
-- ٣) _notify: بيملا النص الافتراضي، وبيسمع لوحدة كتم (quiet) عشان نشر المرحلة
--    يكتب إشعار واحد بس.
-- ---------------------------------------------------------------------------
create or replace function public._notify(
  p_user uuid, p_type text, p_payload jsonb
) returns void
language plpgsql security definer set search_path = public as $$
begin
  if coalesce(current_setting('omran.quiet_notify', true), '') = 'on' then
    return;
  end if;
  insert into public.notifications (user_id, type, payload)
  values (p_user, p_type,
          public._notification_text(p_type, coalesce(p_payload, '{}'::jsonb)));
end;
$$;
revoke all on function public._notify(uuid, text, jsonb) from public, anon;

-- ---------------------------------------------------------------------------
-- ٤) تغيير حالة الطلب: جسم عربي مفهوم لكل حالة، ومن غير أي سبب داخلي.
-- ---------------------------------------------------------------------------
create or replace function public._transition_request_status(
  p_request_id uuid, p_to request_status, p_reason text default null
) returns request_status
language plpgsql security definer set search_path = public as $$
declare
  v_from public.request_status;
  v_allowed boolean;
  v_title text;
  v_body text;
begin
  select status into v_from from public.requests
   where id = p_request_id for update;
  if v_from is null then raise exception 'not_found'; end if;
  if v_from = p_to then return v_from; end if;

  v_allowed := case v_from
    when 'submitted' then p_to in ('in_review','awaiting_customer','quoted','cancelled','rejected')
    when 'in_review' then p_to in ('awaiting_customer','quoted','cancelled','rejected')
    when 'awaiting_customer' then p_to in ('in_review','quoted','cancelled','rejected')
    when 'quoted' then p_to in ('negotiating','awaiting_contract','in_review','cancelled','rejected')
    when 'negotiating' then p_to in ('quoted','awaiting_contract','cancelled','rejected')
    when 'verification_requested' then p_to in ('awaiting_contract','quoted','cancelled','rejected')
    when 'awaiting_contract' then p_to in ('contracted','cancelled','rejected')
    when 'contracted' then p_to in ('in_production','cancelled')
    when 'in_production' then p_to in ('ready_for_delivery','delivered','cancelled')
    when 'ready_for_delivery' then p_to in ('delivered','cancelled')
    when 'delivered' then p_to = 'closed'
    else false
  end;
  if not v_allowed then
    raise exception 'bad_transition: % -> %', v_from, p_to;
  end if;

  perform public.allow_status_change(p_reason);
  update public.requests set status = p_to, updated_at = now()
   where id = p_request_id;

  v_title := case p_to
    when 'in_review' then 'طلبك تحت المراجعة'
    when 'awaiting_customer' then 'مطلوب رد منك'
    when 'quoted' then 'عرض سعر جديد'
    when 'negotiating' then 'فريقنا بيتفاوض على التفاصيل'
    when 'awaiting_contract' then 'العقد جاهز للمراجعة'
    when 'contracted' then 'تم توقيع العقد'
    when 'in_production' then 'طلبك بدأ التنفيذ'
    when 'ready_for_delivery' then 'طلبك جاهز للتسليم'
    when 'delivered' then 'تم تسليم طلبك'
    when 'closed' then 'تم إغلاق الطلب'
    when 'cancelled' then 'تم إلغاء الطلب'
    when 'rejected' then 'طلبك ماتقبلش'
    else 'تحديث على طلبك'
  end;

  -- جسم مفهوم للعميل. السبب اللي بيتبعت من الدوال الداخلية (زي
  -- «بدء مرحلة إنتاج» أو «deposit_paid») بيفضل في request_status_history
  -- ومش بيظهر هنا.
  v_body := case p_to
    when 'in_review' then 'بنراجع طلبك وهنرد عليك في أقرب وقت.'
    when 'awaiting_customer' then 'محتاجين رد منك عشان نكمل طلبك.'
    when 'quoted' then 'افتح العرض واعتمده لو مناسب.'
    when 'negotiating' then 'بنظبط التفاصيل معاك، وهنبعتلك أي تحديث.'
    when 'awaiting_contract' then 'راجع العقد ووقّعه من التطبيق.'
    when 'contracted' then 'تم توقيع العقد، وهنبدأ التنفيذ.'
    when 'in_production' then 'بدأنا التنفيذ في الورشة، وهنحدّثك بكل مرحلة.'
    when 'ready_for_delivery' then 'تقدر تحجز موعد استلام من صفحة الطلب.'
    when 'delivered' then 'أكد الاستلام وسجّل تقييمك للمنتج.'
    when 'closed' then 'شكراً لتعاملك معنا.'
    when 'cancelled' then 'لو محتاج تعرف التفاصيل، كلّمنا من المحادثة.'
    when 'rejected' then 'راجع التفاصيل، وكلّمنا لو محتاج توضيح.'
    else 'افتح طلبك عشان تشوف التفاصيل.'
  end;

  perform public._notify(public._request_customer(p_request_id),
    'request_' || p_to::text,
    jsonb_build_object('request_id', p_request_id,
                       'title_ar', v_title, 'body_ar', v_body,
                       'from_status', v_from::text, 'to_status', p_to::text));

  if p_to = 'delivered' then
    perform public._staff_task('delivery_done',
      'تسليم طلب — تأكيد الإغلاق', p_request_id, 'normal', 48);
  end if;

  return p_to;
end;
$$;
revoke all on function public._transition_request_status(uuid, public.request_status, text)
  from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- ٥) نشر المرحلة: إشعار واحد بيقول اللي حصل فعلًا.
-- ---------------------------------------------------------------------------
create or replace function public.create_order_stage(
  p_request_id uuid, p_stage_key text, p_happened_on date,
  p_note_ar text, p_storage_paths text[]
) returns json
language plpgsql security definer set search_path = public as $$
declare
  v_stage_id uuid;
  v_path text;
  v_pos int := 0;
  v_requester_uid text := auth.uid()::text;
  v_status public.request_status;
  v_status_before public.request_status;
  v_stage_name text;
  v_photos int;
  v_title text;
  v_body text;
begin
  if not public.has_permission('publish_stage_photos') then
    raise exception 'forbidden';
  end if;
  if p_note_ar is null or btrim(p_note_ar) = '' then
    raise exception 'note_required';
  end if;
  if coalesce(array_length(p_storage_paths, 1), 0) > 6 then
    raise exception 'err_stage_limit';
  end if;
  select d.name_ar into v_stage_name
    from public.production_stage_defs d where d.key = p_stage_key;
  if v_stage_name is null then
    raise exception 'bad_stage';
  end if;
  if not exists (select 1 from public.requests where id = p_request_id) then
    raise exception 'not_found';
  end if;

  foreach v_path in array coalesce(p_storage_paths, '{}') loop
    if v_path is null or position(v_requester_uid in v_path) <> 1 then
      raise exception 'bad_path';
    end if;
  end loop;

  select status into v_status_before from public.requests where id = p_request_id;

  -- كل الإشعارات اللي جوه الاستدعاء ده بتتكتم: المرحلة بتكتب إشعار واحد بس.
  perform set_config('omran.quiet_notify', 'on', true);

  insert into public.order_stages
    (request_id, stage_key, happened_on, note_ar, created_by)
  values (p_request_id, p_stage_key, p_happened_on, p_note_ar, auth.uid())
  on conflict (request_id, stage_key) do update
    set happened_on = excluded.happened_on,
        note_ar = excluded.note_ar,
        updated_at = now()
  returning id into v_stage_id;

  delete from public.order_stage_photos where stage_id = v_stage_id;
  foreach v_path in array coalesce(p_storage_paths, '{}') loop
    v_pos := v_pos + 1;
    insert into public.order_stage_photos (stage_id, position, storage_path)
      values (v_stage_id, v_pos, v_path);
  end loop;

  select status into v_status from public.requests where id = p_request_id;
  if v_status = 'contracted' then
    perform public._transition_request_status(
      p_request_id, 'in_production', 'بدء مرحلة إنتاج');
    v_status := 'in_production';
  end if;
  if p_stage_key = 'handover' and v_status = 'in_production' then
    perform public._transition_request_status(
      p_request_id, 'ready_for_delivery', 'الطلب جاهز للتسليم');
  end if;

  perform set_config('omran.quiet_notify', 'off', true);

  -- إشعار واحد: المرحلة + صورها + تغيّر الحالة لو حصل.
  v_photos := coalesce(array_length(p_storage_paths, 1), 0);
  v_title := 'اتسجلت مرحلة ' || v_stage_name;
  v_body := 'تم تسجيل مرحلة ' || v_stage_name || ' في طلبك';
  if v_photos > 0 then
    v_body := v_body || ' مع ' || public._ar_photos(v_photos);
  end if;
  v_body := v_body || '.';
  if v_status_before = 'contracted' and v_status = 'in_production' then
    v_body := v_body || ' وطلبك بدأ التنفيذ.';
  elsif p_stage_key = 'handover' and v_status = 'ready_for_delivery' then
    v_body := v_body || ' وطلبك بقى جاهز للتسليم، تقدر تحجز موعد استلام من صفحة الطلب.';
  end if;

  perform public._notify(
    (select r.customer_id from public.requests r where r.id = p_request_id),
    'stage_published',
    jsonb_build_object(
      'request_id', p_request_id,
      'stage_key', p_stage_key,
      'stage_name_ar', v_stage_name,
      'photo_count', v_photos,
      'title_ar', v_title,
      'body_ar', v_body));

  return json_build_object('stage_id', v_stage_id);
end $function$;

-- ---------------------------------------------------------------------------
-- ٦) مسار مباشر لجدول المراحل (لو حصل من غير الدالة): نص مفهوم برضه.
-- ---------------------------------------------------------------------------
create or replace function public._notify_stage_added()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_def text;
  v_note text;
begin
  v_def := case new.stage_key
    when 'in_workshop' then 'في الورشة'
    when 'manufacturing' then 'مرحلة التصنيع'
    when 'finishing' then 'مرحلة التشطيب'
    when 'assembly' then 'مرحلة التركيب'
    when 'handover' then 'التسليم'
    else new.stage_key end;
  v_note := nullif(btrim(coalesce(new.note_ar, '')), '');
  perform public._notify(public._request_customer(new.request_id), 'stage_added',
    jsonb_build_object(
      'request_id', new.request_id, 'stage_key', new.stage_key,
      'title_ar', 'مرحلة جديدة في طلبك',
      'body_ar', 'تم تسجيل مرحلة ' || v_def
                 || case when v_note is not null then ': ' || v_note else '.' end));
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- ٧) ردود الشات: صف واحد بيتحدّث بعدّاد بدل صف لكل رسالة.
-- ---------------------------------------------------------------------------
create or replace function public._notify_chat_reply()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_c public.conversations;
  v_is_staff boolean;
  v_id bigint;
  v_count int;
  v_body text;
begin
  if new.kind = 'system' or coalesce(new.internal, false) then
    return new;
  end if;
  select * into v_c from public.conversations where id = new.conversation_id;
  v_is_staff := public.is_staff() or exists (
    select 1 from public.staff_members sm
    where sm.profile_id = new.sender_id and sm.is_active);
  if not v_is_staff or v_c.customer_id is null then
    return new;
  end if;

  v_body := left(btrim(coalesce(new.body, '')), 120);

  select n.id, coalesce((n.payload ->> 'count')::int, 1)
    into v_id, v_count
    from public.notifications n
   where n.user_id = v_c.customer_id
     and n.read_at is null
     and n.type = 'chat_reply'
     and (n.payload ->> 'conversation_id') = v_c.id::text
   order by n.created_at desc
   limit 1;

  if v_id is null then
    perform public._notify(v_c.customer_id, 'chat_reply',
      jsonb_build_object(
        'conversation_id', v_c.id,
        'request_id', v_c.request_id,
        'count', 1,
        'title_ar', 'رد جديد من فريقنا',
        'body_ar', v_body));
    return new;
  end if;

  v_count := v_count + 1;
  update public.notifications
     set payload = jsonb_build_object(
           'conversation_id', v_c.id,
           'request_id', v_c.request_id,
           'count', v_count,
           'title_ar', 'ردود جديدة من فريقنا',
           'body_ar', public._ar_messages(v_count) || ' من فريقنا، آخرها: ' || v_body),
         created_at = now()
   where id = v_id;

  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- ٨) الاسترداد: مبلغ بالشكل الصحيح، وسبب اختياري من غير شرطة معلّقة.
-- ---------------------------------------------------------------------------
create or replace function public._notify_customer_refund()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_req uuid;
  v_cust uuid;
  v_reason text;
begin
  select p.request_id into v_req
    from public.order_payments p where p.id = new.payment_id;
  if v_req is null then return new; end if;
  v_cust := public._request_customer(v_req);
  if v_cust is null then return new; end if;
  v_reason := nullif(btrim(coalesce(new.reason, '')), '');
  perform public._notify(v_cust, 'refund_recorded',
    jsonb_build_object(
      'request_id', v_req,
      'title_ar', 'تم استرداد مبلغ',
      'body_ar', 'اترد ' || public._ar_money(new.amount_egp)
                 || case when v_reason is not null then ': ' || v_reason else '.' end));
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- ٩) الضمان: تاريخ مقروء بدل ISO، ومن غير شرطة معلّقة.
-- ---------------------------------------------------------------------------
create or replace function public._notify_customer_warranty()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_until text;
begin
  v_until := case when new.expires_at is null then null
                  else public._ar_date(new.expires_at) end;
  perform public._notify(new.customer_id, 'warranty_added',
    jsonb_build_object(
      'title_ar', 'الضمان اتسجل',
      'body_ar', coalesce(new.product_name, 'طلبك')
                 || case when v_until is not null
                         then ' — ساري لحد ' || v_until else '.' end));
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- ١٠) المواعيد: تاريخ ووقت مقروءين.
-- ---------------------------------------------------------------------------
create or replace function public.staff_confirm_booking(
  p_booking_id uuid, p_confirm boolean
) returns void language plpgsql security definer set search_path = public as $$
declare
  v_b public.bookings;
  v_when text;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  update public.bookings
     set status = case when p_confirm then 'confirmed' else 'cancelled' end
   where id = p_booking_id returning * into v_b;
  if v_b.id is null then raise exception 'not_found'; end if;

  v_when := nullif(btrim(
    coalesce(public._ar_date(v_b.scheduled_date), '') || ' ' ||
    coalesce(public._ar_time(v_b.scheduled_time), '')), '');

  perform public._notify(v_b.customer_id, 'booking_' || v_b.status,
    jsonb_build_object(
      'booking_id', v_b.id, 'request_id', v_b.request_id,
      'title_ar', case when p_confirm then 'تم تأكيد موعدك' else 'تم إلغاء الموعد' end,
      'body_ar', case when v_when is not null
                     then 'الموعد: ' || v_when else '.' end));
end;
$$;
revoke all on function public.staff_confirm_booking(uuid, boolean) from public, anon;
grant execute on function public.staff_confirm_booking(uuid, boolean) to authenticated;

-- ---------------------------------------------------------------------------
-- ١١) تعيين خبير: تصحيح «فريقناعيّن» ← «فريقنا عيّن».
-- ---------------------------------------------------------------------------
create or replace function public.staff_assign_expert(
  p_request_id uuid, p_expert_id uuid
) returns void language plpgsql security definer set search_path = public as $$
begin
  if not (public.is_staff() and public.has_permission('manage_staff')) then
    raise exception 'forbidden';
  end if;
  if not exists (select 1 from public.staff_members sm
                 where sm.profile_id = p_expert_id and sm.is_active) then
    raise exception 'not_staff';
  end if;
  update public.requests set assigned_expert_id = p_expert_id,
    updated_at = now() where id = p_request_id;
  perform public._notify(public._request_customer(p_request_id),
    'expert_assigned',
    jsonb_build_object('request_id', p_request_id,
      'title_ar', 'تم تعيين خبير لطلبك',
      'body_ar', 'فريقنا عيّن خبير يتابع معاك التفاصيل.'));
end;
$$;
revoke all on function public.staff_assign_expert(uuid, uuid) from public, anon;
grant execute on function public.staff_assign_expert(uuid, uuid) to authenticated;
