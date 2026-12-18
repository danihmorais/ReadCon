(async () => {
  const params = new URLSearchParams(location.search);
  history.replaceState(null, '', location.pathname);
  const state = params.get('state');
  if (!/^(?:s\.)?[a-zA-Z0-9_-]{43}$/.test(state ?? '')) return;
  let pending;
  try { pending = JSON.parse(sessionStorage.getItem('readcon.oauth.pending')); } catch {}
  if (pending) {
    sessionStorage.removeItem('readcon.oauth.pending');
    const valid = pending.state === state && pending.expires > Date.now() &&
      pending.callback === location.pathname;
    if (valid) {
      sessionStorage.setItem('readcon.oauth.return', JSON.stringify({
        ...pending, code: params.get('code'),
      }));
    }
    location.replace(new URL('./', location.href).href);
    return;
  }
  if (state.startsWith('s.')) {
    const message = document.querySelector('p');
    message.textContent = 'Concluindo autorização…';
    try {
      const prefix = location.pathname.endsWith('/onedrive-callback.html') ? '/microsoft' : '';
      const response = await fetch(window.readConDriveWorker + prefix + '/handoff', {
        method: 'POST', headers: {'Content-Type': 'application/json'},
        body: JSON.stringify({state: state.slice(2), code: params.get('code')}),
        cache: 'no-store', redirect: 'error', credentials: 'omit',
        signal: AbortSignal.timeout(20000),
      });
      if (!response.ok) throw new Error();
      message.textContent = 'Volte ao ReadCon. Você pode fechar esta janela.';
    } catch {
      message.textContent = 'Falha na autorização. Volte ao ReadCon e tente novamente.';
    }
    return;
  }
  if (typeof BroadcastChannel !== 'function') return;
  const channel = new BroadcastChannel('readcon-drive-' + state);
  channel.postMessage({state, code: params.get('code')});
  channel.close();
  window.close();
})();
