export function paperTools(doc, style, t) {
  const marks = doc.spaceDoc.getMap('paper-marks');
  const sizes = doc.spaceDoc.getMap('paper-sizes');
  doc.history.addToScope([marks, sizes]);
  function commit(change) {
    doc.captureSync();
    doc.transact(change);
    doc.captureSync();
  }
  let selected = [],
    layer,
    viewport,
    tool = 'text',
    observer,
    resize;
  const svg = (name, attrs) => {
    const el = document.createElementNS('http://www.w3.org/2000/svg', name);
    for (const [key, value] of Object.entries(attrs)) el.setAttribute(key, value);
    return el;
  };
  function shape({ kind, points, color, width, label }) {
    const [x, y] = points[0],
      [a, b] = points.at(-1);
    const cx = (x + a) / 2,
      cy = (y + b) / 2;
    const group = svg('g', {
      stroke: color,
      'stroke-width': width,
      fill: 'none',
      'stroke-linecap': 'round',
      'stroke-linejoin': 'round',
    });
    if (kind === 'ellipse') {
      group.append(svg('ellipse', { cx, cy, rx: Math.abs(x - a) / 2, ry: Math.abs(y - b) / 2 }));
    } else if (kind === 'map' || kind.startsWith('sticky-')) {
      const note = (u, v, text, fill) => {
        group.append(
          svg('rect', {
            x: u - 58,
            y: v - 22,
            width: 116,
            height: 44,
            rx: 6,
            fill,
            stroke: 'none',
          }),
        );
        const node = svg('text', {
          x: u,
          y: v + 5,
          'text-anchor': 'middle',
          stroke: 'none',
          fill: '#202020',
        });
        node.textContent = text;
        group.append(node);
      };
      if (kind === 'map') {
        for (const i of [-1, 0, 1]) {
          group.append(svg('line', { x1: x, y1: y, x2: x + 145, y2: y + i * 56 }));
          note(x + 145, y + i * 56, t('Ramo', 'Branch') + ' ' + (i + 2), '#cde7ff');
        }
      }
      note(
        x,
        y,
        label,
        { 'sticky-green': '#bcf4ce', 'sticky-blue': '#cde7ff', 'sticky-purple': '#e4cdff' }[kind] ||
          '#ffeb99',
      );
    } else {
      const path =
        {
          rect: [
            [x, y],
            [a, y],
            [a, b],
            [x, b],
            [x, y],
          ],
          triangle: [
            [cx, y],
            [a, b],
            [x, b],
            [cx, y],
          ],
          diamond: [
            [cx, y],
            [a, cy],
            [cx, b],
            [x, cy],
            [cx, y],
          ],
          connector: [
            [x, y],
            [a, b],
          ],
        }[kind] ?? points;
      group.append(
        svg('polyline', {
          points:
            path.length === 1
              ? [
                  [x, y],
                  [x + 0.1, y],
                ]
              : path,
        }),
      );
    }
    return group;
  }
  function draw() {
    if (!layer?.isConnected) return;
    layer.replaceChildren();
    for (const [id, mark] of marks) {
      const g = shape(mark);
      g.dataset.mark = id;
      layer.append(g);
    }
  }
  marks.observe(draw);
  function fit(block) {
    const size = sizes.get(block.model.id);
    block.style.width = size ? size[0] + 'px' : '';
    block.style.height = size ? size[1] + 'px' : '';
  }
  function handles() {
    for (const block of viewport.querySelectorAll(
      'affine-database,affine-table,affine-image,affine-attachment',
    )) {
      if (!block.model || block.querySelector(':scope > .resize-block')) continue;
      fit(block);
      const grip = document.createElement('button');
      grip.className = 'resize-block';
      grip.setAttribute('aria-label', t('Redimensionar bloco', 'Resize block'));
      grip.textContent = '⤡';
      const apply = (w, h) => [
        Math.max(130, Math.min(w, block.parentElement.clientWidth)),
        Math.max(90, Math.min(h, 4000)),
      ];
      grip.onpointerdown = (e) => {
        e.preventDefault();
        e.stopPropagation();
        grip.setPointerCapture(e.pointerId);
        const { width, height } = block.getBoundingClientRect();
        grip.onpointermove = (move) => {
          const [w, h] = apply(width + move.clientX - e.clientX, height + move.clientY - e.clientY);
          block.style.width = w + 'px';
          block.style.height = h + 'px';
        };
        grip.onpointerup = () => {
          grip.onpointermove = null;
          commit(() => sizes.set(block.model.id, [block.offsetWidth, block.offsetHeight]));
        };
        grip.onpointercancel = () => {
          grip.onpointermove = null;
          fit(block);
        };
      };
      grip.onclick = (e) => e.stopPropagation();
      grip.onkeydown = (e) => {
        if (!e.key.startsWith('Arrow')) return;
        e.preventDefault();
        e.stopPropagation();
        const step = ['ArrowDown', 'ArrowRight'].includes(e.key) ? 16 : -16;
        const horizontal = ['ArrowLeft', 'ArrowRight'].includes(e.key);
        commit(() =>
          sizes.set(
            block.model.id,
            apply(
              block.offsetWidth + (horizontal ? step : 0),
              block.offsetHeight + (horizontal ? 0 : step),
            ),
          ),
        );
      };
      block.append(grip);
    }
  }
  sizes.observe(() =>
    viewport?.querySelectorAll('.resize-block').forEach((g) => fit(g.parentElement)),
  );
  function select(key) {
    if (key !== 'default') selected = [];
    tool = key;
    if (!layer) return;
    document.activeElement?.blur();
    window.getSelection()?.removeAllRanges();
    layer.style.pointerEvents = key === 'text' || key === 'pan' ? 'none' : 'auto';
    viewport.classList.toggle('pan-only', key === 'pan');
    layer.style.cursor = key === 'default' ? 'move' : 'crosshair';
  }
  function writeBelow(y) {
    const note = Array.from(viewport.querySelectorAll('affine-note')).at(-1);
    if (!note || y < note.getBoundingClientRect().bottom) return;
    const last = Array.from(note.querySelectorAll('affine-paragraph')).at(-1);
    const line = last?.querySelector('v-line')?.getBoundingClientRect().height || 23;
    const step = line + 10;
    const count = Math.max(1, Math.round((y - note.getBoundingClientRect().bottom - line / 2) / step) + 1);
    let id;
    commit(() => {
      for (let i = 0; i < count; i++)
        id = doc.addBlock('affine:paragraph', {}, note.dataset.blockId);
    });
    requestAnimationFrame(() => {
      const text = note.querySelector(`[data-block-id="${id}"] rich-text`);
      text?.inlineEditor?.focusEnd();
    });
  }
  function mount() {
    observer?.disconnect();
    resize?.disconnect();
    viewport = document.querySelector('.affine-page-viewport');
    if (!viewport) return;
    layer = svg('svg', { class: 'paper-marks', 'aria-hidden': true });
    viewport.append(layer);
    for (const type of ['pointerdown', 'mousedown', 'click']) {
      viewport.addEventListener(
        type,
        (event) => {
          if (
            !event.target.matches(
              '.affine-page-viewport,affine-page-root,.affine-page-root-block-container',
            )
          )
            return;
          event.stopPropagation();
          if (type === 'click' && tool === 'text' && event.button === 0) {
            writeBelow(event.clientY);
            return;
          }
          document.activeElement?.blur();
          window.getSelection()?.removeAllRanges();
        },
        true,
      );
    }
    resize = new ResizeObserver(() => {
      layer.style.height =
        Math.max(
          viewport.clientHeight,
          ...Array.from(viewport.children)
            .filter((c) => c !== layer)
            .map((c) => c.offsetTop + c.offsetHeight),
        ) + 'px';
    });
    for (const node of [viewport, ...viewport.children]) if (node !== layer) resize.observe(node);
    observer = new MutationObserver((records) => {
      if (records.some((r) => !layer.contains(r.target) && r.addedNodes.length)) handles();
    });
    observer.observe(viewport, { childList: true, subtree: true });
    handles();
    draw();
    select('text');
    let active, preview;
    const point = (e) => {
      const box = layer.getBoundingClientRect();
      return [e.clientX - box.left, e.clientY - box.top];
    };
    const hit = (e) => document.elementFromPoint(e.clientX, e.clientY)?.closest('[data-mark]');
    layer.onpointerdown = (e) => {
      if (active || !e.isPrimary) return;
      e.preventDefault();
      e.stopPropagation();
      layer.setPointerCapture(e.pointerId);
      const id = hit(e)?.dataset.mark;
      if (tool === 'default' && !selected.includes(id)) selected = id ? [id] : [];
      active = { pointer: e.pointerId, kind: tool, points: [point(e)], ...style() };
      if (tool === 'eraser') erase(e);
    };
    function erase(e) {
      const el = hit(e);
      if (el) {
        (active.erased ??= []).push(el.dataset.mark);
        el.style.display = 'none';
      }
    }
    layer.onpointermove = (e) => {
      if (active?.pointer !== e.pointerId) return;
      const [a, b] = point(e),
        [x, y] = active.points[0];
      if (tool === 'eraser') return erase(e);
      active.points.push([a, b]);
      if (tool === 'default') {
        for (const g of layer.children)
          if (selected.includes(g.dataset.mark))
            g.setAttribute('transform', 'translate(' + (a - x) + ' ' + (b - y) + ')');
        return;
      }
      preview?.remove();
      preview = shape(active);
      layer.append(preview);
    };
    layer.onpointercancel = () => {
      active = null;
      draw();
    };
    layer.onlostpointercapture = () => {
      if (active) layer.onpointercancel();
    };
    layer.onpointerup = (e) => {
      if (active?.pointer !== e.pointerId) return;
      const mark = active;
      active = null;
      preview?.remove();
      const [a, b] = point(e),
        [x, y] = mark.points[0];
      mark.points.push([a, b]);
      if (mark.points.length === 2 && x === a && y === b) mark.points[1] = [x + 0.1, y];
      if (tool !== 'brush' && tool !== 'lasso') mark.points = [mark.points[0], mark.points.at(-1)];
      if (tool === 'lasso') {
        const area = new Path2D('M' + mark.points.join(' L') + ' Z');
        const ctx = document.createElement('canvas').getContext('2d');
        selected = [];
        for (const [id, m] of marks)
          if (m.points.some((p) => ctx.isPointInPath(area, ...p))) selected.push(id);
        select('default');
        for (const g of layer.children)
          if (selected.includes(g.dataset.mark)) g.style.opacity = '.6';
      } else if (tool === 'default') {
        commit(() => {
          for (const id of selected) {
            const m = marks.get(id);
            if (m)
              marks.set(id, { ...m, points: m.points.map(([u, v]) => [u + a - x, v + b - y]) });
          }
        });
      } else if (tool === 'eraser') {
        commit(() => mark.erased?.forEach((id) => marks.delete(id)));
      } else {
        if (tool === 'map' || tool.startsWith('sticky-')) {
          mark.label = window.prompt(t('Texto', 'Text'), t('Ideia', 'Idea'));
          if (!mark.label) return;
        }
        commit(() => marks.set(crypto.randomUUID(), mark));
      }
    };
  }
  return {
    mount,
    select,
    get layer() {
      return layer;
    },
    marks,
    eraseInk(ids) {
      commit(() => {
        for (const id of ids) marks.delete(id);
      });
    },
  };
}
