const test = require('node:test');
const assert = require('node:assert/strict');
const vm = require('node:vm');
const fs = require('node:fs');
const bridge = fs.readFileSync(require.resolve('../web/google_drive_bridge.js'), 'utf8');

test('Drive reuses a session and never prompts on automatic sync', async () => {
  let now = 0;
  let prompts = 0;
  const session = new Map();
  const storage = {
    getItem: key => session.get(key) ?? null,
    setItem: (key, value) => session.set(key, value),
    removeItem: key => session.delete(key),
  };
  const oauth2 = {
    initCodeClient: options => ({
      requestCode() {
        prompts++;
        options.callback({state: options.state, code: 'token-' + prompts, expires_in: 3600});
      },
    }),
    hasGrantedAllScopes: () => true,
  };
  function open() {
    const window = {google: {accounts: {oauth2}}};
    vm.runInNewContext(bridge, {
      window, crypto, setTimeout, clearTimeout, Date: {now: () => now}, sessionStorage: storage,
      localStorage: storage, AbortSignal, fetch: async () => ({ok:true,json:async () => ({access_token:'token-'+prompts,expires_in:3600,session:"popup",active:true})}),
    });
    window.readConDriveWorker = 'https://worker.test';
    return window;
  }
  let app = open();
  assert.equal(await app.readConDriveToken('id', false), '');
  assert.equal(prompts, 0);
  const tokens = await Promise.all([true, true].map(
    interactive => app.readConDriveToken('id', interactive)
  ));
  assert.deepEqual(tokens, ['token-1', 'token-1']);
  app = open();
  assert.equal(await app.readConDriveToken('id', false), 'token-1');
  now += 3600000;
  assert.equal(await app.readConDriveToken('id', false), '');
  assert.equal(prompts, 1);
  assert.equal(await app.readConDriveToken('id', true), 'token-2');
  app.readConForgetDriveToken('token-1');
  assert.equal(await app.readConDriveToken('id', false), 'token-2');
  app.readConForgetDriveToken('token-2');
  assert.equal(await app.readConDriveToken('id', false), '');
  assert.equal(prompts, 2);
});
