import test from 'node:test'
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {runInNewContext} from 'node:vm'

const source = path => readFileSync(new URL('../' + path, import.meta.url), 'utf8')

test('both catalogs expose the same messages and placeholders', () => {
  const [pt,en] = ['pt','en'].map(locale => JSON.parse(source('lib/l10n/app_' + locale + '.arb')))
  const keys = data => Object.keys(data).filter(key => !key.startsWith('@')).sort()
  const parameters = text => [...new Set(text.match(/\{\w+\}/g))].sort()
  assert.deepEqual(keys(pt),keys(en))
  for (const key of keys(pt)) {
    assert.ok(pt[key].trim() && en[key].trim(),key)
    assert.deepEqual(parameters(pt[key]),parameters(en[key]),key)
  }
  const dart = source('lib/l10n/app_localizations.dart')
  assert.doesNotMatch(dart,/No description provided for @/)
  assert.match(dart,/ignore_for_file: type=lint/)
  for (const key of keys(pt)) assert.ok(dart.includes('String get '+key+';') || dart.includes('String '+key+'('), key)
})

test('Drive callbacks use the language selected on the device', async () => {
  for (const language of ['pt', 'en']) {
    const message = {}
    const document = {documentElement:{}, querySelector:() => message}
    await runInNewContext(source('web/messages.js') + source('web/drive-callback.js'), {
      document, localStorage:{getItem:()=>language}, URLSearchParams,
      location:{search:'',pathname:'/'}, history:{replaceState(){}}
    })
    assert.equal(document.documentElement.lang, language === 'en' ? 'en' : 'pt-BR')
    assert.match(message.textContent, language === 'en' ? /^Return/ : /^Volte/)
  }
})

test('web messages and install metadata match the Flutter catalogs', () => {
  const context = {}
  runInNewContext(source('web/messages.js'), context)
  const pt = JSON.parse(source('web/manifest.json'))
  const en = JSON.parse(source('web/manifest.en.json'))
  const files = ['google_drive_bridge.js', 'drive-callback.js', 'flutter_bootstrap.js',
    'app_lock.js', 'ocr_bridge.js', 'gemini.js', 'gemini_study.js', 'platform.js',
    'card_render.js', 'feature_assets.js', 'sw.js', 'onedrive_bridge.js', 'pdf_vectors.js']
  const calls = files.flatMap(file => [...source('web/' + file)
    .matchAll(/\b(?:t|loadingText|readconText)\('([\w]+)'\)/g)].map(m => m[1]))
  assert.ok(calls.length > 100)
  for (const [lang, manifest] of [['pt', pt], ['en', en]]) {
    const arb = JSON.parse(source('lib/l10n/app_' + lang + '.arb'))
    assert.equal(manifest.name, arb.pwaName)
    assert.equal(manifest.description, arb.pwaDescription)
    for (const key of new Set(calls)) {
      assert.ok(arb[key], key)
      assert.equal(context.readconText(key, lang), arb[key], key)
    }
  }
  for (const key of ['id', 'start_url', 'scope', 'icons', 'file_handlers']) {
    assert.deepEqual(en[key], pt[key])
  }
})

for (const lang of ['pt', 'en']) {
  const arb = JSON.parse(source('lib/l10n/app_' + lang + '.arb'))
  const localStorage = {getItem: () => lang}
  test('installation countdown works without external scripts in ' + lang, () => {
    const html = source('web/installed.html')
    const nodes = {}
    let tick, now = 0, closed = false
    const document = {documentElement:{}, querySelector: key => nodes[key] ??= {}}
    runInNewContext(html.split('<script>')[1].split('</script>')[0], {
      document, localStorage, Date:{now:()=>now}, window:{close(){closed=true}},
      setInterval(fn){tick=fn}, clearInterval(){}
    })
    assert.equal(nodes.h1.textContent, arb.bridgeInstalled)
    assert.equal(nodes['#status'].textContent, arb.bridgeCountdown.replace('%s', 5))
    now = 5000
    tick()
    assert.equal(closed, true)
    assert.equal(nodes['#status'].textContent, arb.bridgeCloseManually)
  })

  test('preview login shows validation before loading the app in ' + lang, async () => {
    const gate = {querySelector: key => gate[key] ??= {}}
    gate.form = {querySelector: gate.querySelector}
    const document = {documentElement:{}, querySelector: () => gate}
    const html = source('cloudflare/app-teste/login.html')
    runInNewContext(html.split('<script>')[1].split('</script>')[0], {
      document, localStorage, window:{}, URL,
      location:{href:'https://example.org/ReadCon/app-teste/?rcRefresh=1'}
    })
    assert.equal(gate['#refresh-preview'].textContent, arb.bridgePreviewRefresh)
    assert.equal(gate.output.textContent, arb.bridgePreviewRefreshed)
    assert.equal(gate.p.textContent, arb.bridgePreviewWarning)
    assert.equal(gate.label.textContent, arb.bridgePreviewPassword)
    gate.input.value = 'too short'
    await gate.form.onsubmit({preventDefault(){}})
    assert.equal(gate.output.textContent, arb.bridgePreviewPasswordFormat)
  })
}

for (const lang of ['pt', 'en']) {
  test('PDF geometry rejects unusable pages in ' + lang, async () => {
    const arb = JSON.parse(source('lib/l10n/app_' + lang + '.arb'))
    const media = {x: 0, y: 0, width: 600, height: 800}
    let crop = media
    let angle = -90
    const page = {
      getCropBox: () => crop,
      getMediaBox: () => media,
      getRotation: () => ({angle})
    }
    const context = {
      localStorage: {getItem: () => lang},
      PDFLib: {PDFDocument: {load: async () => ({getPage: () => page})}}
    }
    runInNewContext(source('web/messages.js') + '\n' + source('web/pdf_vectors.js'), context)
    const geometry = () => context.readconPdfGeometry([], 0)
    assert.deepEqual(Array.from(await geometry()), [0, 0, 600, 800, -90])
    angle = 45
    await assert.rejects(geometry, {message: arb.bridgeInvalidPdfPage})
    angle = 0
    for (crop of [{...media, x: 700}, {...media, width: NaN}, {...media, height: 0}]) {
      await assert.rejects(geometry, {message: arb.bridgeInvalidPdfPage})
    }
  })
}
