{{flutter_js}}
{{flutter_build_config}}

const launchReadCon = () => _flutter.loader.load({
  config: {
    wasmAllowList: {blink: true, webkit: true, gecko: true, unknown: false},
  },
});

const startReadCon = () => globalThis.readconLock.start(launchReadCon);

const loadingText = key => globalThis.readconText(key);
const loadingLabel = document.querySelector('#loading-content span');
loadingLabel.textContent = loadingText('bridgeLoadingReadCon');
if (navigator.locks?.request) {
  const waiting = setTimeout(() => {
    document.querySelector('#loading-content span').textContent =
      loadingText('bridgeWaitingForLibraryAccessCloseReadCon');
  }, 300);
  navigator.locks.request('readcon-library-editor', async () => {
    clearTimeout(waiting);
    loadingLabel.textContent = loadingText('bridgeLoadingReadCon');
    await startReadCon();
    await new Promise(() => {});
  }).catch(() => {
    clearTimeout(waiting);
    document.querySelector('#loading-content span').textContent =
      loadingText('bridgeCouldNotOpenTheLibrarySafely');
  });
} else {
  startReadCon();
}
