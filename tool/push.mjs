import {initializeApp} from 'firebase/app'
import {getMessaging, isSupported, onRegistered, register, unregister} from 'firebase/messaging'

const {vapidKey, endpoint, ...config} = READCON_PUSH_CONFIG
const {read, write} = window.readconDevice
const scope = new URL('./', document.baseURI).href
const consent = new URL('push-consent', scope).href
let messaging
let task = Promise.resolve()

async function saveRegistration(fid, enabled) {
  let secret = read('pushSecret')
  if (!secret) {
    secret = Array.from(crypto.getRandomValues(new Uint8Array(32)), byte => byte.toString(16).padStart(2, '0')).join('')
    if (!write('pushSecret', secret)) throw Error('storage')
  }
  const response = await fetch(endpoint, {
    method: 'POST',
    credentials: 'omit',
    referrerPolicy: 'no-referrer',
    redirect: 'error',
    headers: {'Content-Type': 'application/json'},
    body: JSON.stringify({fid, enabled, secret}),
    signal: AbortSignal.timeout(12000)
  })
  if (!response.ok) throw Error('registration')
}

async function change(enabled) {
  const storage = await caches.open('readcon-consent-' + scope)
  if (!enabled) {
    await storage.delete(consent)
    if (!write('push', 'pending')) return 'error'
  }
  if (!await isSupported()) return 'unsupported'
  messaging ??= getMessaging(initializeApp(config, 'readcon-push'))
  if (!enabled) {
    const fid = read('pushFid')
    if (fid) await saveRegistration(fid, false)
    await unregister(messaging)
    write('pushFid', '')
    return write('push', '') ? 'ok' : 'error'
  }
  const worker = await navigator.serviceWorker.getRegistration(scope)
  if (!worker?.active || worker.scope !== scope) return 'error'
  const previous = read('pushFid')
  let delivery
  onRegistered(messaging, fid => {
    if (!write('pushFid', fid)) throw Error('storage')
    delivery = (async () => {
      if (previous && previous !== fid) await saveRegistration(previous, false)
      await saveRegistration(fid, true)
    })()
    delivery.catch(() => {})
  })
  await register(messaging, {vapidKey, serviceWorkerRegistration: worker})
  if (!delivery) throw Error('registration')
  await delivery
  await storage.put(consent, new Response('on'))
  if (write('push', 'on')) return 'ok'
  await storage.delete(consent)
  return 'error'
}

function schedule(enabled) {
  task = task.then(() => change(enabled)).catch(async () => {
    if (!enabled) return 'pending'
    if (read('push') !== 'on' && read('pushFid')) {
      await change(false).catch(() => {})
    }
    return 'error'
  })
  return task
}

async function configure(enabled) {
  if (enabled) {
    if (!window.Notification || !navigator.serviceWorker || !window.PushManager) return 'unsupported'
    const permission = Notification.permission === 'default'
      ? await Notification.requestPermission() : Notification.permission
    if (permission !== 'granted') return 'denied'
  }
  return schedule(enabled)
}

window.readconPush = {configure}
if (read('push') === 'pending') schedule(false)
if (read('push') === 'on') schedule(window.Notification?.permission === 'granted')
