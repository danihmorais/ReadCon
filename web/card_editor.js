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
            const url = attr.value.trim().toLowerCase();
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
  host.style.cssText = 'box-sizing:border-box;min-height:112px;width:100%;padding:10px;outline:none;overflow:auto;white-space:pre-wrap;overflow-wrap:anywhere;color:var(--readcon-card-editor-ink,inherit);background:var(--readcon-card-editor-surface,transparent);font:14px system-ui';
  host.innerHTML = sanitize(source);
  host.addEventListener('input', () => notify(host.innerHTML));
};
window.readconCardEditorUpdate = (host, source) => {
  const safe = window.readconCardEditorSanitize(source);
  if (host.innerHTML !== safe) host.innerHTML = safe;
};
