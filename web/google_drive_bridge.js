function createDriveBridge(microsoft) {
  const scope = microsoft ? 'offline_access https://graph.microsoft.com/Files.ReadWrite.AppFolder' : 'https://www.googleapis.com/auth/drive.appdata';
  const key = microsoft ? 'readcon.microsoft.drive.session' : 'readcon.google.drive.session';
  const storageKey = id => microsoft ? 'microsoft:' + id : id;
  const direct = (id, interactive) => microsoft
    ? window.readConMsalToken(id, interactive)
    : interactive ? authorize(id) : Promise.resolve('');
  let memory;
  let pending;
  let invalidation;

  async function transaction(mode, action) {
    const db = await new Promise((resolve, reject) => {
      const open = indexedDB.open('readcon-drive-session', 1);
      open.onupgradeneeded = () => open.result.createObjectStore('sessions');
      open.onerror = () => reject(open.error);
      open.onblocked = () => reject(new Error('blocked'));
      open.onsuccess = () => resolve(open.result);
    });
    try {
      return await new Promise((resolve, reject) => {
        const tx = db.transaction('sessions', mode);
        tx.onabort = () => reject(tx.error);
        const request = action(tx.objectStore('sessions'));
        tx.oncomplete = () => resolve(request.result);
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
    } catch {}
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

  async function connect(clientId) {
    const state = nonce();
    const verifier = nonce();
    const popup = window.open('about:blank', '_blank', 'popup,width=530,height=680');
    if (!popup) throw new Error('popup_failed_to_open');
    const channel = new BroadcastChannel('readcon-drive-' + state);
    let timer;
    try {
      const challenge = encode(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(verifier)));
      const params = new URLSearchParams({
        client_id: clientId, scope, response_type: 'code',
        ...(microsoft ? {response_mode: 'query'} : {access_type: 'offline'}),
        redirect_uri: new URL(microsoft ? 'onedrive-callback.html' : 'drive-callback.html', document.baseURI).href,
        prompt: microsoft ? 'select_account' : 'consent', state, code_challenge: challenge, code_challenge_method: 'S256',
      });
      const code = await new Promise((resolve, reject) => {
        timer = setTimeout(() => reject(new Error('authorization_timeout')), 180000);
        channel.onmessage = ({data}) => {
          if (data?.state !== state) return;
          if (data.code) resolve(data.code);
          else reject(new Error('access_denied'));
        };
        popup.opener = null;
        const authorizeUrl = microsoft
          ? 'https://login.microsoftonline.com/common/oauth2/v2.0/authorize?'
          : 'https://accounts.google.com/o/oauth2/v2/auth?';
        popup.location.replace(authorizeUrl + params);
      });
      return await request('/exchange', clientId, {code, verifier});
    } finally {
      clearTimeout(timer);
      channel.close();
      if (!popup.closed) popup.close();
    }
  }

  async function offlineToken(clientId, interactive) {
    const name = deviceKey(clientId);
    let record;
    try {
      record = await transaction('readonly', store => store.get(name));
    } catch {
      return direct(clientId, interactive);
    }
    let result;
    if (record) {
      const {session} = await decrypt(record);
      result = await request('/refresh', clientId, {session});
      if (!result) {
        await removeRecord(name, record.id);
        return '';
      }
    } else {
      if (microsoft && !(await request('/status', clientId, {})).enabled) {
        return direct(clientId, interactive);
      }
      if (!interactive) return '';
      result = await connect(clientId);
      try {
        await persist(name, {session: result.session});
      } catch (error) {
        await request('/disconnect', clientId, {session: result.session});
        throw error;
      }
    }
    const token = result.access_token;
    const expiresAt = Date.now() + Number(result.expires_in) * 1000;
    if (!token || !Number.isFinite(expiresAt)) throw new Error('invalid_response');
    await save({clientId, token, expiresAt});
    return token;
  }

  const disconnect = async clientId => {
    if (pending) await pending.result.catch(() => {});
    if (endpoint) {
      const name = deviceKey(clientId);
      const record = await transaction('readonly', store => store.get(name));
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
    const saved = await restore(clientId);
    if (saved) return saved;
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
    const oauth = window.google.accounts.oauth2;
    const response = await new Promise((resolve, reject) => {
      const client = oauth.initTokenClient({
        client_id: clientId,
        scope: 'openid ' + scope,
        ...(hint ? { login_hint: hint } : {}),
        prompt: hint ? '' : 'select_account',
        callback: result => result.error ? reject(new Error(result.error)) : resolve(result),
        error_callback: error => reject(new Error(error.type)),
      });
      client.requestAccessToken();
    });
    if (!response.access_token || !oauth.hasGrantedAllScopes(response, scope)) {
      throw new Error('access_denied');
    }
    const token = response.access_token;
    const expiresAt = Date.now() + Number(response.expires_in) * 1000;
    if (Number.isFinite(expiresAt) && expiresAt > Date.now() + 60000) {
      await save({clientId, token, expiresAt});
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
