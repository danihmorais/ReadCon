const { test } = require('node:test');
const assert = require('node:assert/strict');
const { readFile } = require('node:fs/promises');
const { chromium } = require('playwright');

test('ReadCon editor embeds locally and round-trips text, assets, database, canvas and S Pen', async (t) => {
  const browser = await chromium.launch({
    executablePath: process.env.CHROMIUM_PATH,
    args: ['--no-sandbox'],
  });
  t.after(() => browser.close());
  const p = await browser.newPage({ viewport: { width: 390, height: 650 } });
  p.setDefaultTimeout(10000);
  const errors = [];
  p.on('pageerror', (error) => errors.push(error.message));
  await p.route('**/*', async (route) => {
    const url = new URL(route.request().url());
    assert.equal(url.origin, 'https://test.invalid');
    if (url.pathname === '/app/')
      return route.fulfill({
        contentType: 'text/html',
        body: '<style>body{margin:0;height:100vh}</style><script src="notebook_bridge.js"></script>',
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
      document.querySelector('iframe')?.remove();
      const iframe = document.createElement('iframe');

      const config = {
        id: 'sample',
        lang,
        theme: 'light',
        name: 'Estudo',
        blocks: [{ kind: 'text', text: 'Aula' }],
        ink: window.sampleInk,
        eraser: true,
        rich: window.saved?.rich,
      };
      window.readconNotebook(
        iframe,
        JSON.stringify(config),
        (result) => (window.saved = JSON.parse(result)),
      );
      document.body.append(iframe);
    }, language);
    const frame = p.frameLocator('iframe');
    await frame.locator('affine-paragraph').first().waitFor();
    return frame;
  };
  let frame = await mount();
  const editor = () => frame.locator('affine-editor-container');
  assert.equal(await frame.locator('nav a').count(), 0);
  assert.equal(await frame.getByText('Quadro', {exact:true}).count(),0);
  assert.equal(await editor().evaluate(e => e.std.getService('affine:paragraph').placeholderGenerator({type:'text'})), 'Escreva aqui…');
  await frame.locator('affine-paragraph').first().click();
  assert.deepEqual(await p.evaluate(() => {
    const iframe = document.querySelector('iframe');
    window.readconNotebookEnabled(iframe, false);
    const outcome = [iframe.inert, iframe.contentDocument.activeElement.tagName, iframe.style.pointerEvents];
    window.readconNotebookEnabled(iframe, true);
    return outcome;
  }), [true, 'BODY', 'none']);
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
  await frame.getByLabel('Papel', { exact: true }).selectOption('grid');
  const insert = async (key) => frame.getByLabel('Inserir', { exact: true }).selectOption(key);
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
  assert.equal(await frame.getByLabel('Papel', {exact:true}).inputValue(),'grid');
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
  await frame.getByLabel('Ferramentas', { exact: true }).selectOption('brush');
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
  await frame.getByLabel('Ferramentas', { exact: true }).selectOption('eraser');
  await p.mouse.click(110,235);
  assert.equal(await frame.locator('.paper-marks polyline').count(),0);
  await frame.getByTitle('Desfazer').first().click();
  await frame.locator('.paper-marks polyline').waitFor();
  await frame.getByText('Escrever',{exact:true}).click();
  await frame.locator('.affine-page-viewport').dispatchEvent('click');
  assert.equal(await editor().evaluate(() => document.activeElement.isContentEditable),false);
  await frame.getByText('Gravar áudio',{exact:true}).click();
  assert.equal(await frame.getByText('Gravar áudio',{exact:true}).count(),1);
  await frame.getByText('Quadro livre',{exact:true}).click();
  await frame.locator('affine-edgeless-root').waitFor();
  const tool = async (key) => frame.getByLabel('Ferramentas', { exact: true }).selectOption(key);
  for (const k of ['map', 'sticky-yellow', 'rect', 'connector', 'lasso', 'brush']) await tool(k);
  const elements = () =>
    frame
      .locator('affine-edgeless-root')
      .evaluate((r) => Array.from(r.gfx.layer.canvasElements, (m) => m.type));
  await frame.getByLabel('Cor da caneta').fill('#c62828');
  await frame.getByLabel('Espessura da caneta').selectOption('5');
  await p.mouse.move(40, 400);
  await p.mouse.down();
  await p.mouse.move(220, 400, { steps: 14 });
  await p.mouse.up();
  assert.ok((await elements()).includes('brush'));
  assert.deepEqual(await frame.locator('affine-edgeless-root').evaluate((r) => {
    const brush = Array.from(r.gfx.layer.canvasElements).find(m => m.type === 'brush');
    return [brush.color, brush.lineWidth];
  }), ['#c62828', 5]);
  await editor().evaluate((e) => {
    for (const y of [360, 445])
      window.dispatchEvent(
        new PointerEvent('pointermove', {
          pointerType: 'pen',
          pressure: 0,
          button: -1,
          buttons: 1,
          clientX: 120,
          clientY: y,
        }),
      );
    window.dispatchEvent(new PointerEvent('pointerup', { pointerType: 'pen' }));
  });
  assert.ok(!(await elements()).includes('brush'));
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
  assert.equal(await editor().evaluate((e) => e.doc.getBlocksByFlavour('affine:note').length), 2);
  assert.equal(await p.evaluate(() => window.saved.rich.paper), 'grid');
  assert.match(await p.evaluate(() => window.saved.text), /Aula de hoje: New Record/);
  await frame.getByText('Quadro livre',{exact:true}).click();
  await frame.locator('affine-edgeless-root').waitFor();
  assert.ok((await elements()).includes('mindmap'));
  await frame.getByText('Escrever', {exact:true}).click();
  await frame.locator('.affine-page-viewport').waitFor();
  assert.ok(await bold());
  await p.evaluate(() => {
    window.saved = null;
    window.sampleInk = [
      {
        color: 0xff123456,
        width: 3,
        points: [
          [0.1, 0.2],
          [0.12, 0.22],
        ],
      },
    ];
  });
  frame = await mount();
  await p.waitForFunction(() => !!window.saved?.rich);
  await frame.getByText('Quadro livre',{exact:true}).click();
  await frame.locator('affine-edgeless-root').waitFor();
  assert.ok((await elements()).includes('brush'));
  await p.evaluate(() => {
    window.saved = null;
    window.sampleInk = null;
  });
  frame = await mount('en');
  await frame.getByLabel('Insert', { exact: true }).selectOption('table');
  await frame.getByText('New Record', { exact: true }).first().waitFor();
  assert.match(await frame.locator('body').innerText(), /In Progress/);
  assert.deepEqual(errors, []);
});
