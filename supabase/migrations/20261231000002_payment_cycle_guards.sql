-- ---------------------------------------------------------------------------
-- دورة الدفعات: العرض قبل العقد، والدفعة في مرحلتها.
--
-- ١) توقيع العقد مش بيعمل فلوس. الدفعات بتتولد من قبول العرض بس (submit_order)،
--    فلما العميل يوقّع عقد عرض مااتقبلش، الطلب كان بيخلص بعقد موقّع وصفر
--    دفعات وصفحة دفعات فاضية. التوقيع بقى مرفوض في الحالتين دول، والقاعدة هي
--    اللي بتمنع، مش الشاشة.
--
-- ٢) دفعة التصنيع بتفتح لما التصنيع يبدأ فعلاً، مش أول ما الطلب يتعاقد.
-- ---------------------------------------------------------------------------

create or replace function public.sign_contract(
  p_request_id uuid, p_name_ar text, p_device text)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.requests;
  v_c public.order_contracts;
  v_hash text;
begin
  v_req := public._assert_owns_request(p_request_id);
  select * into v_c from public.order_contracts
    where request_id = p_request_id for update;
  if not found then raise exception 'err_no_contract'; end if;
  if v_c.signed_at is not null then
    return json_build_object('signed_at', v_c.signed_at, 'already', true);
  end if;

  -- التزامات الدفع مصدرها قبول العرض. مفيش عرض مقبول = مفيش عقد يتوقّع.
  if not exists (
    select 1
      from public.quotes q
      join public.quote_versions v on v.quote_id = q.id
     where q.request_id = p_request_id
       and v.status = 'accepted'
  ) then
    raise exception 'err_quote_not_accepted';
  end if;

  -- ولو العرض مقبول والدفعات مش موجودة، العقد برضه مايتوقّعش: ده طلب قديم
  -- محتاج تصليح، مش توقيع.
  if not exists (
    select 1 from public.order_payments where request_id = p_request_id
  ) then
    raise exception 'err_payments_missing';
  end if;

  v_hash := md5(v_c.id::text || '|' || p_name_ar || '|' || now()::text);
  update public.order_contracts
    set signed_at = now(), signed_by = auth.uid(),
        signature_name_ar = p_name_ar,
        signature_device = p_device,
        signature_hash = v_hash
    where id = v_c.id;

  -- التوقيع حدث حقيقي: الحالة بتتحرك في الماكينة (اللي بتكتب
  -- request_status_history وتبعت إشعار) بدل سطر from = to.
  if v_req.status = 'awaiting_contract' then
    perform public._transition_request_status(
      v_req.id, 'contracted', 'تم توقيع العقد إلكترونيًا');
  end if;

  return json_build_object('signed_at', now(), 'already', false);
end $$;
revoke execute on function public.sign_contract(uuid, text, text)
  from public, anon;
grant execute on function public.sign_contract(uuid, text, text)
  to authenticated;

-- دفعة التصنيع: من بدء التصنيع، مش من التعاقد.
create or replace function public.payment_stage_reached(
  p_kind text,
  p_status text
)
returns boolean
language sql
immutable
as $$
  select case p_kind
    when 'deposit' then true
    when 'making' then p_status in ('in_production', 'ready_for_delivery',
                                    'delivered', 'completed')
    when 'delivery' then p_status in ('ready_for_delivery', 'delivered',
                                      'completed')
    when 'balance' then p_status in ('ready_for_delivery', 'delivered',
                                     'completed')
    else false
  end;
$$;

-- نص السبب يقول المرحلة الصح.
create or replace function public._assert_payment_stage(
  p_kind text,
  p_status text
) returns void
language plpgsql
immutable
as $$
declare
  v_need text;
begin
  if public.payment_stage_reached(p_kind, p_status) then
    return;
  end if;
  v_need := case p_kind
    when 'making' then 'بعد ما التصنيع يبدأ'
    when 'delivery' then 'جاهز للتسليم'
    when 'balance' then 'جاهز للتسليم'
    else 'مرحلة تانية'
  end;
  raise exception
    'payment_stage_not_reached: الطلب دلوقتي في «%» والدفعة دي (%) بتتحصل في «%» — حرّك الطلب الأول.',
    public._status_ar(p_status), p_kind, v_need
    using errcode = '22023';
end;
$$;
