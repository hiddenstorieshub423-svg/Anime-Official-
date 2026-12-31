import { createHash, timingSafeEqual } from 'node:crypto';

const json = (statusCode, body) => ({
  statusCode,
  headers: { 'content-type': 'application/json', 'cache-control': 'no-store' },
  body: JSON.stringify(body),
});

export async function handler(event) {
  if (event.httpMethod !== 'POST') return json(405, { error: 'Method not allowed' });
  const adminKey = process.env.MODERATION_ADMIN_KEY;
  const url = process.env.SUPABASE_URL;
  const serviceKey = process.env.SUPABASE_SERVICE_ROLE_KEY;
  if (!adminKey || !url || !serviceKey) return json(503, { error: 'Server is not configured' });
  const supplied = String(event.headers['x-admin-key'] || '');
  const a = Buffer.from(supplied);
  const b = Buffer.from(adminKey);
  if (a.length !== b.length || !timingSafeEqual(a, b)) return json(401, { error: 'Unauthorized' });

  let body;
  try { body = JSON.parse(event.body || '{}'); } catch { return json(400, { error: 'Invalid JSON' }); }
  const email = String(body.email || '').trim().toLowerCase();
  const status = String(body.status || '').toLowerCase();
  const allowed = ['active', 'restricted', 'suspended', 'banned'];
  if (!email.includes('@') || email.length > 320 || !allowed.includes(status)) return json(400, { error: 'Valid email and status required' });
  const emailHash = createHash('sha256').update(email).digest('hex');
  const record = {
    email_hash: emailHash,
    status,
    restriction_until: body.restrictionUntil || null,
    reason: String(body.reason || '').slice(0, 500),
    updated_at: new Date().toISOString(),
  };
  try {
    const response = await fetch(`${url.replace(/\/$/, '')}/rest/v1/ao_moderation?on_conflict=email_hash`, {
      method: 'POST',
      headers: {
        apikey: serviceKey,
        authorization: `Bearer ${serviceKey}`,
        'content-type': 'application/json',
        prefer: 'resolution=merge-duplicates,return=minimal',
      },
      body: JSON.stringify(record),
    });
    if (!response.ok) return json(502, { error: 'Could not save moderation record' });
    return json(200, { saved: true });
  } catch {
    return json(502, { error: 'Moderation database unavailable' });
  }
}
