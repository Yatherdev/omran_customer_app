// Edge Function: create-staff
// Owner-only staff account provisioning. Runs with the service role, so it
// bypasses RLS — every check below is mandatory.
//
// Deploy: supabase functions deploy create-staff
// Invoke:  POST /functions/v1/create-staff
// Body:    { "email": "...", "password": "...", "full_name": "...",
//            "role": "expert|customer_service|management|owner|carpenter|workshop_worker|resources",
//            "employee_code": "optional" }
// Auth:    caller JWT must belong to an active staff member with role 'owner'.

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const STAFF_ROLES = [
  'owner', 'management', 'expert', 'customer_service',
  'carpenter', 'workshop_worker', 'resources',
];

Deno.serve(async (req) => {
  if (req.method !== 'POST') {
    return new Response('method not allowed', { status: 405 });
  }

  const authHeader = req.headers.get('Authorization') ?? '';
  const userClient = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_ANON_KEY')!,
    { global: { headers: { Authorization: authHeader } } },
  );
  const { data: { user }, error: authErr } = await userClient.auth.getUser();
  if (authErr || !user) {
    return Response.json({ error: 'unauthorized' }, { status: 401 });
  }

  // Caller must be an active owner.
  const admin = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
  );
  const { data: isOwner } = await admin.rpc('has_role', { p_role: 'owner' })
    .catch(() => ({ data: null }));
  // has_role uses auth.uid() which is null under service role — check directly.
  const { data: ownerRows } = await admin
    .from('staff_roles').select('staff_id')
    .eq('staff_id', user.id).eq('role', 'owner');
  const { data: active } = await admin
    .from('staff_members').select('profile_id')
    .eq('profile_id', user.id).eq('is_active', true);
  if (!ownerRows?.length || !active?.length) {
    return Response.json({ error: 'forbidden: owner only' }, { status: 403 });
  }

  const body = await req.json().catch(() => ({}));
  const { email, password, full_name, role, employee_code } = body ?? {};
  if (!email || !password || password.length < 8 || !STAFF_ROLES.includes(role)) {
    return Response.json(
      { error: 'email, password (min 8) and valid role required' },
      { status: 400 },
    );
  }

  // 1. Create the auth user (confirmed immediately — staff accounts are
  //    provisioned, not self-registered).
  const { data: created, error: createErr } = await admin.auth.admin.createUser({
    email,
    password,
    email_confirm: true,
    user_metadata: { full_name, kind: 'staff' },
  });
  if (createErr) {
    return Response.json({ error: createErr.message }, { status: 400 });
  }
  const uid = created.user.id;

  // 2. Profile (handle_new_user trigger may already have made one).
  await admin.from('profiles').upsert({
    id: uid,
    full_name: full_name ?? '',
    kind: 'staff',
  });

  // 3. Staff membership + role.
  await admin.from('staff_members').upsert({
    profile_id: uid,
    employee_code: employee_code ?? null,
    is_active: true,
  });
  await admin.from('staff_roles').upsert({ staff_id: uid, role });

  return Response.json({ ok: true, user_id: uid, role });
});
