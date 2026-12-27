import {initializeApp} from 'firebase/app'
import {getMessaging, isSupported, onRegistered, register, unregister} from 'firebase/messaging'

const {vapidKey, endpoint, ...config} = READCON_PUSH_CONFIG
const {read, write} = window.readconDevice
const scope = new URL('./', document.baseURI).href
const consent = new URL('push-consent', scope).href
const studyConsent = new URL('study-consent', scope).href
const preferences = new URL('preferencias', endpoint).href
const randomKey = length => Array.from(crypto.getRandomValues(new Uint8Array(length)), byte => byte.toString(16).padStart(2,'0')).join('')
function currentStudy() {
  try { return JSON.parse(read('studyPlan') || 'null') }
  catch { return null }
}
const subscribed = () => read('push') === 'on'
const declined = () => ['off','pending'].includes(read('push'))
let messaging
let task = Promise.resolve()
let progressTimer

async function post(fid, enabled, bulletin, plan, modern) {
  let secret = read('pushSecret')
  if (!secret) {
    secret = randomKey(32)
    if (!write('pushSecret', secret)) throw Error('storage')
  }
  const data = {fid, enabled, secret}
  if (modern) {
    data.bulletin = bulletin
    data.study = plan && {
      ...plan,
      language:read('language') === 'en' ? 'en' : 'pt',
      zone:Intl.DateTimeFormat().resolvedOptions().timeZone,
      completed:plan.goal ? read('goalCompleted') : '',
      review:plan.cards ? Number(read('nextReview') || -1) : -1
    }
  }
  const response = await fetch(modern ? preferences : endpoint, {
    method:'POST', credentials:'omit', referrerPolicy:'no-referrer', redirect:'error',
    headers:{'Content-Type':'application/json'}, body:JSON.stringify(data),
    signal:AbortSignal.timeout(12000)
  })
  if (!response.ok) throw Error('registration')
}

async function sync(bulletin, plan, modern) {
  const previous = read('pushFid')
  if (!bulletin && !plan && previous) await post(previous,false,false,null,false)
  if (!await isSupported()) throw Error('unsupported')
  messaging ??= getMessaging(initializeApp(config, 'readcon-push'))
  if (!bulletin && !plan) {
    if (previous) await unregister(messaging)
    write('pushFid','')
    return
  }
  const worker = await navigator.serviceWorker.getRegistration(scope)
  if (!worker?.active || worker.scope !== scope) throw Error('worker')
  let delivery
  onRegistered(messaging, fid => {
    delivery = (async () => {
      const old = read('pushFid')
      if (old && old !== fid) await post(old,false,false,null,false)
      if (!write('pushFid',fid)) throw Error('storage')
      await post(fid,true,bulletin,plan,modern)
    })()
    delivery.catch(() => {})
  })
  await register(messaging, {vapidKey, serviceWorkerRegistration:worker})
  if (!delivery) throw Error('registration')
  await delivery
}

async function change(patch) {
  const oldPlan = currentStudy()
  const oldBulletin = subscribed()
  const plan = 'plan' in patch ? patch.plan : oldPlan
  const bulletin = patch.bulletin ?? (patch.plan && !declined() ? true : oldBulletin)
  const removing = (oldBulletin && !bulletin) || (oldPlan && !plan) || (!plan && !bulletin)
  const modern = Boolean(plan || oldPlan || read('studyPending'))
  const storage = await caches.open('readcon-consent-' + scope)
  if (!bulletin) await storage.delete(consent)
  if (!plan) await storage.delete(studyConsent)
  if (removing) {
    if (!write('studyPending','yes') || !write('push',bulletin ? 'on' : 'pending') ||
        !write('studyPlan',plan ? JSON.stringify(plan) : '')) return 'error'
  }
  try {
    await sync(bulletin,plan,modern)
    if (plan) await storage.put(studyConsent,new Response(plan.version))
    if (bulletin) await storage.put(consent,new Response('on'))
    if (!write('studyPlan',plan ? JSON.stringify(plan) : '') ||
        !write('push',bulletin ? 'on' : 'off') || !write('studyPending','')) throw Error('storage')
    if (plan) write('reminder','')
    return 'ok'
  } catch (error) {
    if (removing) return 'pending'
    if (!oldPlan && !oldBulletin && read('pushFid')) {
      await storage.delete(studyConsent)
      await storage.delete(consent)
      write('push','pending')
      await sync(false,null,false).then(() => write('push','off')).catch(() => {})
    }
    return error.message === 'unsupported' ? 'unsupported' : 'error'
  }
}

function enqueue(patch) {
  task = task.then(() => change(patch)).catch(() => 'error')
  return task
}

async function configurePatch(patch) {
  if (patch.bulletin || patch.plan) {
    if (!window.Notification || !navigator.serviceWorker || !window.PushManager) return 'unsupported'
    const permission = Notification.permission === 'default'
      ? await Notification.requestPermission() : Notification.permission
    if (permission !== 'granted') return 'denied'
  }
  return enqueue(patch)
}

function configure(enabled) {
  return configurePatch({bulletin:enabled})
}

function study(value) {
  const plan = value ? {...JSON.parse(value),version:randomKey(16)} : null
  return configurePatch({plan})
}

function refresh() {
  if (window.Notification?.permission === 'granted' && !subscribed() &&
      !declined() && !read('studyPending')) return configure(true)
  if (!subscribed() && !read('studyPlan') && read('push') !== 'pending' && !read('studyPending')) return
  return enqueue(window.Notification?.permission === 'granted' ? {} : {plan:null,bulletin:false})
}

function studyProgress(completed, review) {
  const plan = currentStudy()
  const changed = (plan?.goal && read('goalCompleted') !== completed) ||
    (plan?.cards && read('nextReview') !== String(review))
  write('goalCompleted',completed)
  write('nextReview',String(review))
  if (!changed) return
  clearTimeout(progressTimer)
  progressTimer = setTimeout(() => {
    progressTimer = null
    refresh()
  },1500)
}

window.readconPush = {configure,study,progress:studyProgress,refresh}
window.addEventListener?.('online',refresh)
let lastZone = Intl.DateTimeFormat().resolvedOptions().timeZone
window.document?.addEventListener('visibilitychange',() => {
  if (document.hidden || !currentStudy()) return
  const zone = Intl.DateTimeFormat().resolvedOptions().timeZone
  if (zone !== lastZone) {
    lastZone = zone
    refresh()
  }
})
window.addEventListener?.('pagehide',() => {
  if (progressTimer) {
    clearTimeout(progressTimer)
    progressTimer = null
    refresh()
  }
})
refresh()
