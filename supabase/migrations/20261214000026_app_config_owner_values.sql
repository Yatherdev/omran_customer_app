-- One owner for the owner-approved app_config values.
--
-- 20261214000011 seeded four payment keys and 20261214000016 seeded the full
-- set again. Both used `do update set value = excluded.value`, so re-applying
-- either one would silently overwrite anything the owner changed from the
-- manager settings screen.
--
-- This migration is the single place that carries the approved values, and it
-- never overwrites an existing row: `do nothing` means a value that is already
-- set stays exactly as it is (owner edits included), and a fresh database gets
-- the approved values from here.
--
-- Changing a value later = a new migration in this same shape (do nothing), or
-- the manager settings screen. Never `do update`.

insert into public.app_config (key, value) values
  ('payment_vodafone_number',     '"01507116315"'),
  ('payment_instapay_address',    '"01507116315"'),
  ('payment_workshop_address_ar', '"طريق جمصة الساحلي — الروضة / طلخا / دقهلية"'),
  ('payment_workshop_hours_ar',   '"من ٩ ص لـ ٨ م"'),
  ('payment_support_whatsapp',    '"01064319430"'),
  ('workshop_phone',              '"01507116315"'),
  ('workshop_phone_2',            '"01065757773"'),
  ('workshop_name_ar',            '"عمران للأثاث والتصنيع"')
on conflict (key) do nothing;
