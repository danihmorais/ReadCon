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
    await runInNewContext(source('web/drive-callback.js'), {
      document, localStorage:{getItem:()=>language}, URLSearchParams,
      location:{search:'',pathname:'/'}, history:{replaceState(){}}
    })
    assert.equal(document.documentElement.lang, language === 'en' ? 'en' : 'pt-BR')
    assert.match(message.textContent, language === 'en' ? /^Return/ : /^Volte/)
  }
})
