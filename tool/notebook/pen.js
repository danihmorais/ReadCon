// Match PenHoverButton's pressure-zero signature inside the isolated editor.
// Preview only ink hits so a pen shortcut cannot erase a whole text card.
export function installPen(canvas, enabled) {
  const tip = document.querySelector('#tip');
  let active,
    previous,
    contact = false;
  const hits = new Map();
  let pressedUntil = 0;
  function finish(cancel) {
    tip.hidden = true;
    if (!active) return;
    const { gfx, doc } = active;
    active = null;
    for (const [model, opacity] of hits) model.opacity = opacity;
    if (!cancel && hits.size) {
      doc.captureSync();
      doc.transact(() => {
        for (const model of hits.keys()) gfx.deleteElement(model);
      });
      doc.captureSync();
    }
    hits.clear();
    previous = null;
  }
  function event(e) {
    const mouse = e.type.startsWith('mouse');
    if (mouse ? !active : e.pointerType !== 'pen') return;
    const board = canvas();
    if (!board || !enabled) return;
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
      : (e.buttons & 2) !== 0 || (!contact && e.pressure === 0 && e.buttons === 1 && e.button === -1);
    if (!shortcut) {
      finish(false);
      return;
    }
    const rect = board.getBoundingClientRect();
    const x = e.clientX - rect.left,
      y = e.clientY - rect.top;
    if (x < 0 || y < 0 || x > rect.width || y > rect.height) {
      finish(true);
      return;
    }
    e.stopImmediatePropagation();
    if (e.cancelable) e.preventDefault();
    if (!active) pressedUntil = Date.now() + 2000;
    active = board;
    tip.hidden = false;
    tip.style.left = e.clientX + 'px';
    tip.style.top = e.clientY + 'px';
    const { gfx } = board;
    const point = gfx.viewport.toModelCoord(x, y);
    for (const model of gfx.layer.canvasElements) {
      if (model.type !== 'brush' || model.isLocked() || hits.has(model)) continue;
      const near = model.getNearestPoint(point);
      if (
        Math.hypot(near[0] - point[0], near[1] - point[1]) <= 11 / gfx.viewport.zoom ||
        (previous && model.getLineIntersections(previous, point))
      ) {
        hits.set(model, model.opacity);
        model.opacity = 0.25;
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
  window.addEventListener('blur', () => { contact = false; finish(true) });
  window.addEventListener(
    'contextmenu',
    (e) => {
      if (active || Date.now() < pressedUntil) e.preventDefault();
    },
    true,
  );
  return { cancel: () => { contact = false; finish(true) } };
}
