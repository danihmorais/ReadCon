const scope = 'https://www.googleapis.com/auth/drive.appdata';
const encoder = new TextEncoder();
const bytes = s => Uint8Array.from(atob(s), c => c.charCodeAt(0));
const base64 = a => btoa(String.fromCharCode(...new Uint8Array(a)));
const random = () => base64(crypto.getRandomValues(new Uint8Array(32)))
  .replaceAll('+', '-').replaceAll('/', '_').replaceAll('=', '');
const lifetime = 90 * 86400000;
const valid = v => typeof v === 'string' && /^[a-zA-Z0-9_-]{43}$/.test(v);

async function key(env) {
  const raw = bytes(env.SESSION_KEY);
  if (raw.length !== 32) throw new Error();
  return crypto.subtle.importKey('raw', raw, 'AES-GCM', false, ['encrypt', 'decrypt']);
}

async function seal(env, id, token) {
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const data = await crypto.subtle.encrypt(
    {name: 'AES-GCM', iv, additionalData: encoder.encode(id)},
    await key(env), encoder.encode(token));
  return base64(iv) + '.' + base64(data);
}

async function unseal(env, id, ciphertext) {
  const [iv, data] = ciphertext.split('.');
  return new TextDecoder().decode(await crypto.subtle.decrypt(
    {name: 'AES-GCM', iv: bytes(iv), additionalData: encoder.encode(id)},
    await key(env), bytes(data)));
}

async function handle(request, env) {
  const origin = new URL(env.APP_URL).origin;
  if (request.headers.get('Origin') !== origin) return new Response(null, {status: 403});
  const headers = {
    'Access-Control-Allow-Origin': origin,
    'Access-Control-Allow-Headers': 'Content-Type',
    'Access-Control-Allow-Methods': 'POST',
    'Access-Control-Max-Age': '3600',
    'Cache-Control': 'no-store',
    'Vary': 'Origin',
  };
  const reply = (status, data = {}) => Response.json(data, {status, headers});
  if (request.method === 'OPTIONS') return new Response(null, {status: 204, headers});
  const path = new URL(request.url).pathname;
  if (!['/exchange', '/refresh', '/disconnect'].includes(path)) return reply(404);
  if (request.method !== 'POST' || request.headers.get('Content-Type') !== 'application/json' ||
      Number(request.headers.get('Content-Length')) > 8192) return reply(400);
  const body = await request.json().catch(() => null);
  if (!body || body.clientId !== env.GOOGLE_CLIENT_ID) return reply(400);
  const exchange = path === '/exchange';
  const session = exchange ? random() : body.session;
  if (!valid(session)) return reply(401);
  const id = base64(await crypto.subtle.digest('SHA-256', encoder.encode(session)));
  const db = (sql, ...args) => env.DB.prepare(sql).bind(...args);
  const drop = () => db('DELETE FROM sessions WHERE id = ?', id).run();
  if (path === '/disconnect') {
    await drop();
    return reply(200);
  }
  let grant;
  let row;
  if (exchange) {
    if (!valid(body.verifier) || typeof body.code !== 'string' ||
        !body.code || body.code.length > 4096) return reply(400);
    grant = {
      grant_type: 'authorization_code', code: body.code, code_verifier: body.verifier,
      redirect_uri: new URL('drive-callback.html', env.APP_URL).href,
    };
  } else {
    row = await db('SELECT ciphertext FROM sessions WHERE id = ? AND expires > ?', id, Date.now()).first();
    if (!row) return reply(401);
    grant = {grant_type: 'refresh_token', refresh_token: await unseal(env, id, row.ciphertext)};
  }
  const response = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    body: new URLSearchParams({...grant, client_id: env.GOOGLE_CLIENT_ID,
      client_secret: env.GOOGLE_CLIENT_SECRET}),
    signal: AbortSignal.timeout(12000),
  });
  const result = await response.json();
  if (result.error === 'invalid_grant') {
    if (!exchange) await db('DELETE FROM sessions WHERE id = ? AND ciphertext = ?', id, row.ciphertext).run();
    return reply(401);
  }
  if (!response.ok || !result.access_token || !(result.expires_in > 60)) return reply(502);
  if ((exchange || result.scope) && !result.scope?.split(' ').includes(scope)) return reply(403);
  if (exchange && !result.refresh_token) return reply(409);
  const ciphertext = result.refresh_token
    ? await seal(env, id, result.refresh_token) : row.ciphertext;
  const expires = Date.now() + lifetime;
  if (exchange) {
    await db('INSERT INTO sessions (id,ciphertext,expires) VALUES (?,?,?)', id, ciphertext, expires).run();
  } else {
    const updated = await db('UPDATE sessions SET ciphertext=?, expires=? WHERE id=? AND ciphertext=?',
      ciphertext, expires, id, row.ciphertext).run();
    if (!updated.meta.changes) return reply(409);
  }
  return reply(200, {access_token: result.access_token, expires_in: result.expires_in,
    ...(exchange ? {session} : {})});
}

export default {
  async fetch(request, env) {
    try {
      return await handle(request, env);
    } catch {
      return new Response(null, {status: 503, headers: {'Cache-Control': 'no-store'}});
    }
  },
  async scheduled(event, env) {
    await env.DB.prepare('DELETE FROM sessions WHERE expires <= ?').bind(Date.now()).run();
  },
};
