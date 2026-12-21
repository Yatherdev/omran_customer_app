-- حذف حساب العميل: الهوية بتروح، وسجل الطلب بيفضل من غير أي بيانات تعرّف صاحبه.
--
-- الترتيب: منع الحذف لو فيه طلب مفتوح، بعدها مسح النصوص الشخصية، بعدها حذف
-- الصفوف اللي ملهاش معنى من غير هوية، بعدها تحويل كل مرجع للعميل على بروفايل
-- «عميل محذوف» (سنتينل)، وأخيرًا حذف البروفايل والحساب.
--
-- ليه سنتينل مش NULL: أكتر من عشرة أعمدة NOT NULL، وموديلات التطبيق بتقرا
-- customer_id كقيمة مش nullable، وشاشات الموظفين بتعمل join على profiles
-- لعرض اسم العميل. السنتينل بيحافظ على كل ده وبيمنع أي ربط بالشخص.

-- البروفايل البديل. الحساب اللي وراه من غير رقم وإيميل و identity، فمحدش
-- يقدر يسجّل دخول بيه.
insert into auth.users (id) values ('00000000-0000-4000-8000-000000000001')
  on conflict (id) do nothing;

insert into public.profiles (id, kind, full_name)
values ('00000000-0000-4000-8000-000000000001', 'customer', 'عميل محذوف')
on conflict (id) do update
  set kind = 'customer',
      full_name = 'عميل محذوف',
      phone = null,
      email = null,
      area = null,
      birth_date = null;

create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_sent constant uuid := '00000000-0000-4000-8000-000000000001';
  v_tbl text;
  v_col text;
begin
  if v_uid is null then
    raise exception 'not_signed_in';
  end if;
  if v_uid = v_sent then
    raise exception 'forbidden';
  end if;

  -- الطلب المفتوح بيمنع الحذف: ليه التزامات تنفيذ ودفع لسه شغالة.
  if exists (
    select 1 from public.requests r
     where r.customer_id = v_uid
       and r.status not in ('delivered', 'closed', 'cancelled', 'rejected')
  ) then
    raise exception 'open_orders';
  end if;

  -- البروفايل البديل لازم يكون موجود قبل أي تحويل.
  insert into auth.users (id) values (v_sent) on conflict (id) do nothing;
  insert into public.profiles (id, kind, full_name)
  values (v_sent, 'customer', 'عميل محذوف')
  on conflict (id) do update
    set full_name = 'عميل محذوف', phone = null, email = null,
        area = null, birth_date = null;

  -- ١) النصوص الشخصية في السجلات اللي بتفضل.
  update public.requests set
    notes = null,
    area_text = null,
    lat = null,
    lng = null,
    -- أوصاف الأوضة والملاحظات والصور بتتشال، والمقاسات والأنواع بتفضل.
    rooms = coalesce((
      select jsonb_agg(jsonb_build_object(
        'room_key', x -> 'room_key',
        'name_ar', x -> 'name_ar',
        'category_id', x -> 'category_id',
        'needs', '[]'::jsonb))
        from jsonb_array_elements(rooms) x), '[]'::jsonb)
   where customer_id = v_uid;

  update public.complaints
     set description = '', staff_note = null, photo_paths = '[]'::jsonb
   where customer_id = v_uid;

  update public.deliveries
     set review = null, rating = null, review_notes = null, signature_path = null
   where customer_id = v_uid;

  update public.order_contracts oc
     set signature_name_ar = null, signature_device = null, signature_hash = null
    from public.requests q
   where q.id = oc.request_id and q.customer_id = v_uid;

  update public.order_stages os
     set note_ar = null, delay_reason = null
    from public.requests q
   where q.id = os.request_id and q.customer_id = v_uid;

  update public.bookings set note = null, code = null where customer_id = v_uid;
  update public.payment_receipts set note_ar = null where customer_id = v_uid;

  update public.payment_proofs pp
     set reference = null
    from public.order_payments op
    join public.requests q on q.id = op.request_id
   where op.id = pp.payment_id and q.customer_id = v_uid;

  -- ٢) صفوف ملهاش معنى من غير هوية.
  delete from public.messages m
   using public.conversations c
   where c.id = m.conversation_id and c.customer_id = v_uid;
  delete from public.conversations where customer_id = v_uid;
  delete from public.order_review_note_replies where customer_id = v_uid;
  delete from public.notifications where user_id = v_uid;
  delete from public.customer_addresses where customer_id = v_uid;

  -- ٣) كل مرجع للعميل يتحوّل على البروفايل البديل. بنلف على المفاتيح
  --    الأجنبية من pg_constraint مش على قايمة مكتوبة بإيدنا، عشان أي عمود
  --    جديد يتضاف بعد كده ما يوقفش الحذف.
  for v_tbl, v_col in
    select c.conrelid::regclass::text, a.attname
      from pg_constraint c
      join unnest(c.conkey) k(attnum) on true
      join pg_attribute a on a.attrelid = c.conrelid and a.attnum = k.attnum
     where c.contype = 'f'
       and c.confrelid = 'public.profiles'::regclass
       and c.conrelid <> 'public.profiles'::regclass
  loop
    execute format('update %s set %I = $1 where %I = $2', v_tbl, v_col, v_col)
      using v_sent, v_uid;
  end loop;

  -- ٤) الهوية نفسها.
  delete from public.profiles where id = v_uid;
  delete from auth.users where id = v_uid;
end;
$$;

revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
