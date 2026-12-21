-- صور مراحل التنفيذ: العميل يشوف صور طلباته هو بس.
--
-- السياسة القديمة كانت مفتوحة لأي مستخدم مسجّل دخول
-- (using: bucket_id = 'order-stage-photos')، يعني أي عميل يقدر يقرا صور
-- مراحل طلبات عملاء تانيين. الإصلاح بيربط القراءة بالجدول مش بالمسار:
-- storage.objects -> order_stage_photos -> order_stages -> requests.customer_id.

drop policy if exists stage_photos_storage_read on storage.objects;

create policy stage_photos_staff_read on storage.objects
  for select to authenticated
  using (bucket_id = 'order-stage-photos' and is_staff());

create policy stage_photos_customer_read on storage.objects
  for select to authenticated
  using (
    bucket_id = 'order-stage-photos'
    and exists (
      select 1
        from public.order_stage_photos p
        join public.order_stages s on s.id = p.stage_id
        join public.requests r on r.id = s.request_id
       where p.storage_path = storage.objects.name
         and r.customer_id = auth.uid()
    )
  );
