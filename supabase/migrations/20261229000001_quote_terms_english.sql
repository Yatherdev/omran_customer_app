-- English terms columns — additive and nullable.
--
-- The English text is content the workshop writes when it enters the Arabic.
-- Nothing here fills it: when terms_en is null the app keeps showing the Arabic,
-- so the Arabic app is unchanged and the English app shows Arabic only where the
-- workshop has not written the English yet.
--
-- Not run against the database yet.

alter table public.order_contracts
  add column if not exists terms_en text;

alter table public.quote_versions
  add column if not exists payment_terms_en text;

-- The default terms that live in app_config get an English twin.
-- Same shape as its Arabic twin: quote_terms_ar is a JSON string, so the
-- English key is seeded as an empty string, not an array. An empty string means
-- "nothing written yet" and the app falls back to the Arabic text.
insert into public.app_config (key, value)
values
  ('quote_terms_ar', '[]'::jsonb),
  ('quote_terms_en', '""'::jsonb)
on conflict (key) do nothing;

insert into public.app_config (key, value)
values
  ('quote_terms_six_en', '[]'::jsonb)
on conflict (key) do nothing;

comment on column public.order_contracts.terms_en is
  'English terms body. Null = not written yet; the app falls back to terms_ar.';
comment on column public.quote_versions.payment_terms_en is
  'English payment terms. Null = not written yet; the app falls back to payment_terms.';

-- The new key has to be readable through the same two allowlists that already
-- carry quote_terms_ar: the get_public_config function (part two) and the
-- app_config select policy below. Same array as
-- 20261223000009_public_payment_instructions.sql, plus 'quote_terms_en'.
alter policy app_config_select on public.app_config
  to authenticated
  using ((is_staff() OR (key = ANY (ARRAY['maintenance_mode'::text, 'maintenance_message_ar'::text, 'min_customer_app_build'::text, 'workshop_phone'::text, 'workshop_phone_2'::text, 'workshop_name_ar'::text, 'payment_vodafone_number'::text, 'payment_instapay_address'::text, 'payment_workshop_address_ar'::text, 'payment_workshop_hours_ar'::text, 'payment_deposit_percent'::text, 'payment_proof_hold_hours'::text, 'payment_visit_slot_minutes'::text, 'payment_support_whatsapp'::text, 'quote_terms_ar'::text, 'quote_terms_en'::text, 'quote_valid_days'::text, 'payment_instructions_ar'::text, 'quote_turnaround_hours'::text, 'expected_response_hours'::text]))));
