(() => {
  const base = new URL('./', document.baseURI);
  const asset = (path) => new URL(path, base).toString();
  const t = (pt, en) => window.readconDevice?.read('language') === 'en' ? en : pt;
  const languages = {
    latin: 'por+eng',
    chinese: 'chi_sim',
    japanese: 'jpn',
    korean: 'kor',
    devanagari: 'hin'
  };

  window.ReadConOcr = {
    async recognize(bytes, language) {
      if (!window.Tesseract) await window.readConAssets.ocr();
      if (!window.Tesseract) {
        throw new Error(t('O mecanismo OCR ainda não foi carregado.', 'The OCR engine has not loaded yet.'));
      }
      const selectedLanguage = languages[language];
      if (!selectedLanguage) {
        throw new Error(t('O idioma selecionado não possui modelo OCR configurado.', 'No OCR model is configured for the selected language.'));
      }
      const worker = await window.Tesseract.createWorker(selectedLanguage, 1, {
        workerPath: asset('tesseract/worker.min.js'),
        corePath: asset('tesseract/'),
        langPath: 'https://tessdata.projectnaptha.com/4.0.0',
        cacheMethod: 'write'
      });
      try {
        const image = new Blob([bytes], { type: 'image/png' });
        const result = await worker.recognize(image);
        return result.data.text || '';
      } finally {
        await worker.terminate();
      }
    }
  };
})();
