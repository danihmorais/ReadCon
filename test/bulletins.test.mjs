import {test} from 'node:test'
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {runInNewContext} from 'node:vm'

const source = readFileSync('tool/push.mjs', 'utf8').replace(/^import .*$/gm, '')
const worker = readFileSync('web/sw.js', 'utf8')

function device(permission = 'granted') {
  const scope = 'https://example.org/ReadCon/app/'
  const values = new Map()
  const handlers = {}
  const requests = []
  const shown = []
  const cache = new Map()
  const registration = {
    scope, active: true,
    showNotification: (title, options) => shown.push({title, options})
  }
  let registered
  const context = {
    URL, Response, AbortSignal, crypto, PushManager: {}, Notification: {permission},
    READCON_PUSH_CONFIG: {endpoint: 'https://example.org/subscribe'},
    document: {baseURI: scope},
    caches: {open: async () => ({
      delete: key => cache.delete(key),
      put: (key, value) => cache.set(key, value),
      match: key => cache.get(key)
    })},
    navigator: {serviceWorker: {getRegistration: async () => registration}},
    readconDevice: {read: key => values.get(key), write: (k,v) => !!values.set(k,v)},
    isSupported: async () => true, initializeApp: () => ({}), getMessaging: () => ({}),
    onRegistered: (_, handler) => { registered = handler },
    register: async (_, options) => {
      assert.equal(options.serviceWorkerRegistration, registration)
      registered('fid')
    },
    unregister: async () => {},
    fetch: async (_, options) => {
      requests.push(JSON.parse(options.body))
      return {ok: true}
    },
    self: {registration, addEventListener: (name, handler) => { handlers[name] = handler }}
  }
  context.window = context
  runInNewContext(worker, context)
  runInNewContext(source, context)
  const push = data => new Promise((resolve, reject) => {
    handlers.push({data: {json: () => ({data})}, waitUntil: p => p.then(resolve, reject)})
  })
  return {context, values, requests, shown, push, configure: context.readconPush.configure}
}

test('FCM exige permissão explícita e não inscreve ao abrir o app', async () => {
  const {configure, requests, context} = device('denied')
  assert.equal(await configure(true), 'denied')
  assert.deepEqual(requests, [])
  delete context.PushManager
  assert.equal(await configure(true), 'unsupported')
})

test('avisos exigem adesão, validam o tipo e param mesmo ao cancelar offline', async () => {
  const {context, configure, requests, values, push, shown} = device()
  const message = {type:'bulletin', body:'Novo aviso', url:'https://example.com'}
  await push(message)
  assert.equal(shown.length, 0)
  assert.equal(await configure(true), 'ok')
  const secret = values.get('pushSecret')
  assert.match(secret, /^[a-f0-9]{64}$/)
  assert.deepEqual(requests, [{fid:'fid', enabled:true, secret}])
  await push({type:'other', body:'Ignorar'})
  await push(message)
  assert.equal(shown.length, 1)
  assert.equal(shown[0].options.body, message.body)
  assert.equal(shown[0].options.url, undefined)
  const online = context.fetch
  context.fetch = async () => { throw Error('offline') }
  assert.equal(await configure(false), 'pending')
  await push(message)
  assert.equal(shown.length, 1)
  assert.equal(values.get('push'), 'pending')
  context.fetch = online
  assert.equal(await configure(false), 'ok')
  assert.equal(values.get('pushFid'), '')
  assert.deepEqual(requests.at(-1), {fid:'fid', enabled:false, secret})
})

test('falha de inscrição nunca habilita a entrega', async () => {
  const {context, configure, push, shown, values} = device()
  context.fetch = async () => ({ok:false})
  assert.equal(await configure(true), 'error')
  assert.notEqual(values.get('push'), 'on')
  await push({type:'bulletin', body:'Mensagem'})
  assert.equal(shown.length, 0)
})
