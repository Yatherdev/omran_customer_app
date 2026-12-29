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
