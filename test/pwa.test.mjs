import test from 'node:test'
import assert from 'node:assert/strict'
import {readFile} from 'node:fs/promises'
import {runInNewContext} from 'node:vm'

const source = await readFile(new URL('../web/readcon_pwa.js', import.meta.url),'utf8')
function browser(userAgent, maxTouchPoints = 0, standalone = false) {
  const window = new EventTarget()
  window.location = {replace: url => {window.destination = url}}
  const document = {baseURI:'https://reader.test/app/'}
  const navigator = {userAgent, maxTouchPoints, standalone}
  runInNewContext(source, {window, document, URL, navigator, matchMedia: () => ({matches:false})})
  return window
}
test('recognizes iOS Chrome, iPad desktop UA, Safari and standalone', () => {
  assert.equal(browser('iPhone CriOS/155.0 Safari').readConInstallMode(), 'chrome-ios')
  assert.equal(browser('Macintosh CriOS/151.0 Safari', 5).readConInstallMode(), 'chrome-ios')
  assert.equal(browser('Macintosh Safari', 5).readConInstallMode(), 'ios')
  assert.equal(browser('iPhone CriOS/155.0 Safari', 5, true).readConInstallMode(), 'installed')
  assert.equal(browser('Android Chrome').readConInstallMode(), 'android')
})
test('defers native prompt until user request and consumes it only once', async () => {
  const w = browser('Android')
  let calls = 0
  const e = Object.assign(new Event('beforeinstallprompt', {cancelable:true}), {
    prompt:async()=>{calls++}, userChoice:Promise.resolve({outcome:'accepted'})
  })
  w.dispatchEvent(e)
  assert.ok(e.defaultPrevented)
  assert.equal(w.readConInstallMode(),'prompt')
  assert.equal(calls, 0)
  assert.ok(await w.readConInstall())
  assert.equal(await w.readConInstall(), false)
  assert.equal(calls, 1)
  assert.equal(w.destination, undefined)
  w.dispatchEvent(new Event('appinstalled'))
  assert.equal(w.destination, 'https://reader.test/app/installed.html')
  assert.equal(w.readConInstallMode(),'installed')
})
test('worker progress counts saved files, defers activation until requested', async () => {
  const handlers = {}
  const messages = []
  let activated = false
  let writes = 0
  const self = {
    registration:{scope:'https://test.invalid/app/'},
    location:{origin:'https://test.invalid'},
    clients:{matchAll:async()=>[{postMessage:m=>messages.push(m)}]},
    addEventListener:(name,fn)=>handlers[name]=fn,
    skipWaiting:async()=>{activated=true}
  }
  const caches = {open:async()=>({
    addAll:async requests=>{
      assert.ok(requests.some(req=>req.url.endsWith('/flutter_bootstrap.js')))
      assert.ok(requests.every(req=>req.cache === 'no-cache'))
    },
    put:async()=>{writes++}
  })}
  const fetch = async()=>({ok:true,json:async()=>({entries:[{url:'a'},{url:'b'},{url:'flutter_bootstrap.js'}]})})
  runInNewContext(await readFile(new URL('../web/sw.js',import.meta.url),'utf8'),{self,caches,fetch,URL,Request})
  let work
  handlers.install({waitUntil:p=>work=p})
  await work
  assert.equal(writes,2)
  assert.deepEqual(messages.map(m=>m.completed),[0,1,2])
  assert.equal(messages.at(-1).total,2)
  assert.equal(activated,false)
  handlers.message({data:{type:'SKIP_WAITING'},waitUntil:p=>work=p})
  await work
  assert.equal(activated,true)
})

test('a new deployment or HTTP failure cannot replace the installed shell', async () => {
  const scope = 'https://test.invalid/app/'
  const handlers = {}
  const self = {
    registration: {scope}, location: {origin: new URL(scope).origin},
    addEventListener: (name, fn) => handlers[name] = fn,
  }
  const installed = new Response('installed')
  let status = 503
  const caches = {open: async () => ({
    match: async key => key === './index.html' ? installed.clone() : undefined,
    put: async () => assert.fail('overwrote installed shell'),
  })}
  const fetch = async () => new Response('different release', {status})
  runInNewContext(await readFile(new URL('../web/sw.js', import.meta.url), 'utf8'),
    {self, caches, fetch, URL, Response})
  for (status of [503, 200]) {
    for (const path of ['', 'index.html', '?from=install']) {
      let result
      handlers.fetch({request: {url: scope + path, method: 'GET', mode: 'navigate'},
        respondWith: promise => result = promise})
      assert.equal(await (await result).text(), 'installed')
    }
  }
})

test('study notification focuses the reader, skipping sign-in callbacks and nested apps', async () => {
  const scope = 'https://test.invalid/app/'
  const handlers = {}
  const opened = []
  const tabs = ['drive-callback.html?code=a', 'onedrive-callback.html', 'preview/', 'index.html?x=1']
    .map(path => ({url: scope + path, focus: () => opened.push(path)}))
  const self = {
    registration: {scope}, location: {origin: new URL(scope).origin},
    addEventListener: (name, fn) => handlers[name] = fn,
    clients: {matchAll: async () => tabs, openWindow: url => opened.push(url)},
  }
  runInNewContext(await readFile(new URL('../web/sw.js', import.meta.url), 'utf8'), {self, URL})
  async function click() {
    let result
    handlers.notificationclick({
      notification: {tag: 'readcon-study', close() {}},
      waitUntil: promise => result = promise,
    })
    await result
  }
  await click()
  tabs.pop()
  await click()
  assert.deepEqual(opened, ['index.html?x=1', scope])
})

test('offline install reuses hashed Flutter assets and retries a cached HTTP error', async () => {
  const scope = 'https://test.invalid/app/'
  const handlers = {}
  const self = {
    registration: {scope}, location: {origin: new URL(scope).origin},
    clients: {matchAll: async () => []},
    addEventListener: (name, fn) => handlers[name] = fn,
  }
  const entries = ['assets/fonts/app.123456ab.ttf', 'assets/engine.abcdef12.wasm',
    'main.dart.87654321.js', 'canvaskit/canvaskit.wasm', 'assets/unversioned.js']
  const saved = []
  const requests = new Map()
  const caches = {open: async () => ({
    addAll: async () => {}, put: async url => saved.push(url.href.slice(scope.length)),
  })}
  const fetch = async (url, options) => {
    if (url === './precache_manifest.json') {
      return {ok: true, json: async () => entries.map(url => ({url}))}
    }
    const path = url.href.slice(scope.length)
    requests.set(path, [...(requests.get(path) || []), options.cache])
    return {ok: path !== entries[2] || options.cache !== 'force-cache'}
  }
  runInNewContext(await readFile(new URL('../web/sw.js', import.meta.url), 'utf8'),
    {self, caches, fetch, URL, Request})
  let result
  handlers.install({waitUntil: promise => result = promise})
  await result
  assert.deepEqual(saved.sort(), [...entries].sort())
  assert.deepEqual(entries.map(path => requests.get(path)), [
    ['force-cache'], ['force-cache'], ['force-cache', 'no-cache'], ['no-cache'], ['no-cache'],
  ])
})

test('dismissal and an existing app window keep the editor open', async () => {
  const w = browser('Android')
  w.dispatchEvent(Object.assign(new Event('beforeinstallprompt'), {
    prompt:async()=>{}, userChoice:Promise.resolve({outcome:'dismissed'})
  }))
  assert.equal(await w.readConInstall(), false)
  assert.equal(w.destination, undefined)
  const app = browser('iPhone', 1, true)
  app.dispatchEvent(new Event('appinstalled'))
  assert.equal(app.destination, undefined)
  const manual = browser('iPhone')
  manual.readConFinishInstall()
  assert.equal(manual.destination, 'https://reader.test/app/installed.html')
})
