-- إصلاح ٤: العميل يقدر يمسح إثبات دفع رفعه بالغلط.
--
-- bucket «payment-proofs» كان فيه policy للقراءة والإضافة بس، فلو العميل رفع
-- صورة غلط مكنش قادر يمسحها. الصلاحية هنا لصاحب الملف بس (أول مجلد في المسار
-- = user id، زي سياسة الإضافة)، والستاف عنده وصول من مساره.

drop policy if exists payment_proofs_storage_delete on storage.objects;
create policy payment_proofs_storage_delete
  on storage.objects
  for delete
  to authenticated
  using (
    bucket_id = 'payment-proofs'
    and (storage.foldername(name))[1] = (auth.uid())::text
  );
