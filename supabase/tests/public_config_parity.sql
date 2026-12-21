-- تطابق قايستين «إيه اللي العميل يقدر يقراه من app_config».
--
-- فيه مكانين منفصلين بيعرّفوا نفس الحاجة:
--   ١. allowlist جوه الدالة get_public_config
--   ٢. allowlist في سياسة الـRLS app_config_select
-- أي مفتاح في واحدة ومش في التانية = عطل صامت (القراءة بترجع فاضي من غير خطأ).
--
-- فيه ٥ فروق معروفة ومقصودة دلوقتي (تغييرها في نص سباق الإطلاق مخاطرة أكبر):
--   في السياسة بس: maintenance_mode, maintenance_message_ar, min_customer_app_build
--   في الدالة بس:  quote_vat_note_ar, quote_terms_six_ar
-- الفحص بيفشل على أي فرق **جديد** غير الخمسة دول، وبيطبعهم للمتابعة.
--
-- التشغيل: تنفيذ الملف كـ statement واحد.

with known(key) as (
  values ('maintenance_mode'), ('maintenance_message_ar'), ('min_customer_app_build'),
         ('quote_vat_note_ar'), ('quote_terms_six_ar')
), fn_keys as (
  select distinct m[1] as key
    from pg_proc p,
         regexp_matches(split_part(pg_get_functiondef(p.oid), 'where key in', 2), '''([a-z0-9_]+)''', 'g') m
   where p.proname = 'get_public_config'
), pol_keys as (
  select distinct m[1] as key
    from pg_policies, regexp_matches(qual, '''([a-z0-9_]+)''::text', 'g') m
   where schemaname = 'public' and tablename = 'app_config' and policyname = 'app_config_select'
), diff as (
  select coalesce(f.key, p.key) as key,
         case when f.key is null then 'policy_only'
              when p.key is null then 'function_only' end as side
    from fn_keys f full join pol_keys p on p.key = f.key
   where f.key is null or p.key is null
), new_diff as (
  select * from diff where key not in (select key from known)
)
select
  (select count(*) from fn_keys)  as in_function,
  (select count(*) from pol_keys) as in_policy,
  (select coalesce(string_agg(key || ' (' || side || ')', ', ' order by key), '—') from diff) as known_diff,
  (select count(*) from new_diff) as new_diff_count,
  (select coalesce(string_agg(key || ' (' || side || ')', ', ' order by key), '—') from new_diff) as new_diff,
  case when (select count(*) from new_diff) = 0 then 'PASS' else 'FAIL' end as result;

do $$
declare v_new int; v_list text;
begin
  with known(key) as (
    values ('maintenance_mode'), ('maintenance_message_ar'), ('min_customer_app_build'),
           ('quote_vat_note_ar'), ('quote_terms_six_ar')
  ), fn_keys as (
    select distinct m[1] as key
      from pg_proc p,
           regexp_matches(split_part(pg_get_functiondef(p.oid), 'where key in', 2), '''([a-z0-9_]+)''', 'g') m
     where p.proname = 'get_public_config'
  ), pol_keys as (
    select distinct m[1] as key
      from pg_policies, regexp_matches(qual, '''([a-z0-9_]+)''::text', 'g') m
     where schemaname = 'public' and tablename = 'app_config' and policyname = 'app_config_select'
  ), diff as (
    select coalesce(f.key, p.key) as key,
           case when f.key is null then 'policy_only' else 'function_only' end as side
      from fn_keys f full join pol_keys p on p.key = f.key
     where f.key is null or p.key is null
  )
  select count(*), coalesce(string_agg(key || ' (' || side || ')', ', ' order by key), '—')
    into v_new, v_list
    from diff where key not in (select key from known);

  if v_new > 0 then
    raise exception 'public_config_parity FAIL: فرق جديد في القايستين — %', v_list;
  end if;
end $$;
