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
    if (url.pathname === '/session') return route.fulfill({json:{active:true}});
    if (url.pathname === '/disconnect') return route.fulfill({json:{}});
    if (url.pathname === '/popup') return route.fulfill({json:{access_token:'temporary',expires_in:3600,session:'popup'}});
    if (url.hostname === 'test.invalid') {
      if (url.pathname === '/') return route.fulfill({contentType:'text/html',body:
        '<meta name="google-signin-client_id" content="demo"><script src="google_drive_bridge.js"></script><script src="gemini_bridge.js"></script><body style="margin:0;height:100vh"></body>'});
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
    window.readConDriveWorker = location.origin;
    window.google = {accounts:{oauth2:{
      initCodeClient(config) {
        window.options = config;
        return {requestCode:() => config.callback({state:config.state, code:'temporary',expires_in:3600})};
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
  await frame.locator('select').selectOption('plain');
  await frame.locator('textarea').fill('# Resumo');
  await frame.locator('select').selectOption('url');
  await frame.locator('select').selectOption('markdown');
  assert.equal(await frame.locator('textarea').inputValue(),'# Resumo');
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

test('A failed account switch preserves the previous Notebook session', async () => {
  const {readFile} = await import('node:fs/promises');
  const {runInNewContext} = await import('node:vm');
  let sub = '123';
  const window = {google:{accounts:{oauth2:{
    initCodeClient: config => ({
      requestCode: () => config.callback({state:config.state, code:sub,expires_in:3600}),
    }),
    hasGrantedAllScopes: () => true,
  }}}};
  let token;
  let revoked = false;
  const fetch = async (url, {headers}) => {
    if (url.endsWith('/session')) return {ok:true,json:async () => ({active:!revoked})};
    if (url.endsWith('/disconnect')) return {ok:true};
    if (url.endsWith('/popup')) return {ok:true,json:async () => ({access_token:sub,expires_in:3600,session:sub})};
    token = headers.Authorization;
    return {ok:true,json:async () => url.includes('userinfo') ? {sub,email:sub + '@example.com'} : {}};
  };
  const document = {baseURI:'https://test.invalid/',querySelector:() => ({content:'demo'})};
  runInNewContext(await readFile('web/google_drive_bridge.js','utf8'), {window,crypto,fetch,AbortSignal,setTimeout,clearTimeout});
  window.readConDriveWorker = 'https://worker.test';
  runInNewContext(await readFile('web/gemini_bridge.js','utf8'), {
    window,document,fetch,URL,setTimeout,clearTimeout,
  });
  let service;
  const frame = {style:{},isConnected:true,contentWindow:{
    Blob,startGemini: (_, api) => { service = api; },
  }};
  window.readconGemini(frame,JSON.stringify({account:sub}),async () => false);
  frame.onload();
  await service.login(false);
  sub = '456';
  await assert.rejects(service.login(true), /save/);
  assert.equal(service.email(),'123@example.com');
  await service.api('notebooks');
  assert.equal(token,'Bearer 123');
  revoked = true;
  token = null;
  await assert.rejects(service.api('notebooks'), /401/);
  assert.equal(token,null);
  assert.equal(service.email(),undefined);
});

test('Pending sources take turns and a failed refresh does not stop polling', async t => {
  const browser = await chromium.launch({executablePath:process.env.CHROMIUM_PATH, args:['--no-sandbox']});
  t.after(() => browser.close());
  const page = await browser.newPage();
  page.setDefaultTimeout(3000);
  await page.clock.install();
  await page.route('https://test.invalid/**', route =>
    route.fulfill({path:'web' + new URL(route.request().url()).pathname}));
  await page.goto('https://test.invalid/gemini.html');
  await page.evaluate(() => {
    const book = {name:'notebooks/1',displayName:'História'};
    const sources = ['A','B'].map(id => ({
      name:book.name + '/sources/' + id,displayName:id,state:'PROCESSING',
    }));
    let first = true;
    window.checked = [];
    window.startGemini({language:'pt',account:'1'}, {
      email:() => 'test@example.com',
      async api(path) {
        if (path.startsWith('notebooks?')) return {notebooks:[book]};
        if (path === book.name) return book;
        if (path.includes('/sources?')) {
          if (!first) throw Error('500');
          first = false;
          return {sources};
        }
        window.checked.push(path.at(-1));
        return {state:path.endsWith('B') ? 'ACTIVE' : 'PROCESSING'};
      },
    });
  });
  await page.getByText('História').click();
  await page.getByText('Atualizar').click();
  await page.getByText(/Não foi possível/).waitFor();
  await page.clock.runFor(8100);
  await page.getByText('Pronta').waitFor();
  assert.deepEqual(await page.evaluate(() => window.checked), ['A','B']);
});

test('Notebook studies local notes, grades answers and opens audio and comics without login', async t => {
  const browser = await chromium.launch({executablePath:process.env.CHROMIUM_PATH,args:['--no-sandbox']});
  t.after(() => browser.close());
  const page = await browser.newPage({viewport:{width:360,height:700}});
  page.setDefaultTimeout(5000);
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  await page.route('**/*', route => {
    const url = new URL(route.request().url());
    if (url.protocol === 'blob:') return route.continue();
    assert.equal(url.origin, 'https://test.invalid');
    return route.fulfill({path:'web' + url.pathname});
  });
  await page.goto('https://test.invalid/gemini.html');
  await page.evaluate(() => window.startGemini({language:'pt',account:''},{
    email:() => null,
    materials:async () => [{name:'Direito',text:'A administração respeita a legalidade. A publicidade garante acesso aos atos.'}],
  }));
  const click = name => page.getByRole('button', {name,exact:true}).click();
  await click('Estudar no ReadCon');
  await page.getByLabel('Meu material').selectOption('0');
  await click('Resolver questões');
  await click('administração');
  await page.getByText('Resposta correta!', {exact:true}).waitFor();
  await click('Próxima');
  await click('publicidade');
  await click('Ver resultado');
  await page.getByText('Acertos · 2/2').waitFor();
  await click('Mapa mental');
  assert.equal(await page.locator('details').count(),2);
  await click('Quadrinhos');
  assert.equal(await page.locator('figure').count(),2);
  const picker = page.locator('input[type=file]');
  await page.locator('textarea').fill('Constituição é a lei de base da constituição.');
  await click('Resolver questões');
  assert.equal(await page.locator('article h2').innerText(), '_____ é a lei de base da _____.');
  await click('Mapa mental');
  assert.equal(await page.locator('main h2').first().innerText(), 'Mapa mental');
  await page.evaluate(() => {
    const original = File.prototype.text;
    const pending = new Promise(resolve => { window.finishRead = resolve });
    File.prototype.text = async function() {
      await pending;
      return original.call(this);
    };
  });
  await picker.setInputFiles(['Parte 1','Parte 2'].map((value,i)=>({
    name:i+'.txt',mimeType:'text/plain',buffer:Buffer.from(value),
  })));
  await click('Mapa mental');
  await page.evaluate(() => window.finishRead());
  await page.waitForFunction(() => document.querySelector('textarea').value === 'Parte 1\nParte 2');
  await picker.setInputFiles({name:'revisao.mp3',mimeType:'audio/mpeg',buffer:Buffer.from('abc')});
  assert.match(await page.locator('audio').getAttribute('src'),/^blob:/);
  await picker.setInputFiles(['10','2'].map(n => ({name:n+'.png',mimeType:'image/png',buffer:Buffer.from('abc')})));
  assert.equal(await page.locator('img').getAttribute('alt'),'2.png');
  await click('Próxima');
  assert.equal(await page.locator('img').getAttribute('alt'),'10.png');
  await click('Voltar ao Notebook');
  await page.getByText('Conectar conta Google').waitFor();
  assert.deepEqual(errors,[]);
});
