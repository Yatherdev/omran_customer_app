-- دايلوج التسليم والتقييم عند العميل: بيظهر مرتين بالكتير — أول ما العميل
-- يفتح التطبيق بعد التسليم، ومرة تانية لو ضغط «بعدين» ولسه ما قيّمش. بعد كده
-- بيقف خلاص، ولو قيّم من أول مرة مايجيش تاني.
-- مش بنلمس سياسة التحديث الحالية على deliveries (اللي بتشترط إن التقييم أو
-- التعليق يكونوا مكتوبين)، فبنعدّ مرات العرض في عمود، والعميل بيزوّده بدالة
-- صغيرة بتتحقق إن التسليم بتاعه.

alter table public.deliveries
  add column if not exists rating_prompt_seen_count int not null default 0;

create or replace function public.customer_mark_delivery_rating_prompted(p_delivery_id uuid)
returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_d public.deliveries;
begin
  select * into v_d from public.deliveries where id = p_delivery_id for update;
  if not found then raise exception 'not_found'; end if;
  if v_d.customer_id is distinct from auth.uid() then
    raise exception 'not_owner';
  end if;
  if v_d.rating is not null then return; end if;
  update public.deliveries
     set rating_prompt_seen_count = rating_prompt_seen_count + 1
   where id = p_delivery_id;
end;
$function$;
