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
const canvas = () => $('affine-edgeless-root');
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
  doc.resetHistory();
  const editor = new AffineEditorContainer();
  editor.doc = doc;
  editor.autofocus = false;
  const migrateInk = !config.rich && config.ink?.length;
  editor.mode = config.board || migrateInk ? 'edgeless' : 'page';
  $('main').replaceChildren(editor);
  await editor.updateComplete;
  function localize() {
    if (config.lang !== 'pt') return;
    const paragraph = editor.std.getService('affine:paragraph');
    if (paragraph) paragraph.placeholderGenerator = model =>
      /^h[1-6]$/.test(model.type) ? 'Título ' + model.type.slice(1) :
        model.type === 'text' ? 'Escreva aqui…' : '';
  }
  localize();
  root.dataset.theme = config.theme;
  if (migrateInk) {
    await new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(resolve)));
    const { service } = canvas();
    for (const stroke of config.ink) {
      const points = stroke.points.map(([x, y]) => [4096 * x, 4096 * y]);
      if (!points.length) continue;
      if (points.length === 1) points.push([points[0][0] + 0.1, points[0][1]]);
      service.addElement('brush', {
        points,
        lineWidth: stroke.width * 1.5,
        color: '#' + (stroke.color & 0xffffff).toString(16).padStart(6, '0'),
      });
    }
    if (!config.board) { editor.mode = 'page'; await editor.updateComplete; localize(); }
    doc.resetHistory();
  }
  let paper = config.rich?.paper ?? 'plain';
  root.dataset.paper = paper;
  const save = () => {
    try {
      notify({
        board: editor.mode === 'edgeless',
        title: doc.root.title.toString(),
        text: indexText(doc),
        rich: {
          bodyIndex: true,
          paper,
          data: encode(Y.encodeStateAsUpdate(doc.spaceDoc)),
          files: Object.fromEntries(assets.files),
        },
      });
    } catch (error) {
      console.error(error);
      notify({ error: true });
    }
  };
  doc.spaceDoc.on('update', save);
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
  function menu(label, options, run, current) {
    const select = document.createElement('select');
    select.setAttribute('aria-label', label);
    if (!current) select.add(new Option(label, ''));
    for (const [value, name] of Object.entries(options)) select.add(new Option(name, value));
    if (current) select.value = current;
    select.onchange = () => {
      const key = select.value;
      if (!current) select.selectedIndex = 0;
      if (key) run(key);
    };
    toolbar.append(select);
  }
  function note() {
    const notes = doc.getBlocksByFlavour('affine:note').map((b) => b.model);
    return (
      notes.find((n) => n.displayMode !== 'edgeless')?.id ??
      doc.addBlock('affine:note', {}, doc.root.id)
    );
  }
  function insert(type) {
    const parent = note();
    if (type === 'table' || type === 'kanban') {
      const svc = editor.std.getService('affine:database');
      const id = doc.addBlock('affine:database', {}, parent);
      svc.initDatabaseBlock(doc, doc.root, id, svc.viewPresets[type + 'ViewMeta'].type, false);
    } else if (type === 'file' || type === 'image') {
      const input = $('#upload');
      input.accept = type === 'image' ? 'image/*' : '';
      input.value = '';
      input.onchange = async () => {
        const file = input.files[0];
        if (!file) return;
        const sourceId = await doc.blobSync.set(file);
        doc.addBlock(
          type === 'image' ? 'affine:image' : 'affine:attachment',
          { sourceId, name: file.name, size: file.size, type: file.type },
          parent,
        );
        reveal();
      };
      input.click();
      return;
    } else if (type === 'todo' || type === 'bulleted')
      doc.addBlock('affine:list', { type }, parent);
    else doc.addBlock('affine:paragraph', { type }, parent);
    reveal();
  }
  function reveal() {
    requestAnimationFrame(() => {
      const v = $('.affine-page-viewport');
      if (v) v.scrollTop = v.scrollHeight;
    });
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
      else { popup.hidden = true; clearInterval(noticeTimer); }
    }, 1000);
  }
  function format(key) {
    for (const rich of editor.querySelectorAll('rich-text')) {
      const inline = rich.inlineEditor;
      const range = inline?.getInlineRange();
      if (!range?.length) continue;
      const selected = inline.getFormat(range);
      inline.formatText(range, {
        [key]: selected[key] ? null : key === 'background' ? '#ffe28a' : true,
      });
      return;
    }
    notice(t('Selecione uma palavra ou trecho.', 'Select text first.'));
  }
  let recording, requesting = false, finishing, completeStop;
  function stopAudio() {
    if (!finishing && recording) {
      finishing = new Promise(resolve => {
        completeStop = resolve;
        recording.stop();
      });
    }
    return finishing;
  }
  async function audio(button) {
    if (recording) {
      return stopAudio();
    }
    if (requesting) return;
    requesting = true;
    let stream;
    try {
      stream = await navigator.mediaDevices.getUserMedia({ audio: true });
      if (!button.isConnected) {
        stream.getTracks().forEach(track => track.stop());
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
          const name = 'ReadCon-' + Date.now() + (blob.type.includes('mp4') ? '.m4a' : '.webm');
          const sourceId = await doc.blobSync.set(blob);
          doc.addBlock(
            'affine:attachment',
            { sourceId, name, size: blob.size, type: blob.type },
            note(),
          );
          reveal();
          save();
        } catch (error) {
          console.error(error);
          notice(t('Falha ao anexar áudio', 'Could not attach audio'));
        } finally {
          recording = null;
          finishing = null;
          button.textContent = t('Gravar áudio', 'Record audio');
          button.disabled = false;
          notify({audioBusy:false});
          completeStop?.();
          completeStop = null;
        }
      };
      recorder.start();
      notify({audioBusy:true});
      button.textContent = t('■ Salvar áudio', '■ Save audio');
    } catch (error) {
      stream?.getTracks().forEach((track) => track.stop());
      recording = null;
      notice(t('Microfone indisponível', 'Microphone unavailable'));
    } finally {
      requesting = false;
    }
  }
  let penColor = config.penColor ?? '#185d9b';
  let penWidth = config.penWidth ?? 3;
  let hinted = false;
  const surface = doc.getBlocksByFlavour('affine:surface')[0]?.model;
  surface?.elementAdded.on(({id, local}) => {
    const model = surface.getElementById(id);
    if (!local || model?.type !== 'brush' || model.points.length > 1) return;
    model.color = penColor;
    model.lineWidth = penWidth;
  });
  function boardAction(key) {
    if (!hinted && (key === 'brush' || key === 'eraser')) {
      notice(t('Use Selecionar para editar textos', 'Use Select to edit text'));
      hinted = true;
    }
    const { gfx, service } = canvas();
    const x = gfx.viewport.centerX,
      y = gfx.viewport.centerY;
    const box = (x, y, w, h) => JSON.stringify([x, y, w, h]);
    if (key === 'map') {
      const children = [-1, 0, 1].map((i) => ({
        text: t('Ramo', 'Branch'),
        children: [],
        xywh: box(x + 90, y + i * 85, 100, 38),
      }));
      service.addElement('mindmap', {
        style: 1,
        children: {
          text: doc.root.title.toString() || t('Ideia', 'Idea'),
          children,
          xywh: box(x - 160, y, 170, 56),
        },
      });
    } else if (key.startsWith('sticky-')) {
      const id = service.addBlock(
        'affine:note',
        {
          xywh: box(x - 130, y - 60, 260, 120),
          displayMode: 'edgeless',
          background: '--affine-note-background-' + key.slice(7),
        },
        doc.root.id,
      );
      doc.addBlock('affine:paragraph', { text: new doc.Text(t('Ideia', 'Idea')) }, id);
    } else if (['rect', 'ellipse', 'diamond', 'triangle'].includes(key)) {
      gfx.tool.setTool('shape', { shapeName: key });
    } else if (key === 'connector' || key === 'lasso') gfx.tool.setTool(key, { mode: 0 });
    else if (key === 'pan') gfx.tool.setTool('pan', { panning: true });
    else gfx.tool.setTool(key);
  }
  const pen = installPen(canvas, config.eraser);
  const paperEditor = paperTools(doc, () => ({color:penColor,width:penWidth}), t);
  function render() {
    paperEditor.mount();
    toolbar.replaceChildren();
    const board = editor.mode === 'edgeless';
    async function useMode(mode, fn) {
      if (editor.mode !== mode) {
        if (recording) await stopAudio();
        pen.cancel();
        editor.mode = mode;
        await editor.updateComplete;
        await new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)));
        localize();
        render();
        save();
      }
      if (editor.mode === mode) fn?.();
    }
    action(t('Escrever', 'Write'), () => board ? useMode('page') : paperEditor.select('text'));
    action('↶', () => doc.undo()).title = t('Desfazer', 'Undo');
    action('↷', () => doc.redo()).title = t('Refazer', 'Redo');
    {
      menu(
        t('Ferramentas', 'Tools'),
        {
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
        key => board ? boardAction(key) : paperEditor.select(key),
      );
    }
    {
      const color = document.createElement('input');
      color.type = 'color';
      color.setAttribute('aria-label', t('Cor da caneta', 'Pen color'));
      color.value = penColor;
      color.oninput = () => { penColor = color.value; };
      toolbar.append(color);
      const width = document.createElement('select');
      width.setAttribute('aria-label', t('Espessura da caneta', 'Pen width'));
      for (const n of new Set([1, 2, 3, 5, 8, penWidth]))
        width.add(new Option(String(n), String(n), false, n === penWidth));
      width.onchange = () => { penWidth = Number(width.value); };
      toolbar.append(width);
    }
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
        type => useMode("page", () => {
          paperEditor.select('text');
          insert(type);
        }),
      );
    }
    if (!board) {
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
      const mic = action(t('Gravar áudio', 'Record audio'), () => {
        if (recording || window.confirm(t('Iniciar gravação de áudio?', 'Start audio recording?'))) audio(mic);
      });
      action(t('Imprimir / PDF', 'Print / PDF'), () => window.print());
      action(t('Quadro livre', 'Free canvas'), () => useMode('edgeless'));
    }

  }
  render();
  save();
};
