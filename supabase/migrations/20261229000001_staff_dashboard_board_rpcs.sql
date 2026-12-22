-- ============================================================================
-- لوحة المدير وطابور الموظف: نداء واحد لكل شاشة بدل عشرات النداءات.
--
-- المشكلة: شاشة مدير البيت (manager_repository.dart) بتحمّل كل الطلبات غير
-- المسودة، وكل صفوف order_payments المدفوعة، وكل العروض، وكل نسخ العروض —
-- جداول كاملة تنزل على الجهاز — عشان تحسب رقمين (إيراد الشهر والمحصّل)،
-- وتعدّ الطلبات المفتوحة، وتعرض ٨ صفوف. وطابور الموظف
-- (employee_repository.dart) بيعمل ١٢ استعلام في ٥ مراحل متتالية، وكل مرحلة
-- مستنية معرّفات اللي قبلها: ١٢ رحلة شبكة على كل فتحة للشاشة.
--
-- الحل: دالتين بترجّع نفس البيانات اللي الشاشات بتستهلكها دلوقتي، محسوبة في
-- القاعدة في نداء واحد، بنفس أسماء المفاتيح اللي الكود بيقراها:
--   public.staff_dashboard(p_month_start)  ← managerDashboardProvider
--   public.staff_board()                   ← employeeOrdersProvider
-- وكمان الفهارس اللي الاستعلامات دي بتعتمد عليها.
--
-- التغيير إضافي بالكامل: دالتين جديدتين + فهارس. مفيش حذف جدول، مفيش تغيير
-- نوع عمود، مفيش تعديل بيانات، مفيش تغيير على أي سياسة RLS. الكود الحالي
-- بيفضل شغال زي ما هو لحد ما يتغيّر في التطبيق بعد المراجعة.
--
-- الحارس: نفس نمط دوال الموظفين الموجودة (staff_confirm_booking بيستخدم
-- is_staff() + raise 'forbidden'، و staff_can_chat بيستخدم قايمة أدوار).
-- الشرط هنا (staff_reads_orders) هو نفسه شرط قراءة الطلبات في سياسة
-- requests_staff_select (20261208000032): كل الأدوار ما عدا «مسؤول الموارد»،
-- لأن الدالة بترجع صفوف طلبات. رسايل الشات بترجع بالحارس بتاعها
-- (staff_can_chat) زي سياسة messages بالظبط، ولغير الأدوار المسموحة بترجع
-- فاضية — نفس اللي بيشوفه الموظف دلوقتي من غير الدالة.
--
-- ملاحظة: الدالتين SECURITY DEFINER، فالحارس بتاعهم هو اللي بيحمي البيانات
-- مش الـRLS. أي توسيع أو تضييق لسياسة قراءة الطلبات لازم يتعمل هنا كمان،
-- في staff_reads_orders، في نفس الميجريشن أو اللي بعده.
--
-- التحقق: الملف اتطبّق بالكامل على قاعدة Postgres 16 محلية فيها الـ١٧٨
-- ميجريشن اللي في الريبو (176 منهم اتعملوا من غير أخطاء، والاتنين الفاشلين
-- سببهما حاجات مش موجودة بره Supabase: publication جاهز و auth.users.phone)،
-- وبعدين الدالتين والفهارس. مش متطبّق على قاعدة المشروع.
-- ============================================================================


-- ---------------------------------------------------------------------------
-- ١) حارس مشترك: مين يقدر يقرا الطلبات (نفس شرط requests_staff_select).
-- ---------------------------------------------------------------------------
create or replace function public.staff_reads_orders()
returns boolean
language sql
stable
security definer
set search_path = public
as $fn$
  select public.is_staff() and (
    public.has_role('owner')
    or public.has_role('management')
    or public.has_role('customer_service')
    or public.has_role('expert')
    or public.has_role('carpenter')
    or public.has_role('workshop_worker')
  );
$fn$;

revoke all on function public.staff_reads_orders() from public, anon;
grant execute on function public.staff_reads_orders() to authenticated;


-- ---------------------------------------------------------------------------
-- ٢) staff_dashboard: كل أرقام وصفوف شاشة المدير في نداء واحد.
--
-- بيرجّع object بالمفاتيح اللي managerDashboardProvider بيرجّعها دلوقتي:
--   monthRevenue   إجمالي نسخ العروض الحالية لطلبات الشهر
--   monthCollected مجموع الدفعات المدفوعة في الشهر
--   openCount      عدد الطلبات غير المسودة اللي لسه مفتوحة
--   recent         آخر ٨ طلبات، بأعمدة الطلب كاملة زي قايمة طلبات المدير
--                  (managerOrdersProvider) + customer_name و category_name
--                  و total_egp و paid_egp و delivery_date، عشان نفس الصف
--                  يغذّي جدول لوحة المدير وقايمة الطلبات.
--
-- p_month_start: بداية الشهر بتوقيت الجهاز (Dart بيحسبها
-- DateTime(now.year, now.month)). لو اتبعتت، الحساب يبقى بنفس حدود الشاشة
-- الحالية بالظبط؛ لو ما اتبعتتش، بنستخدم أول الشهر بتوقيت القاعدة (UTC).
-- الحد الحالي في الكود هو «أول الشهر ناقص يوم»، فسايبينه زي ما هو هنا
-- (ده سلوك الشاشة النهارده، مش إصلاح في ميجريشن أداء).
-- ---------------------------------------------------------------------------
create or replace function public.staff_dashboard(p_month_start timestamptz default null)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $fn$
declare
  v_month timestamptz := coalesce(p_month_start, date_trunc('month', now()));
  v_revenue numeric;
  v_collected numeric;
  v_open int;
  v_recent jsonb;
begin
  if not public.staff_reads_orders() then raise exception 'forbidden'; end if;

  -- المحصّل: الدفعات المدفوعة، بتاريخ الدفع لو موجود وإلا بتاريخ الإنشاء.
  select coalesce(sum(p.amount_egp), 0)
    into v_collected
    from public.order_payments p
   where p.state = 'paid'
     and coalesce(p.paid_at, p.created_at) >= v_month - interval '1 day';

  -- الإيراد: نسخة العرض الحالية لكل عرض، لطلبات الشهر (عرض لكل أوضة =
  -- مجموعهم، زي sumCurrentVersionTotals في التطبيق).
  select coalesce(sum(v.total), 0)
    into v_revenue
    from public.quotes q
    join public.quote_versions v on v.id = q.current_version_id
    join public.requests r on r.id = q.request_id
   where not r.draft
     and r.created_at >= v_month - interval '1 day';

  select count(*)
    into v_open
    from public.requests r
   where not r.draft
     and r.status not in ('delivered', 'closed', 'cancelled', 'rejected');

  select coalesce(jsonb_agg(row_to_json(t) order by t.created_at desc), '[]'::jsonb)
    into v_recent
    from (
      select r.id,
             r.order_number,
             r.status,
             r.category_id,
             r.customer_id,
             r.size_mode,
             r.width_cm,
             r.depth_cm,
             r.height_cm,
             r.area_text,
             r.staff_first_action_at,
             r.created_at,
             r.submitted_at,
             pr.full_name as customer_name,
             c.name_ar as category_name,
             (select sum(v.total)
                from public.quotes q
                join public.quote_versions v on v.id = q.current_version_id
               where q.request_id = r.id) as total_egp,
             (select sum(op.amount_egp)
                from public.order_payments op
               where op.request_id = r.id
                 and op.state = 'paid') as paid_egp,
             (select oc.delivery_date
                from public.order_contracts oc
               where oc.request_id = r.id
               limit 1) as delivery_date
        from public.requests r
        left join public.profiles pr on pr.id = r.customer_id
        left join public.categories c on c.id = r.category_id
       where not r.draft
       order by r.created_at desc
       limit 8
    ) t;

  return jsonb_build_object(
    'monthRevenue', v_revenue,
    'monthCollected', v_collected,
    'openCount', v_open,
    'recent', v_recent
  );
end;
$fn$;

revoke all on function public.staff_dashboard(timestamptz) from public, anon;
grant execute on function public.staff_dashboard(timestamptz) to authenticated;


-- ---------------------------------------------------------------------------
-- ٣) staff_board: طابور الموظف كله في نداء واحد.
--
-- بيرجّع object فيه ١١ قايمة — نفس الصفوف اللي الـ١٢ استعلام بيرجّعوها
-- النهارده، عشان كود التجميع في التطبيق يفضل زي ما هو:
--   requests        آخر ٣٠٠ طلب غير مسودة (نفس الأعمدة ونفس الترتيب)
--   quotes          العروض بتاعة الطلبات دي
--   quote_versions  نسخ العروض بتاعة العروض دي
--   profiles        بيانات العملاء (id, full_name, area)
--   categories      الكاتالوج (id, name_ar)
--   payments        دفعات الطلبات دي (كل الحالات؛ التطبيق بيفلتر paid)
--   contracts       عقود الطلبات دي (delivery_date, total_egp, deposit_egp)
--   conversations   محادثات نوعها request على الطلبات دي
--   stages          مراحل الطلبات دي (الأحدث الأول)
--   stage_defs      تعريفات المراحل (key, name_ar, position)
--   messages        آخر ٦٠٠ رسالة على المحادثات دي (الأحدث الأول)
-- ---------------------------------------------------------------------------
create or replace function public.staff_board()
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $fn$
declare
  v_out jsonb;
begin
  if not public.staff_reads_orders() then raise exception 'forbidden'; end if;

  with base as (
    select r.id, r.order_number, r.status, r.category_id, r.customer_id,
           r.size_mode, r.width_cm, r.depth_cm, r.height_cm, r.area_text,
           r.staff_first_action_at, r.created_at, r.submitted_at
      from public.requests r
     where not r.draft
     order by r.created_at desc
     limit 300
  ),
  qte as (
    select q.id, q.request_id, q.current_version_id
      from public.quotes q
     where q.request_id in (select id from base)
  ),
  qver as (
    select v.id, v.quote_id, v.status, v.total
      from public.quote_versions v
     where v.quote_id in (select id from qte)
  ),
  prof as (
    select p.id, p.full_name, p.area
      from public.profiles p
     where p.id in (select customer_id from base where customer_id is not null)
  ),
  cat as (
    select c.id, c.name_ar
      from public.categories c
  ),
  pay as (
    select op.request_id, op.amount_egp, op.state
      from public.order_payments op
     where op.request_id in (select id from base)
  ),
  con as (
    select oc.request_id, oc.delivery_date, oc.total_egp, oc.deposit_egp
      from public.order_contracts oc
     where oc.request_id in (select id from base)
  ),
  conv as (
    select cv.id, cv.request_id
      from public.conversations cv
     where cv.type = 'request'
       and cv.request_id in (select id from base)
  ),
  stg as (
    select os.request_id, os.stage_key, os.created_at
      from public.order_stages os
     where os.request_id in (select id from base)
  ),
  sdef as (
    select psd.key, psd.name_ar, psd.position
      from public.production_stage_defs psd
  ),
  msg as (
    select m.conversation_id, m.body, m.created_at
      from public.messages m
     where public.staff_can_chat()
       and m.conversation_id in (select id from conv)
     order by m.created_at desc
     limit 600
  )
  select jsonb_build_object(
    'requests', (select coalesce(jsonb_agg(to_jsonb(b) order by b.created_at desc), '[]'::jsonb) from base b),
    'quotes', (select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb) from qte x),
    'quote_versions', (select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb) from qver x),
    'profiles', (select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb) from prof x),
    'categories', (select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb) from cat x),
    'payments', (select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb) from pay x),
    'contracts', (select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb) from con x),
    'conversations', (select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb) from conv x),
    'stages', (select coalesce(jsonb_agg(to_jsonb(x) order by x.created_at desc), '[]'::jsonb) from stg x),
    'stage_defs', (select coalesce(jsonb_agg(to_jsonb(x) order by x.position), '[]'::jsonb) from sdef x),
    'messages', (select coalesce(jsonb_agg(to_jsonb(x) order by x.created_at desc), '[]'::jsonb) from msg x)
  )
  into v_out;

  return v_out;
end;
$fn$;

revoke all on function public.staff_board() from public, anon;
grant execute on function public.staff_board() to authenticated;


-- ---------------------------------------------------------------------------
-- ٤) الفهارس اللي الاستعلامات دي بتعتمد عليها.
--
-- كل فهرس بيتعمل بس لو مفيش فهرس بنفس الأعمدة في المقدمة. يعني لو الفهرس
-- موجود باسم تاني (أو كأول أعمدة في فهرس أطول) بنتخطاه بدل ما نكرره:
--   quotes(request_id)                 موجود: quotes_request_idx
--   quote_versions(quote_id)           مغطّى: quote_versions_quote_id_version_no_key
--   order_payments(request_id)         موجود: order_payments_request_idx
--   messages(conversation_id, created_at) موجود: messages_conversation_idx
-- الفهارس الجزئية (where ...) مش بتتحسب بديل، لأنها بتغطي جزء من الصفوف بس.
-- ---------------------------------------------------------------------------
do $idx$
declare
  v_rec record;
  v_covered boolean;
begin
  for v_rec in
    select *
      from (values
        ('requests',       array['status', 'created_at'],          'requests_status_created_idx'),
        ('quotes',         array['request_id'],                    'quotes_request_id_idx'),
        ('quote_versions', array['quote_id'],                      'quote_versions_quote_id_idx'),
        ('order_payments', array['request_id'],                    'order_payments_request_id_idx'),
        ('order_stages',   array['request_id', 'created_at'],      'order_stages_request_created_idx'),
        ('messages',       array['conversation_id', 'created_at'], 'messages_conversation_created_idx')
      ) as t(tbl, cols, idx_name)
  loop
    select exists (
      select 1
        from pg_index i
        join pg_class c on c.oid = i.indrelid
        join pg_namespace n on n.oid = c.relnamespace
       where n.nspname = 'public'
         and c.relname = v_rec.tbl
         and i.indisvalid
         and i.indpred is null
         and i.indexprs is null
         and (
           select array_agg(a.attname::text order by k.ord)
             from unnest(i.indkey::int2[]) with ordinality as k(attnum, ord)
             join pg_attribute a on a.attrelid = i.indrelid and a.attnum = k.attnum
            where k.ord <= array_length(v_rec.cols, 1)
         ) = v_rec.cols
    ) into v_covered;

    if v_covered then
      raise notice 'skipped index on %(%): an existing index already starts with those columns',
        v_rec.tbl, v_rec.cols;
    else
      execute format(
        'create index if not exists %I on public.%I (%s)',
        v_rec.idx_name,
        v_rec.tbl,
        (select string_agg(quote_ident(col), ', ' order by ord)
           from unnest(v_rec.cols) with ordinality as u(col, ord))
      );
      raise notice 'created index % on %(%)', v_rec.idx_name, v_rec.tbl, v_rec.cols;
    end if;
  end loop;
end;
$idx$;
