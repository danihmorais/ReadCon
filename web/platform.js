(() => {
  const prefix = 'readcon.device.'
  const read = key => {
    try { return localStorage.getItem(prefix + key) || '' }
    catch { return '' }
  }
  const t = key => globalThis.readconText(key, read('language'));
  function write(key, value) {
    if (key === 'language' && document.documentElement) {
      document.documentElement.lang = value === 'en' ? 'en' : 'pt-BR'
      const manifest = document.querySelector?.('link[rel="manifest"]')
      if (manifest) {
        const file = value === 'en' ? 'manifest.en.json' : 'manifest.json'
        if (!manifest.href.endsWith('/' + file)) manifest.href = new URL(file, manifest.href).href
      }
      if (read(key) !== value && read('studyPlan')) {
        queueMicrotask(() => window.readconPush?.refresh?.())
      }
    }
    try { localStorage.setItem(prefix + key, value); return true }
    catch { return false }
  }
  function notice(id, text) {
    if (document.getElementById(id)) return
    const box = document.createElement('aside')
    box.id = id
    box.setAttribute('role', 'status')
    box.style.cssText = 'position:fixed;inset:auto 12px max(20px,env(safe-area-inset-bottom));margin:auto;max-width:440px;z-index:2147483646;background:#173b68;color:white;border-radius:14px;padding:16px;box-shadow:0 4px 20px #0003;font:16px/1.4 system-ui'
    if (id === 'readcon-tabs') { box.style.top = 'max(20px,env(safe-area-inset-top))'; box.style.bottom = 'auto' }
    box.textContent = text
    const close = document.createElement('button')
    close.textContent = t('bridgeClose')
    close.style.cssText = 'margin:8px;padding:8px 12px;border:0;border-radius:8px;cursor:pointer'
    close.onclick = () => box.remove()
    box.append(close)
    if (document.body) document.body.append(box)
    else document.addEventListener('DOMContentLoaded', () => document.body.append(box), {once:true})
  }
  function watchTabs() {
    const id = Math.random().toString(36).slice(2)
    const channelName = 'readcon-library-tabs'
    let send
    let warned = false
    function receive(data) {
      if (!data || data.from === id) return
      if (data.type === 'hello') send({type:'present', from:id, to:data.from})
      if (data.type === 'present' && data.to === id && !warned) {
        warned = true
        notice('readcon-tabs',t('bridgeReadConIsOpenInAnotherTab'))
      }
    }
    try {
      const channel = new BroadcastChannel(channelName)
      channel.onmessage = e => receive(e.data)
      send = message => channel.postMessage(message)
    } catch {
      window.addEventListener('storage', e => {
        if (e.key !== prefix + channelName || !e.newValue) return
        try { receive(JSON.parse(e.newValue)) } catch {}
      })
      send = message => write(channelName, JSON.stringify(message))
    }
    const probe = () => send({type:'hello', from:id})
    window.addEventListener('pageshow', event => { if (event.persisted) probe() })
    probe()
  }
  if (!navigator.locks?.request) watchTabs()
  const permission = () => window.Notification?.permission || 'unsupported'
  async function requestNotifications() {
    if (permission() !== 'default') return permission()
    try { return await Notification.requestPermission() }
    catch { return 'error' }
  }
  async function reminder(time) {
    if (time && !/^([01]\d|2[0-3]):[0-5]\d$/.test(time)) return 'error'
    const changed = read('reminder') !== time
    if (!write('reminder', time)) return 'error'
    if (changed) write('reminderSetDay', new Date().toDateString())
    if (time && permission() === 'default') {
      try { await Notification.requestPermission() } catch {}
    }
    return permission()
  }
  async function deliver() {
    const now = new Date()
    const time = read('reminder')
    if (read('studyPlan') || !time || (document.hidden && permission() !== 'granted')) return
    const [hour, minute] = time.split(':').map(Number)
    const delay = now.getHours() * 60 + now.getMinutes() - hour * 60 - minute
    if (!Number.isFinite(delay) || (delay + 1440) % 1440 >= 15) return
    if (delay < 0) {
      // Credit a late delivery to the scheduled day, including at New Year.
      if (read('reminderSetDay') === now.toDateString()) return
      now.setDate(now.getDate() - 1)
    }
    const days = read('reminderDays') || '1234567'
    if (!days.includes(String(now.getDay() || 7))) return
    const day = now.toDateString()
    const previous = read('lastReminder')
    if (previous === day) return
    if (!write('lastReminder', day)) return
    const body = t('bridgeTimeToReviewYourCards')
    if (permission() === 'granted') {
      const options = { body, tag: 'readcon-study', icon: new URL('icons/readcon-192.png', document.baseURI).href }
      try {
        const registration = await navigator.serviceWorker?.getRegistration('./')
        if (registration?.active && registration.showNotification) {
          await registration.showNotification('ReadCon', options)
        } else {
          new Notification('ReadCon', options)
        }
        return
      } catch {
        if (document.hidden) {
          if (read('lastReminder') === day) write('lastReminder', previous)
          return
        }
      }
    }
    notice('readcon-study', body)
  }
  function tick() {
    if (!read('reminder')) return
    if (navigator.locks) return navigator.locks.request('readcon-reminder', deliver).catch(deliver)
    return deliver()
  }
  function vibrate() {
    if (read('haptics') === 'off') return
    try { navigator.vibrate?.(25) } catch {}
  }
  async function share(name, csv) {
    try {
      const files = [new File([csv], name, {type:'text/csv'})]
      if (!navigator.share || !navigator.canShare?.({files})) return 'download'
      await navigator.share({files})
      return 'sent'
    } catch (error) {
      return error.name === 'AbortError' ? 'cancel' : 'download'
    }
  }
  async function pickAnkiBytes() {
    const input = document.createElement('input')
    input.type = 'file'
    input.accept = '.apkg,.zip,application/zip,application/octet-stream'
    input.tabIndex = -1
    input.style.cssText = 'position:fixed;left:0;top:0;width:1px;height:1px;opacity:0;pointer-events:none'
    document.body.append(input)
    try {
      const file = await new Promise(resolve => {
        input.onchange = () => resolve(input.files?.[0])
        input.oncancel = () => resolve(null)
        input.click()
      })
      return file ? new Uint8Array(await file.arrayBuffer()) : null
    } finally {
      input.remove()
    }
  }
  function consume(handler) {
    let pending = Promise.resolve()
    window.launchQueue?.setConsumer(({files}) => {
      for (const handle of files || []) {
        if (!/\.(apkg|csv)$/i.test(handle.name)) continue
        pending = pending.then(async () => {
          const file = await handle.getFile()
          await handler(file.name, new Uint8Array(await file.arrayBuffer()))
        }).catch(() => notice('readcon-file', t('bridgeCouldNotOpenTheFileTry')))
      }
      return pending
    })
  }
  function recordReview(finished) {
    if (read('rating') === 'shown') return false
    const count = Math.min(10, (Number(read('rating')) || 0) + 1)
    if (finished && count === 10) return write('rating', 'shown')
    write('rating', String(count))
    return false
  }
  let narration, rate = 1
  function speakPart(job) {
    clearTimeout(job.timer)
    const start = job.offset
    // When pause behaves like cancel and there are no word events, the
    // completed utterances themselves are the only reliable checkpoints.
    const rest = job.text.slice(start)
    const part = job.byWord ? rest.match(/^\s*\S+\s*/u)?.[0] || rest : job.boundaries ? rest : rest.match(/^(?:\s*\S+\s*){1,3}/u)?.[0] || rest
    const utterance = new SpeechSynthesisUtterance(part)
    job.utterance = utterance
    utterance.rate = rate
    utterance.lang = job.language
    const selected = read('readerVoice')
    if (selected && speechSynthesis.getVoices) {
      const voice = speechSynthesis.getVoices().find(v =>
        v.localService && JSON.stringify([v.name, v.lang]) === selected)
      if (voice) {
        utterance.voice = voice
        utterance.lang = voice.lang
      }
    }
    const current = () => narration === job && job.utterance === utterance
    function finish(error) {
      if (!current()) return
      clearTimeout(job.timer)
      narration = null
      if (error) job.reject(new Error(error))
      else job.resolve()
    }
    function watch() {
      clearTimeout(job.timer)
      job.timer = setTimeout(() => {
        if (!current() || job.paused) return
        if (job.retried) {
          finish('speech-timeout')
          cancelVoice()
          return
        }
        job.retried = true
        restartVoice(job)
      }, Math.max(15000, 4000 + 135 * utterance.text.length / rate))
    }
    job.watch = watch
    utterance.onboundary = event => {
      if (!current() || job.paused || !Number.isInteger(event.charIndex)) return
      if (event.charIndex >= 0 && event.charIndex < part.length) {
        if (event.charIndex > 0) job.boundaries = true
        if (start + event.charIndex > job.offset) {
          job.offset = start + event.charIndex
          job.retried = false
        }
      }
      watch()
    }
    utterance.onend = () => {
      if (!current()) return
      if (job.paused && !job.byWord) {
        job.utterance = null
        clearTimeout(job.timer)
        if (!job.offset || job.offset === start) job.byWord = true
        return
      }
      if (start + part.length < job.text.length) {
        job.retried = false
        job.offset = start + part.length
        job.utterance = null
        clearTimeout(job.timer)
        if (!job.paused) speakPart(job)
      } else finish()
    }
    utterance.onerror = event => {
      if (!current()) return
      if (job.paused) {
        if (job.offset === start) job.byWord = true
        job.utterance = null
        clearTimeout(job.timer)
        return
      }
      if (!job.retried && ['network','synthesis-failed','interrupted'].includes(event.error)) {
        job.retried = true
        restartVoice(job)
      } else finish(event.error || 'speech-error')
    }
    try {
      speechSynthesis.speak(utterance)
      if (current()) watch()
    } catch (error) { finish(error.message) }
  }
  // Some mobile engines throw when the OS has already stopped the utterance.
  function cancelVoice() {
    try { speechSynthesis.cancel() } catch {}
  }
  function resumeAfterCancel() {
    try { speechSynthesis.resume() } catch {}
  }
  function restartVoice(job) {
    job.utterance = null
    clearTimeout(job.timer)
    cancelVoice()
    if (job.nativePaused) resumeAfterCancel()
    job.nativePaused = false
    if (!job.paused) speakPart(job)
  }
  function controlVoice(action, value) {
    if (action === 'rate') rate = Math.max(.25, Math.min(1.5, value))
    const job = narration
    if (!job) return
    if (action === 'stop') {
      narration = null
      clearTimeout(job.timer)
      cancelVoice()
      if (job.nativePaused) resumeAfterCancel()
      job.resolve()
    } else if (action === 'pause' && !job.paused) {
      job.paused = true
      clearTimeout(job.timer)
      if (job.byWord) return // finish just the current word
      if (typeof speechSynthesis.pause === 'function' &&
          typeof speechSynthesis.resume === 'function') {
        try {
          speechSynthesis.pause()
          job.nativePaused = true
          return
        } catch {}
      }
      restartVoice(job)
    } else if (action === 'resume' && job.paused) {
      job.paused = false
      if (job.nativePaused && job.utterance && job.offset && job.utterance.rate !== rate) {
        restartVoice(job)
        return
      }
      if (job.byWord && job.utterance) {
        job.watch()
        return
      }
      if (job.nativePaused) {
        job.nativePaused = false
        try {
          speechSynthesis.resume()
          if (narration !== job) return
          if (job.utterance) {
            job.watch()
            return
          }
        } catch {
          job.utterance = null
          cancelVoice()
        }
      }
      speakPart(job)
    } else if (action === 'rate' && !job.paused && !job.byWord && job.offset &&
               rate !== job.utterance.rate) {
      // With no known offset the new rate takes effect on the next chunk.
      restartVoice(job)
    }
  }
  function narrate(text, language) {
    controlVoice('stop')
    return new Promise((resolve, reject) => {
      if (!window.speechSynthesis || !window.SpeechSynthesisUtterance) return reject(new Error('unavailable'))
      const byWord = /Android/i.test(navigator.userAgent || '') ||
        typeof speechSynthesis.pause !== 'function' || typeof speechSynthesis.resume !== 'function'
      narration = {text, language, offset: 0, resolve, reject, byWord}
      speakPart(narration)
    })
  }
  let wantsLandscape = false
  async function landscape(enabled) {
    wantsLandscape = enabled
    const orientation = window.screen?.orientation
    if (enabled) await orientation?.lock?.("landscape")
    // The lock can resolve after the user has closed the reader.
    if (!wantsLandscape) orientation?.unlock?.()
  }
  window.readconDevice = {landscape, narrate, controlVoice, recordReview, pickAnkiBytes, consume, share, vibrate, read, write, permission, requestNotifications, reminder, tick}

})()
