-- نموذج الأدوار زي ما صاحبه حدده:
--   * خدمة العملاء: رسايل وشكاوى بس — من غير تسعير ولا تعاقد ولا تحصيل.
--   * الخبير: بيشوف التكلفة والهامش زي المالك.
--   * النجار: بيوصل للأوامر اللي داخلة تنفيذ بس — القاعدة دي موجودة أصلاً
--     في can_view_request (20261222000002)، ومفيش تغيير هنا.
-- أسماء الأدوار زي ما هي، وعامل الورشة والموارد ما اتلمسوش.

-- ١) خدمة العملاء: شيل مفاتيح التسعير والتعاقد والتحصيل.
--    handle_complaints باقي زي ما هو، والرسايل مفتوحة لكل الموظفين بـis_staff().
delete from public.role_permissions
 where role = 'customer_service'
   and permission in ('issue_quote', 'issue_contract', 'record_payment');

-- ٢) الخبير: يشوف الهامش وسعر الشراء.
insert into public.role_permissions (role, permission) values
  ('expert', 'view_margin'),
  ('expert', 'view_purchase_price')
on conflict (role, permission) do nothing;

-- الحراسة: خدمة العملاء ممنوع يبقى معاهم أي مفتاح فلوس أو تسعير تاني.
do $$
declare
  v_left text;
begin
  select string_agg(permission, ', ' order by permission) into v_left
  from public.role_permissions
  where role = 'customer_service'
    and permission in ('issue_quote', 'issue_contract', 'record_payment',
                       'view_margin', 'view_purchase_price', 'close_order');

  if v_left is not null then
    raise exception 'customer_service still holds: %', v_left;
  end if;
end $$;
