-- Migration 0017 (staff spec M1): per-order warranty duration.
-- The employee picks one of six durations while writing the quote; it is
-- copied onto the contract and shown read-only at delivery. Replaces the
-- global app_config.contract_warranty_months for this flow (the key stays,
-- unused). Nullable until picked.

alter table public.requests
  add column if not exists warranty_months smallint;

-- Six options only: ٦ شهور · سنة · سنتين · ٣ · ٤ · ٥ سنوات.
do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'requests_warranty_months_check'
  ) then
    alter table public.requests
      add constraint requests_warranty_months_check
      check (warranty_months in (6, 12, 24, 36, 48, 60));
  end if;
end $$;
