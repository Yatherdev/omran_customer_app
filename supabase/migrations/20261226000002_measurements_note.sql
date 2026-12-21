-- ============================================================================
-- ملاحظة المقاسات
--
-- العميل بيكتب ملاحظة مع مقاساته (فين الباب، فين الشباك…). الشاشة بتبعتها
-- من الأول، والدالة مكانتش بتقبلها، فحفظ المقاسات كان بيفشل.
--
-- إضافات فقط: عمود جديد + نسخة من الدالة بتاخد الملاحظة. النسخة القديمة
-- (باراميترين) باقية زي ما هي، فالنداءات القديمة مش هتتأثر.
-- ============================================================================

alter table public.requests
  add column if not exists measurements_note text;

create or replace function public.customer_set_measurements(
  p_request_id uuid,
  p_values jsonb,
  p_note text default null
) returns void
language plpgsql
security definer
set search_path = public
as $function$
begin
  -- المقاسات نفسها بتتحفظ بالنسخة الأصلية (وفيها فحص الملكية والمدخلات).
  perform public.customer_set_measurements(p_request_id, p_values);

  update public.requests
     set measurements_note = nullif(btrim(coalesce(p_note, '')), ''),
         updated_at = now()
   where id = p_request_id
     and customer_id = auth.uid();
end;
$function$;

revoke all on function public.customer_set_measurements(uuid, jsonb, text)
  from public, anon;
grant execute on function public.customer_set_measurements(uuid, jsonb, text)
  to authenticated;
