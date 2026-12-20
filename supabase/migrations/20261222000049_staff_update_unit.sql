-- Migration: the staff app can edit a unit's specs.
--
-- «تعديل المواصفات» في تطبيق الموظفين كانت مقفولة: مفيش دالة بتعدّل وحدة،
-- والمقاسات متخزنة جوه requests.rooms (JSONB) مش على جدول وحدات.
--
-- الدالة دي بتعدّل وحدة واحدة جوه طلب واحد:
--   • تتحقق إن اللي بينادي موظف فعلاً وعنده صلاحية إصدار عرض (issue_quote)
--     — دي صلاحية الخبير والخدمة والإدارة، وهي اللي بتشتغل على المواصفات
--     قبل العرض.
--   • تتحقق من القيم: مفاتيح معروفة بس، مقاسات أرقام موجبة وبحد أقصى
--     ١٠ متر، الملاحظات بطول معقول.
--   • بتحدّث requests.rooms في نفس مكان الوحدة، وبتحدّث صف request_rooms
--     (الملاحظات وplace_ready).
--   • بتسجّل قبل/بعد + مين + إمتى في audit_logs.
--
-- شكل البيانات اللي تطبيق العميل بيقراه ما بيتغيّرش: نفس مفاتيح
-- requests.rooms ونفس الأنواع. photo_ids مابتتلمسش (ملك تطبيق العميل).

create or replace function public.staff_update_unit(
  p_request_id uuid,
  p_room_id uuid,
  p_specs jsonb
)
returns jsonb
language plpgsql
security definer
set search_path to public
as $$
declare
  v_rooms jsonb;
  v_room jsonb;
  v_next jsonb;
  v_idx int;
  v_key text;
  v_sort int;
  v_name text;
  v_val jsonb;
  v_cm numeric;
  v_ready text;
  v_staff_note text;
begin
  if not public.is_staff() or not public.has_permission('issue_quote') then
    raise exception 'forbidden';
  end if;

  if p_specs is null or jsonb_typeof(p_specs) <> 'object' then
    raise exception 'bad_specs';
  end if;

  -- مفاتيح معروفة بس: أي مفتاح تاني بيترفض بدل ما يتحفظ ويضيع.
  if exists (
    select 1
      from jsonb_object_keys(p_specs) as k
     where k not in ('fields', 'needs', 'style', 'level', 'doors',
                     'chairs', 'kitchen', 'notes', 'place_ready',
                     'staff_note')
  ) then
    raise exception 'unknown_field';
  end if;

  select coalesce(r.rooms, '[]'::jsonb)
    into v_rooms
    from public.requests r
   where r.id = p_request_id;
  if not found then
    raise exception 'request_not_found';
  end if;

  select rr.sort, nullif(btrim(coalesce(rr.room_key, '')), '')
    into v_sort, v_key
    from public.request_rooms rr
   where rr.id = p_room_id
     and rr.request_id = p_request_id;
  if not found then
    raise exception 'unit_not_found';
  end if;

  -- مكان الوحدة في مصفوفة requests.rooms: بالمفتاح لو موجود، وإلا بترتيب
  -- صف الوحدة (request_rooms.sort = رقم العنصر في المصفوفة).
  if v_key is not null then
    select (t.ord - 1)
      into v_idx
      from jsonb_array_elements(v_rooms) with ordinality as t(el, ord)
     where btrim(coalesce(t.el ->> 'room_key', '')) = v_key
     limit 1;
  end if;
  if v_idx is null then
    v_idx := v_sort;
  end if;
  if v_idx is null or v_idx < 0 or v_idx >= jsonb_array_length(v_rooms) then
    raise exception 'unit_not_found';
  end if;
  v_room := v_rooms -> v_idx;
  v_name := coalesce(v_room ->> 'name_ar', '');

  -- المقاسات: كل قيمة لازم تكون رقم موجب وبحد أقصى ١٠ متر.
  if p_specs ? 'fields' then
    if jsonb_typeof(p_specs -> 'fields') <> 'object' then
      raise exception 'bad_measurement';
    end if;
    for v_val in select value from jsonb_each(p_specs -> 'fields') loop
      if jsonb_typeof(v_val) <> 'object' then
        raise exception 'bad_measurement';
      end if;
      v_cm := null;
      begin
        v_cm := nullif(btrim(coalesce(v_val ->> 'value_cm', '')), '')::numeric;
      exception when others then
        raise exception 'bad_measurement';
      end;
      if v_cm is not null and (v_cm <= 0 or v_cm > 1000) then
        raise exception 'bad_measurement';
      end if;
    end loop;
  end if;

  if p_specs ? 'needs' and jsonb_typeof(p_specs -> 'needs') <> 'array' then
    raise exception 'bad_needs';
  end if;
  if p_specs ? 'kitchen'
     and jsonb_typeof(p_specs -> 'kitchen') not in ('object', 'null') then
    raise exception 'bad_kitchen';
  end if;
  if p_specs ? 'notes'
     and length(coalesce(p_specs ->> 'notes', '')) > 2000 then
    raise exception 'notes_too_long';
  end if;

  -- الدمج: الحقول الجديدة فوق القديمة، والمقاسات حقل حقل.
  v_next := v_room || (p_specs - 'fields' - 'staff_note');
  if p_specs ? 'fields' then
    v_next := v_next || jsonb_build_object(
      'fields',
      coalesce(v_room -> 'fields', '{}'::jsonb) || (p_specs -> 'fields')
    );
  end if;

  update public.requests
     set rooms = jsonb_set(v_rooms, array[v_idx::text], v_next, false),
         updated_at = now()
   where id = p_request_id;

  v_ready := nullif(btrim(coalesce(p_specs ->> 'place_ready', '')), '');
  v_staff_note := case
    when p_specs ? 'staff_note'
      then nullif(btrim(coalesce(p_specs ->> 'staff_note', '')), '')
  end;

  update public.request_rooms rr
     set notes_ar = case
           when p_specs ? 'notes'
             then nullif(btrim(coalesce(p_specs ->> 'notes', '')), '')
           else rr.notes_ar
         end,
         staff_note_ar = coalesce(v_staff_note, rr.staff_note_ar),
         place_ready = coalesce(v_ready, rr.place_ready)
   where rr.id = p_room_id;

  insert into public.audit_logs (actor_id, action, table_name, row_id, diff)
  values (
    auth.uid(),
    'staff_update_unit',
    'requests',
    p_request_id::text,
    jsonb_build_object(
      'unit_id', p_room_id,
      'room_key', coalesce(v_key, ''),
      'room_name', v_name,
      'before', v_room,
      'after', v_next
    )
  );

  return v_next;
end;
$$;

revoke all on function public.staff_update_unit(uuid, uuid, jsonb)
  from public, anon;
grant execute on function public.staff_update_unit(uuid, uuid, jsonb)
  to authenticated;
