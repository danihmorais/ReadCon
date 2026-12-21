(() => {
  let session;
  const scope = 'https://www.googleapis.com/auth/notebook';

  async function authorize(hint) {
    const client = document.querySelector('meta[name="google-signin-client_id"]')?.content;
    if (!window.google?.accounts?.oauth2 && window.readConAssets) await window.readConAssets.google();
    const oauth = window.google?.accounts?.oauth2;
    if (!oauth || !client || client.startsWith('%')) throw Error('config');
    let timer;
    const result = await new Promise((resolve, reject) => {
      timer = setTimeout(() => reject(Error('login')), 120000);
      oauth.initTokenClient({
        client_id: client,
        scope: 'openid email ' + scope,
        include_granted_scopes: false,
        ...(hint ? {login_hint: hint, prompt: ''} : {prompt: 'select_account'}),
        callback: resolve,
        error_callback: e => reject(Error(e.type)),
      }).requestAccessToken();
    }).finally(() => clearTimeout(timer));
    if (!result.access_token || !oauth.hasGrantedAllScopes(result, scope)) throw Error('permission');
    const headers = {Authorization: 'Bearer ' + result.access_token};
    const response = await fetch('https://openidconnect.googleapis.com/v1/userinfo', {headers});
    if (!response.ok) throw Error('login');
    const {sub, email} = await response.json();
    if (!sub || !email || (hint && hint !== sub)) throw Error('account');
    const check = await fetch('https://notebook.googleapis.com/v1/notebooks?pageSize=1', {headers});
    if (!check.ok) throw Error(String(check.status));
    return {sub, email, headers, expires: Date.now() + result.expires_in * 1000 - 60000};
  }

  window.readconGemini = (frame, config, link, materials) => {
    const options = JSON.parse(config);
    if (!window.google?.accounts?.oauth2) window.readConAssets?.google().catch(() => {});
    frame.title = 'Gemini Notebook';
    frame.style.cssText = 'display:block;border:0;width:100%;height:100%';
    if (session?.sub !== options.account) session = null;
    frame.onload = () => {
      const page = frame.contentWindow;
      const active = () => frame.isConnected && frame.contentWindow === page;
      const current = () => session?.sub === options.account && session.expires > Date.now() ? session : null;
      page.startGemini(options, {
        email: () => current()?.email,
        materials: async () => active() && materials ? JSON.parse(await materials()) : [],
        async login(switching) {
          const next = await authorize(switching ? '' : options.account);
          if (!active()) return;
          const previous = session;
          session = next;
          try {
            if (next.sub !== options.account && !await link(next.sub)) throw Error('save');
          } catch (error) {
            if (session === next) session = previous;
            throw error;
          }
        },
        async unlink() {
          const previous = session;
          if (!await link('')) throw Error('save');
          if (session === previous) session = null;
        },
        async api(path, method = 'GET', data) {
          const user = current();
          if (!user || !active()) throw Error('401');
          const upload = data instanceof page.Blob;
          const headers = {...user.headers};
          let body;
          if (data) {
            headers['Content-Type'] = upload ? data.type : 'application/json';
            body = upload ? data : JSON.stringify(data);
          }
          const response = await fetch('https://notebook.googleapis.com/' +
            (upload ? 'upload/' : '') + 'v1/' + path, {method, headers, body, redirect: 'error'});
          if (response.status === 401 && session === user) session = null;
          if (!response.ok) throw Error(String(response.status));
          return response.json();
        },
      });
    };
    frame.src = new URL('gemini.html', document.baseURI).href;
  };
})();
