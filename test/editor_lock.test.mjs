import assert from 'node:assert/strict'
import { readFile } from 'node:fs/promises'
import { createRequire } from 'node:module'
import test from 'node:test'

const { chromium } = createRequire(import.meta.url)('playwright')
const script = file => readFile(new URL('../web/' + file, import.meta.url), 'utf8')
const bootstrap = (await script('messages.js')) + ';' + (await script('app_lock.js')) +
  ';' + (await script('flutter_bootstrap.js'))
  .replace('{{flutter_js}}', 'const _flutter = {loader:{load(){window.started=true}}}')
  .replace('{{flutter_build_config}}', '')

test('second editor waits for the first tab to close', async () => {
  const browser = await chromium.launch({executablePath: process.env.CHROMIUM_PATH})
  try {
    const ctx = await browser.newContext()
    await ctx.route('https://reader.test/**', route => route.fulfill({
      contentType: 'text/html; charset=utf-8',
      body: '<div id="loading-content"><span></span></div><script>'+bootstrap+'</script>'
    }))
    const first = await ctx.newPage()
    await first.goto('https://reader.test/')
    await first.waitForFunction(() => window.started)
    const second = await ctx.newPage()
    await second.goto('https://reader.test/')
    await second.waitForFunction(async () => (await navigator.locks.query()).pending.length === 1)
    assert.equal(await second.evaluate(() => !!window.started), false)
    await first.close()
    await second.waitForFunction(() => window.started)
  } finally {
    await browser.close()
  }
})

test('install frees the editor even when closing the browser tab is blocked', async () => {
  const browser = await chromium.launch({executablePath: process.env.CHROMIUM_PATH})
  try {
    const ctx = await browser.newContext()
    const installed = await readFile(new URL('../web/installed.html', import.meta.url), 'utf8')
    const bridge = await readFile(new URL('../web/readcon_pwa.js', import.meta.url), 'utf8')
    await ctx.route('https://reader.test/**', route => {
      const path = new URL(route.request().url()).pathname
      if (path === '/app/installed.html') return route.fulfill({contentType:'text/html; charset=utf-8', body:installed})
      if (path !== '/app/') return route.abort()
      return route.fulfill({contentType:'text/html; charset=utf-8',
        body:'<div id="loading-content"><span></span></div><script>'+bootstrap+'</script>'})
    })
    const first = await ctx.newPage()
    await first.addInitScript(() => { window.close = () => { window.closeAttempted = true } })
    await first.goto('https://reader.test/app/')
    await first.waitForFunction(() => window.started)
    await first.addScriptTag({content:bridge})
    const app = await ctx.newPage()
    await app.goto('https://reader.test/app/')
    await app.waitForFunction(async () => (await navigator.locks.query()).pending.length === 1)
    await first.evaluate(() => window.dispatchEvent(new Event('appinstalled')))
    await first.waitForURL('**/installed.html')
    await app.waitForFunction(() => window.started)
    await first.waitForFunction(() => window.closeAttempted, null, {timeout:10000})
    assert.match(await first.locator('#status').innerText(), /manualmente/)
  } finally {
    await browser.close()
  }
})

test('app lock guards startup, device verification, password changes and removal', async () => {
  const browser = await chromium.launch({executablePath: process.env.CHROMIUM_PATH})
  try {
    const page = await browser.newPage()
    page.setDefaultTimeout(8000)
    await page.route('https://reader.test/**', route => route.fulfill({
      contentType: 'text/html; charset=utf-8',
      body: '<div id="loading-content"><span></span></div><script>' + bootstrap + '</script>'
    }))
    await page.addInitScript(() => {
      Object.defineProperty(window, 'PublicKeyCredential', {
        configurable: true,
        value: {isUserVerifyingPlatformAuthenticatorAvailable: async () => true}
      })
      const respond = ({publicKey}) => {
        const policy = publicKey.authenticatorSelection?.userVerification ?? publicKey.userVerification
        if (policy !== 'required' || !publicKey.extensions.prf.eval.first) throw Error()
        return {
          rawId: new Uint8Array([7]).buffer,
          getClientExtensionResults: () => ({
            prf: {enabled: true, results: {first: new Uint8Array(32).fill(window.wrong ? 2 : 1).buffer}}
          })
        }
      }
      Object.defineProperty(navigator, 'credentials', {value: {create: respond, get: respond}})
    })
    await page.goto('https://reader.test/app/')
    await page.waitForFunction(() => window.started)
    const settings = () => page.evaluate(() => window.readconLock.settings())
    const click = name => page.getByRole('button', {name, exact: true}).click()
    const fields = page.locator('dialog input')
    const password = 'test-local-123'
    await settings()
    await fields.first().fill(password)
    await fields.last().fill('different')
    await click('Criar senha')
    assert.equal(await page.evaluate(() => localStorage.length), 0)
    await fields.last().fill(password)
    await click('Criar senha')
    await page.getByText('Bloquear agora').waitFor()
    await fields.first().fill(password)
    assert.equal(await page.evaluate(() =>
      window.PublicKeyCredential.isUserVerifyingPlatformAuthenticatorAvailable()), true)
    await page.getByText('Ativar biometria ou código do dispositivo', {exact: true}).click()
    await page.getByText('Desativar desbloqueio pelo dispositivo').waitFor()
    assert.ok(!(await page.evaluate(() => JSON.stringify(localStorage))).includes(password))
    await page.reload()
    await fields.first().waitFor()
    await page.keyboard.press('Escape')
    await fields.first().fill('wrong')
    await click('Desbloquear')
    await page.getByText('Senha incorreta. Tente novamente.').waitFor()
    await page.evaluate(() => { window.wrong = true })
    await click('Usar biometria ou código do dispositivo')
    await page.getByText(/Verificação cancelada/).waitFor()
    assert.equal(await page.evaluate(() => !!window.started), false)
    await page.evaluate(() => { window.wrong = false })
    await click('Usar biometria ou código do dispositivo')
    await page.waitForFunction(() => window.started)
    await settings()
    await click('Alterar senha')
    await fields.first().fill(password)
    await fields.nth(1).fill('replacement')
    await fields.last().fill('replacement')
    await click('Alterar senha')
    await click('Bloquear agora')
    await fields.first().fill('replacement')
    await click('Desbloquear')
    await fields.first().waitFor({state: 'detached'})
    await settings()
    await fields.first().fill('replacement')
    await click('Remover bloqueio')
    await fields.first().waitFor({state: 'detached'})
    await page.reload()
    await page.waitForFunction(() => window.started)
    assert.equal(await fields.count(), 0)
  } finally {
    await browser.close()
  }
})
