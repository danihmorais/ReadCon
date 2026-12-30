const { test } = require('node:test');
const assert = require('node:assert/strict');
const { readFile } = require('node:fs/promises');
const { chromium } = require('playwright');

async function waitForCaret(locator) {
  await locator.evaluate(async element => {
    for (let i = 0; i < 120; i++) {
      await new Promise(requestAnimationFrame);
      if (element.contains(getSelection()?.anchorNode)) return;
    }
    throw Error('Caret did not enter the requested text block');
  });
}

async function notebook(t, options = {}) {
  const browser = await chromium.launch({
    executablePath: process.env.CHROMIUM_PATH,
    args: ['--no-sandbox'],
  });
  t.after(() => browser.close());
  const p = await browser.newPage({ hasTouch: true, ...options, viewport: { width: 390, height: 650 } });
  p.setDefaultTimeout(10000);
  const errors = [];
  p.on('pageerror', (error) => errors.push(error.message));
  await p.route('**/*', async (route) => {
    const url = new URL(route.request().url());
    assert.equal(url.origin, 'https://test.invalid');
    if (url.pathname === '/app/')
      return route.fulfill({
        contentType: 'text/html',
        body: '<meta name="viewport" content="width=device-width,initial-scale=1"><style>body{margin:0;height:100vh}</style><script src="notebook_bridge.js"></script>',
      });
    const name = url.pathname.slice(5);
    if (!/^notebook[\w./-]+$/.test(name)) return route.abort();
    return route.fulfill({
      body: await readFile('web/' + name),
      contentType: name.endsWith('.js')
        ? 'text/javascript'
        : name.endsWith('.css')
          ? 'text/css'
          : 'text/html',
    });
  });
  await p.goto('https://test.invalid/app/');
  const mount = async (language = 'pt') => {
    await p.evaluate((lang) => {
      const previous = document.querySelector('iframe');
      if (previous) window.readconNotebookFlush(previous);
      previous?.remove();
      const iframe = document.createElement('iframe');

      const config = {
        id: 'sample',
        sheetSize: window.sheetSize,
        lang,
        theme: 'dark',
        surface: '#161b23',
        foreground: '#eeeeee',
        accent: '#234567',
        'on-accent': '#ffffff',
        name: 'Estudo',
        blocks: [{ kind: 'text', text: 'Aula' }],
        board: true,
        ink: [{points:[[0.1,0.2],[0.3,0.4]],width:3,color:0xff123456}],
        eraser: true,
        fileDelta: true,
        rich: window.saved?.rich,
      };
      window.readconNotebook(
        iframe,
        JSON.stringify(config),
        (result) => {
          const data = JSON.parse(result);
          if ('importBusy' in data) window.importBusy = data.importBusy;
          if (!data.rich) return;
          const files = { ...window.saved?.rich.files };
          for (const id of data.removedFiles) delete files[id];
          window.transfers ??= [];
          window.transfers.push(Object.keys(data.rich.files).length);
          data.rich.files = Object.assign(files, data.rich.files);
          window.saved = data;
        },
      );
      document.body.append(iframe);
    }, language);
    const frame = p.frameLocator('iframe');
    await frame.locator('affine-paragraph').first().waitFor();
    return frame;
  };
  return { p, mount, errors };
}

test('Ajustes do traço mostram a cor e a espessura das próximas marcas', async t => {
  const { p, mount, errors } = await notebook(t);
  const frame = await mount();
  const panel = frame.getByRole('region', { name: 'Ajustes do traço' });
  let active = 'text';
  const choose = async key => {
    await frame.getByRole('button', { name: 'Ferramentas', exact: true }).click();
    const dialog = frame.getByRole('dialog');
    const checked = dialog.locator('[aria-pressed=true]');
    assert.equal(await checked.count(), 1);
    assert.equal(await checked.getAttribute('value'), active);
    const item = dialog.locator('button[value="' + key + '"]');
    const selectedName = await item.textContent();
    await item.click();
    const trigger = frame.getByRole('button', { name: 'Ferramentas', exact: true });
    assert.equal(await trigger.textContent(), 'Ferramentas · ' + selectedName);
    active = key;
  };
  const draw = async x => {
    await p.mouse.move(x, 230);
    await p.mouse.down();
    await p.mouse.move(x + 80, 310, { steps: 4 });
    await p.mouse.up();
  };
  assert.equal(await panel.isVisible(), false);
  await choose('brush');
  assert.ok(await panel.isVisible());
  assert.ok(await panel.evaluate(el => el.scrollWidth <= el.clientWidth));
  for (const [selector, pseudo] of [['.sample', null], ['.palette button', '::before']]) {
    assert.match(await panel.locator(selector).first().evaluate((el, pseudo) =>
      getComputedStyle(el, pseudo).boxShadow, pseudo), /rgb\(238, 238, 238\)/);
  }
  await panel.getByRole('button', { name: 'Vermelho' }).click();
  const width = panel.getByRole('slider', { name: /Espessura/ });
  await width.press('End');
  assert.equal(await width.inputValue(), '40');
  await width.press('Home');
  assert.equal(await width.inputValue(), '1');
  await width.fill('5');
  assert.deepEqual(await panel.locator('.sample').evaluate(el =>
    [getComputedStyle(el).backgroundColor, el.offsetHeight]), ['rgb(198, 40, 40)', 5]);
  await panel.getByLabel('Fechar ajustes do traço').click();
  assert.equal(await panel.isVisible(), false);
  await draw(60);
  await frame.getByRole('button', { name: 'Traço', exact: true }).click();
  assert.equal(await width.inputValue(), '5');
  await choose('rect');
  await panel.getByLabel('Cor personalizada').fill('#3478ac');
  await width.fill('12');
  await draw(190);
  assert.deepEqual(await frame.locator('.paper-marks g[data-mark]').evaluateAll(nodes =>
    nodes.map(el => [el.getAttribute('stroke'), el.getAttribute('stroke-width')])),
    [['#c62828', '5'], ['#3478ac', '12']]);
  for (const key of ['ellipse', 'triangle', 'diamond', 'connector', 'map']) {
    await choose(key);
    assert.equal(await width.inputValue(), '12');
  }
  for (const key of ['eraser', 'lasso', 'default', 'pan', 'sticky-blue']) {
    await choose(key);
    assert.equal(await panel.isVisible(), false);
  }
  await choose('brush');
  await frame.getByRole('button', { name: 'Escrever', exact: true }).click();
  assert.equal(await panel.isVisible(), false);
  assert.equal(await frame.getByRole('button', { name: 'Ferramentas' }).textContent(), 'Ferramentas');
  assert.deepEqual(errors, []);
});

test('ReadCon editor embeds locally and round-trips text, assets, database, paper drawings and S Pen', async (t) => {
  const { p, mount, errors } = await notebook(t);
  let frame = await mount();
  const choose = async (label, value) => {
    await frame.getByRole('button', { name: label, exact: true }).click();
    const panel = frame.getByRole('dialog', { name: label, exact: true });
    assert.equal(await panel.evaluate(e => getComputedStyle(e).backgroundColor), 'rgb(22, 27, 35)');
    await panel.locator('button[value="' + value + '"]').click();
  };
  const editor = () => frame.locator('affine-editor-container');
  assert.equal(await frame.locator('nav a').count(), 0);
  assert.equal(await frame.getByText('Quadro livre', {exact:true}).count(),0);
  assert.equal(await frame.locator('.paper-marks g').count(),0);
  assert.equal(await editor().evaluate(e => e.std.getService('affine:paragraph').placeholderGenerator({type:'text'})), 'Escreva aqui…');
  await frame.locator('affine-paragraph').first().click();
  assert.deepEqual(await p.evaluate(() => {
    const iframe = document.querySelector('iframe');
    window.readconNotebookEnabled(iframe, false);
    const outcome = [iframe.inert, iframe.contentDocument.activeElement.tagName, iframe.style.pointerEvents, getComputedStyle(iframe).visibility];
    window.readconNotebookEnabled(iframe, true);
    return outcome;
  }), [true, 'BODY', 'none', 'visible']);
  await frame.locator('affine-paragraph').first().click();
  await p.keyboard.press('End');
  await p.keyboard.type(' de hoje: New Record');
  await p.keyboard.press('Shift+Home');
  await frame.getByRole('button', { name: 'Negrito' }).click();
  const bold = () =>
    editor().evaluate((e) =>
      e.doc
        .getBlocksByFlavour('affine:paragraph').find(b => b.model.text.toString().includes('Aula'))
        .model.text.yText.toDelta()
        .some((d) => d.attributes?.bold),
    );
  assert.ok(await bold());
  await choose('Papel', 'grid');
  const insert = async (key) => choose('Inserir', key);
  await insert('file');
  await frame
    .locator('#upload')
    .setInputFiles({ name: 'teste.txt', mimeType: 'text/plain', buffer: Buffer.from('conteúdo') });
  await p.waitForFunction(() => Object.keys(window.saved.rich.files).length === 1);
  await insert('table');
  await frame.getByText('Novo registro', { exact: true }).first().waitFor();
  await frame.getByText('Tarefa 1', { exact: true }).first().waitFor();
  assert.match(await frame.locator('body').innerText(), /Em andamento/);
  await insert('kanban');
  await insert('todo');
  assert.equal(await frame.getByRole('button', {name:'Papel', exact:true}).textContent(),'Quadriculado');
  const grip = frame.locator('affine-database .resize-block').last();
  await grip.scrollIntoViewIfNeeded();
  const box = await grip.boundingBox();
  await p.mouse.move(box.x+10,box.y+10);
  await p.mouse.down();
  await p.mouse.move(box.x-35,box.y-50,{steps:6});
  await p.mouse.up();
  const resized = () => frame.locator('affine-database').last().evaluate(e => e.style.width);
  const width = await resized();
  assert.ok(width);
  await choose('Ferramentas', 'brush');
  await frame.getByRole('button', {name: 'Vermelho', exact: true}).click();
  await frame.getByRole('slider', {name: /Espessura/}).fill('5');
  await frame.locator('.affine-page-viewport').evaluate(e => e.scrollTop = 0);
  await p.mouse.move(70,200);
  await p.mouse.down();
  await p.mouse.move(150,270,{steps:10});
  await p.mouse.up();
  await frame.locator('.paper-marks polyline').waitFor();
  assert.equal(await frame.locator('affine-edgeless-root').count(),0);
  frame = await mount();
  await frame.locator('.paper-marks polyline').waitFor();
  assert.equal(await resized(),width);
  await choose('Ferramentas', 'eraser');
  await p.mouse.click(110,235);
  assert.equal(await frame.locator('.paper-marks polyline').count(),0);
  await frame.getByTitle('Desfazer').first().click();
  await frame.locator('.paper-marks polyline').waitFor();
  await frame.getByText('Escrever',{exact:true}).click();
  await frame.locator('.affine-page-viewport').dispatchEvent('click');
  assert.equal(await editor().evaluate(() => document.activeElement.isContentEditable),false);
  await frame.getByText('Gravar áudio',{exact:true}).click();
  assert.equal(await frame.getByText('Gravar áudio',{exact:true}).count(),1);
  const ink = frame.locator('.paper-marks g').first();
  assert.equal(await ink.getAttribute('stroke'),'#c62828');
  assert.equal(await ink.getAttribute('stroke-width'),'5');
  await editor().evaluate((e) => {
    for (const [y, pressure] of [[170, 0], [170, 0.5], [300, 0.5]])
      window.dispatchEvent(
        new PointerEvent('pointermove', {
          pointerType: 'pen',
          pressure,
          button: -1,
          buttons: 1,
          clientX: 120,
          clientY: y,
        }),
      );
    window.dispatchEvent(new PointerEvent('pointerup', { pointerType: 'pen', clientX: 120, clientY: 300 }));
  });
  assert.equal(await frame.locator('.paper-marks polyline').count(),0);
  frame = await mount();
  assert.ok(await bold());
  assert.equal(
    await editor().evaluate((e) => e.doc.getBlocksByFlavour('affine:database').length),
    2,
  );
  assert.equal(
    await editor().evaluate((e) => e.doc.getBlocksByFlavour('affine:attachment').length),
    1,
  );
  assert.equal(await editor().evaluate((e) => e.doc.getBlocksByFlavour('affine:note').length), 1);
  assert.equal(await p.evaluate(() => window.saved.rich.paper), 'grid');
  assert.equal(await p.evaluate(() => window.transfers.reduce((a, b) => a + b)), 1);
  assert.equal(await p.evaluate(() => Object.keys(window.saved.rich.files).length), 1);
  assert.match(await p.evaluate(() => window.saved.text), /Aula de hoje: New Record/);
  assert.equal(await frame.locator('affine-edgeless-root').count(),0);
  await p.evaluate(() => { window.saved = null; });
  frame = await mount('en');
  await p.touchscreen.tap(140, 460);
  await frame.locator('affine-paragraph').nth(2).waitFor();
  await waitForCaret(frame.locator('affine-paragraph').last());
  await p.keyboard.type('Lower line');
  const lower = frame.locator('affine-paragraph').filter({hasText:'Lower line'});
  const position = await lower.boundingBox();
  assert.ok(Math.abs(position.y - 460) < 36, String(position.y));
  frame = await mount('en');
  await frame.getByText('Lower line', {exact:true}).first().waitFor();
  await choose('Tools', 'rect');
  assert.equal(await frame.getByRole('button', {name: 'Tools', exact: true}).textContent(), 'Tools · Rectangle');
  assert.ok(await frame.getByRole('slider', {name: /Width/}).isVisible());
  await choose('Insert', 'table');
  await frame.getByText('New Record', { exact: true }).first().waitFor();
  assert.match(await frame.locator('body').innerText(), /In Progress/);
  assert.deepEqual(errors, []);
});

test('Mobile Kanban edits, cursor insertion, menu position and page width survive reopening', async t => {
  const { p, mount, errors } = await notebook(t, {
    isMobile: true,
    userAgent: 'Mozilla/5.0 (Linux; Android 12) AppleWebKit/537.36 Chrome/130.0.0.0 Mobile Safari/537.36',
  });
  let frame = await mount();
  async function choose(label, key) {
    const button = frame.getByRole('button', { name: label, exact: true });
    await button.tap();
    const panel = frame.getByRole('dialog', { name: label });
    const trigger = await button.boundingBox();
    const menu = await panel.boundingBox();
    assert.ok(Math.abs(menu.y - trigger.y - trigger.height - 4) <= 1);
    assert.ok(menu.x >= 0 && menu.x + menu.width <= 390);
    await panel.locator('button[value="' + key + '"]').tap();
  }
  await frame.locator('affine-paragraph').first().click();
  await p.keyboard.press('Home');
  await p.keyboard.press('ArrowRight');
  await p.keyboard.press('ArrowRight');
  await choose('Inserir', 'kanban');
  const board = () => frame.locator('affine-database');
  const rows = () => board().evaluate(b => b.doc.getParent(b.model).children.map(
    child => child.text?.toString() ?? child.flavour));
  await frame.locator('.mobile-add-card').first().tap();
  assert.deepEqual(await rows(), ['Au', 'affine:database', 'la']);
  const counts = () => frame.locator('mobile-kanban-group').evaluateAll(groups =>
    groups.map(g => g.querySelectorAll('mobile-kanban-card').length));
  assert.deepEqual(await counts(), [2, 1, 1, 1]);
  const title = frame.locator("mobile-kanban-group").first().locator(".mobile-card-header-title").last();
  const cell = title.locator('mobile-kanban-cell');
  await cell.evaluate(el => el.scrollIntoView({ block: 'center', inline: 'nearest' }));
  // The paragraph above the board must release its caret as the touch starts.
  const caretInParagraph = () => board().evaluate(() =>
    !!getSelection().anchorNode?.parentElement?.closest('affine-paragraph'));
  await frame.locator('affine-paragraph').first().evaluate(block =>
    block.querySelector('rich-text').inlineEditor.focusEnd());
  await waitForCaret(frame.locator('affine-paragraph').first());
  await cell.dispatchEvent('pointerdown', { bubbles: true });
  assert.equal(await caretInParagraph(), false);
  await cell.evaluate(el => el.scrollIntoView({ block: 'center', inline: 'nearest' }));
  await cell.tap({ position: { x: 24, y: 18 } });
  await cell.locator('[contenteditable="true"]').waitFor();
  await waitForCaret(title);
  await p.keyboard.type("Teste");
  await title.getByText('Teste', { exact: true }).first().waitFor();
  await frame.locator('.move-card button').nth(1).tap();
  assert.deepEqual(await counts(), [1, 2, 1, 1]);
  await choose('Largura da página', '1600');
  const viewport = () => frame.locator('.affine-page-viewport');
  assert.equal(await viewport().evaluate(v => v.scrollWidth), 1600);
  const grip = board().locator('.resize-block');
  await grip.scrollIntoViewIfNeeded();
  const rect = await grip.boundingBox();
  const original = await board().boundingBox();
  await p.mouse.move(rect.x + 12, rect.y + 12);
  await p.mouse.down();
  await p.mouse.move(rect.x - 68, rect.y - 48, { steps: 5 });
  await p.mouse.up();
  const size = await board().boundingBox();
  assert.ok(Math.abs(original.width - size.width - 80) < 2);
  assert.ok(Math.abs(original.height - size.height - 60) < 2);
  frame = await mount();
  await frame.locator('mobile-kanban-card').first().waitFor();
  assert.match(await board().innerText(), /Teste/);
  assert.deepEqual(await counts(), [1, 2, 1, 1]);
  assert.equal(await viewport().evaluate(v => v.scrollWidth), 1600);
  assert.equal((await board().boundingBox()).width, size.width);
  assert.deepEqual(errors, []);
});

test('Consecutive inserts stay at the split, mouse pan scrolls and maps fit near edges', async t => {
  const { p, mount, errors } = await notebook(t);
  const frame = await mount();
  const choose = async (label, key) => {
    await frame.getByRole('button', { name: label, exact: true }).click();
    await frame.getByRole('dialog', { name: label }).locator('button[value="'+key+'"]').click();
  };
  await frame.locator('affine-paragraph').first().click();
  await p.keyboard.press('Home');
  await p.keyboard.press('ArrowRight');
  await choose('Inserir', 'kanban');
  await frame.locator('affine-data-view-kanban').waitFor();
  await choose('Inserir', 'todo');
  const list = frame.locator('affine-list').first();
  await list.waitFor();
  assert.deepEqual(await list.evaluate(b => b.doc.getParent(b.model).children.map(
    m => m.flavour === 'affine:paragraph' ? m.text.toString() : m.flavour)),
    ['A','affine:database','affine:list','ula']);
  await choose('Largura da página', '1200');
  await choose('Ferramentas', 'pan');
  const viewport = frame.locator('.affine-page-viewport');
  await viewport.evaluate(v => v.scrollTo(0,0));
  await p.mouse.move(300,200);
  await p.mouse.down();
  await p.mouse.move(100,200,{steps:5});
  await p.mouse.up();
  assert.equal(await viewport.evaluate(v => v.scrollLeft), 200);
  await choose('Largura da página', 'auto');
  await choose('Ferramentas', 'map');
  await frame.getByLabel('Fechar ajustes do traço').click();
  p.once('dialog', d => d.accept('Minha ideia'));
  await p.mouse.click(375,65);
  const map = await frame.locator('.paper-marks g').boundingBox();
  const paper = await frame.locator('.paper-marks').boundingBox();
  assert.ok(map.y >= paper.y && map.x + map.width <= paper.x + paper.width);
  assert.deepEqual(errors, []);
});

test('Undo restores the paragraph, redo restores the board, keyboard resize and width are reversible', async t => {
  const { p, mount, errors } = await notebook(t);
  const frame = await mount();
  const rows = () => frame.locator('affine-note').first().evaluate(note =>
    note.model.children.map(m => m.text?.toString() ?? [m.flavour, m.children.length, m.views.length]));
  const undo = () => frame.getByTitle('Desfazer').first().click();
  const redo = () => frame.getByTitle('Refazer').first().click();
  const widths = () => frame.locator('.affine-page-viewport').evaluate(v =>
    [v.scrollWidth, v.querySelector('affine-database').offsetWidth]);
  await frame.locator('affine-paragraph').first().click();
  await p.keyboard.press('Home');
  await p.keyboard.press('ArrowRight');
  await frame.getByRole('button', { name: 'Inserir' }).click();
  await frame.locator('dialog[open] [value=kanban]').click();
  await frame.locator('affine-data-view-kanban').waitFor();
  const inserted = ['A', ['affine:database', 4, 1], 'ula'];
  assert.deepEqual(await rows(), inserted);
  await undo();
  assert.deepEqual(await rows(), ['Aula']);
  await redo();
  await frame.locator('affine-data-view-kanban').waitFor();
  assert.deepEqual(await rows(), inserted);
  const original = await widths();
  await frame.locator('.resize-block').press('ArrowRight');
  assert.deepEqual(await widths(), [1200, original[1] + 16]);
  await undo();
  assert.deepEqual(await widths(), original);
  await frame.getByRole('button', { name: 'Largura da página' }).click();
  await frame.locator('dialog[open] [value="1600"]').click();
  assert.equal((await widths())[0], 1600);
  await undo();
  assert.deepEqual(await widths(), original);
  assert.deepEqual(errors, []);
});

test('Ink drawn on a wide page can still be reached and erased at automatic width', async t => {
  const { p, mount, errors } = await notebook(t);
  const frame = await mount();
  const choose = async (label, key) => {
    await frame.getByRole('button', { name: label, exact: true }).click();
    await frame.getByRole('dialog', { name: label }).locator('button[value="'+key+'"]').click();
  };
  const viewport = frame.locator('.affine-page-viewport');
  await choose('Largura da página', '1200');
  await choose('Ferramentas', 'brush');
  await viewport.evaluate(v => v.scrollLeft = 600);
  await p.mouse.move(100, 220);
  await p.mouse.down();
  await p.mouse.move(240, 260);
  await p.mouse.up();
  const ink = frame.locator('.paper-marks polyline').first();
  await ink.waitFor();
  await choose('Largura da página', 'auto');
  await choose('Ferramentas', 'eraser');
  await viewport.evaluate(v => v.scrollLeft = v.scrollWidth);
  const box = await ink.boundingBox();
  const x = box.x + box.width / 2;
  assert.ok(x > 0 && x < 390);
  await p.mouse.click(x, box.y + box.height / 2);
  await ink.waitFor({ state: 'detached' });
  assert.deepEqual(errors, []);
});

test('Lasso group moves from the gap, undo cancels a pending stroke and clipped ink stays reachable', async t => {
  const { p, mount, errors } = await notebook(t);
  const frame = await mount();
  const choose = async key => {
    await frame.getByRole('button', { name: 'Ferramentas', exact: true }).click();
    await frame.getByRole('dialog').locator('button[value="'+key+'"]').click();
  };
  const drag = async points => {
    await p.mouse.move(...points[0]);
    await p.mouse.down();
    for (const point of points.slice(1)) await p.mouse.move(...point);
    await p.mouse.up();
  };
  await choose('brush');
  await drag([[70,200],[160,200]]);
  const marks = frame.locator('.paper-marks g[data-mark]');
  await marks.first().evaluate(el => window.firstMark = el);
  await drag([[70,260],[160,260]]);
  assert.ok(await marks.first().evaluate(el => el === window.firstMark));
  await choose('lasso');
  await drag([[50,170],[180,170],[180,280],[50,280],[50,170]]);
  assert.equal(await frame.getByRole('button', {name: 'Ferramentas'}).textContent(), 'Ferramentas · Selecionar');
  const before = await marks.first().boundingBox();
  await drag([[120,230],[170,260]]);
  assert.equal((await marks.first().boundingBox()).x, before.x + 50);
  assert.equal((await marks.last().boundingBox()).x, before.x + 50);
  await choose('brush');
  await p.mouse.move(60,310);
  await p.mouse.down();
  await p.mouse.move(220,360);
  await marks.first().evaluate(el => el.ownerDocument.querySelector('affine-paragraph').doc.undo());
  await p.mouse.up();
  assert.equal(await marks.count(), 2);
  assert.equal((await marks.first().boundingBox()).x, before.x);
  await drag([[180,300],[90,320],[-50,350]]);
  const coords = await marks.last().locator('polyline').evaluate(el =>
    Array.from(el.points, pt => pt.x));
  assert.equal(Math.min(...coords), 0);
  assert.deepEqual(errors, []);
});

test('Eraser follows the rendered outline of every shape and undo restores it', async t => {
  const { p, mount, errors } = await notebook(t);
  const frame = await mount();
  const choose = async key => {
    await frame.getByRole('button', { name: 'Ferramentas', exact: true }).click();
    await frame.getByRole('dialog').locator('button[value="'+key+'"]').click();
  };
  const marks = frame.locator('.paper-marks g[data-mark]');
  for (const [kind, x, y] of [
    ['rect', 90, 270], ['ellipse', 160, 200], ['diamond', 230, 270],
    ['triangle', 160, 340], ['connector', 160, 270],
  ]) {
    await choose(kind);
    await p.mouse.move(90, 200);
    await p.mouse.down();
    await p.mouse.move(230, 340, { steps: 4 });
    await p.mouse.up();
    assert.equal(await marks.count(), 1, kind);
    await choose('eraser');
    if (kind !== 'connector') {
      await p.mouse.click(160, 270);
      assert.equal(await marks.count(), 1, kind + ' hollow center');
    }
    await p.mouse.click(x, y);
    assert.equal(await marks.count(), 0, kind);
    await frame.getByTitle('Desfazer').first().click();
    assert.equal(await marks.count(), 1, kind + ' undo');
    await frame.getByTitle('Refazer').first().click();
    assert.equal(await marks.count(), 0, kind + ' redo');
  }
  assert.deepEqual(errors, []);
});

test('Section paper size, page override and dropped images survive reopening', async t => {
  const { p, mount, errors } = await notebook(t);
  await p.evaluate(() => { window.sheetSize = 'a4'; });
  let frame = await mount();
  const sheet = () => frame.locator('.affine-page-viewport > .page-editor');
  const a4 = await sheet().boundingBox();
  assert.ok(Math.abs(a4.width - 210 * 96 / 25.4) < 1, JSON.stringify(a4));
  assert.ok((await frame.locator('.paper-marks').boundingBox()).height >= 1122);
  assert.equal((await frame.locator('doc-title').boundingBox()).width, a4.width);
  await frame.locator('affine-paragraph').first().evaluate(block => {
    const read = Blob.prototype.arrayBuffer;
    Blob.prototype.arrayBuffer = async function () {
      await new Promise(resolve => setTimeout(resolve, 150));
      return read.call(this);
    };
    const dataTransfer = new DataTransfer();
    for (const color of ['red', 'blue']) {
      const canvas = document.createElement('canvas');
      const ctx = canvas.getContext('2d');
      ctx.fillStyle = color;
      ctx.fillRect(0, 0, 300, 150);
      const bytes = Uint8Array.from(atob(canvas.toDataURL().split(',')[1]), c => c.charCodeAt(0));
      dataTransfer.items.add(new File([bytes], color + '.png', { type: 'image/png' }));
    }
    for (const type of ['dragover', 'drop']) {
      const event = new DragEvent(type, { bubbles: true, cancelable: true, dataTransfer });
      if (block.dispatchEvent(event)) throw Error('Unclaimed ' + type);
    }
  });
  assert.equal(await p.evaluate(() => window.importBusy), true);
  await p.waitForFunction(() => window.importBusy === false);
  assert.equal(await p.evaluate(() => Object.keys(window.saved.rich.files).length), 2);
  await frame.locator('affine-image').nth(1).waitFor();
  await frame.getByRole('button', { name: 'Largura da página' }).click();
  await frame.locator('dialog[open] button[value="a5"]').click();
  frame = await mount();
  await frame.locator('affine-image').nth(1).waitFor();
  assert.equal(await frame.locator('affine-image').count(), 2);
  assert.equal(await p.evaluate(() => Object.keys(window.saved.rich.files).length), 2);
  assert.ok(Math.abs((await sheet().boundingBox()).width - 148 * 96 / 25.4) < 1);
  await p.emulateMedia({ media: 'print' });
  assert.ok(Math.abs((await sheet().boundingBox()).width - 148 * 96 / 25.4) < 1);
  assert.deepEqual(errors, []);
});

test('editor de cartões preserva seleção, formatação e campos independentes', async t => {
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH, args: ['--no-sandbox'] })
  t.after(() => browser.close())
  const page = await browser.newPage({ viewport: { width: 360, height: 640 } })
  await page.setContent('<div id="front"></div><button>Negrito</button><div id="back"></div>')
  await page.addScriptTag({ path: 'web/card_editor.js' })
  await page.evaluate(() => {
    window.values = {}
    for (const id of ['front','back']) {
      readconCardEditor(document.getElementById(id), '', value => { values[id] = value })
    }
  })
  for (const [ink, surface] of [['#eeeeee', '#161b23'], ['#161b23', '#eeeeee']]) {
    const colors = await page.locator('#front').evaluate((host, [ink, surface]) => {
      readconCardEditorTheme(host, ink, surface)
      const style = getComputedStyle(host)
      return [style.color, style.backgroundColor]
    }, [ink, surface])
    const dark = 'rgb(22, 27, 35)', light = 'rgb(238, 238, 238)'
    assert.deepEqual(colors, ink === '#eeeeee' ? [light, dark] : [dark, light])
  }
  await page.locator('#front').pressSequentially('abc def')
  await page.keyboard.press('Shift+Home')
  await page.locator('button').click()
  await page.evaluate(() => readconCardCommand(document.getElementById('front'), '<b>', '</b>'))
  await page.locator('#back').pressSequentially('xyz')
  assert.deepEqual(await page.evaluate(() => values), { front: '<b>abc def</b>', back: 'xyz' })
  assert.equal(await page.evaluate(() => readconCardEditorSanitize('<x><b onclick="bad()">ok</b></x>')), '<b>ok</b>')
})

test('formatação no cartão mantém o texto fora da seleção', async t => {
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH, args: ['--no-sandbox'] })
  t.after(() => browser.close())
  const page = await browser.newPage()
  await page.setContent('<div id="edit"></div>')
  await page.addScriptTag({ path: 'web/card_editor.js' })
  for (const [open, close, tag] of [
    ['<u>', '</u>', 'u'],
    ['<s>', '</s>', 'strike'],
    ['<code>', '</code>', 'code'],
    ['<span style="background-color:#fde68a;color:#202124">', '</span>', 'span'],
  ]) {
    const result = await page.evaluate(([open, close, tag]) => {
      const host = document.getElementById('edit')
      let value
      readconCardEditor(host, 'abc', html => { value = html })
      host.focus()
      getSelection().setBaseAndExtent(host.firstChild, 1, host.firstChild, 2)
      readconCardCommand(host, open, close)
      const preview = document.createElement('div')
      preview.innerHTML = value
      return [preview.textContent, preview.querySelector(tag)?.textContent]
    }, [open, close, tag])
    assert.deepEqual(result, ['abc', 'b'])
  }
})

test('Paper rejects taps on shapes, erases nearby strokes and deletes a selection with undo', async t => {
  const { p, mount, errors } = await notebook(t);
  const frame = await mount();
  const choose = async key => {
    await frame.getByRole('button', { name: 'Ferramentas', exact: true }).click();
    await frame.getByRole('dialog').locator('button[value="' + key + '"]').click();
  };
  const marks = frame.locator('.paper-marks g[data-mark]');
  for (const kind of ['rect', 'diamond', 'triangle', 'connector', 'ellipse']) {
    await choose(kind);
    await p.mouse.click(120, 250);
    assert.equal(await marks.count(), 0);
  }
  await choose('brush');
  await p.mouse.move(70, 250);
  await p.mouse.down();
  await p.mouse.move(180, 250);
  await p.mouse.up();
  await marks.first().waitFor({ state: 'attached' });
  await choose('eraser');
  await p.mouse.click(110, 259);
  await marks.first().waitFor({ state: 'detached' });
  const undo = async () => {
    await frame.locator('affine-paragraph').first().evaluate(el => el.doc.undo());
    await marks.first().waitFor({ state: 'attached' });
  };
  await undo();
  await choose('default');
  for (const key of ['Delete', 'Backspace', 'button']) {
    await p.mouse.click(110, 250);
    const remove = frame.locator('#actions button').filter({ hasText: /^Excluir$/ });
    await remove.waitFor();
    if (key === 'button') await remove.click();
    else await p.keyboard.press(key);
    await marks.first().waitFor({ state: 'detached' });
    await undo();
  }
  assert.deepEqual(errors, []);
});

test('Automatic page keeps the ink and text column aligned after rotation', async t => {
  const { p, mount, errors } = await notebook(t);
  const frame = await mount();
  await frame.getByRole('button', { name: 'Ferramentas', exact: true }).click();
  await frame.getByRole('dialog', { name: 'Ferramentas' }).locator('button[value="brush"]').click();
  const column = frame.locator('affine-paragraph').first();
  const before = await column.boundingBox();
  await p.mouse.move(100, 220);
  await p.mouse.down();
  await p.mouse.move(240, 260);
  await p.mouse.up();
  const ink = frame.locator('.paper-marks polyline').first();
  await ink.waitFor();
  const original = await ink.boundingBox();
  await p.setViewportSize({ width: 1000, height: 650 });
  await frame.locator('main[data-ink-width]').waitFor();
  const after = await column.boundingBox();
  const moved = await ink.boundingBox();
  assert.ok(Math.abs(after.width - before.width) < 1, JSON.stringify({before,after,original,moved}));
  assert.ok(Math.abs((after.x - moved.x) - (before.x - original.x)) < 1);
  assert.deepEqual(errors, []);
});
