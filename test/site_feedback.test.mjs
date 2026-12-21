import test from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'

const read = path => readFileSync(new URL('../' + path, import.meta.url), 'utf8')

test('os links de relato levam ao formulário do site', () => {
  for (const page of ['index', 'termos-de-servico', 'politica-de-privacidade']) {
    assert.match(read('docs/' + page + '.html'), /href="\.\/relatar\.html">Relatar problema/)
  }
  assert.ok(read('README.md').includes('[Relatar um problema](https://danihmorais.github.io/ReadCon/relatar.html)'))
})

test('o formulário corresponde ao contrato do serviço de feedback', () => {
  const html = read('docs/relatar.html')
  const worker = read('cloudflare/feedback-worker/src/index.js')
  const config = read('cloudflare/feedback-worker/wrangler.toml')
  const name = config.match(/^name = "([^"]+)"/m)[1]
  assert.ok(html.includes('action="https://' + name + '.daniel-assis-morais.workers.dev/feedback"'))
  assert.ok(html.includes('multipart/form-data'))
  for (const field of ['category', 'description', 'attachment']) {
    assert.ok(html.includes('name="' + field + '"'))
    assert.ok(worker.includes('form.get("' + field + '")'))
  }
  for (const category of ['bug', 'feature', 'other']) {
    assert.ok(html.includes('value="' + category + '"'))
    assert.ok(worker.includes(category + ': "'))
  }
  assert.match(html, /público no GitHub[\s\S]*Enviar relato/)
})
