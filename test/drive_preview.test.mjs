import assert from 'node:assert/strict';
import test from 'node:test';
import {readFileSync} from 'node:fs';
import {runInNewContext} from 'node:vm';
import worker from '../cloudflare/drive-worker/worker.mjs';

const origin = 'https://readcon.test';
const endpoint = 'https://worker.test';
const env = {
  APP_URL: origin + '/ReadCon/app/',
  GOOGLE_CLIENT_ID: 'client', GOOGLE_CLIENT_SECRET: 'google',
  MICROSOFT_CLIENT_ID: 'client', MICROSOFT_CLIENT_SECRET: 'microsoft',
};
const exchange = (body, microsoft = false) => worker.fetch(new Request(
  endpoint + (microsoft ? '/microsoft' : '') + '/exchange', {
    method: 'POST', headers: {Origin: origin, 'Content-Type': 'application/json'},
    body: JSON.stringify({clientId: 'client', code: 'code', verifier: 'a'.repeat(43), ...body}),
  }), env);

for (const microsoft of [false, true]) {
  const provider = microsoft ? 'microsoft' : 'google';
  const file = microsoft ? 'onedrive-callback.html' : 'drive-callback.html';
  for (const channel of ['app', 'app-teste']) {
    test(provider + ' resumes ' + channel + ' with the original redirect URI', async t => {
      const callback = '/ReadCon/' + channel + '/' + file;
      const saved = {provider, callback, endpoint, expires: Date.now() + 60000,
        clientId: 'client', code: 'code', verifier: 'a'.repeat(43)};
      let redirect;
      t.mock.method(globalThis, 'fetch', async (_, {body}) => {
        redirect = body.get('redirect_uri');
        return Response.json({error: 'invalid_grant'}, {status: 400});
      });
      const window = {readConDriveWorker: endpoint};
      const storage = new Map([['readcon.oauth.return', JSON.stringify(saved)]]);
      const context = {
        window, URL, AbortSignal,
        sessionStorage: {getItem: k => storage.get(k), removeItem: k => storage.delete(k)},
        fetch: (url, options) => exchange(JSON.parse(options.body), microsoft),
      };
      for (const name of ['google_drive_bridge', 'onedrive_bridge']) {
        runInNewContext(readFileSync(new URL('../web/' + name + '.js', import.meta.url), 'utf8'), context);
      }
      const acquire = microsoft ? window.readConOneDriveAcquireToken : window.readConDriveToken;
      await assert.rejects(acquire('client', true), /Drive OAuth HTTP 401/);
      assert.equal(redirect, origin + callback);
      assert.equal(storage.size, 0);
    });
  }
}

test('legacy exchange defaults to production and unknown callback paths are rejected', async t => {
  const redirects = [];
  t.mock.method(globalThis, 'fetch', async (_, {body}) => {
    redirects.push(body.get('redirect_uri'));
    return Response.json({error: 'invalid_grant'}, {status: 400});
  });
  assert.equal((await exchange({})).status, 401);
  for (const callback of ['https://other.test/drive-callback.html', '/ReadCon/app-teste/onedrive-callback.html',
    '/ReadCon/other/drive-callback.html', '/ReadCon/app/drive-callback.html?x', null]) {
    assert.equal((await exchange({callback})).status, 400);
  }
  assert.deepEqual(redirects, [env.APP_URL + 'drive-callback.html']);
});
