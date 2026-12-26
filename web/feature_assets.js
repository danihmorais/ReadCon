(() => {
  const requests = new Map();
  function load(path) {
    if (requests.has(path)) return requests.get(path);
    const css = path.endsWith('.css');
    const element = document.createElement(css ? 'link' : 'script');
    if (css) {
      element.rel = 'stylesheet';
      element.href = path;
    } else {
      element.src = path;
    }
    const request = new Promise((resolve, reject) => {
      element.onload = () => resolve();
      element.onerror = () => {
        requests.delete(path);
        element.remove();
        reject(new Error((window.readconDevice?.read('language') === 'en' ? 'Could not load ' : 'Falha ao carregar ') + path));
      };
      document.head.append(element);
    });
    requests.set(path, request);
    return request;
  }

  window.readConAssets = {
    math: () => Promise.all([load('card-assets/katex.min.css'), load('card-assets/katex.min.js')]),
    code: () => Promise.all([load('card-assets/github-dark.min.css'), load('card-assets/highlight.min.js')]),
    pdf: () => load('card-assets/pdf-lib.min.js'),
    ocr: () => load('tesseract/tesseract.min.js'),
    microsoft: () => load('msal/msal-browser.min.js'),
    google: () => load('https://accounts.google.com/gsi/client'),
  };
})();
