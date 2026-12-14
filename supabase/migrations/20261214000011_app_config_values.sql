-- Migration: the real owner values for app_config.
--
-- Every money / workshop value shipped as a TODO-OWNER placeholder, and
-- 20261207000003_cleanup_legacy.sql emptied them. Without these rows the
-- customer's transfer screen shows no wallet number and the cash-at-workshop
-- screen shows no address or hours, so the deposit cannot be paid at all.
--
-- Key names are the ones get_public_config() exposes and the customer app
-- maps in payment_repository.getPublicConfig(), do not rename them.
--
-- Idempotent: upsert on key, so re-running or re-applying is safe.
-- NOTE: numbered ...011 because ...010 was taken by tasks_staff_guard.

insert into public.app_config (key, value) values
  ('payment_vodafone_number',     '"01507116315"'),
  ('payment_instapay_address',    '"01507116315"'),
  ('payment_workshop_address_ar', '"طريق جمصة الساحلي — الروضة / طلخا / دقهلية"'),
  ('payment_workshop_hours_ar',   '"من ٩ ص لـ ٨ م"')
on conflict (key) do update
  set value = excluded.value;
