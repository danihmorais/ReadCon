const assert = require('node:assert/strict')
const { test } = require('node:test')
const { chromium } = require('playwright')
const { join } = require('node:path')

const base = 'https://danihmorais.github.io/ReadCon/'
const pages = ['', 'termos-de-servico.html', 'politica-de-privacidade.html']

test('Site publicado, navegação, acessibilidade e política de segurança', async t => {
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH })
  t.after(() => browser.close())
  const page = await browser.newPage({ reducedMotion: 'reduce', deviceScaleFactor: 1.75 })
  const errors = []
  page.on('pageerror', error => errors.push(error.message))
  page.on('console', message => {
    if (message.type() === 'error') errors.push(message.text())
  })
  await page.route('**/*', route => {
    const url = route.request().url()
    if (!url.startsWith(base)) return route.abort()
    const path = url.slice(base.length) || 'index.html'
    if (path === 'frame-test') return route.fulfill({ contentType: 'text/html', body: '<iframe src="./"></iframe>' })
    return route.fulfill({ path: join('build/site', path) })
  })
  for (const path of pages) {
    await page.goto(base + path)
    assert.equal(await page.locator('link[rel=canonical]').getAttribute('href'), base + path)
    assert.equal(await page.locator('main h1').count(), 1)
    const policy = await page.locator('meta[http-equiv="Content-Security-Policy"]').getAttribute('content')
    assert.match(policy, /default-src 'none'/)
    assert.match(policy, /require-trusted-types-for 'script'/)
    assert.doesNotMatch(policy, /unsafe-inline|unsafe-eval/)
    const controls = page.locator('a[href], summary')
    for (const control of await controls.all()) {
      await page.keyboard.press('Tab')
      assert.ok(await control.evaluate(el => el === document.activeElement && el.matches(':focus-visible')), await control.textContent())
    }
    for (let i = 1; i < await controls.count(); i++) await page.keyboard.press('Shift+Tab')
    assert.equal(await page.locator('.skip:focus').count(), 1)
    await page.keyboard.press('Enter')
    assert.equal(await page.locator('main:focus').count(), 1)
    for (const width of [320, 412, 800, 801, 1440]) {
      await page.setViewportSize({ width, height: 850 })
      assert.ok(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth), path + width)
    }
    assert.ok(await page.locator('.brand img').evaluate(img => img.naturalWidth > 0))
  }
  await page.setViewportSize({ width: 412, height: 850 })
  await page.goto(base)
  const data = JSON.parse(await page.locator('script[type="application/ld+json"]').textContent())
  assert.equal(data['@type'], 'WebApplication')
  assert.equal(data.url, base + 'app/')
  assert.equal(data.mainEntityOfPage, base)
  assert.equal(data.offers.price, '0')
  assert.equal(data.offers.priceCurrency, 'BRL')
  assert.equal(await page.getByRole('region').count(), 2)
  const session = await page.context().newCDPSession(page)
  const { nodes } = await session.send('Accessibility.getFullAXTree')
  const disclosures = nodes.filter(node => node.properties?.some(prop => prop.name === 'expanded'))
  assert.deepEqual(disclosures.map(node => node.name.value).sort(), (await page.locator('summary').allTextContents()).sort())
  await session.detach()
  assert.equal(await page.locator('a[href="./app/"]').count(), 2)
  assert.equal(await page.locator('.pages path').count(), 40)
  assert.match(await page.locator('.art img').evaluate(img => img.currentSrc), /readcon-576\.webp$/)
  assert.equal(await page.locator('.art').evaluate(el => getComputedStyle(el).animationName), 'none')
  for (const id of ['recursos', 'instalar']) {
    await page.locator('nav a[href="#' + id + '"]').press('Enter')
    assert.equal(await page.locator('#' + id + ':focus').count(), 1)
    for (const summary of await page.locator('#' + id + ' summary').all()) {
      const open = () => summary.evaluate(el => el.parentElement.open)
      const before = await open()
      await summary.press('Space')
      assert.equal(await open(), !before)
      await summary.press('Enter')
      assert.equal(await open(), before)
    }
  }
  await page.emulateMedia({ reducedMotion: 'no-preference' })
  await page.setViewportSize({ width: 1280, height: 850 })
  await page.goto(base + 'index.html')
  await page.locator('.hero').hover({ position: { x: 400, y: 200 } })
  assert.equal(await page.locator('.art').evaluate(el => getComputedStyle(el).animationName), 'arrive')
  const supportsHover = await page.evaluate(() => matchMedia('(hover: hover)').matches)
  const tilted = await page.locator('.art').evaluate(el => Boolean(el.style.getPropertyValue('--x')))
  assert.equal(tilted, supportsHover)
  await page.goto(base + 'frame-test')
  assert.ok(await page.frameLocator('iframe').locator('html').evaluate(el => el.inert))
  assert.deepEqual(errors, [])
  await page.goto(base)
  assert.ok(await page.evaluate(() => {
    try {
      document.createElement('div').innerHTML = '<b>ReadCon</b>'
      return false
    } catch (error) {
      return error instanceof TypeError
    }
  }))
})
