import {runInNewContext} from 'node:vm';
import test from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import {createRequire} from 'node:module';
const {chromium} = createRequire(import.meta.url)('playwright');
import worker from '../cloudflare/drive-worker/worker.mjs';

const file = name => readFileSync(new URL('../' + name, import.meta.url), 'utf8');
const origin = 'https://readcon.test';
const endpoint = 'https://readcon-drive.daniel-assis-morais.workers.dev';

for (const microsoft of [false, true]) {
  test((microsoft ? 'OneDrive' : 'Google') + ' authorization, rotation and disconnect',
    {timeout: 30000}, t => exercise(t, microsoft));
}

for (const mode of ['chrome', 'fallback', 'cancel', 'blocked', 'standalone', 'iPhone', 'Android', 'mismatch', 'expired', 'denied']) {
  for (const microsoft of [true, false]) {
    test((microsoft ? 'OneDrive' : 'Google') + ' redirect ' + mode,
      {timeout: 20000}, t => exercise(t, microsoft, mode));
  }
}

for (const mode of [undefined, 'Android', 'chrome']) {
  test('Google app-teste ' + (mode ?? 'popup'), {timeout: 30000},
    t => exercise(t, false, mode, origin + '/ReadCon/app-teste/'));
}

async function exercise(t, microsoft, mode, app = origin + '/ReadCon/app/') {
  const db = new DatabaseSync(':memory:');
  db.exec(file('cloudflare/drive-worker/schema.sql'));
  const env = {
    MICROSOFT_CLIENT_ID: 'client', MICROSOFT_CLIENT_SECRET: 'ms-secret',
    GOOGLE_CLIENT_ID: 'client', GOOGLE_CLIENT_SECRET: 'secret',
    APP_URL: origin + '/ReadCon/app/', SESSION_KEY: btoa('k'.repeat(32)),
    DB: {batch: statements => Promise.all(statements.map(s => s.run())), prepare(sql) {
      const stmt = db.prepare(sql);
      return {bind: (...params) => ({
        first: () => stmt.get(...params),
        run: () => ({meta: stmt.run(...params)}),
      })};
    }},
  };
  const browser = await chromium.launch({executablePath: process.env.CHROMIUM_PATH});
  t.after(async () => { await browser.close(); db.close(); });
  const installed = ['chrome', 'fallback', 'cancel'].includes(mode);
  const mobile = installed || ['iPhone', 'Android'].includes(mode);
  let chromeUrl;
  const returnedFromBrowser = Promise.withResolvers();
  const context = await browser.newContext(mobile ? {userAgent: 'Mozilla/5.0 ' + (installed ? 'iPhone' : mode)} : {});
  const page = await context.newPage();
  let challenge;
  let count = 0;
  let revoked = false;
  let offline = false;
  let verified = false;
  const callbackName = microsoft ? 'onedrive-callback.html' : 'drive-callback.html';
  const scope = microsoft ? 'Files.ReadWrite.AppFolder' : 'https://www.googleapis.com/auth/drive.appdata';
  t.mock.method(globalThis, 'fetch', async (url, options) => {
    if (url === 'https://openidconnect.googleapis.com/v1/userinfo' && !microsoft) {
      assert.match(options.headers.Authorization, /^Bearer access-/);
      return Response.json({sub:'google-test-account'});
    }
    assert.equal(url, microsoft ? 'https://login.microsoftonline.com/common/oauth2/v2.0/token'
      : 'https://oauth2.googleapis.com/token');
    const fields = options.body;
    assert.equal(fields.get('client_secret'), microsoft ? 'ms-secret' : 'secret');
    const first = fields.get('grant_type') === 'authorization_code';
    if (first) {
      const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(fields.get('code_verifier')));
      assert.equal(Buffer.from(digest).toString('base64url'), challenge);
      assert.equal(fields.get('redirect_uri'), app + callbackName);
      assert.equal(fields.get('code'), 'example-code');
      verified = true;
    } else {
      assert.equal(fields.get('refresh_token'), microsoft && count > 1 ? 'private-grant-2' : 'private-grant');
      if (offline) return Response.json({error: 'unavailable'}, {status: 503});
      if (revoked) return Response.json({error: 'invalid_grant'}, {status: 400});
    }
    return Response.json({scope:microsoft ? scope : 'openid email ' + scope, access_token: 'access-' + (++count), expires_in: 3600,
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
      if (url.pathname.endsWith('/handoff') && response.ok) {
        assert.ok(!row().ciphertext.includes('example-code'));
      }
      const body = await response.text();
      assert.ok(!body.includes('private-grant'));
      return route.fulfill({status: response.status, headers: Object.fromEntries(response.headers), body});
    }
    if (url.hostname === (microsoft ? 'login.microsoftonline.com' : 'accounts.google.com')) {
      const q = url.searchParams;
      if (microsoft) assert.equal(q.get('scope'), 'offline_access https://graph.microsoft.com/Files.ReadWrite.AppFolder');
      else {
        assert.equal(q.get('access_type'), 'offline');
        assert.equal(q.get('scope'), 'openid email ' + scope);
      }
      assert.equal(q.get('code_challenge_method'), 'S256');
      assert.equal(q.has('code_verifier'), false);
      challenge = q.get('code_challenge');
      const callback = new URL(q.get('redirect_uri'));
      assert.equal(callback.href, app + callbackName);
      callback.search = new URLSearchParams({
        ...(mode === 'denied' ? {error: 'access_denied'} : {code: 'example-code'}),
        state: mode === 'mismatch' ? 'x'.repeat(43) : q.get('state'),
      });
      if (mode === 'fallback') {
        assert.notEqual(q.get('state'), chromeUrl.searchParams.get('state'));
        assert.notEqual(challenge, chromeUrl.searchParams.get('code_challenge'));
      }
      if (mode === 'standalone' || mode === 'chrome') {
        await route.fulfill({status: mode === 'chrome' ? 200 : 204});
        const external = await context.newPage();
        await external.addInitScript(() => {
          window.close = () => { window.attemptedClose = true; };
        });
        await external.goto(callback.href);
        await external.waitForFunction(() => document.querySelector('p').textContent.startsWith('Volte'));
        assert.equal(await external.evaluate(() => window.attemptedClose), true);
        const claim = proof => worker.fetch(new Request(endpoint + (microsoft ? '/microsoft' : '') + '/claim', {
          method: 'POST', headers: {Origin: origin, 'Content-Type': 'application/json'},
          body: JSON.stringify({clientId: 'client', proof}),
        }), env).then(response => response.json());
        assert.deepEqual(await claim('x'.repeat(43)), {ready: false});
        await external.close();
        if (mode === 'chrome') await page.evaluate(() => window.dispatchEvent(new Event('focus')));
        returnedFromBrowser.resolve();
        return;
      }
      return route.fulfill({contentType: 'text/html', body: '<script>location.replace(' + JSON.stringify(callback.href) + ')</script>'});
    }
    const name = url.pathname.split('/').pop();
    if (name === 'messages.js' || name === 'drive-config.js' || name === 'drive-callback.js' || name === callbackName) {
      return route.fulfill({contentType: name.endsWith('.js') ? 'text/javascript' : 'text/html',
        body: file('web/' + name)});
    }
    return route.fulfill({contentType: 'text/html', body: '<!doctype html><title>Test</title>'});
  });
  async function open(hours) {
    await page.goto(app);
    await inject(hours);
  }
  async function inject(hours) {
    await page.evaluate(([url, hours]) => {
      window.readConDriveWorker = url;
      const now = Date.now() + hours * 3600000;
      Date.now = () => now;
    }, [endpoint, hours]);
    await page.addScriptTag({content: file('web/messages.js') + file('web/google_drive_bridge.js')});
    await page.addScriptTag({content: file('web/onedrive_bridge.js')});
  }
  const token = interactive => page.evaluate(([ms, i]) =>
    (ms ? readConOneDriveAcquireToken : readConDriveToken)('client', i), [microsoft, interactive]);
  const row = () => db.prepare('SELECT * FROM sessions').get();
  await open(0);
  if (installed) await page.evaluate(() => {
    navigator.standalone = true;
    document.addEventListener('click', event => {
      if (event.target.protocol === 'googlechromes:') event.preventDefault();
    });
  });
  assert.equal(await token(false), '');
  assert.equal(await page.locator('dialog').count(), 0);
  let login;
  if (installed) {
    login = token(true);
    const link = page.getByRole('link', {name: 'Continuar no Chrome'});
    chromeUrl = new URL(await link.getAttribute('href', {timeout: 3000}));
    assert.equal(chromeUrl.protocol, 'googlechromes:');
    assert.equal(chromeUrl.hostname, microsoft ? 'login.microsoftonline.com' : 'accounts.google.com');
    assert.match(chromeUrl.searchParams.get('state'), /^s[.][a-zA-Z0-9_-]{43}$/);
    for (const key of ['proof', 'code_verifier', 'client_secret', 'access_token']) {
      assert.equal(chromeUrl.searchParams.has(key), false);
    }
    await link.click();
    assert.equal(await page.evaluate(() => sessionStorage.getItem('readcon.oauth.pending')), null);
    if (mode === 'cancel') {
      const cancelled = assert.rejects(login, /authorization_cancelled/);
      await page.getByText('Cancelar').click();
      await cancelled;
      assert.equal(await page.locator('dialog').count(), 0);
      assert.equal(row(), undefined);
      return;
    }
    if (mode === 'chrome') {
      const chrome = await context.newPage();
      await chrome.goto(chromeUrl.href.replace(/^googlechromes:/, 'https:'));
    } else {
      const navigation = login.catch(error => assert.match(error.message, /context was destroyed/));
      const returned = page.waitForRequest(app);
      await page.getByText('Continuar na janela atual', {exact: true}).click();
      await returned;
      await navigation;
      await page.waitForURL(app);
      await inject(0);
      login = null;
    }
  } else if (mode === 'standalone') {
    await page.evaluate(() => {
      window.matchMedia = query => ({matches: query === '(display-mode: fullscreen)'});
      window.open = () => { throw new Error('unexpected popup'); };
    });
  } else if (mode) {
    await page.evaluate(expired => {
      window.open = () => {
        sessionStorage.setItem('attempt', 'yes');
        return null;
      };
      if (expired) Date.now = () => 0;
    }, mode === 'expired');
    const returned = page.waitForRequest(app);
    await page.evaluate(ms => {
      const acquire = ms ? readConOneDriveAcquireToken : readConDriveToken;
      void acquire('client', true);
    }, microsoft);
    await returned;
    await page.waitForURL(app);
    await inject(0);
    assert.equal(await page.evaluate(() => sessionStorage.getItem('attempt')), mobile ? null : 'yes');
    assert.equal(await page.evaluate(() => sessionStorage.getItem('readcon.oauth.pending')), null);
    const provider = await page.evaluate(() => readConReturningDrive());
    if (mode === 'expired' || mode === 'mismatch') {
      assert.equal(provider, '');
      assert.equal(row(), undefined);
      return;
    }
    assert.equal(provider, microsoft ? 'microsoft' : 'google');
    if (mode === 'denied') {
      await assert.rejects(token(true), /access_denied/);
      assert.equal(await page.evaluate(() => readConReturningDrive()), '');
      assert.equal(row(), undefined);
      return;
    }
  }
  assert.equal(await (login ?? token(true)), 'access-1');
  if (mode === 'chrome' || mode === 'standalone') await returnedFromBrowser.promise;
  assert.equal(await page.locator('dialog').count(), 0);
  assert.equal(await page.evaluate(() => readConReturningDrive()), '');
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
  if (mode) return;
  assert.equal(await token(true), 'access-3');
  await page.evaluate(ms => (ms ? readConDisconnectDrive : readConDisconnectOneDrive)('client'), microsoft);
  assert.ok(row());
  assert.equal(await token(false), 'access-3');
  if (!microsoft) {
    db.exec('DELETE FROM sessions');
    assert.equal(await token(false), '');
    assert.equal(await token(true), 'access-4');
  }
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
  await page.addScriptTag({content: file('web/messages.js') + file('web/google_drive_bridge.js')});
  await page.addScriptTag({content: file('web/onedrive_bridge.js')});
  await assert.rejects(page.evaluate(() => readConOneDriveAcquireToken('id', false)),
    /READCON_ONEDRIVE_LOGIN_REQUIRED/);
  assert.equal(await page.evaluate(() => readConOneDriveAcquireToken('id', true)),
    'Files.ReadWrite.AppFolder');
  await page.evaluate(() => readConDisconnectOneDrive('id'));
  assert.equal(await page.evaluate(() => window.cleared), true);
});

for (const microsoft of [true, false]) {
  test((microsoft ? 'OneDrive' : 'Google') + ' retries blocked SDK login on a fresh tap',
      {timeout: 15000}, async t => {
    const browser = await chromium.launch({executablePath: process.env.CHROMIUM_PATH});
    t.after(() => browser.close());
    const page = await browser.newPage();
    await page.route('**/*', route => route.fulfill({contentType: 'text/html', body: '<body></body>'}));
    await page.goto(origin);
    await page.evaluate(() => {
      let attempts = 0;
      window.readConMsalToken = async () => {
        if (!attempts++ || !navigator.userActivation.isActive) throw {errorCode: 'popup_window_error'};
        return 'ok';
      };
      window.google = {accounts: {oauth2: {
        initCodeClient: options => ({
          requestCode() {
            if (attempts++ && navigator.userActivation.isActive) options.callback({state: options.state, code: 'ok'});
            else options.error_callback({type: 'popup_failed_to_open'});
          },
        }),
        hasGrantedAllScopes: () => true,
      }}};
    });
    await page.addScriptTag({content: file('web/messages.js') + file('web/google_drive_bridge.js')});
    await page.addScriptTag({content: 'const sdk = createDriveBridge(' + microsoft + '); window.readConDriveWorker="https://worker.test"; window.fetch=async()=>({ok:true,json:async()=>({access_token:"ok",expires_in:3600,session:"popup"})}); window.result = sdk.acquire("client", true)'});
    await page.getByText(/Continuar com/).click({timeout: 4000});
    assert.equal(await page.evaluate(() => window.result), 'ok');
    assert.equal(await page.locator('dialog').count(), 0);
  });
}

test('OAuth callbacks bypass the offline shell cache', () => {
  const events = {};
  runInNewContext(file('web/sw.js'), {
    URL, self: {location: {origin}, addEventListener(name, handler) { events[name] = handler; }},
  });
  for (const name of ['drive-callback.html', 'onedrive-callback.html']) {
    events.fetch({
      request: {method: 'GET', mode: 'navigate', url: origin + '/app/' + name + '?code=test'},
      respondWith() { assert.fail('callback intercepted by service worker'); },
    });
  }
});

test('popup binds the origin and scope and rejects missing identity permission', async t => {
  const env = {APP_URL: origin + '/app/', GOOGLE_CLIENT_ID: 'id', GOOGLE_CLIENT_SECRET: 'secret'};
  let calls = 0;
  t.mock.method(globalThis, 'fetch', async (url, {body}) => {
    calls++;
    assert.equal(url, 'https://oauth2.googleapis.com/token');
    assert.equal(body.get('redirect_uri'), origin);
    assert.equal(body.get('code'), 'single-use');
    assert.equal(body.get('client_secret'), 'secret');
    return Response.json({
      scope:'openid https://www.googleapis.com/auth/notebook',
      access_token:'temporary', expires_in:3600, refresh_token:'private',
    });
  });
  const send = (purpose, from = origin, header = 'ReadCon') => worker.fetch(
    new Request(endpoint + '/popup', {
      method:'POST', headers:{Origin:from,'Content-Type':'application/json','X-Requested-With':header},
      body:JSON.stringify({purpose, code:'single-use'}),
    }), env);
  assert.equal((await send('notebook', 'https://other.test')).status, 403);
  assert.equal((await send('notebook', origin, '')).status, 403);
  assert.equal((await send('unknown')).status, 400);
  assert.equal(calls, 0);
  assert.equal((await send('drive')).status, 403);
  assert.equal((await send('notebook')).status, 403);
});
