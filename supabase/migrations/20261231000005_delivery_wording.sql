-- صياغة التسليم كانت بتطلب من العميل حاجة مش موجودة: «أكد الاستلام».
-- التطبيق مابيعرضش أي زرار تأكيد استلام — اللي موجود هو التقييم.
-- فالنص بقى بيطلب اللي الشاشة بتقدمه فعلًا: تقييم التجربة.

do $$
declare
  d text;
begin
  for d in
    select pg_get_functiondef(p.oid)
      from pg_proc p
      join pg_namespace n on n.oid = p.pronamespace
     where n.nspname = 'public'
       and p.proname in ('_notify_customer_delivery', '_transition_request_status')
  loop
    d := replace(d, 'أكد الاستلام وقيّم المنتج من صفحة الطلب.',
                    'قيّم تجربتك مع عمران من صفحة الطلب.');
    d := replace(d, 'أكد الاستلام وسجّل تقييمك للمنتج.',
                    'قيّم تجربتك مع عمران.');
    execute d;
  end loop;
end $$;
