(() => {
  const scope = 'https://www.googleapis.com/auth/drive.appdata';
  const key = 'readcon.google.drive.session';
  let memory;
  let pending;

  function readSession() {
    try {
      return memory ?? JSON.parse(sessionStorage.getItem(key));
    } catch {
      return memory;
    }
  }

  window.readConForgetDriveToken = (token) => {
    if (readSession()?.token !== token) return;
    memory = undefined;
    try { sessionStorage.removeItem(key); } catch {}
  };

  window.readConDriveToken = async (clientId, interactive) => {
    const saved = readSession();
    if (saved?.clientId === clientId && saved.token &&
        saved.expiresAt > Date.now() + 60000) return saved.token;
    if (saved?.token) window.readConForgetDriveToken(saved.token);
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
      memory = { clientId, token, expiresAt };
      try { sessionStorage.setItem(key, JSON.stringify(memory)); } catch {}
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
