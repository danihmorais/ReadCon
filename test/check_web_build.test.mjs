import {test} from 'node:test'
import assert from 'node:assert/strict'
import {mkdtempSync, rmSync, writeFileSync} from 'node:fs'
import {tmpdir} from 'node:os'
import {join} from 'node:path'
import {spawnSync} from 'node:child_process'

function check(t, files) {
  const root = mkdtempSync(join(tmpdir(), 'readcon-web-'))
  t.after(() => rmSync(root, {recursive: true, force: true}))
  for (const [name, data] of Object.entries(files)) writeFileSync(join(root, name), data)
  return spawnSync(process.execPath, ['tool/check_web_build.mjs', root], {encoding: 'utf8'})
}

const hashed = {'main.dart.abc1.wasm': 'w', 'main.dart.bcd2.mjs': 'm', 'main.dart.cde3.js': 'j'}

test('aceita entradas com e sem hash', t => {
  assert.equal(check(t, hashed).status, 0)
  assert.equal(check(t, {'main.dart.wasm': 'w', 'main.dart.mjs': 'm', 'main.dart.js': 'j'}).status, 0)
})

for (const name of Object.keys(hashed)) {
  test('rejeita entrada vazia ou ausente mesmo com mapa e arquivo parcial: ' + name, t => {
    const files = {...hashed, [name]: '', [name + '.map']: 'map', 'main.dart.part.js': 'part'}
    const empty = check(t, files)
    assert.equal(empty.status, 1)
    assert.ok(empty.stderr.includes('main.dart.[hash.]' + name.split('.').pop()))
    delete files[name]
    assert.equal(check(t, files).status, 1)
  })
}
