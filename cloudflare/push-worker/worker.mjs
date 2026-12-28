import {diagnostic} from './diagnostics.mjs'
import {dispatchStudy, nextSlot, parseStudy} from './study.mjs'
import {authorize, accessToken} from './auth.mjs'
import {base64url} from 'jose'

const origin = 'https://danihmorais.github.io'
const cors = {
  'Access-Control-Allow-Origin': origin,
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type',
  'Access-Control-Max-Age': '600'
}
const lifetime = 90 * 86400
const pageSize = 20
const now = () => Math.floor(Date.now() / 1000)
const reply = (status, body, headers = {}) => new Response(body ? JSON.stringify(body) : null, {
  status, headers: {'Cache-Control':'no-store','Content-Type':'application/json', ...headers}
})

async function readJson(request) {
  if (request.headers.get('Content-Type')?.split(';')[0].trim() !== 'application/json') return null
  const reader = request.body?.getReader()
  if (!reader) return null
  const bytes = new Uint8Array(4096)
  let offset = 0
  for (;;) {
    const {done, value} = await reader.read()
    if (done) break
    if (offset + value.length > bytes.length) {
      await reader.cancel()
      return null
    }
    bytes.set(value, offset)
    offset += value.length
  }
  try { return JSON.parse(new TextDecoder().decode(bytes.subarray(0,offset))) }
  catch { return null }
}

async function register(request, env, preferences) {
  if (request.headers.get('Origin') !== origin) return reply(403)
  if (request.method === 'OPTIONS') return reply(204, null, cors)
  if (request.method !== 'POST') return reply(405)
  const key = request.headers.get('CF-Connecting-IP') || 'local'
  if (!(await env.REGISTRATION_LIMIT.limit({key})).success) return reply(429, null, cors)
  const {fid, enabled, secret, study, bulletin} = await readJson(request) || {}
  if (typeof fid !== 'string' || !/^[cdef][\w-]{21}$/.test(fid) ||
      typeof enabled !== 'boolean' || typeof secret !== 'string' ||
      !/^[a-f0-9]{64}$/.test(secret)) return reply(400, null, cors)
  const owner = base64url.encode(new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(secret))))
  if (enabled) {
    const at = now()
    const plan = preferences && study ? parseStudy(study,at) : null
    if (preferences && !env.FCM_SERVICE_ACCOUNT && plan) return reply(503, null, cors)
    if (preferences && (typeof bulletin !== 'boolean' || (!plan && (study !== null || !bulletin)))) {
      return reply(400, null, cors)
    }
    const insert = env.DB.prepare(
      'INSERT INTO subscriptions(fid,owner,updated) VALUES(?,?,?) ON CONFLICT(fid) DO UPDATE SET updated=excluded.updated WHERE subscriptions.owner=excluded.owner'
    ).bind(fid, owner, at)
    const statements = [insert]
    if (plan) {
      statements.push(env.DB.prepare(
        'INSERT INTO study_schedules(fid,bulletin,settings,next_due,revision) SELECT fid,?,?,?,? FROM subscriptions WHERE fid=? AND owner=? ON CONFLICT(fid) DO UPDATE SET bulletin=excluded.bulletin,settings=excluded.settings,next_due=CASE WHEN study_schedules.settings=excluded.settings THEN study_schedules.next_due ELSE excluded.next_due END,revision=excluded.revision'
      ).bind(Number(bulletin),JSON.stringify(plan),nextSlot(plan,at),crypto.randomUUID(),fid,owner))
    } else if (preferences) {
      statements.push(env.DB.prepare('DELETE FROM study_schedules WHERE fid IN (SELECT fid FROM subscriptions WHERE fid=? AND owner=?)').bind(fid,owner))
    }
    const [result] = await env.DB.batch(statements)
    if (!result.meta.changes) return reply(409, null, cors)
  } else {
    await env.DB.prepare('DELETE FROM subscriptions WHERE fid=? AND owner=?').bind(fid, owner).run()
  }
  return reply(204, null, cors)
}

async function sendOne(env, token, item, body, validate, study = null, report = null) {
  const data = study ? {type:'study',body,version:study.version,expiry:String(study.expiry)} : {type:'bulletin',body}
  const TTL = study ? String(Math.max(0,study.expiry-now())) : '86400'
  const response = await fetch('https://fcm.googleapis.com/v1/projects/' + env.PROJECT_ID + '/messages:send', {
    method:'POST', redirect:'manual', signal:AbortSignal.timeout(10000),
    headers:{Authorization:'Bearer ' + token, 'Content-Type':'application/json'},
    body: JSON.stringify({
      validate_only:validate,
      message:{fid:item.fid, data, webpush:{headers:{TTL}}}
    })
  })
  if (response.ok) {
    await response.json()
    return 'accepted'
  }
  const result = await response.json().catch(() => null)
  if (report) report.diagnostic = diagnostic(response.status, result?.error)
  if (!result || response.status < 400) return 'pause'
  if (response.status === 404 && result.error?.details?.some(d => d.errorCode === 'UNREGISTERED')) {
    if (!validate) await env.DB.prepare('DELETE FROM subscriptions WHERE id=? AND updated=?').bind(item.id, item.updated).run()
    return 'invalid'
  }
  if (response.status === 429 || response.status >= 500) return 'pause'
  return 'failed'
}

async function send(request, env, auth, getToken) {
  if (request.method !== 'POST') return reply(405)
  const run = await auth(request).catch(() => null)
  if (!run) return reply(403)
  const {body, validate, cursor} = await readJson(request) || {}
  if (typeof body !== 'string' || !body.trim() || body.length > 240 ||
      typeof validate !== 'boolean' || !Number.isSafeInteger(cursor) || cursor < 0) return reply(400)
  if (!env.FCM_SERVICE_ACCOUNT) return reply(503,{error:'FCM_SERVICE_ACCOUNT'})
  const token = await getToken(env)
  if (cursor === 0) {
    const result = await env.DB.prepare(
      'INSERT OR IGNORE INTO deliveries(run,cursor,ceiling,created) SELECT ?,0,COALESCE(MAX(id),0),? FROM subscriptions'
    ).bind(run,now()).run()
    if (!result.meta.changes) return reply(409)
  }
  // A project migration can leave older registrations in D1. Probe only the latest opt-in.
  const order = validate ? 'updated DESC, id DESC' : 'id'
  const {results} = await env.DB.prepare(
    `SELECT id,fid,updated FROM subscriptions WHERE id>? AND id<=(SELECT ceiling FROM deliveries WHERE run=? AND cursor=?) AND updated>=? AND NOT EXISTS (SELECT 1 FROM study_schedules WHERE study_schedules.fid=subscriptions.fid AND bulletin=0) ORDER BY ${order} LIMIT ?`
  ).bind(cursor,run,cursor,now()-lifetime,validate ? 1 : pageSize+1).all()
  const more = results.length > pageSize
  const batch = results.slice(0,pageSize)
  const next = more ? batch.at(-1).id : null
  const claim = await env.DB.prepare('UPDATE deliveries SET cursor=? WHERE run=? AND cursor=?')
    .bind(next ?? -1,run,cursor).run()
  if (!claim.meta.changes) return reply(409)
  const counts = {accepted:0, invalid:0, failed:0, next}
  for (let i = 0; i < batch.length; i += 4) {
    const statuses = await Promise.all(batch.slice(i,i+4).map(item =>
      sendOne(env,token,item,body.trim(),validate,null,validate ? counts : null).catch(() => 'pause')))
    for (const status of statuses) counts[status === 'pause' ? 'failed' : status]++
    if (statuses.includes('pause')) return reply(503,{...counts, next:null, error:'interrupted'})
  }
  return reply(200, counts)
}

export function createWorker(auth = authorize, getToken = accessToken) {
  return {
    async fetch(request, env) {
      const path = new URL(request.url).pathname
      try {
        if (path === '/inscricoes' || path === '/preferencias') return await register(request,env,path === '/preferencias')
        if (path === '/enviar') return await send(request,env,auth,getToken)
        return reply(404)
      } catch {
        return reply(502,{error:'worker'})
      }
    },
    async scheduled(event, env) {
      if (event.cron === '* * * * *') {
        let token
        await dispatchStudy(env, now(), async job => {
          token ??= getToken(env)
          const access = await token
          // Consent or the plan may have changed while another batch was sent.
          const {results} = await env.DB.prepare(
            'SELECT 1 FROM study_schedules p JOIN subscriptions s ON s.fid=p.fid WHERE p.fid=? AND p.revision=? AND s.id=? AND s.updated>=?'
          ).bind(job.row.fid,job.row.revision,job.row.id,now()-lifetime).all()
          if (!results.length || now() >= job.expiry) return 'skipped'
          return sendOne(env,access,job.row,job.body,false,job)
        })
        const date = new Date(event.scheduledTime)
        if (date.getUTCHours() !== 4 || date.getUTCMinutes() !== 43) return
      }
      await env.DB.batch([
        env.DB.prepare('DELETE FROM subscriptions WHERE updated<?').bind(now()-lifetime),
        env.DB.prepare('DELETE FROM deliveries WHERE created<?').bind(now()-30*86400)
      ])
    }
  }
}

export default createWorker()
