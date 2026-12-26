(() => {
  let prompt = null
  let installed = false
  const displayModes = ['standalone', 'fullscreen', 'minimal-ui', 'window-controls-overlay']
  const inApp = () => navigator.standalone === true ||
    displayModes.some(mode => matchMedia('(display-mode: ' + mode + ')').matches)
  const isApp = () => installed || inApp()
  // Leave the editor document to surrender its Web Lock even when close() is blocked.
  let leaving = false
  window.readConFinishInstall = () => {
    if (leaving || inApp()) return
    leaving = true
    window.location.replace(new URL('installed.html', document.baseURI).href)
  }
  window.addEventListener('beforeinstallprompt', event => {
    if (isApp()) return
    event.preventDefault()
    prompt = event
  })
  window.addEventListener('appinstalled', () => {
    installed = true
    window.readConFinishInstall()
    prompt = null
  })
  window.readConInstallMode = () => {
    if (isApp()) return 'installed'
    if (prompt) return 'prompt'
    const ua = navigator.userAgent
    if (/iPhone|iPod|iPad|CriOS/i.test(ua) ||
        (/Macintosh/i.test(ua) && navigator.maxTouchPoints > 1)) {
      return /CriOS/i.test(ua) ? 'chrome-ios' : 'ios'
    }
    if (/Android/i.test(ua)) return 'android'
    if (/Macintosh/.test(ua) && /Safari/.test(ua) && !/Chrome|Edg/.test(ua)) return 'mac'
    return 'desktop'
  }
  window.readConInstall = async () => {
    const request = prompt
    if (!request || isApp()) return false
    prompt = null
    try {
      await request.prompt()
      if ((await request.userChoice).outcome !== 'accepted') return false
      // Acceptance alone does not confirm installation.
      return true
    } catch (_) {
      return false
    }
  }

  const sw = window.location?.pathname?.startsWith('/ReadCon/app-teste/')
    ? null : navigator.serviceWorker
  let registration
  let worker
  let completed = 0
  let total = 0
  let check
  function watch(next) {
    if (!next || worker === next) return
    worker = next
    completed = total = 0
    if (next.state !== 'redundant') next.postMessage({type:'READCON_STATUS'})
  }
  window.readConUpdateProgress = () => {
    if (registration?.waiting && sw.controller) return 'available'
    if (registration?.installing) {
      watch(registration.installing)
      return completed + '/' + total
    }
    if (worker?.state === 'redundant') return 'error'
    return 'current'
  }
  async function checkUpdate(expired) {
    if (!sw) return 'unavailable'
    try {
      // Promise.race cannot cancel a pending registration lookup or update.
      const reg = await sw.getRegistration('./') || await sw.ready
      if (expired()) return 'error'
      registration = reg
      if (reg.waiting && sw.controller) return 'available'
      if (!reg.installing) await reg.update()
      if (expired()) return 'error'
      if (reg.waiting && sw.controller) return 'available'
      if (reg.installing) {
        watch(reg.installing)
        return 'downloading'
      }
      return 'current'
    } catch (_) {
      return 'error'
    }
  }
  window.readConCheckForUpdates = () => {
    if (!check) {
      let timer, expired = false
      const timeout = new Promise(resolve => {
        timer = setTimeout(() => {
          expired = true
          resolve('error')
        }, 25000)
      })
      check = Promise.race([checkUpdate(() => expired), timeout]).finally(() => {
        clearTimeout(timer)
        check = null
      })
    }
    return check
  }
  window.readConActivatePwaUpdate = async () => {
    const active = await sw?.getRegistration('./')
    if (!active?.waiting) return false
    active.waiting.postMessage({type:'SKIP_WAITING'})
    return true
  }
  window.readConIsPwaUpdateAvailable = async () =>
    Boolean((await sw?.getRegistration('./'))?.waiting && sw.controller)

  if (!sw) return
  let hadController = Boolean(sw.controller)
  let refreshing = false
  sw.addEventListener('controllerchange', () => {
    if (refreshing) return
    if (!hadController) {
      hadController = true
      return
    }
    refreshing = true
    location.reload()
  })
  sw.addEventListener('message', event => {
    if (event.data?.type !== 'READCON_PROGRESS' || event.source !== worker) return
    completed = Math.max(completed, event.data.completed)
    total = event.data.total
  })
  sw.register('sw.js', {scope:'./',updateViaCache:'none'}).then(reg => {
    registration = reg
    reg.addEventListener('updatefound', () => watch(reg.installing))
    watch(reg.installing)
    window.setInterval(() => reg.update().catch(() => {}), 3600000)
  }).catch(error => console.warn('ReadCon service worker registration failed', error))
})()
