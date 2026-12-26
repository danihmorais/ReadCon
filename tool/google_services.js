// Bundled only for a configured production release. The consent UI owns activation.
(() => {
  if (location.origin !== 'https://danihmorais.github.io' ||
      !location.pathname.startsWith('/ReadCon/app/')) return
  const {measurement,version} = READCON_GOOGLE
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
  window.readconGoogle = {
    enable({analytics} = {}) {
      if (analytics === true && measurement) {
        window.dataLayer ??= []
        function gtag() { window.dataLayer.push(arguments) }
        if (!window.gtag) {
          window.gtag = gtag
          gtag('js',new Date())
          gtag('config',measurement,{
            allow_google_signals:false,
            allow_ad_personalization_signals:false,
            page_location:location.origin + '/ReadCon/app/',page_title:'ReadCon',
            page_referrer:'',readcon_version:version
          })
        }
        load('https://www.googletagmanager.com/gtag/js?id=' + measurement)
      }
    }
  }
})()
