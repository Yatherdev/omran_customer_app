-- إصلاح ٢: اعتماد إثبات الدفع بيمشي على مسار واحد.
--
-- كان فيه تنفيذين للاعتماد:
--   * verify_payment_proof — بيعتمد، بيلغي باقي الإثباتات اللي على نفس الدفعة،
--     وبينادي _advance_after_deposit (فالطلب بيتقدم من awaiting_contract
--     لـcontracted بعد دفع المقدم).
--   * staff_review_payment_proof — اللي تطبيق الموظفين بيناديها — بتعمل نفس
--     الحاجة تقريبًا لكن **من غير** إلغاء الإثباتات التانية ومن غير
--     _advance_after_deposit. يعني الاعتماد من التطبيق ما كانش بيحرّك حالة
--     الطلب، والعميل يفضل مستني عقد رغم إنه دفع.
--
-- الإصلاح: staff_review_payment_proof بقت تحتفظ ببوابتها (record_payment) وشرطها
-- (الإثبات under_review) وبعدين تفوّض لـverify_payment_proof. مسار واحد للحقيقة.

create or replace function public.staff_review_payment_proof(
  p_proof_id uuid, p_approve boolean, p_reason text default null)
returns void
language plpgsql
security definer
set search_path = public
as $function$
begin
  if not (public.is_staff() and public.has_permission('record_payment')) then
    raise exception 'forbidden';
  end if;
  if not exists (
    select 1 from public.payment_proofs
     where id = p_proof_id and state = 'under_review'
  ) then
    raise exception 'not_under_review';
  end if;

  perform public.verify_payment_proof(p_proof_id, p_approve, p_reason);
end;
$function$;

revoke execute on function public.staff_review_payment_proof(uuid, boolean, text) from public, anon;
grant execute on function public.staff_review_payment_proof(uuid, boolean, text) to authenticated, service_role;
