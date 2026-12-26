import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import test from 'node:test';
import {runInNewContext} from 'node:vm';

function browser(indexedDB) {
  const window = {};
  const context = {
    window, indexedDB, URL, crypto,
    document: {baseURI: 'https://example.test/app/'},
    setTimeout: fn => setTimeout(fn, 10),
    clearTimeout,
  };
  for (const name of ['google_drive_bridge', 'onedrive_bridge']) {
    runInNewContext(readFileSync(new URL('../web/' + name + '.js', import.meta.url), 'utf8'), context);
  }
  return window;
}

for (const one of [false, true]) {
  const provider = one ? 'OneDrive' : 'Google Drive';
  const acquire = one ? 'readConOneDriveAcquireToken' : 'readConDriveToken';
  test(provider + ' closes a late database open and allows another attempt', async () => {
    const open = {};
    let closed = 0;
    let attempts = 0;
    const app = browser({open() {
      attempts++;
      if (attempts === 1) return open;
      throw new Error('storage unavailable');
    }});
    app.readConMsalToken = async () => 'fresh';
    await assert.rejects(app[acquire]('client', false), /drive_timeout/);
    open.result = {close() { closed++; }};
    open.onsuccess();
    assert.equal(closed, 1);
    assert.equal(await app[acquire]('client', false), one ? 'fresh' : '');
    assert.equal(attempts, 2);
  });

  test(provider + ' aborts a stalled session transaction before closing the database', async () => {
    const actions = [];
    const app = browser({open() {
      const open = {result: {
        close() { actions.push('close'); },
        transaction: () => ({
          objectStore: () => ({get: () => ({})}),
          abort() { actions.push('abort'); },
        }),
      }};
      queueMicrotask(() => open.onsuccess());
      return open;
    }});
    await assert.rejects(app[acquire]("client", true), /drive_timeout/);
    assert.deepEqual(actions, ['abort', 'close']);
  });
}

test('OneDrive retries a stalled MSAL initialization and silent token acquisition', async () => {
  const app = browser();
  let clients = 0;
  let attempts = 0;
  app.msal = {
    InteractionRequiredAuthError: class extends Error {},
    PublicClientApplication: class {
      async initialize() { if (++clients === 1) await new Promise(() => {}); }
      async handleRedirectPromise() {}
      getActiveAccount() { return {}; }
      getAllAccounts() { return []; }
      async acquireTokenSilent() {
        if (++attempts === 1) await new Promise(() => {});
        return {accessToken: 'fresh'};
      }
    },
  };
  const acquire = () => app.readConOneDriveAcquireToken('client', false);
  await assert.rejects(acquire(), /drive_timeout/);
  await assert.rejects(acquire(), /drive_timeout/);
  assert.equal(await acquire(), 'fresh');
  assert.equal(clients, 2);
});

test('Google retries after SDK loading stalls', async () => {
  const app = browser();
  let calls = 0;
  app.readConAssets = {google: async () => {
    if (++calls === 1) await new Promise(() => {});
    throw new Error('fresh attempt');
  }};
  await assert.rejects(app.readConDriveToken('client', true), /drive_timeout/);
  await assert.rejects(app.readConDriveToken('client', true), /fresh attempt/);
});
