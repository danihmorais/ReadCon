import test from 'node:test'
import assert from 'node:assert/strict'
import {readFile} from 'node:fs/promises'
import {runInNewContext} from 'node:vm'

test('limpeza afeta somente respostas do ReadCon nesta origem e caminho',async()=>{
 const root='https://example.test/ReadCon/app/'
 const entries=new Map([[root+'main.dart.js','teste'],['https://example.test/outro/app.js','outro']])
 const cache={
   keys:async()=>Array.from(entries.keys(),url=>({url})),
   match:async req=>new Response(entries.get(req.url)),
   delete:async req=>entries.delete(req.url)
 }
 const window={}
 const caches={keys:async()=>['readcon-pwa-test','unrelated'],open:async name=>{assert.equal(name,'readcon-pwa-test');return cache}}
 runInNewContext(await readFile(new URL('../web/card_render.js',import.meta.url),'utf8'),{window,caches,URL,document:{baseURI:root}})
 assert.equal(await window.readconCache(false),5)
 assert.equal(entries.size,2)
 assert.equal(await window.readconCache(true),0)
 assert.deepEqual([...entries.values()],['outro'])
})

test('função JavaScript curta não é classificada como seletor CSS',async()=>{
 const createElement=()=>({style:{}})
 const host={style:{},replaceChildren(code){this.code=code}}
 const hljs={highlightElement(code){assert.equal(code.className,'language-javascript')}}
 const window={hljs}
 runInNewContext(await readFile(new URL('../web/card_render.js',import.meta.url),'utf8'),{window,hljs,document:{createElement}})
 const source='function sum(a, b) { return a + b; }'
 window.readconRender(host,source,false,18)
 assert.equal(host.code.textContent,source)
})

test('cache cleanup preserves nested installations under the same path', async () => {
  const root = 'https://example.test/ReadCon/app/'
  const window = {}
  const own = 'readcon-pwa-' + encodeURIComponent(root) + ':build'
  const nested = 'readcon-pwa-' + encodeURIComponent(root + 'preview/') + ':build'
  const opened = []
  const caches = {keys: async () => [own, nested], open: async key => {
    opened.push(key)
    return {keys: async () => []}
  }}
  runInNewContext(await readFile(new URL('../web/card_render.js', import.meta.url), 'utf8'),
    {window, caches, URL, document: {baseURI: root}})
  await window.readconCache(true)
  assert.deepEqual(opened, [own])
})

test('cancel releases the camera even while playback is pending', async () => {
  let stopped = false
  const labels = []
  const window = {readconDevice: {read: () => 'en'}}
  const navigator = {mediaDevices: {getUserMedia: async () => ({
    getTracks: () => [{stop: () => { stopped = true }}],
  })}}
  const dialog = {setAttribute() {}, append(node) { if (node.textContent) labels.push(node.textContent) }, remove() {}, showModal() { queueMicrotask(() => this.onclose()) }}
  const document = {
    body: {append() {}},
    createElement: tag => tag === 'dialog' ? dialog : {style: {}, setAttribute() {}, play: () => new Promise(() => {})},
  }
  const context = {window, navigator, document, readconDevice: window.readconDevice}
  runInNewContext(await readFile(new URL('../web/messages.js', import.meta.url), 'utf8'), context)
  runInNewContext(await readFile(new URL('../web/card_render.js', import.meta.url), 'utf8'), context)
  const photo = window.readconPhoto()
  await new Promise(resolve => setImmediate(resolve))
  assert.deepEqual(labels, ['Cancel', 'Take a photo'])
  assert.equal(stopped, true)
  assert.equal(await photo, '')
})
