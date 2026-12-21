// Keep platform views independent. A late load must never write into a different page.
window.readconNotebook = (frame, config, notify) => {
  frame.title = JSON.parse(config).name;
  frame.style.cssText = 'display:block;border:0;width:100%;height:100%';
  frame.allow = 'clipboard-read; clipboard-write; microphone';
  frame.onload = async () => {
    try {
      await frame.contentWindow.readconStart(JSON.parse(config), (value) =>
        notify(JSON.stringify(value)),
      );
    } catch (error) {
      console.error(error);
      notify(JSON.stringify({ error: true }));
    }
  };
  frame.src = new URL('notebook.html', document.baseURI).href;
};

window.readconNotebookEnabled = (frame, enabled) => {
  if (!enabled) {
    frame.contentDocument?.activeElement?.blur();
    frame.blur();
  }
  frame.inert = !enabled;
  frame.style.pointerEvents = enabled ? 'auto' : 'none';
};
