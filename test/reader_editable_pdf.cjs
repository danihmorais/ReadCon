const assert = require('node:assert/strict')
const fs = require('node:fs')
globalThis.PDFLib = require('pdf-lib')
require('../web/pdf_vectors.js')
const { PDFDocument, PDFName, degrees } = PDFLib
const get = (obj, key) => obj.lookup(PDFName.of(key))
async function run() {
  const doc = await PDFDocument.create()
  const annotations = []
  const png = 'iVBORw0KGgoAAAANSUhEUgAAAB4AAAAMCAIAAAD6TJplAAAAHElEQVR4nGNkYPjPQBvARCNzR40eNXrU6EFkNAB0bwEXvcBE1QAAAABJRU5ErkJggg=='
  for (const angle of [0, 90, 180, 270]) {
    const sheet = doc.addPage([500, 700])
    sheet.setCropBox(37, 81, 400, 580)
    sheet.setRotation(degrees(angle))
    const page = doc.getPageCount()
    annotations.push(
      { page, subtype: 'Highlight', color: 0xffffff00, contents: 'Atenção à revisão',
        quads: [[[.1, .2], [.3, .2], [.3, .25], [.1, .25]]],
        replies: [{ author: 'Ana', contents: 'Confirmado', id: 'r' + page }] },
      { page, subtype: 'Ink', points: [[.2, .5], [.4, .5]], width: 3 },
      { page, subtype: 'Square', points: [[.25, .65], [.4, .8]], width: 2 },
      { page, subtype: 'Stamp', png, left: 200, bottom: 60, rw: 30, rh: 12 },
      { page, subtype: 'FreeText', contents: 'Nota', fontSize: 12,
        png, left: 20, bottom: 60, rw: 30, rh: 12 },
    )
  }
  const source = await doc.save()
  const result = await readconPdfVectors(source, JSON.stringify({ annotations }))
  const copy = await PDFDocument.load(result)
  const corners = [[77, 545], [117, 139], [397, 197], [357, 603]]
  for (const [i, sheet] of copy.getPages().entries()) {
    const list = sheet.node.Annots()
    assert.equal(list.size(), 6)
    const [mark, reply, ink, square, stamp, text] = list.asArray().map(ref => copy.context.lookup(ref))
    assert.equal(get(mark, 'Contents').decodeText(), 'Atenção à revisão')
    assert.deepEqual(get(mark, 'QuadPoints').asArray().slice(0, 2).map(n => n.asNumber()), corners[i])
    assert.equal(reply.get(PDFName.of('IRT')).toString(), list.get(0).toString())
    assert.equal(get(ink, 'InkList').size(), 1)
    assert.equal(get(square, 'Subtype').toString(), '/Square')
    assert.ok(get(stamp, 'AP'))
    assert.equal(get(text, 'Contents').decodeText(), 'Nota')
    assert.equal(doc.getPage(i).node.Annots()?.size() || 0, 0)
  }
  if (process.argv[2]) fs.writeFileSync(process.argv[2], result)
}
run()
