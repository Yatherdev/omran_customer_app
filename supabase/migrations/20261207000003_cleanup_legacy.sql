-- Stage 1 cleanup: drop legacy parallel-version tables and wipe test data.
-- Official systems kept: order_* journey tables, quotes/quote_versions/
-- quote_items/quote_item_costs, availability_checks, feasibility_checks,
-- verification_requests, payment_proofs, bookings, deliveries, warranties,
-- complaints, conversations/messages, notifications, tasks.

-- 1. Legacy functions that only serve dropped tables.
drop function if exists public.contract_approve(uuid);
drop function if exists public.guard_contract_freeze() cascade;

-- 2. Legacy tables (policies/triggers drop with them).
drop table if exists public.production_photos;
drop table if exists public.production_stages;
drop table if exists public.payments;
drop table if exists public.change_requests;
drop table if exists public.contracts;

-- 3. Wipe all test business data (no real customers yet).
--    Order matters only for FK safety; delete children first.
delete from public.order_stage_photos;
delete from public.order_stages;
delete from public.order_change_requests;
delete from public.order_contracts;
delete from public.order_payments;
delete from public.order_review_notes;
delete from public.order_reviews;
delete from public.payment_proofs;
delete from public.bookings;
delete from public.deliveries;
delete from public.warranties;
delete from public.complaints;
delete from public.conversation_transfers;
delete from public.messages;
delete from public.conversations;
delete from public.notifications;
delete from public.tasks;
delete from public.request_status_history;
delete from public.request_photos;
delete from public.request_material_choices;
delete from public.favorites;
delete from public.customer_addresses;
delete from public.quotes;
delete from public.quote_item_costs;
delete from public.quote_items;
delete from public.quote_versions;
delete from public.requests;

-- 5. Test accounts: children of profiles/auth.users first, then the users.
delete from public.audit_logs;
delete from public.devices;
delete from public.user_permissions;
delete from public.staff_members;
delete from public.profiles;
delete from auth.users;

-- 4. app_config: empty every TODO-OWNER placeholder and test value.
update public.app_config set value = '""'::jsonb
where key in (
  'quote_terms_ar', 'workshop_name_ar', 'workshop_city_ar',
  'vodafone_cash_number', 'instapay_address', 'bank_details_ar',
  'whatsapp_number', 'workshop_phone', 'workshop_address_ar',
  'workshop_lat', 'workshop_lng'
) or value #>> '{}' like 'TODO-OWNER%' or value #>> '{}' like '%test%'
   or value #>> '{}' like '%01234567%';
