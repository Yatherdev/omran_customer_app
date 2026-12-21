-- رفض إثبات الدفع من غير سبب: مقفول في الدالة نفسها.
--
-- المشكلة: `verify_payment_proof` في فرع الرفض بتكتب
--   set state = 'rejected', reject_reason = p_reason
-- من غير أي شرط على p_reason. يعني رفض بـnull بينجح، والإثبات بيتقفل
-- «مرفوض» بلا سبب — والعميل بيشوف إثباته مرفوض ومش عارف ليه، والموظف
-- اللي بيتصل بيه مالوش حاجة يقولها.
--
-- اللي اتغير: الشرط بقى جوه `verify_payment_proof` (المكان اللي بيكتب
-- 'rejected') مش في الغلاف `staff_review_payment_proof` — عشان أي مسار
-- تاني بينادي الدالة يبقى مغطى، ومفيش كتابة بتحصل قبل ما يترفض.
--
-- الرفض التلقائي «superseded» (لما إثبات تاني على نفس الدفعة يتعتمد) مش
-- متأثر: بيكتب سببه بنفسه جوه فرع الاعتماد.
--
-- إصلاح للقراءة بس بعد التطبيق:
--   select count(*) from public.payment_proofs
--    where state = 'rejected' and coalesce(btrim(reject_reason), '') = '';
--   select count(*) from public.order_payments
--    where state = 'rejected' and coalesce(btrim(reject_reason), '') = '';

create or replace function public.verify_payment_proof(
  p_proof_id uuid,
  p_approve boolean,
  p_reason text
)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_proof public.payment_proofs;
  v_payment public.order_payments;
  v_request public.requests;
begin
  if not public.is_staff() then
    raise exception 'not_allowed';
  end if;

  select * into v_proof from public.payment_proofs
  where id = p_proof_id for update;
  if not found then
    raise exception 'not_found';
  end if;
  select * into v_payment from public.order_payments
  where id = v_proof.payment_id for update;
  select * into v_request from public.requests
  where id = v_payment.request_id for update;

  if p_approve then
    -- الدفعة بتتحصل في مرحلتها بس: مفيش اعتماد دفعة تسليم وطلب لسه في الورشة.
    perform public._assert_payment_stage(v_payment.kind, v_request.status::text);

    update public.payment_proofs
    set state = 'approved', reviewed_by = auth.uid(), reviewed_at = now()
    where id = p_proof_id;
    update public.payment_proofs
    set state = 'rejected', reviewed_by = auth.uid(), reviewed_at = now(),
        reject_reason = 'superseded'
    where payment_id = v_payment.id and state = 'under_review';

    update public.order_payments
    set state = 'paid', paid_at = now(), verified_by = auth.uid(),
        reject_reason = null
    where id = v_payment.id;

    perform public._advance_after_final_payment(v_payment.id);
  else
    -- رفض من غير سبب مرفوض: السبب هو اللي بيوصل للعميل.
    if p_reason is null or btrim(p_reason) = '' then
      raise exception 'reason_required: رفض إثبات الدفع محتاج سبب مكتوب — العميل بيشوفه.'
        using errcode = '22023';
    end if;

    update public.payment_proofs
    set state = 'rejected', reject_reason = p_reason,
        reviewed_by = auth.uid(), reviewed_at = now()
    where id = p_proof_id;
    update public.order_payments
    set state = 'rejected', reject_reason = p_reason
    where id = v_payment.id;
  end if;

  return jsonb_build_object('proof_id', p_proof_id, 'approved', p_approve);
end;
$$;

revoke execute on function public.verify_payment_proof(uuid, boolean, text)
  from public, anon;
grant execute on function public.verify_payment_proof(uuid, boolean, text)
  to authenticated, service_role;
