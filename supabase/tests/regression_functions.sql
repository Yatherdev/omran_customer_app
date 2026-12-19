-- Regression harness for the 15 consolidated functions (Phase 1.3).
--
-- Exercises each function once against a fixed fixture and emits one JSON
-- object per call: {"fn": ..., "result": ...} or {"fn": ..., "error": ...}.
-- Everything runs inside a transaction that is ROLLED BACK, so the database
-- is never changed.
--
-- Usage: run this file BEFORE and AFTER applying
-- 20261222000002_functions_consolidated.sql. The two outputs must be
-- byte-identical.
--
-- Requires: all migrations applied. Run as a privileged role (SQL editor).

begin;

-- Fixtures bypass RLS/triggers; the functions themselves still run.
set local session_replication_role = replica;

-- Fixed identities ---------------------------------------------------------
-- customer: 11111111-1111-1111-1111-111111111111
-- staff   : 22222222-2222-2222-2222-222222222222

insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
  created_at, updated_at,
  confirmation_token, email_change, email_change_token_new, recovery_token
) values
  ('00000000-0000-0000-0000-000000000000',
   '11111111-1111-1111-1111-111111111111',
   'authenticated', 'authenticated', 'reg.customer@test.local', '', now(),
   '{"provider":"email","providers":["email"]}'::jsonb,
   '{"full_name":"Regression Customer","kind":"customer"}'::jsonb,
   now(), now(), '', '', '', ''),
  ('00000000-0000-0000-0000-000000000000',
   '22222222-2222-2222-2222-222222222222',
   'authenticated', 'authenticated', 'reg.staff@test.local', '', now(),
   '{"provider":"email","providers":["email"]}'::jsonb,
   '{"full_name":"Regression Staff","kind":"staff"}'::jsonb,
   now(), now(), '', '', '', '');

insert into public.profiles (id, full_name, kind) values
  ('11111111-1111-1111-1111-111111111111', 'Regression Customer', 'customer'),
  ('22222222-2222-2222-2222-222222222222', 'Regression Staff', 'staff')
on conflict (id) do nothing;

insert into public.staff_members (profile_id, is_active) values
  ('22222222-2222-2222-2222-222222222222', true)
on conflict (profile_id) do nothing;

insert into public.staff_roles (staff_id, role) values
  ('22222222-2222-2222-2222-222222222222', 'owner')
on conflict do nothing;

-- Request + photo + quote fixtures -----------------------------------------
insert into public.requests (id, customer_id, status, draft)
values ('33333333-3333-3333-3333-333333333333',
        '11111111-1111-1111-1111-111111111111', 'draft', true)
on conflict (id) do nothing;

insert into public.request_photos (request_id, storage_path, kind)
values ('33333333-3333-3333-3333-333333333333', 'reg/photo1.jpg', 'place')
on conflict do nothing;

insert into public.quotes (id, request_id)
values ('44444444-4444-4444-4444-444444444444',
        '33333333-3333-3333-3333-333333333333')
on conflict (id) do nothing;

insert into public.quote_versions (id, quote_id, version_no, status, total)
values ('55555555-5555-5555-5555-555555555555',
        '44444444-4444-4444-4444-444444444444', 1, 'sent', 1000)
on conflict (id) do nothing;

insert into public.complaints (id, customer_id, kind, description)
values ('66666666-6666-6666-6666-666666666666',
        '11111111-1111-1111-1111-111111111111', 'other', 'regression')
on conflict (id) do nothing;

insert into public.order_reviews (id, request_id, round, reviewer_id)
values ('77777777-7777-7777-7777-777777777777',
        '33333333-3333-3333-3333-333333333333', 1,
        '22222222-2222-2222-2222-222222222222')
on conflict (id) do nothing;

insert into public.order_review_notes (review_id, position, body_ar)
values ('77777777-7777-7777-7777-777777777777', 1, 'regression note')
on conflict do nothing;

insert into public.conversations (id, type, request_id, customer_id)
values ('88888888-8888-8888-8888-888888888888', 'request',
        '33333333-3333-3333-3333-333333333333',
        '11111111-1111-1111-1111-111111111111')
on conflict (id) do nothing;

insert into public.messages (conversation_id, sender_id, kind, body)
values ('88888888-8888-8888-8888-888888888888',
        '11111111-1111-1111-1111-111111111111', 'text', 'regression')
on conflict do nothing;

-- Result collector ---------------------------------------------------------
create temp table _reg_results (
  seq int generated always as identity,
  fn text not null,
  result jsonb,
  error text
) on commit drop;

create or replace function pg_temp._reg_call(p_fn text, p_sql text)
returns void language plpgsql as $$
declare v jsonb; v_err text;
begin
  begin
    execute p_sql into v;
    insert into _reg_results (fn, result) values (p_fn, v);
  exception when others then
    get stacked diagnostics v_err = message_text;
    insert into _reg_results (fn, error) values (p_fn, v_err);
  end;
end $$;

-- Same for void-returning functions: reports success/failure only.
create or replace function pg_temp._reg_call_void(p_fn text, p_body text)
returns void language plpgsql as $$
declare v_err text;
begin
  begin
    execute 'do $h$ begin perform ' || p_body || '; end $h$';
    insert into _reg_results (fn, result) values (p_fn, '"void-ok"'::jsonb);
  exception when others then
    get stacked diagnostics v_err = message_text;
    insert into _reg_results (fn, error) values (p_fn, v_err);
  end;
end $$;

-- Customer-context calls ----------------------------------------------------
select set_config('request.jwt.claim.sub',
  '11111111-1111-1111-1111-111111111111', true);
select set_config('request.jwt.claims',
  '{"sub":"11111111-1111-1111-1111-111111111111"}', true);

select pg_temp._reg_call('can_view_request',
  'select to_jsonb(public.can_view_request(''33333333-3333-3333-3333-333333333333''))');

select pg_temp._reg_call('save_journey_rooms',
  'select to_jsonb(t) from public.save_journey_rooms(''33333333-3333-3333-3333-333333333333'',
    (select jsonb_build_array(jsonb_build_object(
       ''category_id'', c.id, ''notes'', ''regression'', ''fields'', '{}'::jsonb))
      from public.categories c where c.customer_visible limit 1),
    null) t');

select pg_temp._reg_call('submit_request',
  'select to_jsonb(public.submit_request(''33333333-3333-3333-3333-333333333333''))');

select pg_temp._reg_call('get_order_journey',
  'select public.get_order_journey(''33333333-3333-3333-3333-333333333333'')');

select pg_temp._reg_call('get_order_review',
  'select public.get_order_review(''33333333-3333-3333-3333-333333333333'')');

select pg_temp._reg_call('get_order_contract',
  'select public.get_order_contract(''33333333-3333-3333-3333-333333333333'')');

select pg_temp._reg_call('get_order_stages',
  'select public.get_order_stages(''33333333-3333-3333-3333-333333333333'')');

select pg_temp._reg_call('get_quote',
  'select public.get_quote(''55555555-5555-5555-5555-555555555555'')');

select pg_temp._reg_call('submit_order',
  'select public.submit_order(''55555555-5555-5555-5555-555555555555'', ''bank'', true)');

-- Staff-context calls -------------------------------------------------------
select set_config('request.jwt.claim.sub',
  '22222222-2222-2222-2222-222222222222', true);
select set_config('request.jwt.claims',
  '{"sub":"22222222-2222-2222-2222-222222222222"}', true);

select pg_temp._reg_call('transition_request_status',
  'select to_jsonb(public.transition_request_status(''33333333-3333-3333-3333-333333333333'', ''in_production''::public.request_status, ''regression'')::text)');

select pg_temp._reg_call('staff_save_quote',
  'select to_jsonb(public.staff_save_quote(''33333333-3333-3333-3333-333333333333'', ''[]''::jsonb))');

select pg_temp._reg_call_void('staff_send_quote',
  'public.staff_send_quote(''55555555-5555-5555-5555-555555555555'')');

select pg_temp._reg_call_void('staff_update_complaint',
  'public.staff_update_complaint(''66666666-6666-6666-6666-666666666666'', ''in_progress'', ''regression'')');

select pg_temp._reg_call('staff_record_delivery',
  'select to_jsonb(public.staff_record_delivery(''33333333-3333-3333-3333-333333333333'', ''regression'', 24))');

select pg_temp._reg_call('_task_on_chat_message',
  'select public._task_on_chat_message()');

-- Emit the recorded output ---------------------------------------------------
select jsonb_build_object('fn', fn, 'result', result, 'error', error)
  from _reg_results order by seq;

rollback;
