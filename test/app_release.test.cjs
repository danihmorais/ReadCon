const {test} = require('node:test')
const assert = require('node:assert/strict')
const {chromium} = require('playwright')


async function installedWindow(page) {
  await page.addInitScript(() => {
    const match = window.matchMedia.bind(window)
    window.matchMedia = query => query === '(display-mode: standalone)'
      ? {matches: true} : match(query)
  })
}

test('browser requires installation and only requests Flutter for explicit backup', async t => {
  const browser = await chromium.launch({executablePath: process.env.CHROMIUM_PATH})
  t.after(() => browser.close())
  const page = await browser.newPage({userAgent: 'Android Chrome', viewport: {width: 360, height: 720}})
  const requests = []
  page.on('request', req => requests.push(req.url()))
  const url = 'http://127.0.0.1:8089/ReadCon/app/'
  await page.goto(url + '?standalone=true#app-teste')
  await page.locator('#install').waitFor()
  assert.equal(requests.some(url => /flutter_bootstrap|main\.dart/.test(url)), false)
  assert.equal(await page.evaluate(() => window.readConBackupOnly), undefined)
  await page.evaluate(() => {
    window.dispatchEvent(Object.assign(new Event('beforeinstallprompt', {cancelable:true}), {
      prompt: async () => {}, userChoice: Promise.resolve({outcome:'dismissed'})
    }))
  })
  await page.locator('#install-app').click()
  await page.locator('#install ol li').first().waitFor()
  assert.equal(requests.some(url => /flutter_bootstrap|main\.dart/.test(url)), false)
  await page.locator('#install summary').click()
  await page.locator('#export-browser').click()
  assert.equal(await page.evaluate(() => window.readConBackupOnly), true)
  await page.waitForFunction(() => Array.from(document.scripts).some(s => s.src.endsWith('flutter_bootstrap.js')))
  const ipad = await browser.newPage({userAgent: 'Macintosh Safari', hasTouch: true})
  await ipad.addInitScript(() => Object.defineProperty(navigator, 'maxTouchPoints', {value: 5}))
  await ipad.goto(url + 'index.html')
  assert.equal(await ipad.locator('#install svg').count(), 3)
  assert.match(await ipad.locator('#install ol').innerText(), /Tela de Início/)
  assert.equal(await ipad.evaluate(() => document.documentElement.scrollWidth <= innerWidth), true)
})

test('release starts, installs and serves lazy features offline', {timeout: 150000}, async t => {
  const browser = await chromium.launch({executablePath: process.env.CHROMIUM_PATH})
  t.after(() => browser.close())
  const context = await browser.newContext()
  const page = await context.newPage()
  await installedWindow(page)
  page.on('pageerror', error => console.error(error.message))
  page.on('console', message => {
    if (['warning', 'error'].includes(message.type())) console.log(message.text())
  })
  const url = 'http://127.0.0.1:8089/ReadCon/app/'
  async function start() {
    await page.goto(url)
    const missing = await page.evaluate(() => [
      'readconRender', 'readconCache', 'readconPhoto', 'readconPdfVectors',
      'readconNotebook', 'readconNotebookEnabled', 'readconGemini',
      'readConDriveToken', 'readConOneDriveAcquireToken', 'readConReturningDrive',
      'readConCheckForUpdates', 'readConInstall', 'readConActivatePwaUpdate',
    ].filter(name => typeof window[name] !== 'function'))
    assert.deepEqual(missing, [])
    assert.ok(await page.evaluate(() =>
      typeof window.ReadConOcr?.recognize === 'function' &&
      typeof window.readconDevice?.tick === 'function' &&
      typeof window.readConAssets?.google === 'function'
    ))
    await page.waitForFunction(() => document.querySelector('#loading')?.hidden, null, {timeout: 45000})
    assert.equal(await page.evaluate(() =>
      Boolean(window.katex || window.hljs || window.PDFLib || window.Tesseract || window.msal)
    ), false)
  }

  await start()
  await page.waitForFunction(() => !!navigator.serviceWorker.controller, null, {timeout: 60000})
  await context.setOffline(true)
  await start()
  const features = await page.evaluate(async () => {
    const math = document.createElement('div')
    const code = document.createElement('div')
    await Promise.all([
      window.readconRender(math, 'x^2', true, 18),
      window.readconRender(code, 'function hello() { return 42; }', false, 18),
      window.readConAssets.pdf(),
      window.readConAssets.ocr(),
      window.readConAssets.microsoft(),
    ])
    const pdf = await PDFLib.PDFDocument.create()
    pdf.addPage()
    const bytes = await window.readconPdfVectors(await pdf.save(), JSON.stringify({ink: [], shapes: [], texts: []}))
    return {
      math: !!math.querySelector('.katex'),
      code: !!code.querySelector('code.hljs'),
      pdf: (await PDFLib.PDFDocument.load(bytes)).getPageCount(),
      ocr: typeof Tesseract.createWorker,
      msal: typeof msal.PublicClientApplication,
    }
  })
  assert.deepEqual(features, {math: true, code: true, pdf: 1, ocr: 'function', msal: 'function'})
})

test('inicia pelo JavaScript quando o Flutter detecta falta de suporte a Dart Wasm', {timeout: 60000}, async t => {
  const browser = await chromium.launch({executablePath: process.env.CHROMIUM_PATH})
  t.after(() => browser.close())
  const page = await browser.newPage({serviceWorkers: 'block'})
  await installedWindow(page)
  await page.addInitScript(() => {
    window._flutter = {supportsDart2Wasm: false}
  })
  await page.goto('http://127.0.0.1:8089/ReadCon/app/')
  await page.waitForFunction(() => document.querySelector('#loading')?.hidden, null, {timeout: 45000})
  const scripts = await page.evaluate(() => Array.from(document.scripts, script => script.src))
  assert.ok(scripts.some(src => /\/main\.dart\.(?:[a-f0-9]+\.)?js$/.test(src)), scripts.join('\n'))
})

test('card search only receives selections within one registered HTML view', async t => {
  const browser = await chromium.launch({executablePath: process.env.CHROMIUM_PATH})
  t.after(() => browser.close())
  const page = await browser.newPage()
  await page.setContent('<div id="code"></div><div id="formula"></div><div id="other">Private</div>')
  await page.addScriptTag({path: require.resolve('../web/card_render.js')})
  await page.evaluate(async () => {
    window.queries = []
    for (const [id, value] of [['code', 'a & b'], ['formula', 'x²']]) {
      const host = document.getElementById(id)
      window.readconWatchCardSelection(host, text => window.queries.push(text))
      await window.readconRender(host, value, id === 'formula', 18)
    }
  })
  for (const [id, expected] of [['code', 'a & b'], ['formula', 'x²']]) {
    await page.locator('#' + id).evaluate(host => {
      const range = document.createRange()
      range.selectNodeContents(host)
      const selection = window.getSelection()
      selection.removeAllRanges()
      selection.addRange(range)
    })
    await page.waitForFunction(value => window.queries.at(-1) === value, expected, {timeout: 3000})
  }
  await page.evaluate(() => {
    const selection = window.getSelection()
    selection.setBaseAndExtent(document.querySelector('#formula').firstChild, 0,
      document.querySelector('#other').firstChild, 7)
  })
  await page.waitForFunction(() => window.queries.at(-1) === '', null, {timeout: 3000})
  assert.ok((await page.evaluate(() => window.queries)).every(q => !q.includes('Private')))
})
