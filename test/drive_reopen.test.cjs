const test = require('node:test');
const assert = require('node:assert/strict');
const {mkdtemp, rm} = require('node:fs/promises');
const {tmpdir} = require('node:os');
const {join} = require('node:path');

test('Drive survives Chromium restarts and drops expired or rejected tokens', async t => {
  const {chromium} = require('playwright');
  const dir = await mkdtemp(join(tmpdir(), 'readcon-drive-'));
  let context;
  t.after(async () => {
    await context?.close();
    await rm(dir, {recursive: true, force: true});
  });
  async function restart() {
    await context?.close();
    context = await chromium.launchPersistentContext(dir, {
      executablePath: process.env.CHROMIUM_PATH,
      headless: true,
    });
    const page = context.pages()[0];
    await page.route('**/*', route => route.fulfill({
      contentType: 'text/html', body: '<!doctype html><title>Drive</title>',
    }));
    await page.goto('https://readcon.test/');
    await page.addScriptTag({path: require.resolve('../web/google_drive_bridge.js')});
    await page.evaluate(() => {
      window.prompts = 0;
      window.google = {accounts: {oauth2: {
        initCodeClient: options => ({
          requestCode() {
            window.prompts++;
            options.callback({state: options.state, code: 'test-token', expires_in: 3600});
          },
        }),
        hasGrantedAllScopes: () => true,
      }}};
      window.readConDriveWorker = 'https://worker.test';
      window.fetch = async () => ({ok:true,json:async () => ({access_token:'test-token',expires_in:3600,session:"popup",active:true})});
    });
    return page;
  }

  let page = await restart();
  assert.equal(await page.evaluate(() => readConDriveToken('id', true)), 'test-token');
  assert.equal(await page.evaluate(() => sessionStorage.length), 0);
  page = await restart();
  assert.equal(await page.evaluate(() => readConDriveToken('other', false)), '');
  assert.equal(await page.evaluate(() => readConDriveToken('id', false)), 'test-token');
  assert.equal(await page.evaluate(() => window.prompts), 0);
  await page.evaluate(() => readConForgetDriveToken('test-token'));
  page = await restart();
  assert.equal(await page.evaluate(() => readConDriveToken('id', false)), '');
  await page.evaluate(() => readConDriveToken('id', true));
  page = await restart();
  await page.evaluate(() => {
    const later = Date.now() + 3600000;
    Date.now = () => later;
  });
  assert.equal(await page.evaluate(() => readConDriveToken('id', false)), '');
  assert.equal(await page.evaluate(() => window.prompts), 0);
});
