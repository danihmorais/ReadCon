const {test} = require('node:test')
const assert = require('node:assert/strict')
const {readFileSync} = require('node:fs')
const {chromium} = require('playwright')

test('login do app-teste e dados da mesma origem nos dois sentidos', {timeout:120000}, async t => {
  const browser = await chromium.launch({executablePath:process.env.CHROMIUM_PATH})
  t.after(() => browser.close())
  const context = await browser.newContext()
  const page = await context.newPage()
  const base = 'http://127.0.0.1:8089/ReadCon/'
  const production = base + 'app/'
  const preview = base + 'app-teste/'
  const endpoint = 'https://readcon-app-teste.daniel-assis-morais.workers.dev/app-teste/bridge.js'
  const bridge = readFileSync('build/private/app-teste/bridge.js')
  const testVersion = readFileSync('test_version.txt','utf8').trim()
  let publishedVersion = testVersion
  await page.route('**/ReadCon/app-teste/version.json*', route => route.fulfill({
    status:200,
    contentType:'application/json',
    headers:{'cache-control':'no-store'},
    body:JSON.stringify({version:publishedVersion}),
  }))
  const secret = 'example-only-12'
  const auth = 'Basic '+Buffer.from('readcon:'+secret).toString('base64')
  let tamper = true
  await page.route(endpoint, async route => {
    const ok = route.request().headers().authorization === auth
    await route.fulfill({
      status:ok ? 200 : 401,
      headers:{'Access-Control-Allow-Origin':new URL(base).origin},
      body:ok ? (tamper ? 'window.invalidCodeExecuted=true' : bridge) : ''
    })
  })
  const requests = []
  page.on('request', req => requests.push(req.url()))
  page.on('pageerror', error => console.error(error.message))
  // Exercise both storage APIs on a fresh browser profile without importing user data.
  async function data(value) {
    const db = await new Promise((resolve,reject) => {
      const open = indexedDB.open('preview-check',1)
      open.onupgradeneeded = () => open.result.createObjectStore('items')
      open.onsuccess = () => resolve(open.result)
      open.onerror = () => reject(open.error)
    })
    const tx = db.transaction('items','readwrite')
    const items = tx.objectStore('items')
    const previous = items.get('key')
    items.put(value,'key')
    await new Promise((resolve,reject) => {
      tx.oncomplete = resolve
      tx.onabort = () => reject(tx.error)
    })
    db.close()
    const local = localStorage.getItem('readcon.device.preview-check')
    localStorage.setItem('readcon.device.preview-check',value)
    return [previous.result,local]
  }
  await page.goto(production + 'manifest.json')
  await page.evaluate(data,'production')
  await page.goto(preview)
  const submit = async pass => {
    await page.fill('#password',pass)
    await page.click('#gate button[type=submit]')
  }
  await submit('incorrect-pass')
  await page.getByText('Senha incorreta.',{exact:false}).waitFor()
  assert.equal(page.url(),preview)
  await submit(secret)
  await page.waitForURL(preview+'?rcRefresh=*')
  assert.equal(await page.inputValue('#password'),'')
  const refreshed = page.url()
  await submit(secret)
  await page.getByText('Versões diferentes.',{exact:false}).waitFor()
  assert.equal(await page.evaluate(() => !!window.invalidCodeExecuted),false)
  assert.ok(!requests.some(url => url.includes('flutter_bootstrap.js')))
  assert.equal(page.url(),refreshed)
  await page.click('#refresh-preview')
  await page.waitForURL(url => url.href !== refreshed)
  tamper = false
  await submit(secret)
  await page.waitForFunction(() => document.querySelector('#loading')?.hidden && window.readconDevice && !document.getElementById('gate'),null,{timeout:60000})
  assert.equal(page.url(),preview)
  assert.equal(await page.evaluate(() => window.readconDevice.read('preview-check')),'production')
  assert.equal(await page.evaluate(() => !!(window.readconGoogle || window.readconPush || navigator.serviceWorker.controller)),false)
  assert.equal(await page.evaluate(() => window.readConBuildVersion),testVersion)
  assert.equal(await page.evaluate(() => window.readConCheckForUpdates()),'current')
  publishedVersion = '999.0.0'
  assert.equal(await page.evaluate(() => window.readConCheckForUpdates()),'available')
  publishedVersion = testVersion
  assert.ok(requests.includes(preview+'flutter_bootstrap.js'))
  const versionInfo = await page.evaluate(async () => (await fetch(new URL('version.json',document.baseURI))).json())
  assert.equal(versionInfo.version,testVersion)
  assert.ok(!requests.some(url => /googletagmanager|googlesyndication|google-analytics|bridges\./.test(url)))
  assert.deepEqual(await page.evaluate(data,'preview'),['production','production'])
  await page.reload()
  await page.locator('#password').waitFor()
  await page.goto(production + 'manifest.json')
  assert.deepEqual(await page.evaluate(data,'done'),['preview','preview'])
})
