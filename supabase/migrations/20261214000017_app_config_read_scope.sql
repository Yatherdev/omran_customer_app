-- app_config was readable in full by every signed-in account, which defeats
-- the get_public_config() allowlist. Customers now see only the keys the
-- customer app actually reads; staff keep seeing everything.
--
-- Any new key is invisible to customers until it is added here.

-- NOTE: numbered ...017 matching the phases doc (slot was free).

drop policy if exists app_config_select on public.app_config;

create policy app_config_select on public.app_config
  for select to authenticated
  using (
    public.is_staff()
    or key in (
      'maintenance_mode',
      'maintenance_message_ar',
      'min_customer_app_build',
      'workshop_phone',
      'workshop_phone_2',
      'workshop_name_ar',
      'payment_vodafone_number',
      'payment_instapay_address',
      'payment_workshop_address_ar',
      'payment_workshop_hours_ar',
      'payment_deposit_percent',
      'payment_proof_hold_hours',
      'payment_visit_slot_minutes',
      'payment_support_whatsapp',
      'quote_terms_ar',
      'quote_valid_days'
    )
  );
