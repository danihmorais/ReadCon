// Keep platform views independent. A late load must never write into a different page.
window.readconNotebook = (frame, config, notify) => {
  const settings = JSON.parse(config);
  frame.title = settings.name;
  frame.style.cssText = 'display:block;border:0;width:100%;height:100%';
  frame.allow = 'clipboard-read; clipboard-write; microphone';
  frame.onload = async () => {
    try {
      await frame.contentWindow.readconStart(settings, (value) =>
        notify(JSON.stringify(value)),
      );
    } catch (error) {
      console.error(error);
      notify(JSON.stringify({ error: true }));
    }
  };
  const url = new URL('notebook.html', document.baseURI);
  if (settings.lang === 'en') url.hash = 'en';
  frame.src = url.href;
};

window.readconNotebookEnabled = (frame, enabled) => {
  if (!enabled) {
    frame.contentWindow?.getSelection()?.removeAllRanges();
    frame.contentDocument?.activeElement?.blur();
    frame.blur();
  }
  frame.inert = !enabled;
  frame.style.setProperty('pointer-events', enabled ? 'auto' : 'none', 'important');
  frame.style.setProperty('visibility', enabled ? 'visible' : 'hidden', 'important');
};
