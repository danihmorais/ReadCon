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
  let active,
    previous,
    contact = false;
  const hits = new Map();
  let pressedUntil = 0;
  function finish(cancel) {
    tip.hidden = true;
    if (!active) return;
    active = false;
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
    if (e.type === 'pointerout' && e.relatedTarget) return;
    if (['pointercancel', 'pointerout', 'pointerup', 'mouseup'].includes(e.type)) {
      contact = false;
      finish(e.type === 'pointercancel' || e.type === 'pointerout');
      return;
    }
    const held = e.buttons === 2 || e.buttons === 1;
    if (e.pressure > 0) contact = true;
    if (!e.buttons) contact = false;
    const shortcut = mouse
      ? held
      : (e.buttons & 2) !== 0 ||
        (active && e.buttons === 1) ||
        (!contact && e.pressure === 0 && e.buttons === 1 && e.button === -1);
    if (!shortcut) {
      finish(false);
      return;
    }
    const rect = layer.getBoundingClientRect();
    const x = e.clientX - rect.left,
      y = e.clientY - rect.top;
    if (x < 0 || y < 0 || x > rect.width || y > rect.height) {
      finish(true);
      return;
    }
    e.stopImmediatePropagation();
    if (e.cancelable) e.preventDefault();
    if (!active || (e.button === 2 && !mouse)) pressedUntil = Date.now() + 2000;
    active = true;
    tip.hidden = false;
    tip.style.left = e.clientX + 'px';
    tip.style.top = e.clientY + 'px';
    const point = [x, y];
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
