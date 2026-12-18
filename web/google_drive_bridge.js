(() => {
  const scope = 'https://www.googleapis.com/auth/drive.appdata';
  const key = 'readcon.google.drive.session';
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

  async function save(session) {
    memory = session;
    try {
      const secret = await crypto.subtle.generateKey(
        {name: 'AES-GCM', length: 256}, false, ['encrypt', 'decrypt']
      );
      const iv = crypto.getRandomValues(new Uint8Array(12));
      const bytes = new TextEncoder().encode(JSON.stringify(session));
      const data = await crypto.subtle.encrypt({name: 'AES-GCM', iv}, secret, bytes);
      const id = crypto.randomUUID();
      await transaction('readwrite', store =>
        store.put({id, secret, iv, data}, session.clientId));
      session.id = id;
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
      const record = await transaction('readonly', store => store.get(clientId));
      if (record) {
        clearSession();
        try {
          const bytes = await crypto.subtle.decrypt(
            {name: 'AES-GCM', iv: record.iv}, record.secret, record.data
          );
          const session = JSON.parse(new TextDecoder().decode(bytes));
          if (valid(session, clientId)) {
            memory = {...session, id: record.id};
            return session.token;
          }
        } catch {}
        memory = undefined;
        await removeRecord(clientId, record.id);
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

  window.readConForgetDriveToken = token => {
    if (memory?.token !== token) return;
    const {clientId, id} = memory;
    memory = undefined;
    clearSession();
    if (id) invalidation = removeRecord(clientId, id).catch(() => {});
    return invalidation;
  };

  window.readConDriveToken = async (clientId, interactive) => {
    const saved = await restore(clientId);
    if (saved) return saved;
    if (pending?.clientId === clientId) return pending.result;
    if (!interactive) return '';

    const result = authorize(clientId);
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
})();
