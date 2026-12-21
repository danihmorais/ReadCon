{{flutter_js}}
{{flutter_build_config}}

if (navigator.locks?.request) {
  const waiting = setTimeout(() => {
    document.querySelector('#loading-content span').textContent =
      'Aguardando acesso à biblioteca. Se o ReadCon estiver aberto em outra aba, feche-a para continuar aqui.';
  }, 300);
  navigator.locks.request('readcon-library-editor', async () => {
    clearTimeout(waiting);
    document.querySelector('#loading-content span').textContent = 'Carregando ReadCon…';
    await _flutter.loader.load();
    await new Promise(() => {});
  }).catch(() => {
    clearTimeout(waiting);
    document.querySelector('#loading-content span').textContent =
      'Não foi possível abrir a biblioteca com segurança. Recarregue a página.';
  });
} else {
  _flutter.loader.load();
}
