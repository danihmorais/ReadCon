import test from 'node:test'
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {runInNewContext} from 'node:vm'

const source = file => readFileSync(new URL('../web/' + file, import.meta.url), 'utf8')
function setup() {
  const requests = []
  const window = {
    document: {
      createElement: tag => ({tag, style: {}, remove() {}}),
      head: {append: element => requests.push(element)},
    },
  }
  window.window = window
  runInNewContext(source('messages.js'), window)
  runInNewContext(source('feature_assets.js'), window)
  runInNewContext(source('card_render.js'), window)
  return {window, requests, assets: window.readConAssets}
}

test('initial page has ordered, nonblocking scripts and no feature downloads', () => {
  const html = source('index.html')
  assert.doesNotMatch(html, /card-assets|tesseract|msal-browser|accounts.google.com|rel="stylesheet"/)
  for (const [tag] of html.matchAll(/<script [^>]*src=[^>]*>/g)) assert.match(tag, / defer/)
  assert.ok(html.indexOf('feature_assets.js') < html.indexOf('card_render.js'))
  assert.ok(html.indexOf('readcon_pwa.js') < html.indexOf('flutter_bootstrap.js'))
  assert.equal(setup().requests.length, 0)
})

test('simultaneous calls share downloads and a failed asset can retry', async () => {
  const {requests, assets} = setup()
  for (const feature of ['ocr', 'pdf', 'microsoft', 'google']) {
    const first = assets[feature]()
    assert.equal(first, assets[feature]())
    requests.at(-1).onerror()
    await assert.rejects(first, /Falha/)
    const retry = assets[feature]()
    requests.at(-1).onload()
    await retry
    assert.equal(assets[feature](), retry)
  }
  assert.equal(requests.length, 8)
})

test('late math cannot overwrite a newer code block on the same host', async () => {
  const {window, requests} = setup()
  const host = {style: {}, replaceChildren(code) { this.code = code }}
  const math = window.readconRender(host, 'x', true, 18)
  assert.equal(host.textContent, 'x')
  const code = window.readconRender(host, 'return 1', false, 16)
  window.hljs = {highlightElement(el) { el.highlighted = true }}
  window.katex = {render() { assert.fail('stale render') }}
  assert.equal(requests.length, 4)
  requests.slice(2).forEach(el => el.onload())
  await code
  requests.slice(0, 2).forEach(el => el.onload())
  await math
  assert.equal(host.code.textContent, 'return 1')
  assert.equal(host.code.highlighted, true)
})

test('inline math reports intrinsic size and keeps block math in display mode', async () => {
  const {window} = setup()
  window.readConAssets = null
  const modes = []
  window.katex = {render(_,host,options) { modes.push(options.displayMode) }}
  const sample = {style:{}, getBoundingClientRect: () => ({width:12.4,height:21}), remove() {}}
  window.document.body = {append() {}}
  const host = {style:{}, cloneNode: () => sample}
  let size
  await window.readconRender(host,'x',true,18,(...args) => {size = args},'#000000')
  await window.readconRender(host,'y',true,18)
  assert.deepEqual(size,[13,21])
  assert.deepEqual(modes,[false,true])
})

test('asset failure uses the current device language and includes the path', async () => {
  const {window, requests, assets} = setup()
  window.readconDevice = {read: () => 'en'}
  const pending = assets.pdf()
  requests[0].onerror()
  await assert.rejects(pending, /Could not load card-assets\/pdf-lib\.min\.js\./)
})
