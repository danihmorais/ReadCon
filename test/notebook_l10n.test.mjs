import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {notebookMessages} from '../tool/notebook/labels.mjs';

test('the notebook embeds the app catalogs for all tool and drawing labels', () => {
  for (const lang of ['pt', 'en']) {
    const catalog = JSON.parse(readFileSync(new URL('../lib/l10n/app_' + lang + '.arb', import.meta.url)));
    const messages = notebookMessages[lang];
    for (const key of ['tools', 'toolPen', 'toolRectangle', 'toolEllipse', 'toolEraser',
      'shortSeconds', 'invalidDocumentBlock', 'audioRecordingNoFile', 'notebookStrokeSettings', 'notebookCustomColor', 'notebookWritingMode', 'notebookMindMap']) {
      assert.ok(messages[key], key);
      assert.equal(messages[key], catalog[key]);
    }
    for (const [key, text] of Object.entries(messages)) assert.equal(text, catalog[key]);
  }
  for (const file of ['editor.js', 'paper.js']) {
    const source = readFileSync(new URL('../tool/notebook/' + file, import.meta.url), 'utf8');
    assert.doesNotMatch(source, /\bt\('[^']+',\s*'/);
  }
});
