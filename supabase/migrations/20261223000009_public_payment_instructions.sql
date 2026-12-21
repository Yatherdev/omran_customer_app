-- ثلاثة مفاتيح في app_config ملهاش وصول للعميل، فقيمها مش بتوصل للتطبيق:
--
--   * payment_instructions_ar — تعليمات الدفع اللي بتتقال للعميل.
--   * quote_turnaround_hours  — مدة بدء التنفيذ بعد التعاقد (opsConfigProvider
--     بيطلبها والـRLS بترفضها، فالسطر بيختفي حتى لو القيمة متظبطة).
--   * expected_response_hours — مدة الرد على الطلب، نفس الحكاية.
--
-- السبب إن فيه **قايستين** للي العميل يقدر يقراه: allowlist جوه الدالة
-- get_public_config، وallowlist في سياسة الـRLS app_config_select. المفاتيح
-- دي مش في ولا واحدة منهم، فكل قراءة بترجع فاضي.
--
-- اللي هنا: إضافة التلاتة للقايستين. مفيش أي تغيير تاني في الدالة ولا السياسة.

-- ---------------------------------------------------------------------------
-- ١) الدالة: إضافة التلاتة في آخر الـallowlist.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_public_config()
 RETURNS json
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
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
$function$;
-- ---------------------------------------------------------------------------
-- ٢) سياسة RLS: نفس التلاتة في نفس القايمة، عشان القراءة المباشرة من الجدول
--    (ops_config و app_bootstrap) تشتغل برضه.
-- ---------------------------------------------------------------------------
alter policy app_config_select on public.app_config
  to authenticated
  using ((is_staff() OR (key = ANY (ARRAY['maintenance_mode'::text, 'maintenance_message_ar'::text, 'min_customer_app_build'::text, 'workshop_phone'::text, 'workshop_phone_2'::text, 'workshop_name_ar'::text, 'payment_vodafone_number'::text, 'payment_instapay_address'::text, 'payment_workshop_address_ar'::text, 'payment_workshop_hours_ar'::text, 'payment_deposit_percent'::text, 'payment_proof_hold_hours'::text, 'payment_visit_slot_minutes'::text, 'payment_support_whatsapp'::text, 'quote_terms_ar'::text, 'quote_valid_days'::text, 'payment_instructions_ar'::text, 'quote_turnaround_hours'::text, 'expected_response_hours'::text]))));
