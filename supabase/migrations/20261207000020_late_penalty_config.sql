-- Migration 0020 (staff spec M4): late penalty percent per week.
-- Real setting read by M-55 and the contract terms; no screen hardcodes
-- the 1% figure. Inserted on conflict do nothing; existing rows untouched.

insert into public.app_config (key, value)
values ('late_penalty_percent_per_week', '1'::jsonb)
on conflict (key) do nothing;
