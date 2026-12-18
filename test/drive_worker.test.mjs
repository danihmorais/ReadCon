import test from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import {createRequire} from 'node:module';
const {chromium} = createRequire(import.meta.url)('playwright');
import worker from '../cloudflare/drive-worker/worker.mjs';

const file = name => readFileSync(new URL('../' + name, import.meta.url), 'utf8');
const origin = 'https://readcon.test';
const endpoint = 'https://worker.test';

test('offline authorization, expiry, refresh, invalid grant and disconnect', async t => {
  const db = new DatabaseSync(':memory:');
  db.exec(file('cloudflare/drive-worker/schema.sql'));
  const env = {
    GOOGLE_CLIENT_ID: 'client', GOOGLE_CLIENT_SECRET: 'secret',
    APP_URL: origin + '/app/', SESSION_KEY: btoa('k'.repeat(32)),
    DB: {prepare(sql) {
      const stmt = db.prepare(sql);
      return {bind: (...params) => ({
        first: () => stmt.get(...params),
        run: () => ({meta: stmt.run(...params)}),
      })};
    }},
  };
  const browser = await chromium.launch({executablePath: process.env.CHROMIUM_PATH});
  t.after(async () => { await browser.close(); db.close(); });
  const context = await browser.newContext();
  const page = await context.newPage();
  let challenge;
  let count = 0;
  let revoked = false;
  let offline = false;
  let verified = false;
  const scope = 'https://www.googleapis.com/auth/drive.appdata';
  t.mock.method(globalThis, 'fetch', async (url, options) => {
    assert.equal(url, 'https://oauth2.googleapis.com/token');
    const fields = options.body;
    assert.equal(fields.get('client_secret'), 'secret');
    const first = fields.get('grant_type') === 'authorization_code';
    if (first) {
      const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(fields.get('code_verifier')));
      assert.equal(Buffer.from(digest).toString('base64url'), challenge);
      assert.equal(fields.get('redirect_uri'), origin + '/app/drive-callback.html');
      assert.equal(fields.get('code'), 'example-code');
      verified = true;
    } else {
      assert.equal(fields.get('refresh_token'), 'private-grant');
      if (offline) return Response.json({error: 'unavailable'}, {status: 503});
      if (revoked) return Response.json({error: 'invalid_grant'}, {status: 400});
    }
    return Response.json({scope, access_token: 'access-' + (++count), expires_in: 3600,
      ...(first ? {refresh_token: 'private-grant'} : {})});
  });
  const forbidden = await worker.fetch(new Request(endpoint + '/refresh', {
    method: 'POST', headers: {Origin: 'https://other.test'},
  }), env);
  assert.equal(forbidden.status, 403);
  await context.route('**/*', async route => {
    const req = route.request();
    const url = new URL(req.url());
    if (url.origin === endpoint) {
      const response = await worker.fetch(new Request(url, {
        method: req.method(), headers: req.headers(), body: req.postData(),
      }), env);
      const body = await response.text();
      assert.ok(!body.includes('private-grant'));
      return route.fulfill({status: response.status, headers: Object.fromEntries(response.headers), body});
    }
    if (url.hostname === 'accounts.google.com') {
      const q = url.searchParams;
      assert.equal(q.get('access_type'), 'offline');
      challenge = q.get('code_challenge');
      const callback = new URL(q.get('redirect_uri'));
      callback.search = new URLSearchParams({code: 'example-code', state: q.get('state')});
      return route.fulfill({contentType: 'text/html', body: '<script>location.replace(' + JSON.stringify(callback.href) + ')</script>'});
    }
    const name = url.pathname.split('/').pop();
    if (name === 'drive-callback.js' || name === 'drive-callback.html') {
      return route.fulfill({contentType: name.endsWith('.js') ? 'text/javascript' : 'text/html',
        body: file('web/' + name)});
    }
    return route.fulfill({contentType: 'text/html', body: '<!doctype html><title>Test</title>'});
  });
  async function open(hours) {
    await page.goto(origin + '/app/');
    await page.evaluate(([url, hours]) => {
      window.readConDriveWorker = url;
      const now = Date.now() + hours * 3600000;
      Date.now = () => now;
    }, [endpoint, hours]);
    await page.addScriptTag({content: file('web/google_drive_bridge.js')});
  }
  const token = interactive => page.evaluate(i => readConDriveToken('client', i), interactive);
  const row = () => db.prepare('SELECT * FROM sessions').get();
  await open(0);
  assert.equal(await token(false), '');
  assert.equal(await token(true), 'access-1');
  assert.ok(verified);
  assert.ok(!row().ciphertext.includes('private-grant'));
  await open(0);
  assert.equal(await token(false), 'access-1');
  await open(2);
  offline = true;
  await assert.rejects(token(false));
  assert.ok(row());
  offline = false;
  assert.equal(await token(false), 'access-2');
  await open(4);
  revoked = true;
  assert.equal(await token(false), '');
  assert.equal(row(), undefined);
  assert.equal(await token(true), 'access-3');
  await page.evaluate(() => readConDisconnectDrive('client'));
  assert.equal(row(), undefined);
  assert.equal(await token(false), '');
});
