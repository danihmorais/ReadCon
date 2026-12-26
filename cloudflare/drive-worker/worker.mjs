import {grantIndex, receive} from './risc.mjs';
import {ratings} from './ratings.mjs';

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
  if (new URL(request.url).pathname === '/risc') return receive(request, env);
  const origin = new URL(env.APP_URL).origin;
  if (request.headers.get('Origin') !== origin) return new Response(null, {status: 403});
  const route = new URL(request.url).pathname;
  const headers = {
    'Access-Control-Allow-Origin': origin,
    'Access-Control-Allow-Headers': 'Content-Type, X-Requested-With',
    'Access-Control-Allow-Methods': route === '/ratings' ? 'GET, POST' : 'POST',
    'Access-Control-Max-Age': '3600',
    'Cache-Control': 'no-store',
    'Vary': 'Origin',
  };
  const reply = (status, data = {}) => Response.json(data, {status, headers});
  if (request.method === 'OPTIONS') return new Response(null, {status: 204, headers});
  if (route === '/ratings') return ratings(request, env, reply);
  const microsoft = route.startsWith('/microsoft/');
  const path = microsoft ? route.slice('/microsoft'.length) : route;
  const clientId = microsoft ? env.MICROSOFT_CLIENT_ID : env.GOOGLE_CLIENT_ID;
  const secret = microsoft ? env.MICROSOFT_CLIENT_SECRET : env.GOOGLE_CLIENT_SECRET;
  if (microsoft && path === '/status' && request.method === 'POST') {
    return reply(200, {enabled: Boolean(clientId && secret)});
  }
  const popup = route === '/popup';
  if (route !== '/session' && !popup && !['/exchange', '/refresh', '/disconnect', '/handoff', '/claim'].includes(path)) return reply(404);
  if (request.method !== 'POST' || request.headers.get('Content-Type') !== 'application/json' ||
      Number(request.headers.get('Content-Length')) > 8192) return reply(400);
  const body = await request.json().catch(() => null);
  const db = (sql, ...args) => env.DB.prepare(sql).bind(...args);
  if (!clientId || !secret || !body) return reply(400);
  const started = Math.floor(Date.now() / 1000);
  const sessionId = async session => base64(await crypto.subtle.digest(
    'SHA-256', encoder.encode(microsoft ? 'microsoft:' + session : session)));
  if (popup) {
    if (request.headers.get('X-Requested-With') !== 'ReadCon') return reply(403);
    if (!['drive', 'notebook'].includes(body.purpose) ||
        typeof body.code !== 'string' || !body.code || body.code.length > 4096) return reply(400);
    const required = body.purpose === 'drive' ? scope : 'https://www.googleapis.com/auth/notebook';
    const response = await fetch('https://oauth2.googleapis.com/token', {
      method: 'POST',
      body: new URLSearchParams({
        grant_type: 'authorization_code', code: body.code, redirect_uri: origin,
        client_id: clientId, client_secret: secret,
      }),
      signal: AbortSignal.timeout(12000),
    });
    if (!response.ok) return reply(401);
    const result = await response.json();
    if (!result.scope?.split(' ').includes(required)) return reply(403);
    if (!result.access_token || !(result.expires_in > 60)) return reply(502);
    const session = random();
    const id = await sessionId(session);
    const expires = Math.min(3600, Number(result.expires_in));
    const index = await grantIndex(env, id, result.refresh_token, result, started, '');
    if (!index) return reply(403, {error:'identity_required'});
    await env.DB.batch([
      db('INSERT INTO sessions (id,ciphertext,expires) VALUES (?,?,?)', id, '', Date.now() + expires * 1000),
      index,
    ]);
    return reply(200, {access_token: result.access_token, expires_in: expires, session});
  }
  const prefix = microsoft ? 'handoff:ms:' : 'handoff:google:';
  if (path === '/handoff') {
    if (!valid(body.state) || (body.code !== null &&
        (typeof body.code !== 'string' || body.code.length > 4096))) return reply(400);
    const id = prefix + body.state;
    const ciphertext = await seal(env, id, body.code || '');
    const inserted = await db('INSERT OR IGNORE INTO sessions (id,ciphertext,expires) VALUES (?,?,?)',
      id, ciphertext, Date.now() + 120000).run();
    return reply(inserted.meta.changes ? 200 : 409);
  }
  if (body.clientId !== clientId) return reply(400);
  if (path === '/claim') {
    if (!valid(body.proof)) return reply(400);
    const digest = await crypto.subtle.digest('SHA-256', encoder.encode(body.proof));
    const id = prefix + base64(digest).replaceAll('+', '-').replaceAll('/', '_').replaceAll('=', '');
    const row = await db('DELETE FROM sessions WHERE id = ? AND expires > ? RETURNING ciphertext',
      id, Date.now()).first();
    if (!row) return reply(200, {ready: false});
    return reply(200, {ready: true, code: await unseal(env, id, row.ciphertext)});
  }
  const exchange = path === '/exchange';
  const session = exchange ? random() : body.session;
  if (!valid(session)) return reply(401);
  const id = await sessionId(session);
  if (route === '/session') {
    const active = await db(`SELECT s.id FROM sessions s JOIN google_grants g ON g.session_id=s.id
      WHERE s.id=? AND s.expires>? AND g.account IS NOT NULL AND g.account<>''`, id, Date.now()).first();
    return reply(200, {active: Boolean(active)});
  }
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
    const file = microsoft ? 'onedrive-callback.html' : 'drive-callback.html';
    const production = new URL(file, env.APP_URL);
    const preview = new URL('../app-teste/' + file, env.APP_URL);
    const callback = body.callback === undefined ? production.pathname : body.callback;
    if (callback !== production.pathname && callback !== preview.pathname) return reply(400);
    grant = {
      grant_type: 'authorization_code', code: body.code, code_verifier: body.verifier,
      redirect_uri: callback === preview.pathname ? preview.href : production.href,
    };
  } else {
    row = await db(`SELECT s.ciphertext,g.account FROM sessions s
      LEFT JOIN google_grants g ON g.session_id=s.id WHERE s.id=? AND s.expires>?`, id, Date.now()).first();
    if (!row || !row.ciphertext) return reply(401);
    if (!microsoft && !row.account) return reply(401, {error:'identity_required'});
    grant = {grant_type: 'refresh_token', refresh_token: await unseal(env, id, row.ciphertext)};
  }
  const tokenEndpoint = microsoft
    ? 'https://login.microsoftonline.com/common/oauth2/v2.0/token'
    : 'https://oauth2.googleapis.com/token';
  if (microsoft) grant.scope = 'offline_access https://graph.microsoft.com/Files.ReadWrite.AppFolder';
  const response = await fetch(tokenEndpoint, {
    method: 'POST',
    body: new URLSearchParams({...grant, client_id: clientId, client_secret: secret}),
    signal: AbortSignal.timeout(12000),
  });
  const result = await response.json();
  if (result.error === 'invalid_grant') {
    if (!exchange) await db('DELETE FROM sessions WHERE id = ? AND ciphertext = ?', id, row.ciphertext).run();
    return reply(401);
  }
  if (!response.ok || !result.access_token || !(result.expires_in > 60)) return reply(502);
  const granted = result.scope?.split(' ') ?? [];
  const allowed = microsoft
    ? granted.some(s => ['Files.ReadWrite.AppFolder', 'https://graph.microsoft.com/Files.ReadWrite.AppFolder'].includes(s))
    : granted.includes(scope);
  if ((exchange || result.scope) && !allowed) return reply(403);
  if (exchange && !result.refresh_token) return reply(409);
  const ciphertext = result.refresh_token
    ? await seal(env, id, result.refresh_token) : row.ciphertext;
  const expires = Date.now() + lifetime;
  const write = exchange
    ? db('INSERT INTO sessions (id,ciphertext,expires) VALUES (?,?,?)', id, ciphertext, expires)
    : db('UPDATE sessions SET ciphertext=?, expires=? WHERE id=? AND ciphertext=?',
      ciphertext, expires, id, row.ciphertext);
  if (!microsoft && (exchange || result.refresh_token)) {
    const index = await grantIndex(env, id, result.refresh_token, result, exchange ? started : 0, ciphertext, row?.account);
    if (!index) return reply(403, {error:'identity_required'});
    const [updated] = await env.DB.batch([write, index]);
    if (!updated.meta.changes) return reply(409);
  } else if (!(await write.run()).meta.changes) return reply(409);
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
    await env.DB.prepare('DELETE FROM risc_receipts WHERE received < ?').bind(Date.now() - 7 * 86400000).run();
    await env.DB.prepare('DELETE FROM sessions WHERE expires <= ?').bind(Date.now()).run();
  },
};
