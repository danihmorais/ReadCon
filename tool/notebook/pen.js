export function installPen(paper, enabled) {
  if (!enabled) return;
  function distance([x, y], [a, b], [c, d]) {
    const dx = c - a,
      dy = d - b;
    const t = Math.max(0, Math.min(1, ((x - a) * dx + (y - b) * dy) / (dx * dx + dy * dy || 1)));
    return Math.hypot(x - a - t * dx, y - b - t * dy);
  }
  function touches(points, start, end, radius) {
    const side = ([x, y], [a, b], [u, v]) => (a - x) * (v - y) - (b - y) * (u - x);
    return points.some((b, i) => {
      const a = points[i - 1] ?? b;
      return (
        distance(b, start, end) <= radius ||
        distance(start, a, b) <= radius ||
        distance(end, a, b) <= radius ||
        (side(start, end, a) * side(start, end, b) < 0 && side(a, b, start) * side(a, b, end) < 0)
      );
    });
  }
  const tip = document.querySelector('#tip');
  let active, owner,
    previous,
    contact = false;
  const hits = new Map();
  let pressedUntil = 0;
  function finish(cancel) {
    tip.hidden = true;
    if (!active) return;
    active = false;
    owner = undefined;
    for (const [el, opacity] of hits) el.style.opacity = opacity;
    if (!cancel && hits.size) paper.eraseInk(Array.from(hits.keys(), (el) => el.dataset.mark));
    hits.clear();
    previous = null;
  }
  function event(e) {
    const mouse = e.type.startsWith('mouse');
    if (mouse ? !active : e.pointerType !== 'pen') return;
    const layer = paper.layer;
    if (!layer?.isConnected) return;
    if (!mouse && active && e.pointerId !== owner) return;
    if (e.type === 'pointerout' && e.relatedTarget) return;
    if (['pointercancel', 'pointerout', 'pointerup', 'mouseup'].includes(e.type)) {
      const wasTouching = contact;
      contact = false;
      if (active && wasTouching && e.type === 'pointerup') {
        const end = pointOnPaper(layer, e);
        if (end) sample(layer, end);
      }
      finish(e.type === 'pointercancel' || e.type === 'pointerout');
      return;
    }
    const held = (e.buttons & 3) !== 0;
    // A pressed barrel button can report buttons=1 even above the screen.
    // Compatibility mouse events carry no pressure and cannot start contact.
    if (!mouse) {
      contact = e.pressure > 0 || (e.type === 'pointerdown' && e.button === 0);
      if (!contact) previous = null;
    }
    const shortcut = mouse
      ? held
      : (e.buttons & 2) !== 0 ||
        (active && e.buttons === 1) ||
        (!contact && e.pressure === 0 && e.buttons === 1 && e.button === -1);
    if (!shortcut) {
      finish(false);
      return;
    }
    const point = pointOnPaper(layer, e);
    if (!point) {
      // Pause at the edge. A return must not draw a chord across the page.
      tip.hidden = true;
      previous = null;
      return;
    }
    e.stopImmediatePropagation();
    if (e.cancelable) e.preventDefault();
    if (!active || (e.button === 2 && !mouse)) pressedUntil = Date.now() + 2000;
    if (!active) {
      owner = e.pointerId;
      // The layer will still receive pointerup after the shortcut finishes.
      paper.cancelGesture?.(owner);
    }
    active = true;
    tip.hidden = false;
    tip.style.left = e.clientX + 'px';
    tip.style.top = e.clientY + 'px';
    if (contact) sample(layer, point);
  }
  function pointOnPaper(layer, e) {
    const rect = layer.getBoundingClientRect();
    const clip = layer.parentElement?.getBoundingClientRect() ?? rect;
    const x = e.clientX, y = e.clientY;
    // Scrolled paper extends behind the toolbar and outside the visible page.
    for (const r of [rect, clip]) {
      if (x < r.left || y < r.top || x > r.left + r.width || y > r.top + r.height)
        return null;
    }
    return [x - rect.left, y - rect.top];
  }
  function sample(layer, point) {
    for (const el of layer.children) {
      const mark = paper.marks.get(el.dataset.mark);
      if (mark?.kind !== 'brush' || hits.has(el)) continue;
      if (touches(mark.points, previous ?? point, point, 11 + mark.width / 2)) {
        hits.set(el, el.style.opacity);
        el.style.opacity = '0.25';
      }
    }
    previous = point;
  }
  for (const type of [
    'pointerrawupdate',
    'pointermove',
    'pointerdown',
    'pointerup',
    'pointerout',
    'pointercancel',
    'mousemove',
    'mouseup',
  ])
    window.addEventListener(type, event, true);
  window.addEventListener('blur', () => {
    contact = false;
    finish(true);
  });
  window.addEventListener(
    'contextmenu',
    (e) => {
      if (active || Date.now() < pressedUntil) e.preventDefault();
    },
    true,
  );
  return {
    cancel: () => {
      contact = false;
      finish(true);
    },
  };
}
