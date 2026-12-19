-- نشر مرحلة إنتاج بيوصل للعميل كإشعار.
--
-- create_order_stage كانت بتسجّل المرحلة وصورها وتحرّك حالة الطلب، لكن من غير
-- أي إشعار — فالعميل ما كانش يعرف إن شغله اتحرك غير لو فتح التطبيق بنفسه.
-- (نفس النمط اللي _notify_customer_delivery بتعمله مع التسليم.)
--
-- إشعار واحد لكل نشر مرحلة، وبيغطي صورها كمان: الصور بتتكتب في نفس الاستدعاء،
-- ومفيش مسار تاني بينشر صور مرحلة لوحده (تطبيق الموظفين بيقرا الجدول بس).
-- النوع 'stage_published'، والعنوان والنص في payload زي باقي الإشعارات
-- (title_ar / body_ar / request_id).

CREATE OR REPLACE FUNCTION public.create_order_stage(p_request_id uuid, p_stage_key text, p_happened_on date, p_note_ar text, p_storage_paths text[])
 RETURNS json
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_stage_id uuid;
  v_path text;
  v_pos int := 0;
  v_requester_uid text := auth.uid()::text;
  v_status public.request_status;
  v_stage_name text;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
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

  -- المرحلة حدث: العقد بيتقفل للإنتاج، والتسليم بيقفل للإنتاج للتسليم.
  select status into v_status from public.requests
   where id = p_request_id;
  if v_status = 'contracted' then
    perform public._transition_request_status(
      p_request_id, 'in_production', 'بدء مرحلة إنتاج');
    v_status := 'in_production';
  end if;
  if p_stage_key = 'handover' and v_status = 'in_production' then
    perform public._transition_request_status(
      p_request_id, 'ready_for_delivery', 'الطلب جاهز للتسليم');
  end if;

  -- العميل لازم يعرف إن شغله اتحرك. إشعار واحد لكل نشر مرحلة، وبيغطي صورها
  -- لأن الصور بتتكتب في نفس الاستدعاء (مفيش مسار صور لوحده).
  perform public._notify(
    (select r.customer_id from public.requests r where r.id = p_request_id),
    'stage_published',
    jsonb_build_object(
      'request_id', p_request_id,
      'stage_key', p_stage_key,
      'stage_name_ar', v_stage_name,
      'photo_count', coalesce(array_length(p_storage_paths, 1), 0),
      'title_ar', 'شغلك اتحرك',
      'body_ar', 'تم تسجيل مرحلة «' || v_stage_name || '»'
        || case
             when coalesce(array_length(p_storage_paths, 1), 0) > 0
               then ' مع ' || translate(
                      coalesce(array_length(p_storage_paths, 1), 0)::text,
                      '0123456789', '٠١٢٣٤٥٦٧٨٩')
                    || ' صور'
             else ''
           end
        || '.'
    ));

  return json_build_object('stage_id', v_stage_id);
end $function$;

-- الدالة مش للعميل: is_staff() جوه الدالة، والـEXECUTE زي ما هو.
revoke execute on function public.create_order_stage(uuid, text, date, text, text[]) from public, anon;
grant execute on function public.create_order_stage(uuid, text, date, text, text[]) to authenticated, service_role;
