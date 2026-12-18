(() => {
  const params = new URLSearchParams(location.search);
  history.replaceState(null, '', location.pathname);
  const state = params.get('state');
  if (!/^[a-zA-Z0-9_-]{43}$/.test(state ?? '')) return;
  const channel = new BroadcastChannel('readcon-drive-' + state);
  channel.postMessage({state, code: params.get('code')});
  channel.close();
  window.close();
})();
