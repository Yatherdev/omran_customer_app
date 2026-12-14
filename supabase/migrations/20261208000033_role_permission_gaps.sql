-- Migration 33: role_permissions gaps found by auditing every RPC the
-- staff app calls against has_permission() guards.
--
-- The employee area is shared by expert AND customer_service, and its
-- screens expose payment-proof review and the quote editor. The manager
-- quote screen calls staff_send_quote (issue_quote) but management had
-- no issue_quote seed.
--
-- Apply with: supabase db push   (or paste into the SQL Editor).

insert into public.role_permissions (role, permission) values
  -- Employee area: review payment proofs / mark cash payments on orders.
  ('expert', 'record_payment'),
  ('customer_service', 'record_payment'),
  -- Employee area: quote editor (save + send) for customer_service.
  ('customer_service', 'issue_quote'),
  -- Manager area: send quotes from the order screen.
  ('management', 'issue_quote')
on conflict do nothing;
