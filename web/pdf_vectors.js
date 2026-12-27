globalThis.readconPdfVectors = async (source, payload) => {
  if (!globalThis.PDFLib) await globalThis.readConAssets.pdf()
  const { PDFDocument, StandardFonts, rgb, LineCapStyle } = globalThis.PDFLib
  const pdf = await PDFDocument.load(source, { updateMetadata: false })
  const { ink, shapes, texts } = JSON.parse(payload)
  const font = texts.length ? await pdf.embedFont(StandardFonts.Helvetica) : null
  const color = n => rgb(((n >>> 16) & 255) / 255, ((n >>> 8) & 255) / 255, (n & 255) / 255)
  const sheet = number => {
    const page = pdf.getPage(number - 1)
    const box = page.getCropBox()
    if (page.getRotation().angle || box.x || box.y || box.width !== page.getWidth() || box.height !== page.getHeight()) {
      throw new Error(globalThis.readconText('bridgePdfRenderer'))
    }
    return page
  }
  for (const stroke of [...ink, ...shapes]) {
    const page = sheet(stroke.page)
    const { width, height } = page.getSize()
    const points = stroke.points.map(([x, y]) => ({ x: x * width, y: (1 - y) * height }))
    const first = points[0], last = points.at(-1)
    const base = stroke.width * width / 400
    const thickness = stroke.kind ? Math.max(1, Math.min(40, base)) : base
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
      for (let i = 1; i < points.length; i++) {
        const factor = factors ? (factors[i - 1] + factors[i]) / 2 : 1
        page.drawLine({ start: points[i - 1], end: points[i], color: paint, opacity,
          thickness: factor * thickness, lineCap: LineCapStyle.Round })
      }
    }
  }
  for (const item of texts) {
    const page = sheet(item.page)
    page.drawText(item.text, { x: item.x, y: page.getHeight() - item.y - item.fontSize,
      font, size: item.fontSize, maxWidth: item.width, lineHeight: item.fontSize * 1.2,
      color: color(item.color), opacity: (item.color >>> 24) / 255 })
  }
  return pdf.save({ useObjectStreams: false, updateFieldAppearances: false })
}

// Read the page that will actually be redacted, after pending edits finish.
globalThis.readconPdfGeometry = async (source, index) => {
  if (!globalThis.PDFLib) await globalThis.readConAssets.pdf()
  const pdf = await globalThis.PDFLib.PDFDocument.load(source, { updateMetadata: false })
  const page = pdf.getPage(index)
  const crop = page.getCropBox()
  const media = page.getMediaBox()
  const x = Math.max(crop.x, media.x)
  const y = Math.max(crop.y, media.y)
  return new Float64Array([
    x, y,
    Math.min(crop.x + crop.width, media.x + media.width) - x,
    Math.min(crop.y + crop.height, media.y + media.height) - y,
    page.getRotation().angle,
  ])
}
