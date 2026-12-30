(() => {
  const loading = document.getElementById('loading')
  const t = window.readconText
  function start(backupOnly) {
    window.readConBackupOnly = backupOnly
    window.readConReturnToInstall = () => location.reload()
    loading.hidden = false
    const script = document.createElement('script')
    const entry = document.getElementById('flutter-entry').content.querySelector('script')
    script.src = entry.getAttribute('src')
    script.onerror = () => {
      const retry = document.createElement('button')
      retry.textContent = t('pwaRetry')
      retry.onclick = () => location.reload()
      document.getElementById('loading-content').replaceChildren(t('bridgeGateFailure'), retry)
    }
    document.head.append(script)
  }

  // Installation in another window never grants this tab access to the editor.
  if (window.readConAppWindow() || window.readConPreview) {
    start(false)
    return
  }

  const panel = document.createElement('main')
  panel.id = 'install'
  panel.innerHTML = `
    <section>
      <header><img src="icons/readcon-84.png" width="52" height="52" alt="">ReadCon</header>
      <h1 data-label="bridgeGateTitle"></h1>
      <p data-label="bridgeGateIntro"></p>
      <ul>
        <li data-label="bridgeGateFree"></li><li data-label="bridgeGateOffline"></li>
        <li data-label="bridgeGateStore"></li><li data-label="bridgeGateUpdates"></li>
      </ul>
      <button id="install-app" hidden data-label="pwaInstall"></button>
      <div role="status"></div>
      <ol></ol>
      <p data-label="bridgeGateOpen"></p>
      <details>
        <summary data-label="bridgeGateBackup"></summary>
        <p data-label="gateTransfer"></p>
        <button id="export-browser" data-label="bridgeGateExport"></button>
      </details>
    </section>`
  for (const el of panel.querySelectorAll('[data-label]')) el.textContent = t(el.dataset.label)
  const button = panel.querySelector('#install-app')
  const steps = panel.querySelector('ol')
  const status = panel.querySelector('[role=status]')
  const paths = [
    'M12 15V2m-5 5 5-5 5 5M6 10H3v12h18V10h-3',
    'M3 3h18v18H3zM7 12h10M12 7v10',
    'M3 12l6 6L21 5',
  ]
  function instructions() {
    const mode = window.readConInstallMode()
    const ios = mode === 'ios' || mode === 'chrome-ios'
    const keys = ios
      ? [mode === 'ios' ? 'pwaIos' : 'pwaChromeIos', 'pwaAdd', 'pwaConfirm', 'pwaIosFallback']
      : mode === 'android' ? ['pwaAndroid', 'bridgeGateAndroid']
      : mode === 'mac' ? ['pwaMac', 'pwaDesktop']
      : mode === 'desktop' ? ['pwaDesktop'] : []
    button.hidden = mode !== 'prompt'
    steps.replaceChildren()
    keys.forEach((key, i) => {
      const item = document.createElement('li')
      if (ios && paths[i]) {
        item.innerHTML = `<svg aria-hidden="true" viewBox="0 0 24 24" fill="none"
          stroke="currentColor" stroke-width="2" stroke-linejoin="round"><path d="${paths[i]}"/></svg>`
      }
      item.append(t(key))
      steps.append(item)
    })
  }
  button.onclick = async () => {
    button.disabled = true
    status.textContent = t('pwaInstalling')
    const accepted = await window.readConInstall()
    if (accepted) window.readConPrepareOffline?.()
    status.textContent = accepted ? t('pwaPending') : ''
    button.disabled = false
    instructions()
  }
  window.addEventListener('beforeinstallprompt', instructions)
  panel.querySelector('#export-browser').onclick = () => {
    panel.remove()
    start(true)
  }
  instructions()
  document.body.append(panel)
  loading.hidden = true
})()
