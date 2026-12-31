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
    hoverShortcut = false,
    contact = false;
  const hits = new Map();
  let pressedUntil = 0;
  function finish(cancel) {
    tip.hidden = true;
    hoverShortcut = false;
    if (!active) return;
    active = false;
    owner = undefined;
    for (const [el, opacity] of hits) el.style.opacity = opacity;
    if (!cancel && hits.size) paper.eraseInk(Array.from(hits.keys(), (el) => el.dataset.mark));
    hits.clear();
    previous = null;
  }
  function event(e) {
    // Compatibility mouse events have neither pressure nor a pen ID.
    // Only the owning pen can extend or commit an eraser gesture.
    if (e.type.startsWith('mouse')) {
      if (active && e.target === paper.layer) e.stopImmediatePropagation();
      return;
    }
    if (e.pointerType !== 'pen') return;
    const layer = paper.layer;
    if (!layer?.isConnected) return;
    if (active && e.pointerId !== owner) return;
    if (e.type === 'pointerout' && e.relatedTarget) return;
    if (['pointercancel', 'pointerout', 'pointerup'].includes(e.type)) {
      const wasTouching = contact;
      contact = false;
      if (active && wasTouching && e.type === 'pointerup') {
        sampleOnPaper(layer, e, true);
      }
      finish(e.type === 'pointercancel' || e.type === 'pointerout');
      return;
    }
    contact = e.pressure > 0 || (e.type === 'pointerdown' && e.button === 0);
    if (!contact) previous = null;
    const barrel = (e.buttons & 2) !== 0;
    if (barrel) hoverShortcut = false;
    if (!active && !contact && e.pressure === 0 && e.buttons === 1 && e.button === -1) {
      hoverShortcut = true;
    }
    if (!barrel && !(hoverShortcut && e.buttons === 1)) {
      finish(false);
      return;
    }
    const point = sampleOnPaper(layer, e, contact && active);
    if (!point) {
      // Pause at the edge. A return must not draw a chord across the page.
      tip.hidden = true;
      previous = null;
      return;
    }
    e.stopImmediatePropagation();
    if (e.cancelable) e.preventDefault();
    if (!active || e.button === 2) pressedUntil = Date.now() + 2000;
    if (!active) {
      owner = e.pointerId;
      // The layer will still receive pointerup after the shortcut finishes.
      paper.cancelGesture?.(owner);
      if (contact) sample(layer, point);
    }
    active = true;
    tip.hidden = false;
    tip.style.left = e.clientX + 'px';
    tip.style.top = e.clientY + 'px';
  }
  function sampleOnPaper(layer, e, touching) {
    const rect = layer.getBoundingClientRect();
    const clip = layer.parentElement?.getBoundingClientRect() ?? rect;
    const x = e.clientX - rect.left, y = e.clientY - rect.top;
    const left = Math.max(0, clip.left - rect.left);
    const top = Math.max(0, clip.top - rect.top);
    const right = Math.min(rect.width, clip.left + clip.width - rect.left);
    const bottom = Math.min(rect.height, clip.top + clip.height - rect.top);
    const inside = (u,v) => u >= left && u <= right && v >= top && v <= bottom;
    if (inside(x,y)) {
      if (touching) sample(layer, [x,y]);
      return [x,y];
    }
    if (touching && previous && inside(...previous)) {
      const [u,v] = previous;
      const dx = x-u, dy = y-v;
      const fraction = Math.min(
        dx ? ((dx > 0 ? right : left)-u)/dx : Infinity,
        dy ? ((dy > 0 ? bottom : top)-v)/dy : Infinity,
      );
      sample(layer, [u+dx*fraction, v+dy*fraction]);
    }
    return null;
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
