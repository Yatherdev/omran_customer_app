-- Realtime publication for the staff app: every table the staff screens
-- subscribe to via staffDbTickProvider (staff_realtime.dart).
-- Idempotent — skips tables already in the publication.

do $$
declare
  t text;
  tables text[] := array[
    'requests', 'quotes', 'quote_versions', 'quote_items',
    'order_payments', 'payment_proofs', 'order_refunds',
    'order_contracts', 'order_stages', 'production_stage_defs',
    'order_reviews', 'order_review_notes', 'order_change_requests',
    'deliveries', 'conversations', 'messages', 'notifications',
    'complaints', 'bookings', 'material_colors', 'manufacturers',
    'staff_members', 'workshop_working_hours', 'workshop_day_exceptions',
    'app_config'
  ];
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
