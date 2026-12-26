// GIS popup codes are redeemed only by the configured backend. Never
// send the client secret or a refresh token to this browser.
window.readConGoogleCode = async (clientId, purpose, scope, hint) => {
  const endpoint = window.readConDriveWorker;
  if (!endpoint || !endpoint.startsWith('https://')) throw Error('config');
  const state = crypto.randomUUID();
  let timer;
  const result = await new Promise((resolve, reject) => {
    timer = setTimeout(() => reject(Error('authorization_timeout')), 120000);
    window.google.accounts.oauth2.initCodeClient({
      client_id: clientId, ux_mode: 'popup', state,
      scope: 'openid email ' + scope,
      include_granted_scopes: false,
      ...(hint ? {login_hint: hint} : {select_account: true}),
      callback: resolve,
      error_callback: error => reject(Error(error.type)),
    }).requestCode();
  }).finally(() => clearTimeout(timer));
  if (result.error || !result.code || result.state !== state) throw Error('access_denied');
  const response = await fetch(endpoint + '/popup', {
    method: 'POST', cache: 'no-store', redirect: 'error',
    headers: {'Content-Type': 'application/json', 'X-Requested-With': 'ReadCon'},
    body: JSON.stringify({code: result.code, purpose}),
    signal: AbortSignal.timeout(20000),
  });
  if (!response.ok) throw Error('access_denied');
  const token = await response.json();
  if (!token.access_token || !token.session || !(token.expires_in > 60)) throw Error('access_denied');
  return token;
};

window.readConGoogleSession = async (clientId, session, close = false) => {
  const endpoint = window.readConDriveWorker;
  if (!session || !endpoint?.startsWith('https://')) return false;
  const response = await fetch(endpoint + (close ? '/disconnect' : '/session'), {
    method:'POST', cache:'no-store', redirect:'error', credentials:'omit',
    headers:{'Content-Type':'application/json'}, body:JSON.stringify({clientId,session}),
    signal:AbortSignal.timeout(10000),
  });
  if (response.status === 401 || response.status === 403) return false;
  if (!response.ok) throw Error('Drive OAuth HTTP ' + response.status);
  return !close && (await response.json()).active === true;
};

function readConDriveReturn() {
  try {
    const saved = JSON.parse(sessionStorage.getItem('readcon.oauth.return'));
    if (saved?.expires > Date.now() && saved.endpoint === window.readConDriveWorker &&
        ['google', 'microsoft'].includes(saved.provider)) return saved;
    sessionStorage.removeItem('readcon.oauth.return');
  } catch {}
  return null;
}

window.readConReturningDrive = () => readConDriveReturn()?.provider ?? '';

function driveDeadline(promise, milliseconds, onTimeout) {
  let timer;
  const deadline = new Promise((_, reject) => {
    timer = setTimeout(() => {
      reject(new Error('drive_timeout'));
      onTimeout?.();
    }, milliseconds);
  });
  return Promise.race([promise, deadline]).finally(() => clearTimeout(timer));
}

function createDriveBridge(microsoft) {
  const t = (pt, en) => window.readconDevice?.read('language') === 'en' ? en : pt;
  const scope = microsoft ? 'offline_access https://graph.microsoft.com/Files.ReadWrite.AppFolder' : 'https://www.googleapis.com/auth/drive.appdata';
  const key = microsoft ? 'readcon.microsoft.drive.session' : 'readcon.google.drive.session';
  const storageKey = id => microsoft ? 'microsoft:' + id : id;
  const sdkToken = (id, interactive) => microsoft
    ? window.readConMsalToken(id, interactive)
    : interactive ? authorize(id) : Promise.resolve('');
  async function direct(id, interactive) {
    try {
      return await sdkToken(id, interactive);
    } catch (error) {
      if (!interactive || !['popup_failed_to_open', 'popup_window_error', 'empty_window_error']
          .includes(error.errorCode || error.message)) throw error;
      const dialog = document.createElement('dialog');
      const retry = document.createElement('button');
      const cancel = document.createElement('button');
      retry.textContent = microsoft ? t('Continuar com OneDrive', 'Continue with OneDrive') : t('Continuar com Google Drive', 'Continue with Google Drive');
      cancel.textContent = t('Cancelar', 'Cancel');
      dialog.append(retry, cancel);
      document.body.append(dialog);
      try {
        return await new Promise((resolve, reject) => {
          const timer = setTimeout(() => reject(new Error('drive_timeout')), 120000);
          dialog.oncancel = cancel.onclick = () => {
            clearTimeout(timer);
            reject(new Error('authorization_cancelled'));
          };
          retry.onclick = () => {
            clearTimeout(timer);
            dialog.close();
            resolve(sdkToken(id, true));
          };
          dialog.showModal();
        });
      } finally {
        dialog.remove();
      }
    }
  }

  let memory;
  let pending;
  let invalidation;

  async function transaction(mode, action) {
    let abandoned = false;
    const opening = new Promise((resolve, reject) => {
      const open = indexedDB.open('readcon-drive-session', 1);
      open.onupgradeneeded = () => open.result.createObjectStore('sessions');
      open.onerror = () => reject(open.error);
      open.onblocked = () => {
        abandoned = true;
        reject(new Error('blocked'));
      };
      open.onsuccess = () => {
        if (abandoned) open.result.close();
        else resolve(open.result);
      };
    });
    const db = await driveDeadline(opening, 10000, () => { abandoned = true; });
    try {
      const tx = db.transaction('sessions', mode);
      const result = new Promise((resolve, reject) => {
        tx.onabort = () => reject(tx.error);
        const request = action(tx.objectStore('sessions'));
        tx.oncomplete = () => resolve(request.result);
      });
      return await driveDeadline(result, 10000, () => {
        try { tx.abort(); } catch {}
      });
    } finally {
      db.close();
    }
  }

  async function removeRecord(clientId, id) {
    await transaction('readwrite', store => {
      const request = store.get(clientId);
      request.onsuccess = () => {
        if (request.result?.id === id) store.delete(clientId);
      };
      return request;
    });
  }

  function clearSession() {
    try { sessionStorage.removeItem(key); } catch {}
  }

  async function persist(name, session) {
    const secret = await crypto.subtle.generateKey(
      {name: 'AES-GCM', length: 256}, false, ['encrypt', 'decrypt']
    );
    const iv = crypto.getRandomValues(new Uint8Array(12));
    const bytes = new TextEncoder().encode(JSON.stringify(session));
    const data = await crypto.subtle.encrypt({name: 'AES-GCM', iv}, secret, bytes);
    const id = crypto.randomUUID();
    await transaction('readwrite', store =>
      store.put({id, secret, iv, data}, name));
    return id;
  }

  async function decrypt(record) {
    const bytes = await crypto.subtle.decrypt(
      {name: 'AES-GCM', iv: record.iv}, record.secret, record.data
    );
    return JSON.parse(new TextDecoder().decode(bytes));
  }

  async function save(session) {
    memory = session;
    try {
      session.id = await persist(storageKey(session.clientId), session);
      clearSession();
    } catch {
      try { sessionStorage.setItem(key, JSON.stringify(session)); } catch {}
    }
  }

  function valid(session, clientId) {
    return session?.clientId === clientId && session.token &&
      Number.isFinite(session.expiresAt) && session.expiresAt > Date.now() + 60000;
  }

  async function restore(clientId) {
    await invalidation;
    let previous;
    try { previous = JSON.parse(sessionStorage.getItem(key)); } catch {}
    try {
      const record = await transaction('readonly', store => store.get(storageKey(clientId)));
      if (record) {
        clearSession();
        try {
          const session = await decrypt(record);
          if (valid(session, clientId)) {
            memory = {...session, id: record.id};
            return session.token;
          }
        } catch {}
        memory = undefined;
        await removeRecord(storageKey(clientId), record.id);
        return '';
      }
      if (memory?.id) memory = undefined;
    } catch (error) {
      if (error?.message === 'drive_timeout') throw error;
    }
    if (valid(memory, clientId)) return memory.token;
    if (valid(previous, clientId)) {
      await save(previous);
      return previous.token;
    }
    clearSession();
    return '';
  }

  const forget = token => {
    if (memory?.token !== token) return;
    const {clientId, id} = memory;
    memory = undefined;
    clearSession();
    if (id) invalidation = removeRecord(storageKey(clientId), id).catch(() => {});
    return invalidation;
  };

  const endpoint = window.readConDriveWorker;
  const deviceKey = clientId => 'offline:' + endpoint + ':' + storageKey(clientId);
  const encode = data => btoa(String.fromCharCode(...new Uint8Array(data)))
    .replaceAll('+', '-').replaceAll('/', '_').replaceAll('=', '');
  const nonce = () => encode(crypto.getRandomValues(new Uint8Array(32)));

  async function request(path, clientId, fields) {
    const url = new URL(endpoint);
    if (url.protocol !== 'https:' || url.origin !== endpoint) throw new Error('invalid_worker');
    const response = await fetch(endpoint + (microsoft ? '/microsoft' : '') + path, {
      method: 'POST', headers: {'Content-Type': 'application/json'},
      body: JSON.stringify({clientId, ...fields}),
      cache: 'no-store', redirect: 'error', credentials: 'omit',
      signal: AbortSignal.timeout(20000),
    });
    if (path === '/status' && response.status === 404) return {enabled: false};
    if (response.status === 401 && path === '/refresh') return null;
    if (!response.ok) throw new Error('Drive OAuth HTTP ' + response.status);
    return response.json();
  }

  function browserChoice(target, start, fallback, cancel) {
    const dialog = document.createElement('dialog');
    const title = document.createElement('h2');
    const message = document.createElement('p');
    const chrome = document.createElement('a');
    const here = document.createElement('button');
    const close = document.createElement('button');
    title.textContent = microsoft ? t('Conectar ao OneDrive', 'Connect to OneDrive') : t('Conectar ao Google Drive', 'Connect to Google Drive');
    dialog.setAttribute('aria-label', title.textContent);
    dialog.style.cssText = 'width:min(320px,80vw);padding:20px;border:none;border-radius:18px;font:16px/1.4 system-ui;box-shadow:0 8px 36px #0004';
    title.style.cssText = 'font-size:20px;margin:0';
    message.setAttribute('role', 'status');
    message.textContent = t('Se você já entrou na sua conta no Chrome, pode usar essa sessão. Depois, volte ao ReadCon.', 'If you are already signed in to Chrome, you can use that session. Then return to ReadCon.');
    chrome.textContent = t('Continuar no Chrome', 'Continue in Chrome');
    chrome.href = target.replace(/^https:/, 'googlechromes:');
    chrome.referrerPolicy = 'no-referrer';
    chrome.onclick = () => {
      start();
      message.textContent = t('Conclua o login no Chrome. Se o retorno não for automático, volte ao ReadCon. Se o Chrome não abrir, continue na janela atual.', 'Finish signing in to Chrome. Return to ReadCon if it does not reopen automatically. If Chrome does not open, continue in this window.');
    };
    here.textContent = t('Continuar na janela atual', 'Continue in this window');
    here.onclick = fallback;
    close.textContent = t('Cancelar', 'Cancel');
    dialog.oncancel = close.onclick = cancel;
    for (const item of [chrome, here, close]) {
      item.style.cssText = 'display:block;box-sizing:border-box;width:100%;padding:12px 4px;margin-top:8px;border:none;border-radius:10px;font:600 16px system-ui;text-align:center;text-decoration:none;cursor:pointer';
    }
    chrome.style.background = '#173b68';
    chrome.style.color = 'white';
    close.style.background = 'transparent';
    dialog.append(title, message, chrome, here, close);
    document.body.append(dialog);
    dialog.showModal();
    return dialog;
  }

  async function connect(clientId, offerChrome = true) {
    const standalone = navigator.standalone ||
      ['standalone', 'fullscreen', 'minimal-ui', 'window-controls-overlay']
        .some(mode => matchMedia('(display-mode: ' + mode + ')').matches);
    const proof = standalone ? nonce() : null;
    const state = proof ? 's.' + encode(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(proof))) : nonce();
    const verifier = nonce();
    const provider = microsoft ? 'microsoft' : 'google';
    const callback = new URL(microsoft ? 'onedrive-callback.html' : 'drive-callback.html', document.baseURI);
    const challenge = encode(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(verifier)));
    const params = new URLSearchParams({
      client_id: clientId, scope: microsoft ? scope : 'openid email ' + scope, response_type: 'code',
      ...(microsoft ? {response_mode: 'query'} : {access_type: 'offline'}),
      redirect_uri: callback.href,
      prompt: microsoft ? 'select_account' : 'consent', state,
      code_challenge: challenge, code_challenge_method: 'S256',
    });
    const target = (microsoft
      ? 'https://login.microsoftonline.com/common/oauth2/v2.0/authorize?'
      : 'https://accounts.google.com/o/oauth2/v2/auth?') + params;
    const ios = /iPhone|iPad|iPod/i.test(navigator.userAgent) ||
      (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
    const choose = offerChrome && standalone && ios && typeof HTMLDialogElement === 'function';
    const mobile = ios || /Android/i.test(navigator.userAgent) || standalone;
    let popup;
    let channel;
    if (!mobile && typeof BroadcastChannel === 'function') {
      try {
        channel = new BroadcastChannel('readcon-drive-' + state);
        popup = window.open('about:blank', '_blank', 'popup,width=530,height=680');
      } catch {}
    }
    if (!popup || popup.closed) {
      channel?.close();
      if (!choose) sessionStorage.setItem('readcon.oauth.pending', JSON.stringify({
        state, verifier, clientId, provider, endpoint, callback: callback.pathname,
        expires: Date.now() + 600000,
      }));
      let dialog;
      try {
        const code = await new Promise((resolve, reject) => {
          let checking = false;
          let poll;
          const controller = new AbortController();
          const options = {signal: controller.signal};
          const finish = (code, fallback = false) => {
            controller.abort();
            clearTimeout(timeout);
            clearInterval(poll);
            if (code || fallback) resolve(code);
            else reject(new Error('authorization_cancelled'));
          };
          const timeout = setTimeout(() => finish(null), 180000);
          const check = async (event) => {
            if (checking || document.hidden) return;
            checking = true;
            try {
              for (let i = 0; i < 4 && !controller.signal.aborted; i++) {
                const result = await request('/claim', clientId, {proof});
                if (result.ready) return finish(result.code);
                if (choose || !event) return;
                await new Promise(done => setTimeout(done, 750));
              }
              if (!document.hidden) finish(null);
            } catch {
              if (!choose) finish(null);
            } finally {
              checking = false;
            }
          };
          const start = () => {
            if (poll) return;
            // Only signal readiness. The original app still proves ownership to /claim.
            try {
              const ready = new BroadcastChannel('readcon-drive-' + state);
              controller.signal.addEventListener('abort', () => ready.close());
              ready.onmessage = () => {
                window.focus();
                void check();
              };
            } catch {} // Separate browser storage still uses focus and polling.
            poll = setInterval(check, 5000);
            window.addEventListener('focus', check, options);
            document.addEventListener('visibilitychange', check, options);
          };
          if (choose) {
            dialog = browserChoice(target, start, () => finish(null, true), () => finish(null));
            return;
          }
          if (proof) start();
          window.addEventListener('pageshow', event => {
            if (event.persisted) finish(null);
          }, options);
          location.assign(target);
        });
        if (!code) return connect(clientId, false);
        return request('/exchange', clientId, {code, verifier, callback: callback.pathname});
      } finally {
        dialog?.remove();
        if (!choose) sessionStorage.removeItem('readcon.oauth.pending');
      }
    }
    let timer;
    try {
      const code = await new Promise((resolve, reject) => {
        timer = setTimeout(() => reject(new Error('authorization_timeout')), 180000);
        channel.onmessage = ({data}) => {
          if (data?.state !== state) return;
          if (data.code) resolve(data.code);
          else reject(new Error('access_denied'));
        };
        popup.opener = null;
        popup.location.replace(target);
      });
      return await request('/exchange', clientId, {code, verifier, callback: callback.pathname});
    } finally {
      clearTimeout(timer);
      channel.close();
      if (!popup.closed) popup.close();
    }
  }

  async function remember(clientId, result) {
    try {
      await persist(deviceKey(clientId), {session: result.session});
    } catch (error) {
      await request('/disconnect', clientId, {session: result.session});
      throw error;
    }
    return cacheToken(clientId, result);
  }

  async function resume(clientId, saved) {
    sessionStorage.removeItem('readcon.oauth.return');
    if (saved.clientId !== clientId || !saved.code) throw new Error('access_denied');
    const result = await request('/exchange', clientId, {
      code: saved.code, verifier: saved.verifier, callback: saved.callback,
    });
    return remember(clientId, result);
  }

  async function offlineToken(clientId, interactive) {
    const name = deviceKey(clientId);
    let record;
    try {
      record = await transaction('readonly', store => store.get(name));
    } catch (error) {
      if (error?.message === 'drive_timeout') throw error;
      return direct(clientId, interactive);
    }
    let result;
    if (record) {
      const {session} = await decrypt(record);
      result = await request('/refresh', clientId, {session});
      if (!result) {
        await removeRecord(name, record.id);
        return interactive ? remember(clientId, await connect(clientId)) : '';
      }
    } else {
      if (microsoft && !(await request('/status', clientId, {})).enabled) {
        return direct(clientId, interactive);
      }
      if (!interactive) return '';
      return remember(clientId, await connect(clientId));
    }
    return cacheToken(clientId, result);
  }

  async function cacheToken(clientId, result) {
    const token = result.access_token;
    const expiresAt = Date.now() + Number(result.expires_in) * 1000;
    if (!token || !Number.isFinite(expiresAt)) throw new Error('invalid_response');
    await save({clientId, token, expiresAt, managed:true});
    return token;
  }

  const disconnect = async clientId => {
    if (pending) await pending.result.catch(() => {});
    if (!microsoft) await restore(clientId);
    if (!microsoft && memory?.clientId === clientId && memory.popupSession) {
      await window.readConGoogleSession(clientId, memory.popupSession, true);
    }
    if (endpoint) {
      const name = deviceKey(clientId);
      const record = await transaction('readonly', store => store.get(name)).catch(error => {
        if (microsoft || !memory?.popupSession) throw error;
        return null;
      });
      if (record) {
        const {session} = await decrypt(record);
        await request('/disconnect', clientId, {session});
        await removeRecord(name, record.id);
      }
    }
    await transaction('readwrite', store => store.delete(storageKey(clientId))).catch(() => {});
    clearSession();
    memory = undefined;
    if (microsoft) return;
    try { localStorage.removeItem('readcon.google.drive.account.' + clientId); } catch {}
  };

  const acquire = async (clientId, interactive) => {
    const returned = interactive && endpoint && readConDriveReturn();
    if (returned && returned.provider === (microsoft ? 'microsoft' : 'google')) {
      return resume(clientId, returned);
    }
    const saved = await restore(clientId);
    if (saved && endpoint && !microsoft && memory?.managed) {
      const name = deviceKey(clientId);
      const record = await transaction('readonly', store => store.get(name));
      if (record) {
        const {session} = await decrypt(record);
        const status = await request('/session', clientId, {session});
        if (status.active === true) return memory?.token === saved ? saved : '';
        await removeRecord(name, record.id);
      }
      await forget(saved);
      if (!interactive) return '';
    } else if (saved && !microsoft) {
      const cached = memory;
      if (await window.readConGoogleSession(clientId, cached?.popupSession)) {
        if (memory?.token === saved && memory.popupSession === cached.popupSession) return saved;
        return '';
      }
      await forget(saved);
      if (!interactive) return '';
    } else if (saved) return saved;
    if (pending?.clientId === clientId) return pending.result;


    const result = endpoint ? offlineToken(clientId, interactive) : direct(clientId, interactive);
    pending = { clientId, result };
    try {
      return await result;
    } finally {
      if (pending?.result === result) pending = undefined;
    }
  };

  async function authorize(clientId) {

    const hintKey = 'readcon.google.drive.account.' + clientId;
    let hint;
    try { hint = localStorage.getItem(hintKey); } catch {}
    if (!window.google?.accounts?.oauth2) await driveDeadline(window.readConAssets.google(), 15000);
    const response = await window.readConGoogleCode(clientId, 'drive', scope, hint);
    const token = response.access_token;
    const expiresAt = Date.now() + Number(response.expires_in) * 1000;
    if (Number.isFinite(expiresAt) && expiresAt > Date.now() + 60000) {
      await save({clientId, token, expiresAt, popupSession:response.session});
    }
    try {
      const info = await fetch('https://openidconnect.googleapis.com/v1/userinfo', {
        headers: { Authorization: 'Bearer ' + token },
        cache: 'no-store',
        signal: AbortSignal.timeout(5000),
      });
      if (info.ok) {
        const { sub } = await info.json();
        if (sub) localStorage.setItem(hintKey, sub);
      }
    } catch {}
    return token;
  }
  return {acquire, forget, disconnect};
}

(() => {
  const google = createDriveBridge(false);
  window.readConDriveToken = google.acquire;
  window.readConForgetDriveToken = google.forget;
  window.readConDisconnectDrive = google.disconnect;
})();
