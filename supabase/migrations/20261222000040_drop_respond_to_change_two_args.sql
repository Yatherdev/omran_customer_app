-- شيل النسخة الثنائية من respond_to_change.
--
-- الدالة ليها نسختين: (uuid, boolean) و(uuid, boolean, text default null).
-- أي نداء بمفتاحين بس ممكن يقع في خطر 300 ambiguous من PostgREST. التطبيق
-- بينادي التلاتة دايمًا (p_change_id, p_accept, p_note)، ومفيش أي كود في
-- ريبو العميل أو ريبو الموظفين بينادي بمفتاحين، ومفيش دالة في القاعدة
-- بتناديها. فالثنائية اتشالت.

drop function if exists public.respond_to_change(uuid, boolean);
