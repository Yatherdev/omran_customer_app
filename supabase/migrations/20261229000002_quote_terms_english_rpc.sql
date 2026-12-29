-- English terms, part two: the app can only show them if the database returns
-- them. This migration adds the field to the quote payload and the key to the
-- public config allowlist. It changes nothing else.
--
-- NOT RUN. Needs the owner's approval of this exact file first.
--
-- Depends on 20261229000001_quote_terms_english.sql (the two columns and the
-- quote_terms_en key). Nothing here drops, renames or alters an existing
-- column, and no stored value changes.
--
-- Shape of the change:
--   get_quote        same parameters, same return type, same fields in the same
--                    order, plus one new field 'terms_en' right after 'terms_ar'.
--                    'terms_ar' keeps its exact expression.
--   get_public_config same function, one more key in the allowlist. The rest of
--                    the allowlist is copied from the current definition in
--                    20261223000009_public_payment_instructions.sql, so nothing
--                    that is readable today stops being readable.
-- Privileges are untouched: create or replace keeps the existing grants.
--
-- Undo: re-run the previous definition of both functions, which is
-- 20261222000048_quote_no_vat_note.sql for get_quote and
-- 20261223000009_public_payment_instructions.sql for get_public_config. Both
-- are plain create or replace, so re-applying them removes 'terms_en' and the
-- allowlist key without touching any data.

create or replace function public.get_quote(p_version_id uuid)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_version public.quote_versions;
  v_quote public.quotes;
  v_request public.requests;
  v_profile public.profiles;
  v_category text;
  v_items jsonb;
  v_materials jsonb;
  v_offer_no text;
  v_deposit numeric;
  v_balance numeric;
  v_first numeric;
  v_making numeric;
  v_delivery numeric;
begin
  select * into v_version from public.quote_versions where id = p_version_id;
  if not found then
    raise exception 'not_found';
  end if;
  select * into v_quote from public.quotes where id = v_version.quote_id;
  select * into v_request from public.requests where id = v_quote.request_id;

  -- Staff previews the same document; the customer only sees his own.
  if v_request.customer_id <> auth.uid() and not public.is_staff() then
    raise exception 'not_owner';
  end if;

  select * into v_profile from public.profiles where id = v_request.customer_id;
  select name_ar into v_category from public.categories where id = v_request.category_id;

  select coalesce(jsonb_agg(jsonb_build_object(
           'title', qi.title,
           'basis_line', qi.basis_line,
           'pricing_method', qi.pricing_method,
           'spec', coalesce(qi.spec ->> 'summary', qi.spec ->> 'label', ''),
           'quantity', qi.qty,
           'unit', qi.unit,
           'storeys', qi.storeys,
           'line_total', qi.line_total
         ) order by qi.sort, qi.created_at), '[]'::jsonb)
  into v_items
  from public.quote_items qi
  where qi.version_id = p_version_id;

  select coalesce(jsonb_agg(jsonb_build_object(
           'name', qm.name_ar,
           'code', qm.code,
           'kind', qm.kind
         ) order by qm.sort, qm.created_at), '[]'::jsonb)
  into v_materials
  from public.quote_materials qm
  where qm.version_id = p_version_id;

  v_offer_no := coalesce(v_version.offer_number, '');

  -- Stage amounts: computed here from the quote total. Null percent stays null.
  v_first := case when v_version.pay_first_percent is null then null
             else coalesce(v_version.pay_first_egp,
                           round(v_version.total * v_version.pay_first_percent / 100.0))
             end;
  v_making := case when v_version.pay_making_percent is null then null
              else coalesce(v_version.pay_making_egp,
                            round(v_version.total * v_version.pay_making_percent / 100.0))
              end;
  v_delivery := case when v_version.pay_delivery_percent is null then null
                else coalesce(v_version.pay_delivery_egp,
                              round(v_version.total * v_version.pay_delivery_percent / 100.0))
                end;

  -- Kept for older clients: what is due at approval, and what is left after it.
  v_deposit := v_first;
  v_balance := case when v_first is null then null else v_version.total - v_first end;

  return jsonb_build_object(
    'offer_id', p_version_id,
    'request_id', v_request.id,
    'offer_number', v_offer_no,
    'room_name', v_quote.room_name,
    'issued_at', coalesce(v_version.issued_at, v_version.created_at),
    'valid_until', v_version.valid_until,
    'valid_days', 7,
    'expired', v_version.valid_until is not null
               and v_version.valid_until < current_date,
    'client_name', v_profile.full_name,
    'client_phone', v_profile.phone,
    'address', coalesce(v_request.area_text, ''),
    'category', v_category,
    'subtotal', v_version.subtotal,
    'transport', v_version.transport,
    'installation', v_version.installation,
    'total', v_version.total,
    'items', v_items,
    'materials', v_materials,
    'terms', coalesce(
      (select value from public.app_config where key = 'quote_terms_six_ar'),
      '[]'::jsonb),
    'company', jsonb_build_object(
      'name', coalesce(public._config_text('workshop_name_ar'), ''),
      'address', coalesce(public._config_text('payment_workshop_address_ar'), ''),
      'phone1', coalesce(public._config_text('workshop_phone'), ''),
      'phone2', coalesce(public._config_text('workshop_phone_2'), '')
    ),
    'pricing_confidence', v_version.pricing_confidence,
    'execution_period', v_version.execution_period,
    'exclusions', v_version.exclusions_ar,
    -- الضريبة اتشالت من العرض بقرار المالك: مفيش سطر ضريبة في الرد.
    'vat_note', '',
    'deposit_percent', v_version.pay_first_percent,
    'deposit_egp', v_deposit,
    'balance_egp', v_balance,
    'pay_first_percent', v_version.pay_first_percent,
    'pay_making_percent', v_version.pay_making_percent,
    'pay_delivery_percent', v_version.pay_delivery_percent,
    'pay_first_egp', v_first,
    'pay_making_egp', v_making,
    'pay_delivery_egp', v_delivery,
    'terms_ar', coalesce(v_version.payment_terms,
                         public._config_text('quote_terms_ar')),
    'terms_en', coalesce(v_version.payment_terms_en,
                         public._config_text('quote_terms_en')),
    'warranty_terms', v_version.warranty_terms,
    'status', v_request.status::text,
    'version_status', v_version.status
  );
end;
$$;

create or replace function public.get_public_config()
returns json
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(jsonb_object_agg(key, value), '{}'::jsonb)
  from public.app_config
  where key in (
    'payment_vodafone_number',
    'payment_instapay_address',
    'payment_workshop_address_ar',
    'payment_workshop_hours_ar',
    'payment_deposit_percent',
    'payment_proof_hold_hours',
    'payment_visit_slot_minutes',
    'quote_terms_ar',
    'quote_terms_en',
    'payment_support_whatsapp',
    'quote_valid_days',
    'quote_vat_note_ar',
    'quote_terms_six_ar',
    'payment_instructions_ar',
    'quote_turnaround_hours',
    'expected_response_hours',
    'workshop_name_ar',
    'workshop_phone',
    'workshop_phone_2'
  );
$$;
