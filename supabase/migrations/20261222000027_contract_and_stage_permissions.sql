-- صلاحيات: مفتاح جديد للعقود، وربط دالتين بالمفتاح اللي بيوصفهم.
--
-- القرار (أحمد):
--   * `issue_order_contract` ليها مفتاح جديد `issue_contract`، ويتدي للأدوار
--     اللي بتصدر عقود فعلًا النهارده (owner, management, expert,
--     customer_service) — يعني محدش بيفقد شغل، والصلاحية بقت قابلة للتغيير من
--     شاشة المدير بدل ما تكون مخبّية في is_staff().
--   * `create_order_stage` بقت على `publish_stage_photos` (أدوار الإنتاج
--     عندها المفتاح، والمالك والمدير كمان).
--   * `manage_contracts` ما اتدهاش لحد جديد: بتفضل للمالك والمدير زي ما هي.
--
-- الستة الباقيين (staff_record_delivery, submit_order_review,
-- transition_request_status, staff_close_task, send_chat_message,
-- staff_ack_review_reply) سايبين is_staff() لأن مفيش مفتاح بيوصفهم — دين
-- مسجّل في HANDOVER.

insert into public.role_permissions (role, permission)
values
  ('owner', 'issue_contract'),
  ('management', 'issue_contract'),
  ('expert', 'issue_contract'),
  ('customer_service', 'issue_contract')
on conflict do nothing;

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

CREATE OR REPLACE FUNCTION public.issue_order_contract(p_request_id uuid)
 RETURNS json
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_req public.requests;
  v_offer public.quote_versions;
  v_existing public.order_contracts;
  v_deposit numeric;
  v_total int;
  v_product text;
  v_num text;
begin
  if not public.has_permission('issue_contract') then
    raise exception 'forbidden';
  end if;
  select * into v_req from public.requests where id = p_request_id;
  if not found then raise exception 'not_found'; end if;

  select * into v_existing from public.order_contracts
    where request_id = p_request_id;
  if found then
    return json_build_object('id', v_existing.id, 'existing', true);
  end if;

  v_offer := public._latest_offer(p_request_id);
  if v_offer.id is null then raise exception 'no_offer'; end if;

  select coalesce(sum(amount_egp) filter (where kind = 'deposit'), 0)
    into v_deposit from public.order_payments
    where request_id = p_request_id and state = 'paid';
  if v_deposit <= 0 then raise exception 'deposit_missing'; end if;

  v_total := round(v_offer.total)::int;

  select string_agg(qi.title, ' + ' order by qi.sort)
    into v_product from public.quote_items qi where qi.version_id = v_offer.id;

  v_num := 'CT-' || coalesce(v_req.order_number, upper(substr(
    replace(p_request_id::text, '-', ''), 1, 6)));

  insert into public.order_contracts (
    request_id, quote_version_id, contract_number, total_egp,
    deposit_egp, balance_egp, product_line_ar, lead_days, delivery_date,
    warranty_months, replacement_days, terms_ar)
  values (
    p_request_id, v_offer.id, v_num, v_total,
    round(v_deposit)::int, greatest(0, v_total - round(v_deposit)::int),
    coalesce(v_product, 'طلب مخصص'),
    coalesce(nullif(public._config_text('contract_lead_days'), '')::int, 25),
    current_date + coalesce(nullif(public._config_text('contract_lead_days'), '')::int, 25),
    coalesce(nullif(public._config_text('contract_warranty_months'), '')::int, 12),
    coalesce(nullif(public._config_text('contract_replacement_days'), '')::int, 14),
    public._config_text('quote_terms_ar')
  ) returning id into v_existing.id;

  return json_build_object('id', v_existing.id, 'existing', false);
end $function$;


revoke execute on function public.create_order_stage(uuid, text, date, text, text[]) from public, anon;
grant execute on function public.create_order_stage(uuid, text, date, text, text[]) to authenticated, service_role;

revoke execute on function public.issue_order_contract(uuid) from public, anon;
grant execute on function public.issue_order_contract(uuid) to authenticated, service_role;
