import { createHash } from 'node:crypto';

const json = (statusCode, body) => ({
  statusCode,
  headers: { 'content-type': 'application/json', 'cache-control': 'no-store' },
  body: JSON.stringify(body),
});

export async function handler(event) {
  if (event.httpMethod !== 'POST') return json(405, { error: 'Method not allowed' });
  const url = process.env.SUPABASE_URL;
  const key = process.env.SUPABASE_SERVICE_ROLE_KEY;
  if (!url || !key) return json(200, { configured: false, status: 'unknown' });

  let body;
  try { body = JSON.parse(event.body || '{}'); } catch { return json(400, { error: 'Invalid JSON' }); }
  const email = String(body.email || '').trim().toLowerCase();
  if (!email || !email.includes('@') || email.length > 320) return json(400, { error: 'Valid email required' });

  const emailHash = createHash('sha256').update(email).digest('hex');
  const endpoint = `${url.replace(/\/$/, '')}/rest/v1/ao_moderation?email_hash=eq.${emailHash}&select=status,restriction_until,reason`;
  try {
    const response = await fetch(endpoint, { headers: { apikey: key, authorization: `Bearer ${key}` } });
    if (!response.ok) return json(502, { error: 'Moderation database unavailable' });
    const rows = await response.json();
    const record = rows[0];
    if (!record) return json(200, { configured: true, status: 'active' });
    return json(200, { configured: true, status: record.status, restrictionUntil: record.restriction_until, reason: record.reason || '' });
  } catch {
    return json(502, { error: 'Moderation database unavailable' });
  }
}
