-- ============================================================================
-- المعاينة + العرض المبدئي/النهائي
--
-- إضافات فقط: مفيش حذف، ومفيش تعديل على أي سعر أو عرض أو دفعة أو عقد قائم.
-- الملف آمن لو اتشغل أكتر من مرة.
-- ============================================================================

-- ١) الحجوزات: نوع «معاينة» + عنوان المعاينة + مين طلبها + نتيجة الزيارة.
alter table public.bookings drop constraint if exists bookings_kind_check;
alter table public.bookings
  add constraint bookings_kind_check
  check (kind in ('visit', 'measurement', 'delivery', 'installation', 'inspection'));

alter table public.bookings
  add column if not exists address_ar text,
  add column if not exists requested_by text not null default 'customer',
  add column if not exists staff_note text,
  add column if not exists completed_at timestamptz,
  add column if not exists outcome_note text;

alter table public.bookings drop constraint if exists bookings_requested_by_check;
alter table public.bookings
  add constraint bookings_requested_by_check
  check (requested_by in ('customer', 'staff'));

create index if not exists bookings_request_kind_idx
  on public.bookings (request_id, kind, status);

-- ٢) الطلب: محتاج معاينة، سببها، وهل العرض نهائي.
alter table public.requests
  add column if not exists needs_inspection boolean not null default false,
  add column if not exists inspection_note text,
  add column if not exists quote_is_final boolean not null default false;

-- ٣) نسخة العرض: علم «نهائي» عليها.
alter table public.quote_versions
  add column if not exists is_final boolean not null default false;

-- ---------------------------------------------------------------------------
-- ٤) أي عرض جديد بيتبعت بيرجّع الطلب لحالة «العرض مش نهائي» لحد ما الموظف
--    يعتمده نهائي. مفيش تغيير في أي حساب أو إرسال — مجرد علم.
-- ---------------------------------------------------------------------------
create or replace function public._quote_version_final_flag()
returns trigger
language plpgsql
security definer
set search_path = public
as $function$
begin
  if new.status = 'sent' and coalesce(old.status, '') <> 'sent' then
    new.is_final := false;
    update public.requests r
       set quote_is_final = false
      from public.quotes q
     where q.id = new.quote_id
       and r.id = q.request_id
       and r.quote_is_final;
  end if;
  return new;
end;
$function$;

drop trigger if exists quote_versions_final_flag on public.quote_versions;
create trigger quote_versions_final_flag
  before update on public.quote_versions
  for each row execute function public._quote_version_final_flag();

-- ---------------------------------------------------------------------------
-- ٥) العميل يطلب معاينة: يوم + عنوان.
-- ---------------------------------------------------------------------------
drop function if exists public.customer_request_inspection(uuid, date, text, text);

create or replace function public.customer_request_inspection(
  p_request_id uuid,
  p_date date,
  p_address text,
  p_note text default null,
  p_time time default null
) returns uuid
language plpgsql
security definer
set search_path = public
as $function$
declare
  v_req public.requests;
  v_id uuid;
  v_has_quote boolean;
begin
  select * into v_req from public.requests where id = p_request_id for update;
  if not found then raise exception 'not_found'; end if;
  if v_req.customer_id <> auth.uid() then raise exception 'not_owner'; end if;
  if p_date is null or p_date < current_date then raise exception 'bad_date'; end if;
  if coalesce(btrim(p_address), '') = '' then raise exception 'address_required'; end if;
  if exists (
    select 1 from public.bookings
     where request_id = p_request_id
       and kind = 'inspection'
       and status in ('requested', 'confirmed')
  ) then
    raise exception 'inspection_exists';
  end if;

  insert into public.bookings
    (request_id, customer_id, kind, scheduled_at, scheduled_date, scheduled_time,
     note, status, address_ar, requested_by)
  values (
    p_request_id, auth.uid(), 'inspection',
    (p_date + coalesce(p_time, time '10:00'))::timestamptz, p_date,
    coalesce(p_time, time '10:00'),
    p_note, 'requested', btrim(p_address), 'customer'
  )
  returning id into v_id;

  select exists (
    select 1
      from public.quotes q
      join public.quote_versions v on v.id = q.current_version_id
     where q.request_id = p_request_id
       and v.status in ('sent', 'accepted')
  ) into v_has_quote;

  if not v_has_quote then
    perform public.allow_status_change('customer requested inspection');
    update public.requests
       set status = 'verification_requested', updated_at = now()
     where id = p_request_id
       and status in ('submitted', 'in_review', 'awaiting_customer');
  end if;

  perform public._staff_task('inspection_requested',
    'العميل طلب معاينة', p_request_id, 'high', 24);

  perform public._notify(v_req.customer_id, 'inspection_requested',
    jsonb_build_object('request_id', p_request_id, 'date', p_date));

  return v_id;
end;
$function$;

revoke all on function public.customer_request_inspection(uuid, date, text, text, time)
  from public, anon;
grant execute on function public.customer_request_inspection(uuid, date, text, text, time)
  to authenticated;

-- ---------------------------------------------------------------------------
-- ٦) العميل يلغي المعاينة.
-- ---------------------------------------------------------------------------
create or replace function public.customer_cancel_inspection(p_booking_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $function$
declare
  v_b public.bookings;
begin
  select * into v_b from public.bookings where id = p_booking_id for update;
  if not found then raise exception 'not_found'; end if;
  if v_b.customer_id <> auth.uid() then raise exception 'not_owner'; end if;
  if v_b.kind <> 'inspection' then raise exception 'not_inspection'; end if;
  if v_b.status not in ('requested', 'confirmed') then
    raise exception 'inspection_not_cancellable';
  end if;

  update public.bookings set status = 'cancelled' where id = p_booking_id;

  perform public._staff_task('inspection_cancelled',
    'العميل لغى المعاينة', v_b.request_id, 'normal', 24);
end;
$function$;

revoke all on function public.customer_cancel_inspection(uuid) from public, anon;
grant execute on function public.customer_cancel_inspection(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- ٧) الموظف يقول للعميل: محتاجين معاينة أو مقاسات دقيقة قبل ما نسعّر.
-- ---------------------------------------------------------------------------
create or replace function public.staff_request_inspection(
  p_request_id uuid,
  p_note text default null
) returns void
language plpgsql
security definer
set search_path = public
as $function$
declare
  v_req public.requests;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  select * into v_req from public.requests where id = p_request_id for update;
  if not found then raise exception 'not_found'; end if;

  update public.requests
     set needs_inspection = true,
         inspection_note = nullif(btrim(coalesce(p_note, '')), ''),
         updated_at = now()
   where id = p_request_id;

  if v_req.status in ('submitted', 'in_review', 'awaiting_customer') then
    perform public.allow_status_change('inspection needed');
    update public.requests
       set status = 'verification_requested', updated_at = now()
     where id = p_request_id;
  end if;

  perform public._notify(v_req.customer_id, 'inspection_needed',
    jsonb_build_object(
      'request_id', p_request_id,
      'note', nullif(btrim(coalesce(p_note, '')), '')
    ));
end;
$function$;

revoke all on function public.staff_request_inspection(uuid, text) from public, anon;
grant execute on function public.staff_request_inspection(uuid, text)
  to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- ٨) الموظف يسجل نتيجة المعاينة.
-- ---------------------------------------------------------------------------
create or replace function public.staff_complete_inspection(
  p_booking_id uuid,
  p_notes text default null
) returns void
language plpgsql
security definer
set search_path = public
as $function$
declare
  v_b public.bookings;
  v_req public.requests;
  v_has_quote boolean;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;

  select * into v_b from public.bookings where id = p_booking_id for update;
  if not found then raise exception 'not_found'; end if;
  if v_b.kind <> 'inspection' then raise exception 'not_inspection'; end if;
  if v_b.status = 'done' then raise exception 'inspection_already_done'; end if;

  update public.bookings
     set status = 'done',
         completed_at = now(),
         outcome_note = nullif(btrim(coalesce(p_notes, '')), '')
   where id = p_booking_id;

  select * into v_req from public.requests where id = v_b.request_id for update;

  update public.requests
     set needs_inspection = false, updated_at = now()
   where id = v_b.request_id;

  select exists (
    select 1
      from public.quotes q
      join public.quote_versions v on v.id = q.current_version_id
     where q.request_id = v_b.request_id
       and v.status in ('sent', 'accepted')
  ) into v_has_quote;

  if v_has_quote then
    if v_req.status in ('verification_requested', 'in_review') then
      perform public.transition_request_status(
        v_b.request_id, 'quoted', 'تمت المعاينة');
    end if;
  else
    perform public.allow_status_change('inspection done');
    update public.requests
       set status = 'in_review', updated_at = now()
     where id = v_b.request_id
       and status = 'verification_requested';
  end if;

  perform public._staff_task('quote_after_inspection',
    'معاينة تمت — أصدر العرض النهائي', v_b.request_id, 'high', 24);

  perform public._notify(v_req.customer_id, 'inspection_done',
    jsonb_build_object('request_id', v_b.request_id));
end;
$function$;

revoke all on function public.staff_complete_inspection(uuid, text) from public, anon;
grant execute on function public.staff_complete_inspection(uuid, text)
  to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- ٩) العميل يكتب مقاسات حقيقية: المعاينة تتلغي أوتوماتيك والموظف يتبعتله.
-- ---------------------------------------------------------------------------
create or replace function public.customer_set_measurements(
  p_request_id uuid,
  p_values jsonb
) returns void
language plpgsql
security definer
set search_path = public
as $function$
declare
  v_req public.requests;
  v_item jsonb;
  v_sort int := 0;
begin
  select * into v_req from public.requests where id = p_request_id for update;
  if not found then raise exception 'not_found'; end if;
  if v_req.customer_id <> auth.uid() then raise exception 'not_owner'; end if;
  if p_values is null or jsonb_typeof(p_values) <> 'array' then
    raise exception 'bad_values';
  end if;

  for v_item in select * from jsonb_array_elements(p_values)
  loop
    v_sort := v_sort + 1;
    update public.request_field_values
       set value_cm = nullif(v_item->>'value_cm', '')::numeric,
           source = 'measured',
           label_ar = coalesce(v_item->>'label_ar', label_ar),
           updated_at = now()
     where request_id = p_request_id
       and field_key = coalesce(v_item->>'field_key', 'm' || v_sort::text);

    if not found then
      insert into public.request_field_values
        (request_id, field_key, label_ar, value_cm, source, sort)
      values (
        p_request_id,
        coalesce(v_item->>'field_key', 'm' || v_sort::text),
        coalesce(v_item->>'label_ar', 'مقاس'),
        nullif(v_item->>'value_cm', '')::numeric,
        'measured',
        v_sort
      );
    end if;
  end loop;

  update public.bookings
     set status = 'cancelled'
   where request_id = p_request_id
     and kind = 'inspection'
     and status in ('requested', 'confirmed');

  update public.requests
     set needs_inspection = false, updated_at = now()
   where id = p_request_id;

  perform public._staff_task('measurements_ready',
    'العميل بعت مقاسات — جاهز للتسعير', p_request_id, 'high', 24);

  perform public._notify(v_req.customer_id, 'measurements_saved',
    jsonb_build_object('request_id', p_request_id));
end;
$function$;

revoke all on function public.customer_set_measurements(uuid, jsonb) from public, anon;
grant execute on function public.customer_set_measurements(uuid, jsonb)
  to authenticated;

-- ---------------------------------------------------------------------------
-- ١٠) الموظف يعتمد العرض النهائي: النسخ التانية بتتلغي والنهائي هو اللي يبان.
-- ---------------------------------------------------------------------------
create or replace function public.staff_set_quote_final(p_version_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $function$
declare
  v_version public.quote_versions;
  v_request uuid;
begin
  if not (public.is_staff() and public.has_permission('issue_quote')) then
    raise exception 'forbidden';
  end if;

  select * into v_version from public.quote_versions where id = p_version_id for update;
  if not found then raise exception 'not_found'; end if;
  if v_version.status <> 'sent' then raise exception 'not_sent'; end if;

  select q.request_id into v_request from public.quotes q where q.id = v_version.quote_id;

  update public.quote_versions
     set status = 'cancelled',
         cancelled_reason = 'superseded_by_final',
         superseded_by = p_version_id,
         responded_at = now()
   where quote_id = v_version.quote_id
     and id <> p_version_id
     and status in ('draft', 'sent');

  update public.quote_versions
     set is_final = true, updated_at = now()
   where id = p_version_id;

  update public.quotes
     set current_version_id = p_version_id, updated_at = now()
   where id = v_version.quote_id;

  update public.requests
     set quote_is_final = true, updated_at = now()
   where id = v_request;

  perform public._notify(
    (select customer_id from public.requests where id = v_request),
    'quote_final',
    jsonb_build_object('request_id', v_request, 'version_id', p_version_id));
end;
$function$;

revoke all on function public.staff_set_quote_final(uuid) from public, anon;
grant execute on function public.staff_set_quote_final(uuid)
  to authenticated, service_role;
