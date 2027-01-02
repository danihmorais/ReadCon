(() => {
  const key = 'readcon.device.lock.v1'
  const t = name => globalThis.readconText(name)
  const random = n => crypto.getRandomValues(new Uint8Array(n))
  const encode = data => btoa(String.fromCharCode(...new Uint8Array(data)))
  const decode = data => Uint8Array.from(atob(data), c => c.charCodeAt(0))
  const read = () => {
    const raw = localStorage.getItem(key)
    if (raw === null) return null
    const value = JSON.parse(raw)
    if (!value?.salt || !value.hash || decode(value.salt).length !== 16 ||
        decode(value.hash).length !== 32) throw Error()
    return value
  }
  async function derive(password, salt) {
    const material = await crypto.subtle.importKey('raw', new TextEncoder().encode(password),
      'PBKDF2', false, ['deriveBits'])
    return encode(await crypto.subtle.deriveBits({
      name: 'PBKDF2', hash: 'SHA-256', salt: decode(salt), iterations: 600000
    }, material, 256))
  }
  const extensions = salt => ({prf: {eval: {first: decode(salt)}}})
  async function proof(credential) {
    const result = credential?.getClientExtensionResults().prf?.results?.first
    if (result?.byteLength !== 32) throw Error()
    return encode(await crypto.subtle.digest('SHA-256', result))
  }
  async function verifyDevice(device) {
    const credential = await navigator.credentials.get({publicKey: {
      challenge: random(32), userVerification: 'required',
      allowCredentials: [{type: 'public-key', id: decode(device.id), transports: ['internal']}],
      extensions: extensions(device.salt)
    }})
    if (!credential || encode(credential.rawId) !== device.id) throw Error()
    return proof(credential)
  }
  async function enroll() {
    const salt = encode(random(32))
    const credential = await navigator.credentials.create({publicKey: {
      rp: {name: 'ReadCon'}, challenge: random(32),
      user: {id: random(32), name: 'ReadCon', displayName: 'ReadCon'},
      pubKeyCredParams: [{type: 'public-key', alg: -7}, {type: 'public-key', alg: -257}],
      authenticatorSelection: {authenticatorAttachment: 'platform',
        residentKey: 'preferred', userVerification: 'required'},
      extensions: extensions(salt)
    }})
    const prf = credential?.getClientExtensionResults().prf
    if (!prf?.enabled && !prf?.results) throw Error()
    const device = {id: encode(credential.rawId), salt}
    device.hash = await (prf.results?.first ? proof(credential) : verifyDevice(device))
    return device
  }

  let active, launch, failures = 0, retry = 0
  function close() {
    if (!active) return
    active.querySelectorAll('input').forEach(input => { input.value = '' })
    active.close()
    active.remove()
    active = null
  }
  function enter() {
    failures = retry = 0
    close()
    const run = launch
    launch = null
    return run?.()
  }
  function lock() {
    if (active?.dataset.mode === 'unlock') {
      active.querySelector('input').value = ''
      return
    }
    try {
      if (read()) show('unlock')
      else if (active) close()
    } catch { show('error') }
  }
  function show(mode) {
    close()
    const dialog = active = document.createElement('dialog')
    dialog.id = 'readcon-lock'
    dialog.dataset.mode = mode
    dialog.setAttribute('aria-labelledby', 'lock-title')
    for (const type of ['keydown', 'keyup', 'keypress']) {
      dialog.addEventListener(type, event => event.stopPropagation())
    }
    const form = document.createElement('form')
    dialog.append(form)
    function add(tag, label) {
      const el = document.createElement(tag)
      if (label) el.textContent = label
      form.append(el)
      return el
    }
    const unlock = mode === 'unlock'
    const create = mode === 'create'
    const change = mode === 'change'
    const fixed = unlock || mode === 'error'
    const record = mode === 'error' ? null : read()
    add('strong', 'ReadCon')
    add('h2', unlock ? t('bridgeLockUnlock') : t('bridgeLockTitle')).id = 'lock-title'
    dialog.oncancel = event => {
      event.preventDefault()
      if (!fixed && !busy) close()
    }
    let busy = false
    if (mode === 'error') {
      add('p', t('bridgeLockError'))
      document.body.append(dialog)
      dialog.showModal()
      return
    }
    if (create || change) add('p', t('bridgeLockInfo'))
    if (mode === 'manage') add('p', t('bridgeLockManage'))
    function field(label, autocomplete) {
      const input = add('input')
      input.type = 'password'
      input.autocomplete = autocomplete
      input.placeholder = label
      input.setAttribute('aria-label', label)
      input.maxLength = 256
      input.required = true
      return input
    }
    const current = create ? null : field(unlock ? t('bridgeLockPassword') : t('bridgeLockCurrent'), 'current-password')
    const next = create || change ? field(t('bridgeLockNew'), 'new-password') : null
    const confirm = next ? field(t('bridgeLockConfirm'), 'new-password') : null
    const message = add('output')
    message.setAttribute('role', 'alert')
    function button(text, action, primary = false) {
      const btn = add('button', text)
      btn.type = primary ? 'submit' : 'button'
      if (action) btn.onclick = () => perform(action)
      return btn
    }
    function save(value) {
      if (active !== dialog || JSON.stringify(read()) !== JSON.stringify(record)) throw Error()
      if (value) localStorage.setItem(key, JSON.stringify(value))
      else localStorage.removeItem(key)
      close()
    }
    let update, checking = false
    async function perform(action) {
      if (busy || active !== dialog) return
      if (action === 'cancel') return close()
      if (action === 'now') return lock()
      if (action === 'change') return show('change')
      if (action !== 'device' && !form.reportValidity()) return
      if (next && (next.value.trim().length < 8 || next.value !== confirm.value)) {
        message.textContent = t('bridgeLockMismatch')
        return
      }
      if (action !== 'device' && Date.now() < retry) {
        message.textContent = t('bridgeLockWait')
        return
      }
      busy = true
      message.textContent = ''
      form.querySelectorAll('button, input').forEach(el => { el.disabled = true })
      let devicePrompt = action === 'device'
      try {
        if (devicePrompt) {
          if (await verifyDevice(record.device) !== record.device.hash) throw Error()
        } else if (record) {
          const valid = await derive(current.value, record.salt) === record.hash
          current.value = ''
          if (!valid) {
            if (++failures >= 5) retry = Date.now() + 5000
            message.textContent = t('bridgeLockWrong')
            return
          }
          failures = retry = 0
        }
        if (active !== dialog || JSON.stringify(read()) !== JSON.stringify(record)) return
        if (unlock) {
          if (!document.hidden) enter()
        } else if (next) {
          const salt = encode(random(16))
          const hash = await derive(next.value, salt)
          save({salt, hash, device: record?.device})
          show('manage')
        } else if (action === 'remove') {
          save(null)
        } else if (action === 'toggle') {
          devicePrompt = !record.device
          const device = record.device ? undefined : await enroll()
          save({...record, device})
          show('manage')
        }
      } catch {
        message.textContent = devicePrompt ? t('bridgeLockDeviceError') : t('bridgeLockError')
      } finally {
        busy = false
        form.querySelectorAll('button, input').forEach(el => { el.disabled = false })
        if (update) update.disabled = checking
      }
    }
    form.onsubmit = event => {
      event.preventDefault()
      perform(unlock ? 'unlock' : 'save')
    }
    if (unlock) {
      button(t('bridgeLockUnlock'), null, true)
      if (record.device) button(t('bridgeLockDevice'), 'device')
      if (!globalThis.readConPreview && globalThis.readConCheckForUpdates) {
        update = button(t('bridgeLockCheckUpdate'))
        const status = add('output')
        status.setAttribute('role', 'status')
        let ready = false
        update.onclick = async () => {
          if (busy || checking || active !== dialog) return
          checking = update.disabled = true
          try {
            if (ready) {
              if (!await globalThis.readConActivatePwaUpdate()) throw Error()
              // controllerchange reloads the locked app. Allow retry if it stalls.
              await new Promise(resolve => setTimeout(resolve, 10000))
              throw Error()
            }
            status.textContent = t('bridgeLockChecking')
            let result = await globalThis.readConCheckForUpdates()
            if (result === 'downloading') {
              status.textContent = t('bridgeLockDownloading')
              for (let i = 0; i < 120; i++) {
                await new Promise(resolve => setTimeout(resolve, 500))
                if (active !== dialog) return
                result = globalThis.readConUpdateProgress()
                if (['available', 'error', 'current'].includes(result)) break
              }
            }
            if (result !== 'available' && result !== 'current') throw Error()
            ready = result === 'available'
            status.textContent = ready ? '' : t('bridgeLockUpToDate')
          } catch {
            ready = false
            status.textContent = t('bridgeLockUpdateError')
          } finally {
            checking = false
            update.disabled = busy
            update.textContent = ready ? t('bridgeLockApply') : t('bridgeLockCheckUpdate')
          }
        }
      }
    } else {
      if (next) button(create ? t('bridgeLockCreate') : t('bridgeLockChange'), null, true)
      else {
        button(t('bridgeLockChange'), 'change')
        if (record.device) button(t('bridgeLockDisable'), 'toggle')
        else {
          const enable = button(t('bridgeLockEnable'), 'toggle')
          enable.disabled = true
          Promise.resolve(globalThis.PublicKeyCredential?.isUserVerifyingPlatformAuthenticatorAvailable?.())
            .catch(() => false).then(ok => {
              if (ok) enable.disabled = false
              else enable.replaceWith(document.createTextNode(t('bridgeLockUnsupported')))
            })
        }
        button(t('bridgeLockRemove'), 'remove').className = 'danger'
        button(t('bridgeLockNow'), 'now')
      }
      button(t('cancel'), 'cancel')
    }
    document.body.append(dialog)
    dialog.showModal()
  }

  globalThis.readconLock = {
    settings() {
      if (active) return
      try { show(read() ? 'manage' : 'create') }
      catch { show('error') }
    },
    start(run) {
      launch = run
      document.addEventListener('visibilitychange', () => { if (document.hidden) lock() })
      addEventListener('pagehide', lock)
      addEventListener('storage', event => {
        if (event.key === key || event.key === null) {
          close()
          lock()
          if (!active && launch) enter()
        }
      })
      lock()
      if (!active) return enter()
    }
  }
})()
