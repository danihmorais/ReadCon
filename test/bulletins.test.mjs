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
    document: {baseURI: scope, addEventListener(){}},
    caches: {open: async () => ({
      delete: key => cache.delete(key),
      put: (key, value) => cache.set(key, value),
      match: key => cache.get(key)?.clone()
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

test('avisos são ativados com permissão, validam o tipo e param ao cancelar offline', async () => {
  const {context, configure, requests, values, push, shown} = device()
  const message = {type:'bulletin', body:'Novo aviso', url:'https://example.com'}
  await new Promise(resolve => setImmediate(resolve))
  assert.equal(values.get('push'), 'on')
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

const schedule = {start:480,end:1200,interval:90,days:'135',pause:0,cards:false,goal:false}

test('estudo com avisos gerais, horários editados e cancelamento offline', async () => {
  const {context,requests,values,shown,push,configure} = device()
  const api = context.readconPush
  values.set('reminder','09:00')
  api.progress('2026-12-21',100)
  assert.equal(await api.study(JSON.stringify(schedule)), 'ok')
  const first = requests.at(-1)
  assert.equal(first.study.review,-1)
  assert.equal(first.study.completed,'')
  assert.equal(first.bulletin,true)
  assert.equal(values.get('reminder'),'')
  assert.ok(first.study.zone)
  const data = {type:'study',body:'Estudar',version:first.study.version,expiry:String(Date.now()/1000+300)}
  await push({...data,expiry:'1'})
  assert.equal(shown.length,0)
  await push(data)
  assert.equal(shown[0].options.tag,'readcon-study')
  assert.equal(await configure(true),'ok')
  assert.equal(requests.at(-1).study.version,first.study.version)
  assert.equal(await api.study(JSON.stringify({...schedule,cards:true,goal:true})), 'ok')
  const second = requests.at(-1)
  assert.equal(second.study.review,100)
  assert.equal(second.study.completed,'2026-12-21')
  assert.equal(second.bulletin,true)
  await push(data)
  assert.equal(shown.length,1)
  context.fetch = async () => { throw Error('offline') }
  assert.equal(await api.study(''),'pending')
  assert.equal(values.get('push'),'on')
  await push({...data,version:second.study.version})
  assert.equal(shown.length,1)
  await push({type:'bulletin',body:'Aviso'})
  assert.equal(shown.length,2)
})

test('desativar avisos gerais mantém o plano e não desregistra o aparelho',async () => {
  const {context,requests,values,configure} = device()
  let cancels = 0
  context.unregister = async () => { cancels++ }
  await configure(true)
  await context.readconPush.study(JSON.stringify(schedule))
  assert.equal(await configure(false),'ok')
  assert.equal(cancels,0)
  assert.ok(values.get('studyPlan'))
  assert.equal(requests.at(-1).bulletin,false)
  assert.equal(await context.readconPush.study(''),'ok')
  assert.equal(cancels,1)
  assert.equal(values.get('studyPlan'),'')
})

test('permissão recusada ou Worker antigo preservam o lembrete local',async () => {
  const {context,values,requests} = device('denied')
  values.set('reminder','09:00')
  assert.equal(await context.readconPush.study(JSON.stringify(schedule)),'denied')
  assert.equal(requests.length,0)
  context.Notification.permission = 'granted'
  context.fetch = async () => ({ok:false})
  assert.equal(await context.readconPush.study(JSON.stringify(schedule)),'error')
  assert.equal(values.get('reminder'),'09:00')
  assert.ok(!values.get('studyPlan'))
})

test('reconnecting retries an offline cancellation instead of subscribing again', async () => {
  const {context, requests, configure, values} = device()
  await configure(true)
  const online = context.fetch
  context.fetch = async () => { throw Error('offline') }
  assert.equal(await configure(false), 'pending')
  context.fetch = online
  await context.readconPush.refresh()
  assert.equal(requests.at(-1).enabled, false)
  assert.equal(values.get('pushFid'), '')
  await context.readconPush.refresh()
  assert.equal(requests.at(-1).enabled, false)
  await configure(true)
  assert.equal(requests.at(-1).enabled, true)
})

test('refresh and study edits respect a separate bulletin opt-out', async () => {
  const {context,requests,configure} = device()
  const api = context.readconPush
  await api.study(JSON.stringify(schedule))
  await configure(false)
  await api.refresh()
  assert.equal(requests.at(-1).bulletin,false)
  await api.study(JSON.stringify({...schedule,days:'24'}))
  assert.equal(requests.at(-1).bulletin,false)
  assert.equal(requests.at(-1).study.days,'24')
})

test('failed study registration preserves an earlier bulletin opt-out', async () => {
  const {context, configure, requests, values} = device()
  assert.equal(await configure(false), 'ok')
  const fetch = context.fetch
  context.fetch = async (url, options) => JSON.parse(options.body).enabled
    ? {ok:false} : fetch(url, options)
  assert.equal(await context.readconPush.study(JSON.stringify(schedule)), 'error')
  context.fetch = fetch
  requests.length = 0
  await context.readconPush.refresh()
  assert.equal(values.get('push'), 'off')
  assert.deepEqual(requests, [])
})
