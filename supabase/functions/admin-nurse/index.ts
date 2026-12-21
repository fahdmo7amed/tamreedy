// إنشاء حساب من عند المشرف (ممرض أو خدمة عملاء)، وإعادة تعيين باسورد
// — من غير ما مفتاح الخدمة يوصل للتطبيق.
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, 'Content-Type': 'application/json' },
  });
}

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: CORS });
  if (req.method !== 'POST') return json({ ok: false, code: 'bad_method' }, 405);

  const url = Deno.env.get('SUPABASE_URL')!;
  const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY')!;

  const auth = req.headers.get('Authorization') ?? '';
  const token = auth.replace(/^Bearer\s+/i, '');
  if (!token) return json({ ok: false, code: 'no_token' }, 401);

  // نتأكد مين اللي بينادي: لازم يكون مشرف.
  const asCaller = createClient(url, anonKey, {
    global: { headers: { Authorization: `Bearer ${token}` } },
    auth: { persistSession: false },
  });
  const { data: userData, error: userError } = await asCaller.auth.getUser(token);
  if (userError || !userData?.user) return json({ ok: false, code: 'bad_token' }, 401);

  const admin = createClient(url, serviceKey, { auth: { persistSession: false } });
  const { data: profile } = await admin
    .from('profiles')
    .select('role, status')
    .eq('user_id', userData.user.id)
    .maybeSingle();
  if (!profile || profile.role !== 'admin' || profile.status !== 'approved') {
    return json({ ok: false, code: 'not_admin' }, 403);
  }

  let body: Record<string, unknown>;
  try {
    body = await req.json();
  } catch {
    return json({ ok: false, code: 'bad_body' }, 400);
  }

  const action = String(body.action ?? '');
  const password = String(body.password ?? '');
  if (password.length < 6) return json({ ok: false, code: 'weak_password' }, 400);

  // الدور المسموح: ممرض أو خدمة عملاء. المشرف بيتعمل من الداتابيز بس.
  const role = String(body.role ?? 'nurse');
  if (role !== 'nurse' && role !== 'support') {
    return json({ ok: false, code: 'bad_role' }, 400);
  }

  if (action === 'create') {
    const email = String(body.email ?? '').trim().toLowerCase();
    const fullName = String(body.full_name ?? '').trim();
    const phone = String(body.phone ?? '').trim();
    const governorate = String(body.governorate ?? '').trim();
    const markaz = String(body.markaz ?? '').trim();
    const gender = String(body.gender ?? '').trim();
    if (!email || !fullName || !phone) {
      return json({ ok: false, code: 'missing_fields' }, 400);
    }
    if (role === 'nurse' && !governorate) {
      return json({ ok: false, code: 'missing_fields' }, 400);
    }
    if (role === 'nurse' && gender && gender !== 'male' && gender !== 'female') {
      return json({ ok: false, code: 'bad_gender' }, 400);
    }

    const created = await admin.auth.admin.createUser({
      email,
      password,
      email_confirm: true,
      user_metadata: { full_name: fullName },
    });
    if (created.error || !created.data?.user) {
      const message = (created.error?.message ?? '').toLowerCase();
      const exists = message.includes('already') || message.includes('exists') || message.includes('registered');
      return json({ ok: false, code: exists ? 'email_exists' : 'create_failed', message: created.error?.message }, exists ? 409 : 400);
    }

    const userId = created.data.user.id;
    const row: Record<string, unknown> = {
      user_id: userId,
      email,
      role,
      status: 'approved',
      full_name: fullName,
      phone,
    };
    if (role === 'nurse') {
      row.governorate = governorate;
      row.markaz = markaz || null;
      row.gender = gender || null;
    }
    const { error: profileError } = await admin.from('profiles').insert(row);
    if (profileError) {
      // لو الملف فشل، بنشيل الحساب عشان مايفضلش حساب من غير ملف.
      await admin.auth.admin.deleteUser(userId);
      return json({ ok: false, code: 'profile_failed', message: profileError.message }, 400);
    }

    return json({ ok: true, user_id: userId, email, role });
  }

  if (action === 'reset') {
    const userId = String(body.user_id ?? '').trim();
    if (!userId) return json({ ok: false, code: 'missing_user' }, 400);

    const { data: target } = await admin
      .from('profiles')
      .select('role')
      .eq('user_id', userId)
      .maybeSingle();
    if (!target || (target.role !== 'nurse' && target.role !== 'support')) {
      return json({ ok: false, code: 'not_staff' }, 404);
    }

    const updated = await admin.auth.admin.updateUserById(userId, { password });
    if (updated.error) return json({ ok: false, code: 'reset_failed', message: updated.error.message }, 400);
    return json({ ok: true, user_id: userId });
  }

  return json({ ok: false, code: 'unknown_action' }, 400);
});
