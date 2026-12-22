{{flutter_js}}
{{flutter_build_config}}

const loadingText = (pt, en) => window.readconDevice?.read('language') === 'en' ? en : pt;
const loadingLabel = document.querySelector('#loading-content span');
loadingLabel.textContent = loadingText('Carregando ReadCon…', 'Loading ReadCon…');
if (navigator.locks?.request) {
  const waiting = setTimeout(() => {
    document.querySelector('#loading-content span').textContent =
      loadingText('Aguardando acesso à biblioteca. Se o ReadCon estiver aberto em outra aba, feche-a para continuar aqui.', 'Waiting for library access. Close ReadCon in the other tab to continue here.');
  }, 300);
  navigator.locks.request('readcon-library-editor', async () => {
    clearTimeout(waiting);
    loadingLabel.textContent = loadingText('Carregando ReadCon…', 'Loading ReadCon…');
    await _flutter.loader.load();
    await new Promise(() => {});
  }).catch(() => {
    clearTimeout(waiting);
    document.querySelector('#loading-content span').textContent =
      loadingText('Não foi possível abrir a biblioteca com segurança. Recarregue a página.', 'Could not open the library safely. Reload the page.');
  });
} else {
  _flutter.loader.load();
}
