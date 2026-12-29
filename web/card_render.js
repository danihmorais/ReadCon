// Flutter's SelectionArea cannot observe selections inside HTML platform views.
const cardSelectionHosts = new WeakMap()
let lastCardHost
function selectedCardHost(node) {
  while (node && !cardSelectionHosts.has(node)) node = node.parentNode
  return node
}
function updateCardSelection() {
  const selection = window.getSelection()
  const host = selection && !selection.isCollapsed && selectedCardHost(selection.anchorNode)
  const current = host && host.isConnected && selectedCardHost(selection.focusNode) === host
    ? host : null
  const previous = lastCardHost?.deref()
  if (previous && previous !== current && previous.isConnected) {
    cardSelectionHosts.get(previous)('')
  }
  lastCardHost = current ? new WeakRef(current) : null
  if (current) cardSelectionHosts.get(current)(selection.toString().trim())
}
window.readconWatchCardSelection = (host, listener) => {
  cardSelectionHosts.set(host, listener)
  document.addEventListener('selectionchange', updateCardSelection)
}

const cardRenders = new WeakMap()
window.readconRender = async function (host, source, math, size, measure, color) {
  host.style.cssText = 'overflow:auto;box-sizing:border-box;padding:10px;border-radius:8px;background:#0d1117;color:#eee'
  if (measure) host.style.cssText = 'white-space:nowrap;overflow:auto;color:' + color
  if (cardSelectionHosts.has(host)) {
    host.style.userSelect = 'text'
    host.style.webkitUserSelect = 'text'
  }
  host.style.fontSize = size + 'px'
  host.textContent = source
  const render = {}
  cardRenders.set(host, render)
  if (window.readConAssets) {
    try {
      await (math ? window.readConAssets.math() : window.readConAssets.code())
    } catch (error) {
      // The original text remains readable even if an asset is unavailable.
      console.warn(error)
    }
    if (cardRenders.get(host) !== render) return
  }
  if (math && window.katex) {
    katex.render(source, host, {displayMode:!measure, throwOnError:false, trust:false, maxSize:20, maxExpand:500})
  } else if (!math && window.hljs) {
    const code = document.createElement('code')
    code.style.whiteSpace = 'pre-wrap'
    if (/^\s*(?:export\s+(?:default\s+)?)?(?:async\s+)?function\s+[\w$]+\s*\([^)]*\)\s*\{/.test(source)) {
      code.className = 'language-javascript'
    }
    code.textContent = source
    host.replaceChildren(code)
    hljs.highlightElement(code)
  }
  if (measure) {
    const sample = host.cloneNode(true)
    sample.style.cssText += ';position:fixed;visibility:hidden;width:max-content;height:auto;left:0;top:0'
    document.body.append(sample)
    try {
      const resize = () => {
        const rect = sample.getBoundingClientRect()
        if (cardRenders.get(host) === render) measure(Math.ceil(rect.width), Math.ceil(rect.height))
      }
      resize()
      if (document.fonts) {
        await document.fonts.ready
        resize()
      }
    } finally {
      sample.remove()
    }
  }
}

window.readconPhoto = async function () {
  const stream = await navigator.mediaDevices.getUserMedia({video:{facingMode:{ideal:'environment'}}})
  const dialog = document.createElement('dialog')
  try {
    const video = document.createElement('video')
    video.playsInline = true
    video.muted = true
    video.style.cssText = 'display:block;max-width:75vw;max-height:65vh'
    video.srcObject = stream
    dialog.append(video)
    const t = globalThis.readconText
    dialog.setAttribute('aria-label', t('editorCamera'))
    video.setAttribute('aria-label', t('bridgeCameraPreview'))
    for (const [action, name] of [
      ['cancel', t('cancel')],
      ['capture', t('editorCamera')]
    ]) {
      const button = document.createElement('button')
      button.textContent = name
      button.style.cssText = 'font-size:16px;padding:12px;margin:8px'
      if (action === 'capture') {
        button.disabled = true
        video.onplaying = () => { button.disabled = false }
      }
      button.onclick = () => dialog.close(action)
      dialog.append(button)
    }
    document.body.append(dialog)
    const closed = new Promise(resolve => dialog.onclose = resolve)
    dialog.showModal()
    await Promise.race([video.play(), closed])
    await closed
    if (dialog.returnValue !== 'capture') return ''
    const canvas = document.createElement('canvas')
    canvas.width = video.videoWidth
    canvas.height = video.videoHeight
    canvas.getContext('2d').drawImage(video,0,0)
    return canvas.toDataURL('image/jpeg',0.86).split(',')[1]
  } finally {
    stream.getTracks().forEach(track => track.stop())
    dialog.remove()
  }
}

window.readconCache = async function (clear) {
  let size = 0
  const root = new URL('.', document.baseURI)
  for (const key of await caches.keys()) {
    if (!key.startsWith('readcon-pwa-')) continue
    // Legacy names have no scope. Keep checking their entries individually.
    if (key.includes(':') && !key.startsWith('readcon-pwa-' + encodeURIComponent(root.href) + ':')) continue
    const cache = await caches.open(key)
    for (const request of await cache.keys()) {
      if (!request.url.startsWith(root.href)) continue
      if (clear && await cache.delete(request)) continue
      const response = await cache.match(request)
      if (response) size += (await response.blob()).size
    }
  }
  return size
}
