const formats = new Map()

function local(time, zone) {
  if (!formats.has(zone)) {
    if (formats.size >= 64) formats.clear()
    formats.set(zone, new Intl.DateTimeFormat('en-GB', {
      timeZone:zone, year:'numeric', month:'2-digit', day:'2-digit',
      hour:'2-digit',minute:'2-digit',hourCycle:'h23'
    }))
  }
  const [day, month, year, hour, minute] = formats.get(zone).format(time * 1000).match(/\d+/g).map(Number)
  return Date.UTC(year,month-1,day,hour,minute) / 1000
}

export function parseStudy(value, now) {
  if (!value || typeof value !== 'object') return null
  const {start,end,interval,days,zone,pause,goal,cards,completed,review,version} = value
  if (![start,end,interval,pause].every(Number.isSafeInteger) ||
      start < 0 || end > 1439 || start > end ||
      (interval !== 0 && (interval < 15 || interval > 720 || start + interval > end)) ||
      typeof days !== 'string' || !/^[1-7]{1,7}$/.test(days) ||
      typeof zone !== 'string' || zone.length > 64 || !/^[\w+/-]+$/.test(zone) ||
      pause < 0 || pause > now + 8 * 86400 ||
      typeof goal !== 'boolean' || typeof cards !== 'boolean' ||
      typeof completed !== 'string' || (completed && !/^\d{4}-\d\d-\d\d$/.test(completed)) ||
      !Number.isSafeInteger(review) || review < -1 ||
      typeof version !== 'string' || !/^[a-f0-9]{32}$/.test(version)) return null
  try { local(now,zone) } catch { return null }
  return {...(value.language === 'en' ? {language:'en'} : {}),start,end,interval,days,zone,pause,goal,cards,completed:goal ? completed : '',review:cards ? review : -1,version}
}

export function nextSlot(plan, after) {
  const base = Math.floor(Math.max(after,plan.pause-1)/60)*60
  const wall = local(base,plan.zone)
  const midnight = Math.floor(wall/86400)*86400
  for (let day = midnight; day <= midnight+8*86400; day += 86400) {
    if (!plan.days.includes(String(new Date(day*1000).getUTCDay() || 7))) continue
    const first = day + plan.start*60
    const step = (plan.interval || 1440)*60
    const n = Math.max(0,Math.floor((wall-first)/step)+1)
    for (let target = first+n*step; target <= day+plan.end*60; target += step) {
      let candidate = base + target - wall
      const delta = target - local(candidate,plan.zone)
      if (delta) {
        candidate += delta
        if (local(candidate,plan.zone) !== target) continue
      }
      if (candidate > after && candidate >= plan.pause) return candidate
    }
  }
  throw Error('Invalid schedule')
}

export function studyMessage(plan, at) {
  const date = new Date(local(at,plan.zone)*1000).toISOString().slice(0,10)
  const goal = plan.goal && plan.completed !== date
  const cards = plan.cards && plan.review >= 0 && plan.review <= at
  const t = (pt, en) => plan.language === 'en' ? en : pt
  if (goal && cards) return t('Há flashcards para revisar e sua meta de leitura ainda está pendente.', 'You have flashcards to review and your reading goal is still pending.')
  if (cards) return t('Você tem flashcards para revisar.', 'You have flashcards to review.')
  if (goal) return t('Que tal ler um pouco para completar sua meta de hoje?', 'How about reading a little to reach your goal for today?')
  return plan.goal || plan.cards ? '' : t('Hora de estudar. Retome seus estudos no ReadCon.', 'Time to study. Continue studying in ReadCon.')
}

export async function dispatchStudy(env, at, send) {
  if (!env.FCM_SERVICE_ACCOUNT) return
  const {results} = await env.DB.prepare(
    'SELECT p.*,s.id,s.updated FROM study_schedules p INDEXED BY study_due CROSS JOIN subscriptions s ON s.fid=p.fid WHERE p.next_due<=? AND s.updated>=? ORDER BY p.next_due LIMIT 20'
  ).bind(at,at-90*86400).all()
  if (!results.length) return
  const jobs = results.map(row => {
    const plan = JSON.parse(row.settings)
    const next = nextSlot(plan,at)
    const minute = local(row.next_due,plan.zone) % 86400 / 60
    const ttl = plan.interval ? Math.min(600,60*(plan.end-minute+1)) : 600
    const expiry = row.next_due + ttl
    const body = at < expiry ? studyMessage(plan,row.next_due) : ''
    return {row,next,body,expiry,version:plan.version}
  })
  const claims = await env.DB.batch(jobs.map(({row,next}) => env.DB.prepare(
    'UPDATE study_schedules SET next_due=? WHERE fid=? AND next_due=? AND revision=?'
  ).bind(next,row.fid,row.next_due,row.revision)))
  const pending = jobs.filter(({body},i) => body && claims[i].meta.changes)
  for (let i=0; i<pending.length; i+=4) {
    const batch = pending.slice(i,i+4)
    const outcomes = await Promise.all(batch.map(async job => {
      try { return await send(job) } catch { return 'pause' }
    }))
    if (outcomes.includes('pause')) {
      const retry = batch.filter((_,j) => outcomes[j] === 'pause').concat(pending.slice(i+4))
      await env.DB.batch(retry.map(({row,next}) => env.DB.prepare(
        'UPDATE study_schedules SET next_due=? WHERE fid=? AND next_due=? AND revision=?'
      ).bind(row.next_due,row.fid,next,row.revision)))
      throw Error('FCM temporariamente indisponível')
    }
    if (outcomes.includes('failed')) console.error('FCM recusou um lembrete de estudo')
  }
}
