-- الجدولين دول العميل بيقراهم في شاشات الضمان والملاحظات، وكانوا مش منشورين
-- في supabase_realtime، فأي تغيير فيهم كان مش بيوصل للتطبيق غير بعد إعادة
-- تشغيله. الملف ده بيضيفهم لو مش موجودين (idempotent).

do $$
declare
  t text;
  tables text[] := array['order_warranties', 'order_review_note_replies'];
begin
  foreach t in array tables loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = t
    ) then
      execute format(
        'alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end $$;
