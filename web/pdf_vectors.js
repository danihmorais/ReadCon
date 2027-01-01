globalThis.readconPdfVectors = async (source, payload) => {
  if (!globalThis.PDFLib) await globalThis.readConAssets.pdf()
  const { PDFDocument, StandardFonts, rgb, LineCapStyle } = globalThis.PDFLib
  const pdf = await PDFDocument.load(source, { updateMetadata: false })
  const { ink, shapes, texts, annotations } = JSON.parse(payload)
  if (annotations) return readconEditablePdf(pdf, annotations)
  const font = texts.length ? await pdf.embedFont(StandardFonts.Helvetica) : null
  const color = n => rgb(((n >>> 16) & 255) / 255, ((n >>> 8) & 255) / 255, (n & 255) / 255)
  const { sheet, finish } = readconPdfSheets(pdf)
  for (const stroke of [...ink, ...shapes]) {
    const { page, width, height } = sheet(stroke.page)
    const points = stroke.points.map(([x, y]) => ({ x: x * width, y: (1 - y) * height }))
    const first = points[0], last = points.at(-1)
    const base = stroke.width * width / 400
    const thickness = stroke.kind ? Math.max(1, Math.min(40, stroke.width * 595 / 400)) * width / 595 : base
    const opacity = (stroke.opacity ?? 1) * (stroke.color >>> 24) / 255
    const paint = color(stroke.color)
    if (stroke.kind === 'rectangle') {
      page.drawRectangle({ x: Math.min(first.x, last.x), y: Math.min(first.y, last.y),
        width: Math.abs(last.x - first.x), height: Math.abs(last.y - first.y),
        borderWidth: thickness, borderColor: paint, borderOpacity: opacity })
    } else {
      const factors = stroke.widthFactors?.length === points.length ? stroke.widthFactors : null
      if (points.length === 1) {
        page.drawCircle({ ...first, size: thickness * (factors?.[0] ?? 1) / 2, color: paint, opacity })
      }
      if (points.length > 1 && !factors) {
        // One stroke blends the joints only once, including self-intersections.
        const ops = globalThis.PDFLib
        const state = page.node.newExtGState('GS', pdf.context.obj({ Type: 'ExtGState', CA: opacity }))
        page.pushOperators(ops.pushGraphicsState(), ops.setGraphicsState(state),
          ops.setStrokingColor(paint), ops.setLineWidth(thickness),
          ops.setLineCap(LineCapStyle.Round), ops.setLineJoin(ops.LineJoinStyle.Round),
          ops.moveTo(first.x, first.y))
        for (const p of points.slice(1)) page.pushOperators(ops.lineTo(p.x, p.y))
        page.pushOperators(ops.stroke(), ops.popGraphicsState())
        continue
      }
      for (let i = 1; i < points.length; i++) {
        const factor = factors ? (factors[i - 1] + factors[i]) / 2 : 1
        page.drawLine({ start: points[i - 1], end: points[i], color: paint, opacity,
          thickness: factor * thickness, lineCap: LineCapStyle.Round })
      }
    }
  }
  for (const item of texts) {
    const { page, height } = sheet(item.page)
    page.drawText(item.text, { x: item.x, y: height - item.y - item.fontSize,
      font, size: item.fontSize, maxWidth: item.width, lineHeight: item.fontSize * 1.2,
      color: color(item.color), opacity: (item.color >>> 24) / 255 })
  }
  finish()
  return pdf.save({ useObjectStreams: false, updateFieldAppearances: false })
}

// Read the page that will actually be redacted, after pending edits finish.
globalThis.readconPdfGeometry = async (source, index) => {
  if (!globalThis.PDFLib) await globalThis.readConAssets.pdf()
  const pdf = await globalThis.PDFLib.PDFDocument.load(source, { updateMetadata: false })
  const page = pdf.getPage(index)
  return new Float64Array(readconVisibleBox(page))
}

function readconVisibleBox(page) {
  const crop = page.getCropBox()
  const media = page.getMediaBox()
  const x = Math.max(crop.x, media.x)
  const y = Math.max(crop.y, media.y)
  const width = Math.min(crop.x + crop.width, media.x + media.width) - x
  const height = Math.min(crop.y + crop.height, media.y + media.height) - y
  const angle = page.getRotation().angle
  if (![x, y, width, height, angle].every(Number.isFinite) ||
      width <= 0 || height <= 0 || angle % 90 !== 0) {
    throw new Error(globalThis.readconText('bridgeInvalidPdfPage'))
  }
  return [x, y, width, height, angle]
}

// Draw in the visible page's bottom-left coordinate system. The PDF viewer
// applies /Rotate after these operators, including for text and bitmaps.
function readconPdfSheets(pdf) {
  const { pushGraphicsState, popGraphicsState, concatTransformationMatrix } = globalThis.PDFLib
  const sheets = new Map()
  function sheet(number) {
    if (sheets.has(number)) return sheets.get(number)
    const page = pdf.getPage(number - 1)
    const [x, y, w, h, angle] = readconVisibleBox(page)
    const rotation = (angle % 360 + 360) % 360
    const matrix = {
      0: [1, 0, 0, 1, x, y],
      90: [0, 1, -1, 0, x + w, y],
      180: [-1, 0, 0, -1, x + w, y + h],
      270: [0, -1, 1, 0, x, y + h],
    }[rotation]
    page.pushOperators(pushGraphicsState(), concatTransformationMatrix(...matrix))
    const result = { page, width: rotation % 180 ? h : w, height: rotation % 180 ? w : h }
    sheets.set(number, result)
    return result
  }
  function finish() {
    for (const { page } of sheets.values()) page.pushOperators(popGraphicsState())
  }
  return { sheet, finish }
}

globalThis.readconPdfStamps = async (source, indices) => {
  if (!globalThis.PDFLib) await globalThis.readConAssets.pdf()
  const pdf = await globalThis.PDFLib.PDFDocument.load(source, { updateMetadata: false })
  const transformed = indices.some(index => {
    const page = pdf.getPage(index)
    const [x, y, w, h, angle] = readconVisibleBox(page)
    return angle || x || y || w !== page.getWidth() || h !== page.getHeight()
  })
  if (!transformed) return null
  const { sheet, finish } = readconPdfSheets(pdf)
  return {
    async add(index, bytes, x, y, width, height) {
      const image = bytes[0] === 0xff ? await pdf.embedJpg(bytes) : await pdf.embedPng(bytes)
      sheet(index + 1).page.drawImage(image, { x, y, width, height })
    },
    async save() {
      finish()
      return pdf.save({ useObjectStreams: false, updateFieldAppearances: false })
    },
  }
}

async function readconEditablePdf(pdf, annotations) {
  const { PDFHexString, PDFString } = globalThis.PDFLib
  const unicode = s => PDFHexString.fromText(s || '')
  const ctx = pdf.context
  for (const item of annotations) {
    const page = pdf.getPage(item.page - 1)
    const [x, y, w, h, angle] = readconVisibleBox(page)
    const rotation = (angle % 360 + 360) % 360
    const width = rotation % 180 ? h : w, height = rotation % 180 ? w : h
    const point = ([u, v]) => {
      switch (rotation) {
        case 90: return [x + w * v, y + h * u]
        case 180: return [x + w * (1 - u), y + h * v]
        case 270: return [x + w * (1 - v), y + h * (1 - u)]
        default: return [x + w * u, y + h * (1 - v)]
      }
    }
    const color = item.color ?? 0xff202020
    const rgb = [16, 8, 0].map(shift => ((color >>> shift) & 255) / 255)
    const line = Math.max(0.1, (item.width || 1) * width / 400)
    const fields = {
      Type: 'Annot', Subtype: item.subtype, P: page.ref, F: 4 | (item.flags || 0),
      Contents: unicode(item.contents), T: unicode(item.author),
      C: rgb, CA: item.opacity ?? 1,
    }
    if (item.id) fields.NM = unicode(item.id)
    let points = (item.points || []).map(point)
    let pad = 0
    if (item.png) {
      if (item.subtype === 'Ink') fields.InkList = [points.flat()]
      const { left, bottom, rw, rh } = item
      const image = await pdf.embedPng(item.png)
      points = [point([left / width, 1 - bottom / height]),
        point([(left + rw) / width, 1 - (bottom + rh) / height])]
      const matrix = {
        0: [rw, 0, 0, rh, 0, 0],
        90: [0, rw, -rh, 0, rh, 0],
        180: [-rw, 0, 0, -rh, rw, rh],
        270: [0, -rw, rh, 0, 0, rw],
      }[rotation]
      const form = ctx.flateStream('q ' + matrix.join(' ') + ' cm /Im Do Q', {
        Type: 'XObject', Subtype: 'Form',
        BBox: [0, 0, ...(rotation % 180 ? [rh, rw] : [rw, rh])],
        Resources: { XObject: { Im: image.ref } },
      })
      fields.AP = { N: ctx.register(form) }
      if (item.subtype === 'FreeText') {
        fields.DA = PDFString.of('/Helv ' + item.fontSize + ' Tf ' + rgb.join(' ') + ' rg')
        fields.Border = [0, 0, 0]
      }
    } else if (item.quads?.length) {
      points = item.quads.flatMap(q => [q[0], q[1], q[3], q[2]].map(point))
      fields.QuadPoints = points.flat()
      pad = 1
    } else {
      fields.BS = { W: line, S: 'S' }
      pad = line / 2
      if (item.subtype === 'Ink') fields.InkList = [points.flat()]
      if (item.subtype === 'Line') fields.L = [...points[0], ...points.at(-1)]
      if (item.subtype === 'PolyLine' || item.subtype === 'Polygon') fields.Vertices = points.flat()
      if (item.subtype === 'Square' || item.subtype === 'Circle') fields.RD = [pad, pad, pad, pad]
    }
    let l = Infinity, b = Infinity, r = -Infinity, t = -Infinity
    for (const [px, py] of points) {
      l = Math.min(l, px); b = Math.min(b, py)
      r = Math.max(r, px); t = Math.max(t, py)
    }
    fields.Rect = [l - pad, b - pad, r + pad, t + pad]
    if (!fields.Rect.every(Number.isFinite)) throw new Error(globalThis.readconText('bridgeInvalidPdfPage'))
    const parent = ctx.register(ctx.obj(fields))
    page.node.addAnnot(parent)
    for (const reply of item.replies || []) {
      page.node.addAnnot(ctx.register(ctx.obj({
        Type: 'Annot', Subtype: 'Text', P: page.ref, IRT: parent, RT: 'R',
        Rect: [l, b, l + 16, b + 16], T: unicode(reply.author),
        NM: unicode(reply.id), Contents: unicode(reply.contents),
      })))
    }
  }
  return pdf.save({ useObjectStreams: false, updateFieldAppearances: false })
}
