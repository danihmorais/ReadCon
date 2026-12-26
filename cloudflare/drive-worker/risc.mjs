// https://developers.google.com/identity/protocols/risc
const discovery = 'https://accounts.google.com/.well-known/risc-configuration';
const issuer = 'https://accounts.google.com';
const root = 'https://schemas.openid.net/secevent/';
const risc = root + 'risc/event-type/';
const oauth = root + 'oauth/event-type/';
const accountEvents = new Set([risc + 'sessions-revoked', risc + 'account-disabled',
  risc + 'account-credential-change-required', oauth + 'tokens-revoked']);
const utf8 = new TextEncoder();
const b64 = buffer => btoa(String.fromCharCode(...new Uint8Array(buffer)));
const hash = async text => b64(await crypto.subtle.digest('SHA-256', utf8.encode(text)));
const sha512 = data => crypto.subtle.digest('SHA-512', data);
const decode = value => Uint8Array.from(atob(value.replaceAll('-', '+').replaceAll('_', '/')), c => c.charCodeAt(0));
const parse = segment => JSON.parse(new TextDecoder('utf-8', {fatal:true}).decode(decode(segment)));
const identifier = value => typeof value === 'string' && value.length > 0 && value.length <= 512;
const accountKey = sub => hash('google-sub:' + sub);

export async function grantIndex(env, id, token, result, created, ciphertext, priorAccount = null) {
  let account = null;
  // Only trust Google's server-side response, never an identifier from the PWA.
  const scopes = result.scope?.split(' ') ?? [];
  if (scopes.includes('openid') && (scopes.includes('email') ||
      scopes.includes('https://www.googleapis.com/auth/userinfo.email') ||
      scopes.includes('profile') || scopes.includes('https://www.googleapis.com/auth/userinfo.profile'))) {
    const response = await fetch('https://openidconnect.googleapis.com/v1/userinfo', {
      headers: {Authorization:'Bearer ' + result.access_token}, redirect:'manual',
      cache:'no-store', signal:AbortSignal.timeout(5000),
    });
    if (!response.ok) throw Error('Google identity unavailable');
    const {sub} = await response.json();
    if (!identifier(sub)) throw Error('Missing Google subject');
    account = await accountKey(sub);
  }
  if (!account && !priorAccount) return null;
  if (priorAccount && account && account !== priorAccount) return null;
  const prefix = token ? await hash('google-prefix:' + token.slice(0,16)) : '';
  const digest = token ? b64(await sha512(await sha512(utf8.encode(token)))) : '';
  return env.DB.prepare(`INSERT INTO google_grants(session_id,account,token_prefix,token_hash,created)
    SELECT id,?,?,?,? FROM sessions WHERE id=? AND ciphertext=? ON CONFLICT(session_id) DO UPDATE SET
    account=COALESCE(excluded.account,google_grants.account),
    token_prefix=excluded.token_prefix,token_hash=excluded.token_hash`)
    .bind(account, prefix, digest, created, id, ciphertext);
}

async function googleJson(url) {
  const response = await fetch(url, {redirect:'manual', signal:AbortSignal.timeout(5000)});
  if (!response.ok) throw Error('Google discovery unavailable');
  return response.json();
}

let cached;
async function signingKeys(kid) {
  const now = Date.now();
  if (cached && now < cached.expires && (cached.keys.some(key => key.kid === kid) ||
      now < cached.retry)) return cached;
  const config = await googleJson(discovery);
  if (![issuer, issuer + '/'].includes(config.issuer) ||
      new URL(config.jwks_uri).origin !== 'https://www.googleapis.com') throw Error('Unexpected discovery');
  const {keys} = await googleJson(config.jwks_uri);
  if (!Array.isArray(keys) || !keys.length) throw Error('Missing signing keys');
  cached = {keys, issuer:config.issuer, expires:now + 300000, retry:now + 30000};
  return cached;
}

async function verify(jwt, client) {
  if (!client || !/^[\w-]+\.[\w-]+\.[\w-]+$/.test(jwt)) return;
  const [header, payload, signature] = jwt.split('.');
  let h;
  try { h = parse(header); } catch { return; }
  if (h?.alg !== 'RS256' || !identifier(h.kid) || h.crit !== undefined) return;
  const config = await signingKeys(h.kid);
  const jwk = config.keys.find(k => k.kid === h.kid && k.kty === 'RSA' &&
    (!k.use || k.use === 'sig') && (!k.alg || k.alg === 'RS256'));
  if (!jwk) return;
  const key = await crypto.subtle.importKey('jwk', jwk,
    {name:'RSASSA-PKCS1-v1_5', hash:'SHA-256'}, false, ['verify']);
  try {
    if (!await crypto.subtle.verify('RSASSA-PKCS1-v1_5', key, decode(signature),
        utf8.encode(header + '.' + payload))) return;
    const claims = parse(payload);
    const aud = Array.isArray(claims.aud) ? claims.aud : [claims.aud];
    if (claims.iss !== config.issuer || !aud.includes(client) || !identifier(claims.jti) ||
        !Number.isSafeInteger(claims.iat) || claims.iat <= 0 || claims.iat > Date.now()/1000 + 300 ||
        !claims.events || typeof claims.events !== 'object' || Array.isArray(claims.events) ||
        Object.keys(claims.events).length !== 1) return;
    return claims;
  } catch { return; }
}

async function matchSubject(type, subject) {
  if (accountEvents.has(type)) {
    if (!['iss-sub','id_token_claims'].includes(subject?.subject_type) ||
        ![issuer,issuer + '/'].includes(subject.iss) || !identifier(subject.sub)) return;
    return ['account', await accountKey(subject.sub)];
  }
  if (type !== oauth + 'token-revoked' || subject?.token_type !== 'refresh_token' ||
      !identifier(subject.token)) return;
  if (subject.token_identifier_alg === 'prefix' && subject.token.length === 16)
    return ['token_prefix', await hash('google-prefix:' + subject.token)];
  if (subject.token_identifier_alg === 'hash_base64_sha512_sha512') {
    try {
      const value = decode(subject.token);
      if (value.length === 64) return ['token_hash', b64(value)];
    } catch {}
  }
}

export async function receive(request, env) {
  const reply = status => new Response(null, {status, headers:{'Cache-Control':'no-store'}});
  if (request.method !== 'POST') return reply(405);
  if (!request.body || Number(request.headers.get('Content-Length')) > 16384) return reply(400);
  let jwt = '';
  for await (const chunk of request.body) {
    if (jwt.length + chunk.length > 16384) return reply(400);
    jwt += new TextDecoder().decode(chunk);
  }
  const claims = await verify(jwt.trim(), env.GOOGLE_CLIENT_ID);
  if (!claims) return reply(400);
  const [[type,event]] = Object.entries(claims.events);
  const id = await hash(claims.jti);
  const statements = [];
  let verification = null;
  if (type === risc + 'verification') {
    if (!identifier(event?.state)) return reply(400);
    verification = await hash(event.state);
  } else {
    const match = await matchSubject(type, event?.subject);
    if (!match) return reply(400);
    // The column comes exclusively from matchSubject. Keep newer authorizations intact.
    const [column, value] = match;
    statements.push(env.DB.prepare(`DELETE FROM sessions WHERE id IN
      (SELECT session_id FROM google_grants WHERE ${column}=? AND created<=?)
      AND NOT EXISTS (SELECT 1 FROM risc_receipts WHERE event_id=?)`)
      .bind(value, claims.iat, id));
  }
  statements.push(env.DB.prepare('INSERT OR IGNORE INTO risc_receipts(event_id,verification,received) VALUES (?,?,?)')
    .bind(id, verification, Date.now()));
  await env.DB.batch(statements);
  return reply(202);
}
