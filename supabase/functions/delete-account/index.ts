// حذف حساب العميل: بيمسح ملفاته من التخزين الأول، وبعدين بينادي الدالة اللي
// بتنضّف السجلات وتحذف الهوية.
//
// الترتيب مقصود: لو مسح الملفات فشل، الحساب لسه موجود والعميل يعيد المحاولة.
// لو الملفات راحت والدالة فشلت، الحساب لسه موجود وإعادة المحاولة تكمّل.
// عمره ما بيسيب حساب متمسوح وملفاته لسه موجودة.
//
// بيتكلم مع Supabase REST مباشرة من غير أي مكتبة، عشان الدالة تفضل خفيفة
// وما تعتمدش على تحميل حزمة وقت التشغيل.

const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, content-type, apikey',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, 'content-type': 'application/json' },
  });

const URL_BASE = Deno.env.get('SUPABASE_URL')!;
const SERVICE = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
const ANON = Deno.env.get('SUPABASE_ANON_KEY')!;

const adminHeaders = {
  apikey: SERVICE,
  Authorization: `Bearer ${SERVICE}`,
  'Content-Type': 'application/json',
};

async function rest(path: string): Promise<unknown[]> {
  const res = await fetch(`${URL_BASE}/rest/v1/${path}`, { headers: adminHeaders });
  if (!res.ok) throw new Error(`rest ${path}: ${res.status}`);
  return await res.json();
}

/// كل الملفات تحت مجلد، بمجلداته الفرعية.
async function walk(bucket: string, prefix: string): Promise<string[]> {
  const res = await fetch(`${URL_BASE}/storage/v1/object/list/${bucket}`, {
    method: 'POST',
    headers: adminHeaders,
    body: JSON.stringify({ prefix, limit: 1000, offset: 0 }),
  });
  if (!res.ok) return [];
  const entries = await res.json();
  const out: string[] = [];
  for (const entry of entries ?? []) {
    const path = prefix ? `${prefix}/${entry.name}` : entry.name;
    if (entry.id === null) out.push(...(await walk(bucket, path)));
    else out.push(path);
  }
  return out;
}

async function removeFiles(bucket: string, paths: string[]): Promise<string | null> {
  for (let i = 0; i < paths.length; i += 100) {
    const chunk = paths.slice(i, i + 100);
    const res = await fetch(`${URL_BASE}/storage/v1/object/${bucket}`, {
      method: 'DELETE',
      headers: adminHeaders,
      body: JSON.stringify({ prefixes: chunk }),
    });
    if (!res.ok) return `${bucket}: ${res.status} ${await res.text()}`;
  }
  return null;
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: CORS });
  if (req.method !== 'POST') return json({ error: 'method_not_allowed' }, 405);

  const authHeader = req.headers.get('Authorization') ?? '';
  const jwt = authHeader.replace('Bearer ', '');
  if (!jwt) return json({ error: 'not_signed_in' }, 401);

  // صاحب الحساب من التوكن نفسه.
  const me = await fetch(`${URL_BASE}/auth/v1/user`, {
    headers: { apikey: ANON, Authorization: `Bearer ${jwt}` },
  });
  if (!me.ok) return json({ error: 'not_signed_in' }, 401);
  const uid = (await me.json())?.id as string | undefined;
  if (!uid) return json({ error: 'not_signed_in' }, 401);

  // نفس شرط الدالة: الطلب المفتوح بيمنع الحذف. بنفحصه قبل ما نمسح أي ملف.
  const open = await fetch(
    `${URL_BASE}/rest/v1/requests?select=id&customer_id=eq.${uid}` +
      `&status=not.in.(delivered,closed,cancelled,rejected)`,
    { headers: { ...adminHeaders, Prefer: 'count=exact' } },
  );
  const range = open.headers.get('content-range') ?? '';
  const openCount = Number(range.split('/')[1] ?? '0');
  if (openCount > 0) return json({ error: 'open_orders' }, 409);

  const requests = await rest(`requests?select=id&customer_id=eq.${uid}`);
  const conversations = await rest(`conversations?select=id&customer_id=eq.${uid}`);

  const targets: { bucket: string; paths: string[] }[] = [];

  const requestMedia: string[] = [];
  for (const r of requests) {
    requestMedia.push(...(await walk('request-media', r.id)));
  }
  targets.push({ bucket: 'request-media', paths: requestMedia });

  const chatMedia: string[] = [];
  for (const c of conversations) {
    chatMedia.push(...(await walk('chat-media', c.id)));
  }
  targets.push({ bucket: 'chat-media', paths: chatMedia });

  targets.push({ bucket: 'complaint-media', paths: await walk('complaint-media', uid) });
  targets.push({ bucket: 'payment-proofs', paths: await walk('payment-proofs', uid) });

  const stagePhotos = await rest(
    `order_stage_photos?select=storage_path,order_stages!inner(requests!inner(customer_id))` +
      `&order_stages.requests.customer_id=eq.${uid}`,
  );
  targets.push({
    bucket: 'order-stage-photos',
    paths: stagePhotos.map((p) => (p as { storage_path: string }).storage_path),
  });

  let deleted = 0;
  for (const target of targets) {
    if (target.paths.length === 0) continue;
    const failed = await removeFiles(target.bucket, target.paths);
    // ملف لسه موجود = بيانات شخصية لسه موجودة. بنوقف قبل ما نلمس الهوية.
    if (failed) return json({ error: 'storage_failed', detail: failed }, 500);
    deleted += target.paths.length;
  }

  // بعد ما الملفات راحت: تنضيف السجلات وحذف الهوية، بتوكن العميل نفسه.
  const rpc = await fetch(`${URL_BASE}/rest/v1/rpc/delete_my_account`, {
    method: 'POST',
    headers: {
      apikey: ANON,
      Authorization: `Bearer ${jwt}`,
      'Content-Type': 'application/json',
    },
    body: '{}',
  });
  if (!rpc.ok) {
    const detail = await rpc.text();
    return json({ error: detail, deleted_files: deleted }, 409);
  }

  return json({ ok: true, deleted_files: deleted });
});
