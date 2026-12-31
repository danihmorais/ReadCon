export function paperTools(doc, style, t, expandPage, onToolChange, onSelection, onFirstMark) {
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
    resize,
    active, preview, pan;
  const svg = (name, attrs) => {
    const el = document.createElementNS('http://www.w3.org/2000/svg', name);
    for (const [key, value] of Object.entries(attrs)) el.setAttribute(key, value);
    return el;
  };
  function outline(kind, points) {
      const [x,y] = points[0], [a,b] = points.at(-1);
      const cx = (x+a)/2, cy = (y+b)/2;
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
      return path;
  }
  const measure = document.createElement?.('canvas').getContext('2d');
  if (measure) measure.font = '14px sans-serif';
  const layouts = new Map();
  function noteLayout(label = '') {
    if (layouts.has(label)) return layouts.get(label);
    const lines = [];
    const width = text => measure?.measureText(text).width ?? Array.from(text).length * 9;
    for (const paragraph of label.split(/\r?\n/)) {
      let line = '';
      for (const word of paragraph.split(/(\s+)/u)) {
        if (width(line + word) > 100 && line.trim()) {
          lines.push(line.trimEnd());
          line = '';
        }
        for (const ch of word) {
          if (!line && !ch.trim()) continue;
          if (width(line + ch) > 100) {
            lines.push(line);
            line = '';
          }
          line += ch;
        }
      }
      lines.push(line.trimEnd());
    }
    const result = {lines, half: Math.max(22, lines.length * 9 + 6)};
    if (layouts.size >= 256) layouts.clear();
    layouts.set(label, result);
    return result;
  }
  const branch = i => t('notebookBranch') + ' ' + (i + 2);
  const spacing = () => Math.max(56, ...[-1,0,1].map(i => noteLayout(branch(i)).half * 2 + 12));
  function geometry({kind, points, label}) {
    const [x,y] = points[0], [a,b] = points.at(-1);
    if (kind === 'ellipse') {
      const n = Math.max(48, Math.ceil(Math.sqrt(Math.max(Math.abs(a-x),Math.abs(b-y))) * 8));
      return [Array.from({length:n+1}, (_,i) => {
        const angle = 2*Math.PI*i/n;
        return [(x+a+Math.abs(a-x)*Math.cos(angle))/2,(y+b+Math.abs(b-y)*Math.sin(angle))/2];
      })];
    }
    if (kind === 'map' || kind.startsWith('sticky-')) {
      const box = (u,v,text) => {
        const {half} = noteLayout(text);
        return outline('rect', [[u-58,v-half],[u+58,v+half]]);
      };
      const paths = [box(x,y,label)];
      if (kind === 'map') for (const i of [-1,0,1])
        paths.push([[x,y],[x+145,y+i*spacing()]],box(x+145,y+i*spacing(),branch(i)));
      return paths;
    }
    return [outline(kind,points)];
  }
  function hasLassoArea(points) {
    if (points.length < 3) return false;
    const [x,y] = points[0];
    let dx = 0, dy = 0, length = 0;
    for (const [u,v] of points) {
      const distance = Math.hypot(u-x, v-y);
      if (distance > length) {
        length = distance;
        dx = u-x;
        dy = v-y;
      }
    }
    return length >= 4 && points.some(([u,v]) =>
      Math.abs(dx*(v-y) - dy*(u-x)) >= 4*length);
  }
  function paintedRadius(mark, path) {
    if (mark.kind.startsWith('sticky-') || (mark.kind === 'map' && path.length > 2)) return 0;
    return (mark.width || 1) / 2;
  }
  function intersects(mark, route, closed = false, radius = 0) {
    const side = ([x,y],[a,b],[u,v]) => (a-x)*(v-y)-(b-y)*(u-x);
    let reach;
    function near([x,y],[a,b],[c,d]) {
      const dx=c-a, dy=d-b;
      const t=Math.max(0,Math.min(1,((x-a)*dx+(y-b)*dy)/(dx*dx+dy*dy || 1)));
      return Math.hypot(x-a-t*dx,y-b-t*dy) <= reach;
    }
    const inside = ([x,y],polygon) => {
      let hit = false;
      for (let i=0,j=polygon.length-1;i<polygon.length;j=i++) {
        const [a,b]=polygon[i], [c,d]=polygon[j];
        if ((b>y)!==(d>y) && x<(c-a)*(y-b)/(d-b)+a) hit=!hit;
      }
      return hit;
    };
    return geometry(mark).some(path => {
      reach = radius + paintedRadius(mark, path);
      if (closed && inside(path[0],route)) return true;
      if ((mark.kind==='map' || mark.kind.startsWith('sticky-')) && path.length>2 && inside(route[0],path)) return true;
      return path.some((b,i) => {
        const a=path[i-1] || b;
        return route.some((d,j) => {
          const c=route[j-1] || (closed ? route.at(-1) : d);
          return near(a,c,d) || near(b,c,d) || near(c,a,b) || near(d,a,b) ||
            (side(a,b,c)*side(a,b,d)<0 && side(c,d,a)*side(c,d,b)<0);
        });
      });
    });
  }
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
        const {lines, half} = noteLayout(text);
        group.append(
          svg('rect', {
            x: u - 58,
            y: v - half,
            width: 116,
            height: half * 2,
            rx: 6,
            fill,
            stroke: 'none',
          }),
        );
        lines.forEach((line, index) => {
          const node = svg('text', {
            x: u, y: v + 5 + (index - (lines.length - 1) / 2) * 18,
            'text-anchor': 'middle', 'font-size': 14, 'font-family': 'sans-serif',
            stroke: 'none', fill: '#202020',
          });
          node.textContent = line;
          group.append(node);
        });
      };
      if (kind === 'map') {
        for (const i of [-1, 0, 1]) {
          group.append(svg('line', { x1: x, y1: y, x2: x + 145, y2: y + i * spacing() }));
          note(x + 145, y + i * spacing(), branch(i), '#cde7ff');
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
      const path = outline(kind, points);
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
  let printLayer;
  window.addEventListener?.('beforeprint', () => {
    if (!layer?.isConnected || printLayer) return;
    printLayer = layer.cloneNode(false);
    for (const mark of marks.values()) printLayer.append(shape(mark));
    layer.after(printLayer);
    layer.style.display = 'none';
  });
  window.addEventListener?.('afterprint', () => {
    if (!printLayer) return;
    printLayer.remove();
    printLayer = null;
    layer.style.display = '';
  });
  const rendered = new Map();
  let frame;
  function clearPreview() {
    cancelAnimationFrame(frame);
    frame = undefined;
    preview?.remove();
    preview = null;
  }
  function draw() {
    if (!layer?.isConnected) return;
    clearPreview();
    for (const [id, item] of rendered) {
      if (!marks.has(id)) {
        item.g.remove();
        rendered.delete(id);
      }
    }
    let right = 0, bottom = 0;
    const selection = new Set(selected);
    let next = layer.firstChild;
    for (const [id, mark] of marks) {
      let item = rendered.get(id);
      if (item?.mark !== mark) {
        const g = shape(mark);
        g.dataset.mark = id;
        if (item) {
          if (next === item.g) next = g;
          item.g.replaceWith(g);
        }
        item = { g, mark, right: 0, bottom: 0 };
        rendered.set(id, item);
        const map = mark.kind === 'map';
        const sticky = mark.kind.startsWith('sticky-');
        const radius = (mark.width || 1) / 2;
        for (const [x, y] of mark.points) {
          item.right = Math.max(item.right, x + (map ? 203 : sticky ? 58 : radius));
          item.bottom = Math.max(item.bottom, y + (map ? Math.max(noteLayout(mark.label).half, spacing() + noteLayout(branch(1)).half) : sticky ? noteLayout(mark.label).half : radius));
          if (map || sticky) break;
        }
      }
      const { g } = item;
      if (g !== next) layer.insertBefore(g, next);
      next = g.nextSibling;
      g.style.opacity = selection.has(id) ? '.6' : '';
      g.style.display = '';
      g.removeAttribute('transform');
      right = Math.max(right, item.right);
      bottom = Math.max(bottom, item.bottom);
    }
    layer.style.minWidth = right ? Math.ceil(right) + 'px' : '';
    layer.style.minHeight = bottom ? Math.ceil(bottom) + 'px' : '';
  }
  marks.observe(() => {
    active = null;
    selected = selected.filter(id => marks.has(id));
    onSelection?.(selected.length > 0);
    draw();
  });
  function fit(block) {
    const size = sizes.get(block.model.id);
    block.style.width = size ? size[0] + 'px' : '';
    block.style.height = size ? size[1] + 'px' : '';
  }
  // Mobile BlockSuite has no drag controller for moving cards between groups.
  function cardControls(card) {
    if (!card.view || card.view.readonly$.value || card.querySelector('.move-card')) return;
    const controls = document.createElement('div');
    controls.className = 'move-card';
    const groups = card.view.groupTrait.groupsDataList$.value;
    const index = groups?.findIndex(group => group.key === card.groupKey);
    if (!(index >= 0)) return;
    for (const step of [-1, 1]) {
      const button = document.createElement('button');
      button.textContent = step < 0 ? '←' : '→';
      button.setAttribute('aria-label', step < 0
        ? t('notebookMoveToPreviousColumn')
        : t('notebookMoveToNextColumn'));
      button.onclick = event => {
        event.stopPropagation();
        const manager = card.view.groupTrait;
        const list = manager.groupsDataList$.value;
        const current = list.findIndex(group => group.key === card.groupKey);
        const target = list[current + step];
        if (current < 0 || !target || card.view.readonly$.value) return;
        commit(() => manager.moveCardTo(card.cardId, card.groupKey, target.key, 'end'));
        requestAnimationFrame(() => {
          const selector = 'mobile-kanban-card[data-card-id="' + CSS.escape(card.cardId) + '"]';
          viewport.querySelector(selector)?.scrollIntoView({ block: 'nearest', inline: 'nearest' });
        });
      };
      controls.append(button);
    }
    card.append(controls);
  }
  function handles() {
    viewport.querySelectorAll('mobile-kanban-card').forEach(cardControls);
    for (const block of viewport.querySelectorAll(
      'affine-database,affine-table,affine-image,affine-attachment',
    )) {
      if (!block.model || block.querySelector(':scope > .resize-block')) continue;
      fit(block);
      const grip = document.createElement('button');
      grip.className = 'resize-block';
      grip.contentEditable = 'false';
      grip.tabIndex = 0;
      grip.setAttribute('aria-label', t('notebookResizeBlock'));
      grip.textContent = '⤡';
      const apply = (w, h) => [
        Math.max(130, Math.min(w, 4000)),
        Math.max(90, Math.min(h, 4000)),
      ];
      function persist(size) {
        commit(() => {
          if (size[0] > block.parentElement.clientWidth)
            expandPage(size[0] + layer.clientWidth - block.parentElement.clientWidth);
          sizes.set(block.model.id, size);
        });
      }
      let resizing;
      grip.onpointerdown = (e) => {
        if (resizing !== undefined || e.button !== 0) return;
        resizing = e.pointerId;
        e.preventDefault();
        e.stopPropagation();
        grip.setPointerCapture(e.pointerId);
        const { width, height } = block.getBoundingClientRect();
        let size;
        grip.onpointermove = (move) => {
          if (move.pointerId !== e.pointerId) return;
          const [w, h] = apply(width + move.clientX - e.clientX, height + move.clientY - e.clientY);
          size = [Math.round(w), Math.round(h)];
          block.style.maxWidth = 'none';
          block.style.width = w + 'px';
          block.style.height = h + 'px';
        };
        grip.onpointerup = (up) => {
          if (up.pointerId !== resizing) return;
          if (size || up.clientX !== e.clientX || up.clientY !== e.clientY)
            grip.onpointermove(up);
          resizing = undefined;
          grip.onpointermove = null;
          block.style.maxWidth = '';
          if (size) persist(size);
        };
        grip.onpointercancel = grip.onlostpointercapture = (cancel) => {
          if (cancel.pointerId !== resizing) return;
          resizing = undefined;
          grip.onpointermove = null;
          block.style.maxWidth = '';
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
        persist(apply(
          block.offsetWidth + (horizontal ? step : 0),
          block.offsetHeight + (horizontal ? 0 : step),
        ));
      };
      block.append(grip);
    }
  }
  sizes.observe(() =>
    viewport?.querySelectorAll('.resize-block').forEach((g) => fit(g.parentElement)),
  );
  function select(key) {
    if (active && key !== tool) {
      active = null;
      draw();
    }
    pan = null;
    if (key !== 'default') selected = [];
    onSelection?.(selected.length > 0);
    for (const g of layer?.children || []) g.style.opacity = selected.includes(g.dataset.mark) ? '.6' : '';
    tool = key;
    onToolChange?.(key);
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
      const height = Math.max(
        viewport.clientHeight,
        ...Array.from(viewport.children)
          .filter((c) => c !== layer)
          .map((c) => c.offsetTop + c.offsetHeight),
      );
      layer.style.height = `max(${height}px, var(--sheet-height, 0px))`;
    });
    for (const node of [viewport, ...viewport.children]) if (node !== layer) resize.observe(node);
    observer = new MutationObserver((records) => {
      if (records.some((r) => !layer.contains(r.target) && r.addedNodes.length)) handles();
    });
    observer.observe(viewport, { childList: true, subtree: true });
    handles();
    draw();
    select('text');
    // Touch already scrolls natively. Mouse and pen need drag-to-pan.
    viewport.addEventListener('pointerdown', e => {
      if (tool !== 'pan' || pan || e.pointerType === 'touch' || e.button !== 0) return;
      e.preventDefault();
      viewport.setPointerCapture(e.pointerId);
      pan = { id: e.pointerId, x: viewport.scrollLeft + e.clientX, y: viewport.scrollTop + e.clientY };
    }, true);
    viewport.addEventListener('pointermove', e => {
      if (pan?.id !== e.pointerId) return;
      viewport.scrollLeft = pan.x - e.clientX;
      viewport.scrollTop = pan.y - e.clientY;
    });
    for (const type of ['pointerup', 'pointercancel', 'lostpointercapture'])
      viewport.addEventListener(type, e => {
        if (pan?.id === e.pointerId) pan = null;
      });
    const point = (e) => {
      const box = layer.getBoundingClientRect();
      return [
        Math.max(0, Math.min(e.clientX - box.left, box.width)),
        Math.max(0, Math.min(e.clientY - box.top, box.height)),
      ];
    };
    const hit = (e) => document.elementFromPoint(e.clientX, e.clientY)?.closest('[data-mark]');
    layer.onpointerdown = (e) => {
      if (active || !e.isPrimary || e.button > 0) return;
      e.preventDefault();
      e.stopPropagation();
      layer.setPointerCapture(e.pointerId);
      const id = hit(e)?.dataset.mark;
      if (tool === 'default' && !selected.includes(id)) {
        const [x, y] = point(e);
        const { left, right, top, bottom } = selectionBounds();
        // A lasso group can be dragged from the gap between its strokes.
        if (id || selected.length < 2 || x < left || x > right || y < top || y > bottom)
          selected = id ? [id] : [];
      }
      if (tool === 'default' || tool === 'lasso') select(tool);
      active = { pointer: e.pointerId, kind: tool, points: [point(e)], ...style() };
      if (tool === 'eraser') erase(e);
    };
    function erase(e) {
      const box = layer.getBoundingClientRect();
      const clip = viewport.getBoundingClientRect();
      const end = [e.clientX - box.left, e.clientY - box.top];
      const start = active.lastHitPoint ?? end;
      const left = Math.max(0, clip.left - box.left);
      const top = Math.max(0, clip.top - box.top);
      const right = Math.min(box.width, clip.left + clip.width - box.left);
      const bottom = Math.min(box.height, clip.top + clip.height - box.top);
      const inside = ([x,y]) => x >= left && x <= right && y >= top && y <= bottom;
      active.lastHitPoint = inside(end) ? end : null;
      // Finish the visible part of an exit, then break the path until re-entry.
      if (!inside(start) && !inside(end)) return;
      const route = [inside(start) ? start : end, end];
      if (!inside(end)) {
        const [x,y] = start;
        const dx = end[0]-x, dy = end[1]-y;
        const t = Math.min(
          dx ? ((dx > 0 ? right : left)-x)/dx : Infinity,
          dy ? ((dy > 0 ? bottom : top)-y)/dy : Infinity,
        );
        route[1] = [x+dx*t, y+dy*t];
      }
      for (const el of layer.children) {
        const id = el.dataset.mark;
        const mark = marks.get(id);
        if (mark && !el.style.display && intersects(mark,route,false,11)) {
          (active.erased ??= []).push(id);
          el.style.display = 'none';
        }
      }
    }
    function selectionBounds() {
      let left=Infinity, top=Infinity, right=-Infinity, bottom=-Infinity;
      for (const id of selected) {
        const mark=marks.get(id);
        if (!mark) continue;
        for (const path of geometry(mark)) {
          const r = paintedRadius(mark, path);
          for (const [x,y] of path) {
            left=Math.min(left,x-r); right=Math.max(right,x+r);
            top=Math.min(top,y-r); bottom=Math.max(bottom,y+r);
          }
        }
      }
      return { left, right, top, bottom };
    }
    function shift(dx,dy) {
      const box = layer.getBoundingClientRect();
      const { left, right, top, bottom } = selectionBounds();
      // An already clipped stroke may move inward, but never jump on a tap.
      const clamp = (delta, low, high) =>
        Math.max(Math.min(0,low),Math.min(delta,Math.max(0,high)));
      return [clamp(dx,-left,box.width-right),clamp(dy,-top,box.height-bottom)];
    }
    layer.onpointermove = (e) => {
      if (active?.pointer !== e.pointerId) return;
      const [a, b] = point(e),
        [x, y] = active.points[0];
      if (tool === 'eraser') return erase(e);
      if (tool === 'brush' || tool === 'lasso') active.points.push([a, b]);
      else active.points[1] = [a, b];
      if (tool === 'default') {
        const [dx,dy] = shift(a-x,b-y);
        for (const g of layer.children)
          if (selected.includes(g.dataset.mark))
            g.setAttribute('transform', 'translate(' + dx + ' ' + dy + ')');
        return;
      }
      if (frame !== undefined) return;
      frame = requestAnimationFrame(() => {
        frame = undefined;
        if (!active) return;
        if (preview && (tool === 'brush' || tool === 'lasso')) {
          preview.firstChild.setAttribute('points', active.points);
        } else {
          preview?.remove();
          preview = shape(active);
          layer.append(preview);
        }
      });
    };
    layer.onpointercancel = layer.onlostpointercapture = (e) => {
      if (active?.pointer !== e.pointerId) return;
      active = null;
      draw();
    };
    layer.onpointerup = (e) => {
      if (active?.pointer !== e.pointerId) return;
      if (tool === 'eraser') erase(e);
      const mark = active;
      active = null;
      clearPreview();
      const [a, b] = point(e),
        [x, y] = mark.points[0];
      if (['rect','diamond','triangle','connector','ellipse'].includes(tool) &&
          Math.hypot(a-x,b-y) < 4) return;
      if (['rect','diamond','triangle','ellipse'].includes(tool) && (x === a || y === b)) return;
      mark.points.push([a, b]);
      if (tool === 'lasso' && !hasLassoArea(mark.points)) return;
      if (mark.points.length === 2 && x === a && y === b) mark.points[1] = [x + 0.1, y];
      if (tool !== 'brush' && tool !== 'lasso') mark.points = [mark.points[0], mark.points.at(-1)];
      if (tool === 'lasso') {
        selected = [];
        for (const [id, m] of marks)
          if (intersects(m,mark.points,true)) selected.push(id);
        select('default');
        for (const g of layer.children)
          if (selected.includes(g.dataset.mark)) g.style.opacity = '.6';
      } else if (tool === 'default') {
        if (!selected.length) return;
        const [dx,dy] = shift(a-x,b-y);
        if (!dx && !dy) {
          // Clear any preview transform without generating an undo entry.
          draw();
          return;
        }
        commit(() => {
          for (const id of selected) {
            const m = marks.get(id);
            if (m)
              marks.set(id, { ...m, points: m.points.map(([u, v]) => [u + dx, v + dy]) });
          }
        });
      } else if (tool === 'eraser') {
        commit(() => mark.erased?.forEach((id) => marks.delete(id)));
      } else {
        if (tool === 'map' || tool.startsWith('sticky-')) {
          const box = layer.getBoundingClientRect();
          const right = tool === 'map' ? 203 : 58;
          let value = t('notebookIdea');
          do {
            value = window.prompt(t('fieldText'), value);
            if (value == null) return;
            mark.label = value.trim();
          } while (!mark.label);
          const halfHeight = Math.max(noteLayout(mark.label).half,
            tool === 'map' ? spacing() + noteLayout(branch(-1)).half : 0);
          mark.points = [[
            Math.max(58, Math.min(x, box.width - right)),
            Math.max(halfHeight, Math.min(y, box.height - halfHeight)),
          ]];
        }
        commit(() => {
          if (!marks.size) onFirstMark?.(layer);
          marks.set(crypto.randomUUID(), mark);
        });
      }
    };
  }
  function deleteSelection() {
    if (active || !selected.length || tool !== 'default') return false;
    commit(() => {
      for (const id of selected) marks.delete(id);
    });
    return true;
  }
  return {
    deleteSelection,
    mount,
    select,
    cancelGesture(pointerId) {
      if (pan?.id === pointerId) pan = null;
      if (!active || active.pointer !== pointerId) return;
      active = null;
      draw();
    },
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
