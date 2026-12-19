-- ---------------------------------------------------------------------------
-- صور الشكاوى: bucket مستقل.
--
-- المشكلة: الشكوى مش مربوطة بطلب، والرفع كان بيروح `request-media` بمسار
-- `complaints/<uid>/…`. سياسة request_media_insert بتعمل
-- ((storage.foldername(name))[1])::uuid = ... فبتحاول تحوّل كلمة
-- «complaints» لـuuid وترمي 22P02 قبل ما تقارن. يعني أي شكوى بصورة كانت
-- مستحيلة.
--
-- الحل: bucket خاص اسمه complaint-media، والمسار بيبدأ بـ<uid>/، والسياسات
-- بتقارن نص بنص من غير أي cast.
-- ---------------------------------------------------------------------------

begin;

insert into storage.buckets (id, name, public)
values ('complaint-media', 'complaint-media', false)
on conflict (id) do nothing;

drop policy if exists complaint_media_insert on storage.objects;
create policy complaint_media_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'complaint-media'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists complaint_media_select on storage.objects;
create policy complaint_media_select on storage.objects
  for select to authenticated
  using (
    bucket_id = 'complaint-media'
    and ((storage.foldername(name))[1] = auth.uid()::text or public.is_staff())
  );

drop policy if exists complaint_media_delete on storage.objects;
create policy complaint_media_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'complaint-media'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

commit;
