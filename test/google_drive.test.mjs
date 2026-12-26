import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const bridge = readFileSync(new URL('../web/google_drive_bridge.js', import.meta.url), 'utf8');

function browser() {
  const storage = () => {
    const data = new Map();
    return {
      setItem: (k, v) => data.set(k, v),
      getItem: k => data.get(k),
      removeItem: k => data.delete(k),
    };
  };
  const sessionStorage = storage();
  const localStorage = storage();
  const requests = [];
  const state = { now: 0, granted: true };
  function reload() {
    const window = { google: { accounts: { oauth2: {
      initCodeClient(config) {
        requests.push(config);
        return {
          requestCode: () => config.callback({
            state: state.mismatch ? 'wrong' : config.state,
            code: 'token-' + requests.length,
            expires_in: '3600',
          }),
        };
      },
      hasGrantedAllScopes: (_, scope) => state.granted &&
        scope === 'https://www.googleapis.com/auth/drive.appdata',
    } } } };
    vm.runInNewContext(bridge, {
      window, sessionStorage, localStorage, crypto, setTimeout, clearTimeout, Date: { now: () => state.now },
      AbortSignal, fetch: async url => url.endsWith('/popup') ? {ok:state.granted,json:async () => ({access_token:'token-'+requests.length,expires_in:3600,session:'popup'})} : ({ ok: true, json: async () => ({ sub: 'account', active: state.active !== false }) }),
    });
    window.readConDriveWorker = 'https://worker.test';
    return window;
  }
  return { reload, requests, state };
}

test('PWA reload restores a valid Drive token without opening Google', async () => {
  const { reload, requests } = browser();
  assert.equal(await reload().readConDriveToken('id', false), '');
  assert.equal(await reload().readConDriveToken('id', true), 'token-1');
  assert.equal(await reload().readConDriveToken('id', false), 'token-1');
  assert.equal(await reload().readConDriveToken('id', true), 'token-1');
  assert.equal(requests.length, 1);
  assert.equal(requests[0].select_account, true);
});

test('expired tokens require user action and reuse the account hint', async () => {
  const { reload, state, requests } = browser();
  await reload().readConDriveToken('id', true);
  state.now = 3600000;
  assert.equal(await reload().readConDriveToken('id', false), '');
  assert.equal(requests.length, 1);
  assert.equal(await reload().readConDriveToken('id', true), 'token-2');
  assert.equal(requests[1].login_hint, 'account');
  assert.equal(requests[1].select_account, undefined);
});

test('a rejected token or a different client cannot reuse a session', async () => {
  const { reload } = browser();
  const app = reload();
  const token = await app.readConDriveToken('id', true);
  app.readConForgetDriveToken(token);
  assert.equal(await reload().readConDriveToken('id', false), '');
  await app.readConDriveToken('id', true);
  assert.equal(await reload().readConDriveToken('other', false), '');
});

test('partial grants are never cached', async () => {
  const { reload, state } = browser();
  state.granted = false;
  await assert.rejects(reload().readConDriveToken('id', true), /access_denied/);
  assert.equal(await reload().readConDriveToken('id', false), '');
});

test('a mismatched popup state never creates a Drive session', async () => {
  const { reload, state } = browser();
  state.mismatch = true;
  await assert.rejects(reload().readConDriveToken('id', true), /access_denied/);
  assert.equal(await reload().readConDriveToken('id', false), '');
});

test('an expired offline session reconnects only for an interactive request', async () => {
  const code = bridge.slice(bridge.indexOf('  async function offlineToken('),
    bridge.indexOf('  async function cacheToken('))
  for (const interactive of [false,true]) {
    const events = []
    const acquire = vm.runInNewContext(code + '\nofflineToken', {
      deviceKey: id => id,
      transaction: async () => ({id:1}),
      decrypt: async () => ({session:'expired'}),
      request: async path => { events.push(path); return null },
      removeRecord: async () => { events.push('removed') },
      connect: async () => { events.push('connect'); return 'fresh' },
      remember: async (_,value) => value,
    })
    assert.equal(await acquire('id',interactive),interactive ? 'fresh' : '')
    assert.deepEqual(events, interactive ? ['/refresh','removed','connect'] : ['/refresh','removed'])
  }
})

test('revoked Drive popup clears the fallback cache without prompting', async () => {
  const { reload, requests, state } = browser();
  assert.equal(await reload().readConDriveToken('id', true), 'token-1');
  state.active = false;
  assert.equal(await reload().readConDriveToken('id', false), '');
  state.active = true;
  assert.equal(await reload().readConDriveToken('id', false), '');
  assert.equal(requests.length, 1);
  assert.equal(await reload().readConDriveToken('id', true), 'token-2');
});
