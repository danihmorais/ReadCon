import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
const { chromium } = createRequire(import.meta.url)('playwright');

test('Gemini Notebook uses independent OAuth, linked identity, pagination and source uploads', async t => {
  const browser = await chromium.launch({executablePath:process.env.CHROMIUM_PATH, args:['--no-sandbox']});
  t.after(() => browser.close());
  const page = await browser.newPage({viewport:{width:375,height:660}});
  page.setDefaultTimeout(4500);
  const errors = [];
  page.on('pageerror', e => errors.push(e.message));
  const calls = [];
  const sub = '123';
  let expire = true;
  const nb = {name:'notebooks/abc', displayName:'Biologia'};
  const source = {name:nb.name + '/sources/id', displayName:'Leitura', state:'ACTIVE'};
  await page.route('**/*', route => {
    const req = route.request();
    const url = new URL(req.url());
    if (url.hostname === 'test.invalid') {
      if (url.pathname === '/') return route.fulfill({contentType:'text/html',body:
        '<meta name="google-signin-client_id" content="demo"><script src="gemini_bridge.js"></script><body style="margin:0;height:100vh"></body>'});
      return route.fulfill({path:'web' + url.pathname});
    }
    if (url.hostname === 'openidconnect.googleapis.com') return route.fulfill({json:{sub,email:'user@example.com'}});
    assert.equal(url.hostname,'notebook.googleapis.com');
    assert.equal(req.headers().authorization,'Bearer temporary');
    calls.push(req);
    if (expire && req.method() === 'PATCH') {
      expire = false;
      return route.fulfill({status:401,json:{}});
    }
    let json;
    if (url.pathname.endsWith(':upload')) json = {source:{...source, displayName:'Livro.pdf'}};
    else if (url.pathname.endsWith('/sources')) json = req.method() === 'POST' ? source : {sources:[]};
    else if (url.pathname.endsWith('/abc') || req.method() === 'POST') json = {...nb,...req.postDataJSON()};
    else json = url.searchParams.has('pageToken') ? {notebooks:[nb]} : {nextPageToken:'a+b'};
    return route.fulfill({json});
  });
  await page.goto('https://test.invalid/');
  await page.evaluate(() => {
    window.google = {accounts:{oauth2:{
      initTokenClient(config) {
        window.options = config;
        return {requestAccessToken:() => config.callback({access_token:'temporary',expires_in:3600})};
      },
      hasGrantedAllScopes:() => true,
    }}};
    window.mount = account => {
      const frame = document.createElement('iframe');
      document.body.replaceChildren(frame);
      window.link = account;
      window.readconGemini(frame,JSON.stringify({account,language:'pt'}), async id => {
        window.mount(id);
        return true;
      });
    };
    window.mount('456');
  });
  const frame = page.frameLocator('iframe');
  const click = text => frame.getByText(text,{exact:true}).click();
  await click('Reconectar');
  await frame.getByText(/Conta diferente/).waitFor();
  assert.equal(await page.evaluate(() => window.options.login_hint),'456');
  assert.equal(calls.length,0);
  await click('Trocar conta');
  await click('Biologia');
  assert.equal(await page.evaluate(() => window.link),'123');
  assert.equal(await page.evaluate(() => window.options.include_granted_scopes),false);
  assert.ok(calls.some(req => req.url().includes('pageToken=a%2Bb')));
  await click('Renomear');
  await frame.getByLabel('Nome do notebook').fill('Saúde');
  await click('Salvar');
  await click('Reconectar');
  await frame.getByText('Reconectar').waitFor({state:'hidden'});
  assert.equal(await frame.getByLabel('Nome do notebook').inputValue(),'Saúde');
  await click('Salvar');
  await frame.getByText('Saúde').waitFor();
  assert.equal(calls.at(-1).method(),'PATCH');
  await click('Adicionar fonte');
  await frame.locator('select').selectOption('markdown');
  await frame.locator('textarea').fill('# Resumo');
  await click('Salvar');
  await frame.getByText('Leitura').waitFor();
  assert.deepEqual(calls.at(-1).postDataJSON(),{mimeType:'text/markdown',textContent:{content:'# Resumo'}});
  await click('Adicionar fonte');
  await frame.locator('select').selectOption('file');
  await frame.locator('input[type=file]').setInputFiles({name:'Livro.pdf',mimeType:'application/pdf',buffer:Buffer.from('doc')});
  await click('Salvar');
  await frame.getByText('Livro.pdf').waitFor();
  assert.match(calls.at(-1).postData(),/Content-Type: application\/pdf/);
  await click('← Voltar');
  await click('Novo notebook');
  await frame.getByLabel('Nome do notebook').fill('Novo');
  await click('Salvar');
  await frame.getByText('Novo',{exact:true}).waitFor();
  await click('user@example.com');
  await click('Desvincular');
  await frame.getByText('Conectar conta Google').waitFor();
  assert.equal(await page.evaluate(() => window.link),'');
  assert.deepEqual(errors,[]);
});
