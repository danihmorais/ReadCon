import assert from 'node:assert/strict'
import { readFile } from 'node:fs/promises'
import { createRequire } from 'node:module'
import test from 'node:test'

const { chromium } = createRequire(import.meta.url)('playwright')
const bootstrap = (await readFile(new URL('../web/messages.js', import.meta.url), 'utf8')) + (await readFile(new URL('../web/flutter_bootstrap.js', import.meta.url), 'utf8'))
  .replace('{{flutter_js}}', 'const _flutter = {loader:{load(){window.started=true}}}')
  .replace('{{flutter_build_config}}', '')

test('second editor waits for the first tab to close', async () => {
  const browser = await chromium.launch({executablePath: process.env.CHROMIUM_PATH})
  try {
    const ctx = await browser.newContext()
    await ctx.route('https://reader.test/**', route => route.fulfill({
      contentType: 'text/html',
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
      if (path === '/app/installed.html') return route.fulfill({contentType:'text/html', body:installed})
      if (path !== '/app/') return route.abort()
      return route.fulfill({contentType:'text/html',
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
