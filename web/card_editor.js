window.readconCardEditorTheme = (host, ink, surface) => {
  host.style.setProperty('--readcon-card-editor-ink', ink)
  host.style.setProperty('--readcon-card-editor-surface', surface)
}
window.readconCardEditor = (host, source, notify) => {
  const allowed = new Set([
    'a', 'b', 'blockquote', 'br', 'caption', 'code', 'dd', 'del', 'div',
    'dl', 'dt', 'em', 'font', 'h1', 'h2', 'h3', 'h4', 'hr', 'i', 'img',
    'li', 'ol', 'p', 'pre', 's', 'small', 'span', 'strike', 'strong',
    'sub', 'sup', 'table', 'tbody', 'td', 'th', 'thead', 'tr', 'u', 'ul'
  ]);
  const sanitize = value => {
    const template = document.createElement('template');
    template.innerHTML = value;
    const clean = node => {
      for (const child of [...node.childNodes]) {
        if (child.nodeType !== Node.ELEMENT_NODE) continue;
        const tag = child.localName;
        if (!allowed.has(tag)) {
          if (['script', 'style', 'iframe', 'object', 'embed', 'svg'].includes(tag)) {
            child.remove();
          } else {
            clean(child);
            child.replaceWith(...child.childNodes);
          }
          continue;
        }
        for (const attr of [...child.attributes]) {
          const name = attr.name.toLowerCase();
          if (name.startsWith('on') || !['alt', 'color', 'href', 'src', 'style', 'title'].includes(name)) {
            child.removeAttribute(attr.name);
            continue;
          }
          if (name === 'href' || name === 'src') {
            const url = attr.value.replace(/[\u0000-\u0020]/g, "").toLowerCase();
            if (url.startsWith('javascript:') || url.startsWith('vbscript:') ||
                (url.startsWith('data:') && !(name === 'src' && url.startsWith('data:image/')))) {
              child.removeAttribute(attr.name);
            }
          }
          if (name === 'style') {
            const safe = attr.value.split(';').filter(rule =>
              /^\s*(color|background-color|font-size|font-weight|font-style|text-decoration|text-align|font-family)\s*:/i.test(rule) &&
              !/url\s*\(|expression\s*\(/i.test(rule)
            ).join(';');
            if (safe) child.setAttribute('style', safe);
            else child.removeAttribute('style');
          }
        }
        clean(child);
      }
    };
    clean(template.content);
    return template.innerHTML;
  };
  window.readconCardEditorSanitize = sanitize;
  host.contentEditable = 'true';
  host.setAttribute('role', 'textbox');
  host.setAttribute('aria-multiline', 'true');
  host.style.cssText = 'box-sizing:border-box;height:100%;user-select:text;-webkit-user-select:text;width:100%;padding:10px;outline:none;overflow:auto;white-space:pre-wrap;overflow-wrap:anywhere;color:var(--readcon-card-editor-ink,#202124);background:var(--readcon-card-editor-surface,transparent);font:14px system-ui';
  host.innerHTML = sanitize(source);
  const selection = () => host.getRootNode().getSelection?.() || window.getSelection()
  let saved
  function remember() {
    const current = selection()
    if (current?.rangeCount && host.contains(current.getRangeAt(0).commonAncestorContainer)) {
      saved = current.getRangeAt(0).cloneRange()
    }
  }
  function change() {
    remember()
    notify(host.innerHTML === '<br>' ? '' : sanitize(host.innerHTML))
  }
  for (const type of ['keyup', 'pointerup', 'focusout', 'beforeinput']) {
    host.addEventListener(type, remember)
  }
  host.addEventListener('input', event => {
    if (!event.isComposing) change()
  })
  host.addEventListener('compositionend', change)
  host.addEventListener('paste', event => {
    event.preventDefault()
    const html = event.clipboardData.getData('text/html')
    if (html) document.execCommand('insertHTML', false, sanitize(html))
    else document.execCommand('insertText', false, event.clipboardData.getData('text/plain'))
  })
  host.addEventListener('drop', event => event.preventDefault())
  host.applyMarkup = (open, close) => {
    remember()
    host.focus({preventScroll: true})
    const current = selection()
    if (!saved || !host.contains(saved.commonAncestorContainer)) {
      saved = document.createRange()
      saved.selectNodeContents(host)
      saved.collapse(false)
    }
    current.removeAllRanges()
    current.addRange(saved)
    const command = {'<b>':'bold', '<i>':'italic',
      '<u>':'underline', '<s>':'strikeThrough', '<ul><li>':'insertUnorderedList',
      '<ol><li>':'insertOrderedList'}[open]
    if (command) document.execCommand(command)
    else if (open === 'clearColor') document.execCommand('foreColor', false, getComputedStyle(host).color)
    else if (open.startsWith('<font')) document.execCommand('foreColor', false, open.split('"')[1])
    else {
      const text = document.createElement('span')
      text.textContent = current.toString()
      document.execCommand('insertHTML', false, sanitize(open + (close ? text.innerHTML : '') + close))
    }
    change()
  }
}
window.readconCardCommand = (host, open, close) => host.applyMarkup(open, close)
window.readconCardEditorUpdate = (host, source) => {
  const safe = window.readconCardEditorSanitize(source)
  if (host.innerHTML !== safe) host.innerHTML = safe
}
