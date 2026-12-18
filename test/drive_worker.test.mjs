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

for (const microsoft of [false, true]) {
  test((microsoft ? 'OneDrive' : 'Google') + ' authorization, rotation and disconnect',
    {timeout: 30000}, t => exercise(t, microsoft));
}

async function exercise(t, microsoft) {
  const db = new DatabaseSync(':memory:');
  db.exec(file('cloudflare/drive-worker/schema.sql'));
  const env = {
    MICROSOFT_CLIENT_ID: 'client', MICROSOFT_CLIENT_SECRET: 'ms-secret',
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
  const callbackName = microsoft ? 'onedrive-callback.html' : 'drive-callback.html';
  const scope = microsoft ? 'Files.ReadWrite.AppFolder' : 'https://www.googleapis.com/auth/drive.appdata';
  t.mock.method(globalThis, 'fetch', async (url, options) => {
    assert.equal(url, microsoft ? 'https://login.microsoftonline.com/common/oauth2/v2.0/token'
      : 'https://oauth2.googleapis.com/token');
    const fields = options.body;
    assert.equal(fields.get('client_secret'), microsoft ? 'ms-secret' : 'secret');
    const first = fields.get('grant_type') === 'authorization_code';
    if (first) {
      const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(fields.get('code_verifier')));
      assert.equal(Buffer.from(digest).toString('base64url'), challenge);
      assert.equal(fields.get('redirect_uri'), origin + '/app/' + callbackName);
      assert.equal(fields.get('code'), 'example-code');
      verified = true;
    } else {
      assert.equal(fields.get('refresh_token'), microsoft && count > 1 ? 'private-grant-2' : 'private-grant');
      if (offline) return Response.json({error: 'unavailable'}, {status: 503});
      if (revoked) return Response.json({error: 'invalid_grant'}, {status: 400});
    }
    return Response.json({scope, access_token: 'access-' + (++count), expires_in: 3600,
      ...(first ? {refresh_token: 'private-grant'} : microsoft ? {refresh_token: 'private-grant-2'} : {})});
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
    if (url.hostname === (microsoft ? 'login.microsoftonline.com' : 'accounts.google.com')) {
      const q = url.searchParams;
      if (microsoft) assert.equal(q.get('scope'), 'offline_access https://graph.microsoft.com/Files.ReadWrite.AppFolder');
      else assert.equal(q.get('access_type'), 'offline');
      challenge = q.get('code_challenge');
      const callback = new URL(q.get('redirect_uri'));
      callback.search = new URLSearchParams({code: 'example-code', state: q.get('state')});
      return route.fulfill({contentType: 'text/html', body: '<script>location.replace(' + JSON.stringify(callback.href) + ')</script>'});
    }
    const name = url.pathname.split('/').pop();
    if (name === 'drive-callback.js' || name === callbackName) {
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
    await page.addScriptTag({content: file('web/onedrive_bridge.js')});
  }
  const token = interactive => page.evaluate(([ms, i]) =>
    (ms ? readConOneDriveAcquireToken : readConDriveToken)('client', i), [microsoft, interactive]);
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
  await page.evaluate(ms => (ms ? readConDisconnectDrive : readConDisconnectOneDrive)('client'), microsoft);
  assert.ok(row());
  assert.equal(await token(false), 'access-3');
  await page.evaluate(ms => (ms ? readConDisconnectOneDrive : readConDisconnectDrive)('client'), microsoft);
  assert.equal(row(), undefined);
  assert.equal(await token(false), '');
}

test('OneDrive without Microsoft secrets uses MSAL with app-folder access only',
    {timeout: 15000}, async t => {
  const browser = await chromium.launch({executablePath: process.env.CHROMIUM_PATH});
  t.after(() => browser.close());
  const page = await browser.newPage();
  await page.route('**/*', route => route.fulfill({
    contentType: 'text/html', body: '<!doctype html><title>Test</title>',
  }));
  await page.goto(origin + '/app/');
  const status = await worker.fetch(new Request(endpoint + '/microsoft/status', {
    method: 'POST', headers: {Origin: origin},
  }), {APP_URL: origin + '/app/'});
  assert.deepEqual(await status.json(), {enabled: false});
  await page.evaluate(url => {
    window.readConDriveWorker = url;
    window.fetch = async () => Response.json({enabled: false});
    window.msal = {PublicClientApplication: class {
      async initialize() {}
      async handleRedirectPromise() {}
      getAllAccounts() { return []; }
      getActiveAccount() { return null; }
      setActiveAccount() {}
      async loginPopup({scopes}) { return {account: {}, accessToken: scopes.join(' ')}; }
      async clearCache() { window.cleared = true; }
    }};
  }, endpoint);
  await page.addScriptTag({content: file('web/google_drive_bridge.js')});
  await page.addScriptTag({content: file('web/onedrive_bridge.js')});
  await assert.rejects(page.evaluate(() => readConOneDriveAcquireToken('id', false)),
    /READCON_ONEDRIVE_LOGIN_REQUIRED/);
  assert.equal(await page.evaluate(() => readConOneDriveAcquireToken('id', true)),
    'Files.ReadWrite.AppFolder');
  await page.evaluate(() => readConDisconnectOneDrive('id'));
  assert.equal(await page.evaluate(() => window.cleared), true);
});
