const assert = require('node:assert/strict')
const { test } = require('node:test')
const { chromium } = require('playwright')
const { join } = require('node:path')

const base = 'https://danihmorais.github.io/ReadCon/'
const pages = ['', 'termos-de-servico.html', 'politica-de-privacidade.html', 'relatar.html']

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
    if (url.endsWith('/ratings')) return route.fulfill({ json: { count: 0, average: null }, headers: { 'Access-Control-Allow-Origin': '*' } })
    if (url === 'https://readcon-feedback.daniel-assis-morais.workers.dev/feedback') {
      return route.fulfill({ status: 201, json: { success: true }, headers: { 'Access-Control-Allow-Origin': '*' } })
    }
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
    const controls = page.locator('a[href], summary, input[value="1"], #report :is(select, textarea, input, button:not([hidden]))')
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
  await page.goto(base + 'relatar.html')
  assert.equal(await page.locator('link[rel=stylesheet], script[src]').count(), 0)
  assert.equal(await page.locator('.brand img').evaluate(img => img.naturalWidth), 96)
  assert.equal(await page.locator('link[rel=icon]').getAttribute('href'), './assets/readcon-96.webp')
  const policy = await page.locator('meta[http-equiv="Content-Security-Policy"]').getAttribute('content')
  const endpoint = await page.locator('#report').getAttribute('action')
  assert.equal(policy.match(/connect-src ([^;]+)/)[1], endpoint)
  await page.fill('#description', 'Teste de envio com CSP')
  await page.click('#report [type=submit]')
  await page.getByText('Relato enviado.', { exact: false }).waitFor({ timeout: 3000 })
  await page.setViewportSize({ width: 412, height: 850 })
  await page.goto(base)
  assert.equal(await page.getByText('Notebooks — em breve', { exact: true }).isVisible(), true)
  const data = JSON.parse(await page.locator('script[type="application/ld+json"]').textContent())
  assert.equal(data['@type'], 'WebApplication')
  assert.equal(data.url, base + 'app/')
  assert.equal(data.mainEntityOfPage, base)
  assert.equal(data.offers.price, '0')
  assert.equal(data.offers.priceCurrency, 'BRL')
  assert.equal(await page.getByRole('region').count(), 3)
  const session = await page.context().newCDPSession(page)
  const { nodes } = await session.send('Accessibility.getFullAXTree')
  const disclosures = nodes.filter(node => node.properties?.some(prop => prop.name === 'expanded'))
  assert.deepEqual(disclosures.map(node => node.name.value).sort(), (await page.locator('summary').allTextContents()).sort())
  await session.detach()
  assert.equal(await page.locator('a[href="./app/"]').count(), 2)
  assert.equal(await page.locator('.pages path').count(), 40)
  assert.match(await page.locator('.art img').evaluate(img => img.currentSrc), /readcon-576\.avif$/)
  assert.ok(await page.locator('.art img').evaluate(img => img.naturalWidth > 0 && img.src.endsWith('readcon-576.webp')))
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
  assert.ok(await page.frameLocator('iframe').locator('html').evaluate(el => el.inert && el.hidden))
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

test('A nota persiste, atualiza os dados estruturados e pode ser removida', async t => {
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH })
  t.after(() => browser.close())
  const page = await browser.newPage({ viewport: { width: 360, height: 750 } })
  page.setDefaultTimeout(4000)
  const votes = new Map()
  const headers = { 'Access-Control-Allow-Origin': '*' }
  await page.route('**/*', route => {
    const request = route.request()
    const url = request.url()
    if (url.startsWith(base)) return route.fulfill({ path: join('build/site', url.slice(base.length) || 'index.html') })
    if (!url.endsWith('/ratings')) return route.abort()
    if (request.method() === 'POST') {
      const { token, stars } = request.postDataJSON()
      if (stars === null) votes.delete(token)
      else votes.set(token, stars)
    }
    return route.fulfill({ headers, json: { count: votes.size, average: [...votes.values()][0] ?? null } })
  })
  const rating = async () => JSON.parse(await page.locator('script[type="application/ld+json"]').textContent()).aggregateRating
  await page.goto(base)
  await page.getByText('Ainda não há avaliações.').waitFor()
  assert.equal(await rating(), undefined)
  for (const stars of [4, 2]) {
    await page.getByRole('radio', { name: stars + ' estrelas' }).check()
    await page.locator('#vote').click()
    await page.getByText(stars + ',0 de 5 · 1 avaliação').waitFor()
    assert.deepEqual(await rating(), { '@type': 'AggregateRating', ratingCount: 1, ratingValue: stars })
    await page.reload()
    await page.locator('input:checked').waitFor()
    assert.equal(await page.locator('input:checked').inputValue(), String(stars))
  }
  await page.locator('#remove').click()
  await page.getByText('Nota excluída.').waitFor()
  assert.equal(await rating(), undefined)
  assert.equal(votes.size, 0)
})

test('A consulta não atrasa a página e uma falha permite nova tentativa sem inventar média', async t => {
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH })
  t.after(() => browser.close())
  const page = await browser.newPage()
  page.setDefaultTimeout(5000)
  let reads = 0
  let failedToken
  let releaseImage
  const imageReady = new Promise(resolve => { releaseImage = resolve })
  await page.route('**/*', async route => {
    const request = route.request()
    const url = request.url()
    if (url.startsWith(base)) {
      if (url.endsWith('.avif')) await imageReady
      return route.fulfill({ path: join('build/site', url.slice(base.length) || 'index.html') })
    }
    if (!url.endsWith('/ratings')) return route.abort()
    const headers = { 'Access-Control-Allow-Origin': '*' }
    if (request.method() === 'POST') {
      failedToken = request.postDataJSON().token
      return route.fulfill({ headers, status: 429, json: {} })
    }
    reads++
    return route.fulfill({ headers, json: { count: 2, average: reads === 1 ? 6 : 4.5 } })
  })
  await page.goto(base, { waitUntil: 'domcontentloaded' })
  assert.equal(reads, 0)
  releaseImage()
  await page.getByText('Avaliações indisponíveis no momento.').waitFor()
  const schema = page.locator('script[type="application/ld+json"]')
  assert.equal(JSON.parse(await schema.textContent()).aggregateRating, undefined)
  await page.locator('#retry').click()
  await page.getByText('4,5 de 5 · 2 avaliações').waitFor()
  assert.deepEqual(JSON.parse(await schema.textContent()).aggregateRating,
    { '@type': 'AggregateRating', ratingValue: 4.5, ratingCount: 2 })
  await page.getByRole('radio', { name: '1 estrela' }).press('Space')
  await page.keyboard.press('ArrowRight')
  assert.equal(await page.locator('.stars .selected').count(), 2)
  await page.locator('#vote').click()
  await page.getByText(/Muitos envios/).waitFor()
  assert.match(failedToken, /^[a-f0-9]{64}$/)
  await page.reload()
  await page.getByText('4,5 de 5 · 2 avaliações').waitFor()
  assert.equal(await page.locator('#remove').isVisible(), false)
  assert.equal(await page.locator('input:checked').count(), 0)
})

test('Uma leitura lenta não sobrescreve a nota enviada e a média muda nas outras abas', async t => {
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH })
  t.after(() => browser.close())
  const context = await browser.newContext()
  const page = await context.newPage()
  const other = await context.newPage()
  context.setDefaultTimeout(5000)
  let score = null
  let releaseRead
  const pending = new Promise(resolve => { releaseRead = resolve })
  await context.route('**/*', async route => {
    const request = route.request()
    const url = request.url()
    if (url.startsWith(base)) return route.fulfill({ path: join('build/site', url.slice(base.length) || 'index.html') })
    if (!url.endsWith('/ratings')) return route.abort()
    if (request.method() === 'POST') score = request.postDataJSON().stars
    const json = { count: score ? 1 : 0, average: score }
    if (request.method() === 'GET' && request.frame().page() === page && !score) await pending
    return route.fulfill({ headers: { 'Access-Control-Allow-Origin': '*' }, json })
  })
  await other.goto(base)
  await other.getByText('Ainda não há avaliações.').waitFor()
  await page.goto(base)
  await page.getByRole('radio', { name: '5 estrelas' }).check()
  await page.locator('#vote').click()
  await page.getByText('Nota salva. Obrigado por avaliar!').waitFor()
  releaseRead()
  await other.getByText('5,0 de 5 · 1 avaliação').waitFor()
  assert.equal(await other.locator('input:checked').inputValue(), '5')
  assert.equal(await page.locator('#average').textContent(), '5,0 de 5 · 1 avaliação')
})

test('Os dois sitemaps contêm exatamente as páginas canônicas do site', () => {
  const read = file => require('node:fs').readFileSync(join('build/site', file), 'utf8')
  const expected = pages.map(path => base + path).sort()
  const xml = read('sitemap.xml')
  assert.match(xml, /<urlset xmlns="http:\/\/www.sitemaps.org\/schemas\/sitemap\/0.9">/)
  assert.deepEqual([...xml.matchAll(/<loc>([^<]+)<\/loc>/g)].map(m => m[1]).sort(), expected)
  assert.deepEqual(read('sitemap.txt').trim().split('\n').sort(), expected)
})
