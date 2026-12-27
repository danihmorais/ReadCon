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
    'ocr_bridge.js', 'gemini.js', 'gemini_study.js', 'installed.html', 'platform.js',
    'sw.js', 'onedrive_bridge.js', 'pdf_vectors.js']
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
