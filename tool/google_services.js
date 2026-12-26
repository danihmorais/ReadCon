(() => {
  if (location.origin !== 'https://danihmorais.github.io' ||
      !location.pathname.startsWith('/ReadCon/app/')) return
  const {measurement,version} = READCON_GOOGLE
  if (!measurement) return
  const consentKey = 'readcon.device.analyticsConsent'
  const choices = new Set(['basic','full','off'])
  function savedChoice() {
    try {
      const value = localStorage.getItem(consentKey)
      return choices.has(value) ? value : 'basic'
    } catch {
      return 'off'
    }
  }
  let choice = savedChoice()
  let initialized = false
  let disabled = choice === 'off'
  const loaded = new Set()
  function load(src) {
    if (loaded.has(src)) return
    loaded.add(src)
    const script = document.createElement('script')
    script.async = true
    script.crossOrigin = 'anonymous'
    script.src = src
    script.onerror = () => loaded.delete(src)
    document.head.appendChild(script)
  }
  function clearCookies() {
    try {
      for (const item of document.cookie.split(';')) {
        const name = item.split('=')[0].trim()
        if (name !== '_ga' && !name.startsWith('_ga_')) continue
        document.cookie = name + '=; Max-Age=0; path=/; SameSite=Lax'
        document.cookie = name + '=; Max-Age=0; path=/; domain=' + location.hostname + '; SameSite=Lax'
      }
    } catch {
      return
    }
  }
  function start() {
    if (initialized || disabled) return
    initialized = true
    window.dataLayer ??= []
    function gtag() { window.dataLayer.push(arguments) }
    window.gtag = window.gtag || gtag
    window.gtag('consent','default',{
      analytics_storage:choice === 'full' ? 'granted' : 'denied',
      ad_storage:'denied',
      ad_user_data:'denied',
      ad_personalization:'denied'
    })
    window.gtag('js',new Date())
    window.gtag('config',measurement,{
      allow_google_signals:false,
      allow_ad_personalization_signals:false,
      page_location:location.origin + '/ReadCon/app/',
      page_title:'ReadCon',
      page_referrer:'',
      readcon_version:version
    })
    load('https://www.googletagmanager.com/gtag/js?id=' + measurement)
  }
  function setConsent(next) {
    if (!choices.has(next)) return false
    try {
      localStorage.setItem(consentKey,next)
    } catch {
      return false
    }
    const previous = choice
    choice = next
    disabled = next === 'off'
    if (!initialized) {
      if (!disabled) start()
      return true
    }
    if (next === 'full') {
      window.gtag('consent','update',{analytics_storage:'granted'})
    } else {
      if (previous === 'full') {
        window.gtag('consent','update',{analytics_storage:'denied'})
      }
      clearCookies()
    }
    return true
  }
  window.readconGoogle = {setConsent}
  if (!disabled) start()
})()
