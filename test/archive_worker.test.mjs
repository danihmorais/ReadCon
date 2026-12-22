import test from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { execFileSync } from 'node:child_process';
import { readFile } from 'node:fs/promises';
const { chromium } = createRequire(import.meta.url)('playwright');

test('Worker reads only requested chapters and CBZ pages from IndexedDB', async t => {
  const zip = execFileSync('python3', ['-c', `
from io import BytesIO
from zipfile import ZipFile, ZIP_DEFLATED
import sys
data = BytesIO()
with ZipFile(data, 'w', ZIP_DEFLATED) as archive:
    archive.writestr('10.png', 'last')
    archive.writestr('2.png', 'first')
    archive.writestr('chapter.xhtml', '<p>Olá, ReadCon!</p>')
sys.stdout.buffer.write(data.getvalue())
`]);
  const browser = await chromium.launch({
    executablePath: process.env.CHROMIUM_PATH, args: ['--no-sandbox'],
  });
  t.after(() => browser.close());
  const page = await browser.newPage();
  const worker = await readFile('web/archive_worker.js');
  await page.route('**/*', route => route.fulfill(
    route.request().url().endsWith('/archive_worker.js')
      ? { contentType: 'application/javascript', body: worker }
      : { contentType: 'text/html', body: '<html></html>' }
  ));
  await page.goto('https://test.invalid/ReadCon/app/');
  const result = await page.evaluate(async encoded => {
    const data = Uint8Array.from(atob(encoded), c => c.charCodeAt(0));
    const db = await new Promise((resolve, reject) => {
      const request = indexedDB.open('readcon-document-files', 1);
      request.onupgradeneeded = () => {
        request.result.createObjectStore('documents');
        request.result.createObjectStore('document_chunks');
      };
      request.onsuccess = () => resolve(request.result);
      request.onerror = () => reject(request.error);
    });
    const tx = db.transaction(['documents', 'document_chunks'], 'readwrite');
    tx.objectStore('documents').put({ length: data.length, chunkCount: 1 }, 'sample');
    tx.objectStore('document_chunks').put(data, 'sample:0');
    await new Promise((resolve, reject) => {
      tx.oncomplete = resolve;
      tx.onabort = () => reject(tx.error);
    });
    db.close();
    const reader = new Worker('archive_worker.js');
    const run = (kind, path = '') => new Promise((resolve, reject) => {
      const timeout = setTimeout(() => reject(Error('Worker timeout')), 10000);
      reader.onerror = e => reject(Error(e.message));
      reader.onmessage = ({ data: [id, value, error] }) => {
        clearTimeout(timeout);
        if (error || id !== kind) reject(Error(error || id));
        else resolve(value);
      };
      reader.postMessage([kind, 'sample', kind, path]);
    });
    try {
      return [await run('cbz'), new TextDecoder().decode(await run('page', '2.png')), await run('epub')];
    } finally {
      reader.terminate();
    }
  }, zip.toString('base64'));
  assert.deepEqual(result, [['2.png', '10.png'], 'first', 'Olá, ReadCon!']);
});
