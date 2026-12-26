import '@toeverything/theme/style.css';
import { effects as blocks } from '@blocksuite/blocks/effects';
import { effects as presets } from '@blocksuite/presets/effects';
import { AffineEditorContainer } from '@blocksuite/presets';
import { AffineSchemas } from '@blocksuite/blocks/schemas';
import { DocCollection, Schema } from '@blocksuite/store';
import { MemoryBlobSource } from '@blocksuite/sync';
import * as Y from 'yjs';

blocks();
presets();
import { paperTools } from './paper.js';
import { installPen } from './pen.js';

const $ = (selector) => document.querySelector(selector);
const root = document.documentElement;
if (location.hash === '#en') {
  root.lang = 'en';
  document.title = 'ReadCon · Notebooks';
  $('.preparing')?.setAttribute('aria-label', 'Preparing page');
}
const decode = (data) => Uint8Array.from(atob(data), (c) => c.charCodeAt(0));
function encode(bytes) {
  const chunks = [];
  for (let i = 0; i < bytes.length; i += 16384)
    chunks.push(String.fromCharCode(...bytes.subarray(i, i + 16384)));
  return btoa(chunks.join(''));
}

// Store the binary document and attachments together in the ReadCon backup.
// Persist bytes before a block references its image, even on a fast tab switch.
class Assets extends MemoryBlobSource {
  constructor(files) {
    super();
    this.files = new Map(Object.entries(files ?? {}));
    for (const [key, { data, type }] of this.files)
      this.map.set(key, new Blob([decode(data)], { type }));
  }
  async set(key, blob) {
    this.files.set(key, {
      data: encode(new Uint8Array(await blob.arrayBuffer())),
      type: blob.type,
    });
    return super.set(key, blob);
  }
  delete(key) {
    this.files.delete(key);
    return super.delete(key);
  }
}

function init(doc, config) {
  const page = doc.addBlock('affine:page', { title: new doc.Text(config.name) });
  doc.addBlock('affine:surface', {}, page);
  const note = doc.addBlock('affine:note', {}, page);
  for (const item of config.blocks) {
    const text = new doc.Text(item.text);
    if (item.kind === 'task')
      doc.addBlock('affine:list', { text, type: 'todo', checked: item.checked }, note);
    else
      doc.addBlock(
        'affine:paragraph',
        { text, type: item.kind === 'heading' ? 'h2' : 'text' },
        note,
      );
  }
  if (!config.blocks.length) doc.addBlock('affine:paragraph', {}, note);
}

function indexText(doc) {
  const result = [];
  function visit(block) {
    for (const field of ['title', 'text', 'name', 'caption']) {
      const value = block[field]?.toString();
      if (value && value !== '[object Object]') result.push(value);
    }
    for (const child of block.children) visit(child);
  }
  for (const child of doc.root.children) visit(child);
  for (const mark of doc.spaceDoc.getMap('paper-marks').values()) {
    if (mark.label) result.push(mark.label);
  }
  return result.join('\n');
}

window.readconStart = async (config, notify) => {
  const t = (pt, en) => (config.lang === 'en' ? en : pt);
  root.lang = config.lang;
  root.style.colorScheme = config.theme;
  root.style.setProperty('--ink', config.foreground ?? '#202020');
  for (const key of ['surface', 'accent', 'on-accent'])
    root.style.setProperty('--' + key, config[key]);
  const assets = new Assets(config.rich?.files);
  const collection = new DocCollection({
    schema: new Schema().register(AffineSchemas),
    blobSources: { main: assets },
  });
  collection.meta.initialize();
  const doc = collection.createDoc({ id: config.id });
  doc.load();
  if (config.rich) Y.applyUpdate(doc.spaceDoc, decode(config.rich.data));
  if (config.rich && doc.root && doc.root.title.toString() !== config.name) {
    doc.root.title.yText.delete(0, doc.root.title.length);
    doc.root.title.yText.insert(0, config.name);
  }
  if (!config.rich) init(doc, config);
  if (!doc.root) throw Error('Invalid document');
  const sheets = new Map([
    ['a4', ['A4', '210mm', '297mm']],
    ['a5', ['A5', '148mm', '210mm']],
    ['letter', [t('Carta', 'Letter'), '8.5in', '11in']],
  ]);
  const layout = doc.spaceDoc.getMap('paper-layout');
  if (!config.rich && sheets.has(config.sheetSize)) layout.set('width', config.sheetSize);
  doc.resetHistory();
  const editor = new AffineEditorContainer();
  editor.doc = doc;
  editor.autofocus = false;
  editor.mode = 'page';
  $('main').replaceChildren(editor);
  await editor.updateComplete;
  function localize() {
    if (config.lang !== 'pt') return;
    const paragraph = editor.std.getService('affine:paragraph');
    if (paragraph)
      paragraph.placeholderGenerator = (model) =>
        /^h[1-6]$/.test(model.type)
          ? 'Título ' + model.type.slice(1)
          : model.type === 'text'
            ? 'Escreva aqui…'
            : '';
  }
  localize();
  root.dataset.theme = config.theme;
  let paper = config.rich?.paper ?? 'plain';
  root.dataset.paper = paper;
  let timer;
  let sent = new Map(assets.files);
  const save = () => {
    clearTimeout(timer);
    timer = undefined;
    try {
      notify({
        title: doc.root.title.toString(),
        text: indexText(doc),
        rich: {
          bodyIndex: true,
          paper,
          data: encode(Y.encodeStateAsUpdate(doc.spaceDoc)),
          files: Object.fromEntries(config.fileDelta
            ? [...assets.files].filter(([id, file]) => sent.get(id) !== file)
            : assets.files),
        },
        removedFiles: config.fileDelta
          ? [...sent.keys()].filter(id => !assets.files.has(id))
          : undefined,
      });
      sent = new Map(assets.files);
    } catch (error) {
      console.error(error);
      notify({ error: true });
    }
  };
  // Bound the delay during continuous typing. Flush before the host changes pages.
  const flush = () => { if (timer !== undefined) save(); };
  window.readconFlush = flush;
  window.addEventListener('pagehide', flush);
  window.addEventListener('blur', flush);
  document.addEventListener('visibilitychange', () => { if (document.hidden) flush(); });
  doc.spaceDoc.on('update', () => { timer ??= setTimeout(save, 120); });
  const toolbar = $('#actions');
  function action(label, fn, active) {
    const control = document.createElement('button');
    control.textContent = label;
    if (active !== undefined) control.setAttribute('aria-pressed', String(active));
    control.onmousedown = (e) => e.preventDefault();
    control.onclick = fn;
    toolbar.append(control);
    return control;
  }
  function menu(label, options, run, current, selected) {
    const panel = document.createElement('dialog');
    panel.className = 'choices';
    panel.setAttribute('aria-label', label);
    document.body.append(panel);
    function position() {
      const rect = trigger.getBoundingClientRect();
      panel.style.top = rect.bottom + 4 + 'px';
      panel.style.maxHeight = Math.max(0, innerHeight - rect.bottom - 12) + 'px';
      panel.style.left = Math.max(4, Math.min(rect.left, innerWidth - panel.offsetWidth - 4)) + 'px';
    }
    const trigger = action(current ? options[current] : label, () => {
      if (selected) {
        const value = selected();
        for (const item of panel.children)
          item.setAttribute('aria-pressed', String(item.value === value));
      }
      panel.showModal();
      position();
      window.addEventListener('resize', position);
      panel.onclose = () => window.removeEventListener('resize', position);
      panel.querySelector('[aria-pressed="true"]')?.focus();
    });
    trigger.className = 'choice';
    trigger.setAttribute('aria-label', label);
    trigger.setAttribute('aria-haspopup', 'dialog');
    panel.onclick = (e) => {
      if (e.target === panel) panel.close();
    };
    for (const [key, name] of Object.entries(options)) {
      const item = document.createElement('button');
      item.textContent = name;
      item.value = key;
      if (current) item.setAttribute('aria-pressed', String(key === String(current)));
      item.onclick = () => {
        panel.close();
        if (current) setValue(key);
        run(key);
      };
      panel.append(item);
    }
    return setValue;
    function setValue(value) {
      trigger.textContent = options[value];
      for (const item of panel.children)
        item.setAttribute('aria-pressed', String(item.value === value));
    }
  }
  function note() {
    const notes = doc.getBlocksByFlavour('affine:note').map((b) => b.model);
    return (
      notes.find((n) => n.displayMode !== 'edgeless')?.id ??
      doc.addBlock('affine:note', {}, doc.root.id)
    );
  }
  // A modal or native file picker clears the browser selection.
  let cursor;
  function rememberCursor() {
    const node = window.getSelection()?.focusNode;
    const rich = (node?.nodeType === 1 ? node : node?.parentElement)?.closest('rich-text');
    const block = rich?.closest('affine-paragraph,affine-list');
    const range = rich?.inlineEditor?.getInlineRange();
    if (block && range && !block.closest('affine-database')) {
      cursor = { id: block.model.id, offset: range.index + range.length };
    }
  }
  document.addEventListener('selectionchange', rememberCursor);
  toolbar.addEventListener('pointerdown', rememberCursor, true);
  editor.addEventListener('pointerdown', () => { cursor = undefined; }, true);

  // A caret left in a paragraph can scroll the page back to it while the
  // card is being tapped, so the click would miss the cell.
  editor.addEventListener('pointerdown', event => {
    if (!event.target.closest('mobile-kanban-cell')) return;
    const node = window.getSelection()?.anchorNode;
    const block = (node?.nodeType === 1 ? node : node?.parentElement)
      ?.closest('affine-paragraph,affine-list');
    if (!block || block.closest('affine-database')) return;
    document.activeElement?.blur();
    window.getSelection().removeAllRanges();
    editor.std.selection.clear();
  }, true);

  // The mobile cell replaces its DOM on the first tap. Restore the caret
  // after rendering if the browser focused the old element.
  editor.addEventListener('click', event => {
    const cell = event.target.closest('mobile-kanban-cell');
    if (!cell?.closest('.mobile-card-header-title') || cell.isEditing) return;
    requestAnimationFrame(() => {
      if (!cell.isConnected || cell.view.readonly$.value) return;
      if (!cell.isEditing) cell.selectCurrentCell(true);
      cell.updateComplete.then(() => {
        const rich = cell.querySelector('rich-text');
        if (!rich || !cell.isEditing) return;
        rich.updateComplete.then(() => {
          if (!rich.isConnected || rich.contains(window.getSelection()?.anchorNode)) return;
          rich.querySelector('[contenteditable="true"]')?.focus({ preventScroll: true });
          rich.inlineEditor?.focusEnd();
        });
      });
    });
  }, true);

  function place(flavour, props, at, setup) {
    let id;
    doc.captureSync();
    doc.transact(() => {
      const model = at && doc.getBlock(at.id)?.model;
      const parent = model && doc.getParent(model);
      let index;
      if (parent && at.after) {
        index = parent.children.indexOf(model) + 1;
      } else if (parent && model.text) {
        index = parent.children.indexOf(model);
        const offset = Math.min(at.offset, model.text.length);
        if (offset || !model.text.length) index++;
        if (offset && offset < model.text.length) {
          const text = model.text.split(offset);
          doc.addBlock(model.flavour, { type: model.type, text }, parent.id, index);
        }
      }
      id = doc.addBlock(flavour, props, parent?.id ?? note(), index);
    });
    setup?.(id);
    doc.captureSync();
    // A board or attachment has no text caret. Keep the next insertion
    // beside it until the user chooses another position.
    cursor = { id, after: true };
    requestAnimationFrame(() => {
      const block = editor.querySelector('[data-block-id="' + CSS.escape(id) + '"]');
      block?.scrollIntoView({ block: 'nearest', inline: 'nearest' });
      if (block?.matches('affine-paragraph,affine-list'))
        block.querySelector('rich-text')?.inlineEditor?.focusEnd();
    });
  }
  async function attach(file, type, at) {
    try {
      const sourceId = await doc.blobSync.set(file);
      place(type === 'image' ? 'affine:image' : 'affine:attachment',
        { sourceId, name: file.name, size: file.size, type: file.type }, at);
      return cursor;
    } catch (error) {
      console.error(error);
      notice(t('Falha ao anexar arquivo', 'Could not attach file'));
      return at;
    }
  }
  const surface = $('main');
  surface.addEventListener('dragover', event => {
    if (!event.dataTransfer?.types.includes('Files')) return;
    event.preventDefault();
    event.stopPropagation();
    event.dataTransfer.dropEffect = 'copy';
  }, true);
  surface.addEventListener('drop', async event => {
    const files = Array.from(event.dataTransfer?.files ?? []);
    if (!files.length) return;
    event.preventDefault();
    event.stopPropagation();
    const images = files.filter(file => file.type.startsWith('image/'));
    if (images.length !== files.length)
      notice(t('Solte apenas imagens na página', 'Drop only images on the page'));
    if (!images.length) return;
    const block = event.target.closest('affine-paragraph,affine-list,affine-image,affine-attachment');
    let at = block?.model && !block.closest('affine-database')
      ? { id: block.model.id, after: true } : undefined;
    selectTool('text');
    for (const file of images) at = await attach(file, 'image', at);
  }, true);
  function insert(type) {
    const at = cursor;
    if (type === 'table' || type === 'kanban') {
      const svc = editor.std.getService('affine:database');
      place('affine:database', {}, at, (id) =>
        svc.initDatabaseBlock(doc, doc.root, id, svc.viewPresets[type + 'ViewMeta'].type, false));
    } else if (type === 'file' || type === 'image') {
      const input = $('#upload');
      input.accept = type === 'image' ? 'image/*' : '';
      input.value = '';
      input.onchange = async () => {
        const file = input.files[0];
        if (!file) return;
        await attach(file, type, at);
      };
      input.click();
    } else {
      place(type === 'todo' || type === 'bulleted' ? 'affine:list' : 'affine:paragraph', { type }, at);
    }
  }
  let noticeTimer;
  function notice(text) {
    const popup = $('#notice');
    popup.hidden = false;
    popup.textContent = text;
    clearInterval(noticeTimer);
    let remaining = 5;
    popup.textContent = text + ' · 5s';
    noticeTimer = setInterval(() => {
      remaining--;
      if (remaining > 0) popup.textContent = text + ' · ' + remaining + 's';
      else {
        popup.hidden = true;
        clearInterval(noticeTimer);
      }
    }, 1000);
  }
  function format(key) {
    const ranges = [];
    for (const rich of editor.querySelectorAll('rich-text')) {
      const inline = rich.inlineEditor;
      const range = inline?.getInlineRange();
      if (!range?.length) continue;
      ranges.push({ inline, range });
    }
    if (ranges.length) {
      const remove = ranges.every(({ inline, range }) => inline.getFormat(range)[key]);
      for (const { inline, range } of ranges) {
        inline.formatText(range, { [key]: remove ? null : key === 'background' ? '#ffe28a' : true });
      }
      return;
    }
    notice(t('Selecione uma palavra ou trecho.', 'Select text first.'));
  }
  let recording,
    requesting = false,
    finishing,
    completeStop;
  function stopAudio() {
    if (!finishing && recording) {
      finishing = new Promise((resolve) => {
        completeStop = resolve;
        recording.stop();
      });
    }
    return finishing;
  }
  async function audio(button, at) {
    if (recording) {
      return stopAudio();
    }
    if (requesting) return;
    requesting = true;
    let stream;
    try {
      stream = await navigator.mediaDevices.getUserMedia({ audio: true });
      if (!button.isConnected) {
        stream.getTracks().forEach((track) => track.stop());
        return;
      }
      const recorder = new MediaRecorder(stream);
      recording = recorder;
      const chunks = [];
      recorder.ondataavailable = (e) => chunks.push(e.data);
      recorder.onstop = async () => {
        stream.getTracks().forEach((track) => track.stop());
        try {
          button.disabled = true;
          button.textContent = t('Salvando áudio…', 'Saving audio…');
          const blob = new Blob(chunks, { type: recorder.mimeType });
          if (!blob.size) throw new Error('Empty recording');
          const name = 'ReadCon-' + Date.now() + (blob.type.includes('mp4') ? '.m4a' : '.webm');
          const sourceId = await doc.blobSync.set(blob);
          place(
            'affine:attachment',
            { sourceId, name, size: blob.size, type: blob.type },
            at,
          );
          save();
        } catch (error) {
          console.error(error);
          notice(t('Falha ao anexar áudio', 'Could not attach audio'));
        } finally {
          recording = null;
          finishing = null;
          button.textContent = t('Gravar áudio', 'Record audio');
          button.disabled = false;
          notify({ audioBusy: false });
          completeStop?.();
          completeStop = null;
        }
      };
      recorder.start();
      notify({ audioBusy: true });
      button.textContent = t('■ Salvar áudio', '■ Save audio');
    } catch (error) {
      stream?.getTracks().forEach((track) => track.stop());
      recording = null;
      notice(t('Microfone indisponível', 'Microphone unavailable'));
    } finally {
      requesting = false;
    }
  }
  const stroke = $('#stroke');
  const color = stroke.querySelector('input[type=color]');
  const thickness = $('#thickness');
  const sample = stroke.querySelector('.sample');
  const closeStroke = stroke.querySelector('button');
  const strokeTools = new Set(['brush', 'rect', 'ellipse', 'diamond', 'triangle', 'connector', 'map']);
  stroke.setAttribute('aria-label', t('Ajustes do traço', 'Stroke settings'));
  closeStroke.setAttribute('aria-label', t('Fechar ajustes do traço', 'Close stroke settings'));
  color.setAttribute('aria-label', t('Cor personalizada', 'Custom color'));
  color.value = config.penColor ?? '#185d9b';
  thickness.value = config.penWidth ?? 3;
  const swatches = [
    ['#185d9b', t('Azul', 'Blue')],
    ['#202020', t('Preto', 'Black')],
    ['#c62828', t('Vermelho', 'Red')],
    ['#2e7d32', t('Verde', 'Green')],
    ['#6a1b9a', t('Roxo', 'Purple')],
    ['#ff9800', t('Laranja', 'Orange')],
    ['#ffeb3b', t('Amarelo', 'Yellow')],
  ].map(([value, name]) => {
    const button = document.createElement('button');
    button.setAttribute('aria-label', name);
    button.style.setProperty('--swatch', value);
    button.value = value;
    button.onclick = () => {
      color.value = value;
      previewStroke();
    };
    color.before(button);
    return button;
  });
  function previewStroke() {
    for (const button of swatches)
      button.setAttribute('aria-pressed', String(button.value === color.value));
    stroke.querySelector('label').textContent = t('Espessura', 'Width') + ' · ' + thickness.value;
    sample.style.backgroundColor = color.value;
    sample.style.height = thickness.value + 'px';
  }
  color.oninput = thickness.oninput = previewStroke;
  previewStroke();
  function showStroke(open) {
    stroke.hidden = !open;
    strokeToggle.setAttribute('aria-expanded', String(open));
  }
  function selectTool(key) {
    paperEditor.select(key);
    strokeToggle.hidden = !strokeTools.has(key);
    showStroke(!strokeToggle.hidden);
  }
  doc.history.addToScope([layout]);
  const pageWidths = [1200, 1600, 2400, 3200, 4800];
  function expandPage(minimum) {
    if (sheets.has(layout.get('width'))) return;
    const width = pageWidths.find(w => w >= minimum) ?? pageWidths.at(-1);
    if (width > (Number(layout.get('width')) || 0)) layout.set('width', String(width));
  }
  const paperEditor = paperTools(doc, () => ({ color: color.value, width: thickness.valueAsNumber }), t, expandPage);
  paperEditor.mount();
  installPen(paperEditor, config.eraser);
  action(t('Escrever', 'Write'), () => selectTool('text'));
  action('↶', () => doc.undo()).title = t('Desfazer', 'Undo');
  action('↷', () => doc.redo()).title = t('Refazer', 'Redo');
  {
    menu(
      t('Ferramentas', 'Tools'),
      {
        text: t('Modo de escrita', 'Writing mode'),
        default: t('Selecionar', 'Select'),
        pan: t('Mover', 'Pan'),
        brush: t('Caneta', 'Pen'),
        eraser: t('Borracha', 'Eraser'),
        lasso: t('Laço', 'Lasso'),
        connector: t('Conector', 'Connector'),
        rect: t('Retângulo', 'Rectangle'),
        ellipse: t('Elipse', 'Ellipse'),
        diamond: t('Losango', 'Diamond'),
        triangle: t('Triângulo', 'Triangle'),
        map: t('Mapa mental', 'Mind map'),
        'sticky-yellow': t('Nota amarela', 'Yellow note'),
        'sticky-blue': t('Nota azul', 'Blue note'),
        'sticky-green': t('Nota verde', 'Green note'),
        'sticky-purple': t('Nota roxa', 'Purple note'),
      },
      selectTool,
      undefined,
      () => paperEditor.tool,
    );
  }
  const strokeToggle = action(t('Traço', 'Stroke'), () => showStroke(stroke.hidden));
  strokeToggle.setAttribute('aria-controls', stroke.id);
  strokeToggle.hidden = true;
  showStroke(false);
  closeStroke.onclick = () => {
    showStroke(false);
    strokeToggle.focus();
  };
  stroke.onkeydown = event => {
    if (event.key === 'Escape') closeStroke.click();
  };
  {
    menu(
      t('Inserir', 'Insert'),
      {
        text: t('Texto', 'Text'),
        h2: t('Título', 'Heading'),
        todo: t('Tarefa', 'Task'),
        bulleted: t('Lista', 'List'),
        quote: t('Citação', 'Quote'),
        table: t('Tabela', 'Table'),
        kanban: 'Kanban',
        image: t('Imagem', 'Image'),
        file: t('Anexo', 'Attachment'),
      },
      (type) => {
        selectTool('text');
        insert(type);
      },
    );
  }
  {
    for (const [key, symbol, label] of [
      ['bold', 'B', t('Negrito', 'Bold')],
      ['italic', 'I', t('Itálico', 'Italic')],
      ['underline', 'U', t('Sublinhar', 'Underline')],
      ['strike', 'S', t('Tachar', 'Strike')],
      ['background', '▰', t('Realçar', 'Highlight')],
    ]) {
      const button = action(symbol, () => format(key));
      button.title = label;
      button.setAttribute('aria-label', label);
      button.className = key;
    }
    menu(
      t('Papel', 'Paper'),
      {
        plain: t('Liso', 'Plain'),
        lines: t('Pautado', 'Ruled'),
        grid: t('Quadriculado', 'Grid'),
      },
      (value) => {
        root.dataset.paper = paper = value;
        save();
      },
      paper,
    );
    const widths = {
      auto: t('Automática', 'Automatic'),
      ...Object.fromEntries([...sheets].map(([id, [label]]) => [id, label])),
      full: t('Tela inteira', 'Full width'),
      ...Object.fromEntries(pageWidths.map(w => [w, w + ' px'])),
    };
    const widthMenu = menu(t('Largura da página', 'Page width'), widths,
      value => {
        doc.captureSync();
        doc.transact(() => layout.set('width', value));
        doc.captureSync();
      }, layout.get('width') ?? 'auto');
    const printStyle = document.createElement('style');
    document.head.append(printStyle);
    function applyWidth() {
      const value = layout.get('width') ?? 'auto';
      const sheet = sheets.get(value);
      const main = $('main');
      main.toggleAttribute('data-sheet', !!sheet);
      main.style.setProperty('--sheet-width', sheet?.[1] ?? 'auto');
      main.style.setProperty('--sheet-height', sheet?.[2] ?? '0px');
      printStyle.textContent = sheet ? `@page { size: ${sheet[1]} ${sheet[2]}; margin: 0; }` : '';
      main.toggleAttribute('data-wide', value !== 'auto');
      main.style.setProperty('--page-width', (Number(value) || 0) + 'px');
      widthMenu(value);
    }
    layout.observe(applyWidth);
    applyWidth();
    const mic = action(t('Gravar áudio', 'Record audio'), () => {
      if (recording || window.confirm(t('Iniciar gravação de áudio?', 'Start audio recording?')))
        audio(mic, cursor);
    });
    action(t('Imprimir / PDF', 'Print / PDF'), () => window.print());
  }
  save();
};
