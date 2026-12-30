import {test} from 'node:test'
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {runInNewContext} from 'node:vm'

const bootstrap = readFileSync('web/messages.js', 'utf8') + ';' +
  readFileSync('web/app_lock.js', 'utf8') + ';' + readFileSync('web/flutter_bootstrap.js', 'utf8')
  .replace('{{flutter_js}}', '')
  .replace('{{flutter_build_config}}', '')

for (const withLock of [true, false]) {
  test('Flutter seleciona Wasm ou JS ' + (withLock ? 'com' : 'sem') + ' Web Locks', () => {
    const calls = []
    const locks = withLock ? {request: (_, run) => run()} : undefined
    runInNewContext(bootstrap, {
      window: {},
      navigator: {locks},
      localStorage: {getItem: () => null}, addEventListener() {},
      document: {addEventListener() {}, querySelector: () => ({})},
      setTimeout, clearTimeout,
      _flutter: {loader: {load: options => calls.push(options)}},
    })
    assert.deepEqual(structuredClone(calls), [{
      config: {wasmAllowList: {blink: true, webkit: true, gecko: true, unknown: false}},
    }])
  })
}
