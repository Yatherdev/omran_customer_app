-- هوامش عرض السعر في القاعدة، استدعاء واحد بدل تلات.
--
-- تطبيق الموظفين كان بيجيب البنود، وبعدها التكاليف، وبعدها إجماليات النسخة،
-- ويحسب الهامش في الدارت. الحساب مكانه القاعدة: نفس الرقم لكل من يقرا، ومفيش
-- فرصة إن نسخة من التطبيق تحسب بطريقة مختلفة.
--
-- البوابة `view_margin` (المدير والمالك). التكلفة وسعر الشراء بيرجعوا بس لو
-- صاحب الجلسة عنده `view_purchase_price` — المدير عنده هامش من غير سعر شراء،
-- وده الفرق اللي `role_permissions` بتحدده أصلًا.
--
-- النقل والتركيب بيتعرضوا كإيراد من غير تكلفة مسجّلة في القاعدة، فبيتحسبوا في
-- الإيراد ومش في التكلفة، والرد بيقول كده صريح (cost_coverage).

create or replace function public.staff_quote_margins(p_version_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $function$
declare
  v_version public.quote_versions;
  v_can_cost boolean := public.has_permission('view_purchase_price');
  v_items jsonb;
  v_revenue numeric := 0;
  v_cost numeric := 0;
  v_missing integer := 0;
begin
  if not public.has_permission('view_margin') then
    raise exception 'forbidden: view_margin required' using errcode = '42501';
  end if;

  select * into v_version from public.quote_versions where id = p_version_id;
  if not found then
    raise exception 'not_found' using errcode = 'P0002';
  end if;

  select
    coalesce(jsonb_agg(x.row order by x.sort, x.title), '[]'::jsonb),
    coalesce(sum(x.line_total), 0),
    coalesce(sum(x.cost_total), 0),
    count(*) filter (where x.unit_cost is null)
    into v_items, v_revenue, v_cost, v_missing
  from (
    select
      i.sort,
      i.title,
      jsonb_build_object(
        'item_id', i.id,
        'title', i.title,
        'qty', i.qty,
        'unit_price', i.unit_price,
        'line_total', coalesce(i.line_total, i.qty * i.unit_price, 0),
        'unit_cost', case when v_can_cost then c.unit_cost end,
        'cost_total', case when v_can_cost then c.unit_cost * coalesce(i.qty, 0) end,
        'margin_egp',
          coalesce(i.line_total, i.qty * i.unit_price, 0)
          - coalesce(c.unit_cost * coalesce(i.qty, 0), 0),
        'margin_percent', case
          when coalesce(i.line_total, i.qty * i.unit_price, 0) > 0 then
            round(
              (
                coalesce(i.line_total, i.qty * i.unit_price, 0)
                - coalesce(c.unit_cost * coalesce(i.qty, 0), 0)
              ) / coalesce(i.line_total, i.qty * i.unit_price, 0) * 100,
              2
            )
        end,
        'cost_known', c.unit_cost is not null,
        'room_id', i.room_id
      ) as row,
      coalesce(i.line_total, i.qty * i.unit_price, 0) as line_total,
      coalesce(c.unit_cost * coalesce(i.qty, 0), 0) as cost_total,
      c.unit_cost
    from public.quote_items i
    left join public.quote_item_costs c on c.item_id = i.id
    where i.version_id = p_version_id
  ) x;

  return jsonb_build_object(
    'version_id', v_version.id,
    'status', v_version.status,
    'can_view_cost', v_can_cost,
    'items', v_items,
    'totals', jsonb_build_object(
      'items_revenue', v_revenue,
      'transport', coalesce(v_version.transport, 0),
      'installation', coalesce(v_version.installation, 0),
      'revenue_total',
        v_revenue + coalesce(v_version.transport, 0)
        + coalesce(v_version.installation, 0),
      'items_cost', case when v_can_cost then v_cost end,
      'margin_egp',
        v_revenue + coalesce(v_version.transport, 0)
        + coalesce(v_version.installation, 0) - v_cost,
      'margin_percent', case
        when v_revenue + coalesce(v_version.transport, 0)
             + coalesce(v_version.installation, 0) > 0 then
          round(
            (
              v_revenue + coalesce(v_version.transport, 0)
              + coalesce(v_version.installation, 0) - v_cost
            ) / (
              v_revenue + coalesce(v_version.transport, 0)
              + coalesce(v_version.installation, 0)
            ) * 100,
            2
          )
      end,
      'items_without_cost', v_missing,
      -- النقل والتركيب إيراد من غير تكلفة مسجّلة: الهامش المحسوب مش بيشمل
      -- تكلفتهم الحقيقية.
      'cost_coverage', 'items_only'
    )
  );
end;
$function$;

revoke execute on function public.staff_quote_margins(uuid) from public, anon;
grant execute on function public.staff_quote_margins(uuid) to authenticated, service_role;
