// ignore_for_file: curly_braces_in_flow_control_structures

part of 'main.dart';

String editablePdfSubtype(BookMarkup m) {
  if (m.rotation != 0 || m.fillColor != null) return 'Stamp';
  if (m.quads.isNotEmpty) {
    return switch (m.kind) {
      'textHighlight' => 'Highlight',
      'textUnderline' => 'Underline',
      'textStrike' => 'StrikeOut',
      'textSquiggly' => 'Squiggly',
      _ => 'Stamp',
    };
  }
  if (m.points.length < 2) return 'Stamp';
  return switch (m.kind) {
    'line' => 'Line',
    'rectangle' => 'Square',
    'ellipse' => 'Circle',
    'polyLine' => 'PolyLine',
    'polygon' => 'Polygon',
    'ink' => 'Ink',
    _ => 'Stamp',
  };
}

Offset pdfSelectionHandleOffset(
  PdfTextSelectionAnchor anchor,
  PdfTextSelectionRange? selection,
  List<PdfPage> pages,
  List<Rect> layout,
  double zoom,
) {
  if (selection == null) return Offset.zero;
  final point = anchor.type == PdfTextSelectionAnchorType.a
      ? selection.start
      : selection.end;
  final index = point.text.pageNumber - 1;
  if (!point.isValid ||
      index < 0 ||
      index >= pages.length ||
      index >= layout.length ||
      layout[index].isEmpty) {
    return Offset.zero;
  }
  final rect = point.text.charRects[point.index].toRectInDocument(
    page: pages[index],
    pageRect: layout[index],
  );
  final target = anchor.copyWith(rect: rect).anchorPoint;
  return (target - anchor.anchorPoint) * zoom;
}

class HorizontalPdfSpreads extends PdfPageLayoutStrategy {
  const HorizontalPdfSpreads();

  @override
  PdfPageLayout resolve(PdfPageLayoutContext context) {
    final pairs = const FacingPagesLayout(
      coverPage: false,
      fitMode: PdfFitMode.fit,
    ).resolve(context);
    final width = pairs.documentSize.width;
    final height = pairs.spreadBounds.fold<double>(
      context.viewport.height,
      (h, bounds) => math.max(h, bounds.height + 2 * pairs.margin),
    );
    final pages = <Rect>[];
    for (final (index, spread) in pairs.spreads.indexed) {
      final shift = Offset(
        index * width,
        height / 2 - pairs.spreadBounds[index].center.dy,
      );
      for (final number in spread.pageNumbers) {
        pages.add(pairs.pageLayouts[number - 1].shift(shift));
      }
    }
    return PdfPageLayout(
      pageLayouts: pages,
      documentSize: pages.isEmpty ? Size.zero : Size(width * pairs.spreads.length, height),
      primaryAxis: Axis.horizontal,
      spreads: pairs.spreads,
      margin: pairs.margin,
      fitMode: pairs.fitMode,
    );
  }

  @override
  bool operator ==(Object other) => other is HorizontalPdfSpreads;

  @override
  int get hashCode => runtimeType.hashCode;
}

// JPEG metadata precedes the compressed scan. Route EXIF photos through
// the same decoder as the reader, including photos saved by earlier builds.
bool jpegHasExif(Uint8List bytes) {
  if (bytes.length < 4 || bytes[0] != 0xff || bytes[1] != 0xd8) return false;
  var i = 2;
  while (i < bytes.length && bytes[i] == 0xff) {
    while (i < bytes.length && bytes[i] == 0xff) { i++; }
    if (i + 2 >= bytes.length) break;
    final marker = bytes[i++];
    if (marker == 0xda || marker == 0xd9) break;
    final length = bytes[i] * 256 + bytes[i + 1];
    if (length < 2 || i + length > bytes.length) break;
    if (marker == 0xe1 && length >= 8 &&
        bytes[i + 2] == 69 && bytes[i + 3] == 120 &&
        bytes[i + 4] == 105 && bytes[i + 5] == 102 &&
        bytes[i + 6] == 0 && bytes[i + 7] == 0) return true;
    i += length;
  }
  return false;
}

// The file picker filters names, but a browser may decode other formats.
// Only pass native PDF stamp formats directly to the PDF writer.
bool canStampImageBytes(Uint8List bytes) {
  if (bytes.length < 8) return false;
  if (bytes[0] == 0xff && bytes[1] == 0xd8 && bytes[2] == 0xff) {
    return !jpegHasExif(bytes);
  }
  const png = [137, 80, 78, 71, 13, 10, 26, 10];
  for (var i = 0; i < png.length; i++) {
    if (bytes[i] != png[i]) return false;
  }
  return true;
}

// Composite each page in reader order, even when a color appears again.
Map<int, List<(PdfHighlightBox, int)>> pdfHighlightLayers(
  Iterable<BookHighlight> highlights,
) {
  final layers = <int, List<(PdfHighlightBox, int)>>{};
  for (final mark in highlights) {
    for (final box in mark.pdfBoxes) {
      layers.putIfAbsent(box.page, () => []).add((box, mark.color));
    }
  }
  return layers;
}

double annotationRasterScale(double w, double h) {
  if (!w.isFinite || !h.isFinite || w <= 0 || h <= 0)
    throw const FormatException('PDF');
  return math.min(
    3.0,
    math.min(4096 / math.max(w, h), math.sqrt(8000000 / (w * h))),
  );
}

Future<ui.Image> _renderLayer(ui.Picture picture, int w, int h) async {
  try {
    return await picture.toImage(w, h);
  } finally {
    picture.dispose();
  }
}

typedef _StampBounds = ({double x, double y, double width, double height});
typedef _PdfRaster = ({Uint8List bytes, _StampBounds bounds});

// Keep compressed stamps only. A global byte budget bounds memory even
// when several books are opened. The source annotations remain authoritative.
final _stamps = <String, _PdfRaster>{};
int _stampBytes = 0;

Future<_PdfRaster> _cachedStamp(
  String kind, double width, double height, Object content,
  Future<_PdfRaster> Function() render,
) async {
  if (kIsWeb) return render();
  final key = sha256.convert(utf8.encode(jsonEncode([kind, width, height, content]))).toString();
  final hit = _stamps.remove(key);
  if (hit != null) {
    _stamps[key] = hit;
    return hit;
  }
  final raster = await render();
  const budget = 16 * 1024 * 1024;
  final size = raster.bytes.lengthInBytes;
  if (size <= budget && !_stamps.containsKey(key)) {
    while (_stampBytes + size > budget || _stamps.length >= 256) {
      _stampBytes -= _stamps.remove(_stamps.keys.first)!.bytes.lengthInBytes;
    }
    _stamps[key] = raster;
    _stampBytes += size;
  }
  return raster;
}


Future<_PdfRaster> _cropLayer(
  ui.Image image,
  double scale,
  double pageHeight,
  String error,
) async {
  final pixels = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  if (pixels == null) throw FormatException(error);
  final bytes = pixels.buffer.asUint8List(
    pixels.offsetInBytes,
    pixels.lengthInBytes,
  );
  var left = image.width, right = -1, top = image.height, bottom = -1;
  for (var y = 0; y < image.height; y++) {
    final start = y * image.width * 4 + 3;
    var first = 0;
    while (first < image.width && bytes[start + first * 4] == 0) {
      first++;
    }
    if (first == image.width) continue;
    var last = image.width - 1;
    while (last > first && bytes[start + last * 4] == 0) {
      last--;
    }
    left = math.min(left, first);
    right = math.max(right, last);
    top = math.min(top, y);
    bottom = y;
  }
  if (right < 0) {
    left = 0;
    top = 0;
    right = 0;
    bottom = 0;
  }
  final width = right - left + 1, height = bottom - top + 1;
  ui.Image? cropped;
  try {
    if (width * height < image.width * image.height * .9) {
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder)
          .drawImage(image, Offset(-left.toDouble(), -top.toDouble()), Paint());
      cropped = await _renderLayer(recorder.endRecording(), width, height);
    } else {
      left = 0;
      top = 0;
    }
    final result = cropped ?? image;
    final data = await result.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) throw FormatException(error);
    return (
      bytes: data.buffer.asUint8List(),
      bounds: (
        x: left / scale,
        y: pageHeight - (top + result.height) / scale,
        width: result.width / scale,
        height: result.height / scale,
      ),
    );
  } finally {
    cropped?.dispose();
  }
}

extension PdfBoxGeometry on PdfHighlightBox {
  PdfMarkupQuad get normalizedQuad {
    final x1 = left / pageWidth;
    final x2 = right / pageWidth;
    final y1 = (pageHeight - top) / pageHeight;
    final y2 = (pageHeight - bottom) / pageHeight;
    return PdfMarkupQuad([
      Offset(x1, y1),
      Offset(x2, y1),
      Offset(x2, y2),
      Offset(x1, y2),
    ]);
  }
}

Iterable<PdfHighlightBox> unmarkedPdfBoxes(
  Iterable<BookMarkup> markups,
  Iterable<PdfHighlightBox> boxes,
  String kind,
  String quote,
) sync* {
  final occupied = {
    for (final mark in markups)
      if (mark.kind == kind &&
          (mark.text == quote ||
              boxes.any(
                (box) => box.page == mark.page && box.rangeText == mark.text,
              )))
        for (final quad in mark.quads)
          (mark.page, quad.points.first, quad.points[2]),
  };
  for (final box in boxes) {
    final points = box.normalizedQuad.points;
    if (occupied.add((box.page, points.first, points[2]))) yield box;
  }
}

extension ReaderPdfStorage on Book {
  Future<Uint8List> readPdfSource() => DocumentStorage.readAll(storageId);

  Future<void> savePdfOutput(
    Uint8List bytes,
    Future<void> Function() save,
  ) async {
    final previous = pdfOutputStorageId;
    final next = DocumentStorage.createId();
    await DocumentStorage.writeBytes(next, bytes);
    pdfOutputStorageId = next;
    try {
      await save();
    } catch (_) {
      pdfOutputStorageId = previous;
      try {
        final prefs = await PreferencesStore.getInstance();
        final books = prefs.getStringList('books') ?? const <String>[];
        if (!books.any((entry) => entry.contains(next))) {
          await DocumentStorage.delete(next);
        }
      } catch (error) {
        debugPrint('Failed to check uncommitted PDF output: $error');
      }
      rethrow;
    }
    if (previous != null && previous != storageId) {
      try {
        await DocumentStorage.delete(previous);
      } catch (error) {
        debugPrint('Failed to remove previous PDF output: $error');
      }
    }
  }
}

// Reopening a book while its old reader is saving must not race the last write.
final _pdfQueues = Expando<PdfSaveQueue>();

class PdfSaveQueue {
  PdfSaveQueue({this.delay = const Duration(milliseconds: 850)});
  final Duration delay;
  Completer<void>? _pending;
  Future<void> Function()? _write;
  Future<void>? _active;
  Timer? _idle;
  Timer? _deadline;
  bool _due = false;

  Future<void> schedule(Future<void> Function() write, {bool deferred = false}) {
    _write = write;
    final batch = _pending ??= Completer<void>();
    _idle?.cancel();
    if (deferred) return batch.future;
    _idle = Timer(delay, flush);
    _deadline ??= Timer(const Duration(seconds: 5), flush);
    return batch.future;
  }

  void flush() {
    if (_pending == null) return;
    _due = true;
    if (_active != null) return;
    _idle?.cancel();
    _deadline?.cancel();
    _deadline = null;
    _due = false;
    final batch = _pending!;
    final write = _write!;
    _write = null;
    _pending = null;
    _active = batch.future;
    unawaited(_run(batch, write));
  }

  Future<void> _run(
    Completer<void> batch,
    Future<void> Function() write,
  ) async {
    try {
      await write();
      batch.complete();
    } catch (error, stack) {
      batch.completeError(error, stack);
    } finally {
      _active = null;
      if (_due) flush();
    }
  }

  Future<void> finish() async {
    while (_pending != null || _active != null) {
      final result = _pending?.future ?? _active!;
      flush();
      await result;
    }
  }
}

extension _ReaderPdfTools on _ReaderPageState {
  double _exportScale(double width, double height) {
    final scale = annotationRasterScale(width, height);
    if (scale < 2 && !_reportedLargePage && mounted) {
      _reportedLargePage = true;
      ScaffoldMessenger.of(context).showTimedNotice(
        SnackBar(
          content: Text(
            _appStrings(context).pdfLayerResolutionReduced,
          ),
        ),
      );
    }
    return scale;
  }

  Future<void> _captureSnapshot() async {
    final strings = _appStrings(context);
    // Let the selection handles and active tool preview leave the frame.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final renderObject = _snapshotBoundaryKey.currentContext
        ?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary ||
        !renderObject.attached || !renderObject.hasSize || renderObject.size.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showTimedNotice(SnackBar(content: Text(strings.snapshotPageNotReady)));
      return;
    }
    ui.Image? image;
    try {
      final renderedImage = await renderObject.toImage(
        pixelRatio: math.min(
          2,
          annotationRasterScale(
            renderObject.size.width,
            renderObject.size.height,
          ),
        ),
      );
      image = renderedImage;
      final data = await renderedImage.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (data == null)
        throw FormatException(strings.snapshotImageGenerationError);
      if (!mounted) return;
      final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      final result = await FilePicker.saveFile(
        fileName: 'readcon-pagina-${DateTime.now().millisecondsSinceEpoch}.png',
        mimeType: 'image/png',
        bytes: bytes,
      );
      if (mounted && (result != null || kIsWeb)) {
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(content: Text(result == null ? strings.uiDownloadRequested : strings.snapshotSaved)),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(content: Text(strings.snapshotError(errorText(error)))),
        );
      }
    } finally {
      image?.dispose();
    }
  }

  Future<_PdfRaster> _inkPng(
    AppLocalizations strings,
    List<InkStroke> strokes,
    double pageWidth,
    double pageHeight,
  ) async {
    final scale = _exportScale(pageWidth, pageHeight);
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    for (final stroke in strokes) {
      _paintInk(
        canvas,
        stroke,
        Size(pageWidth * scale, pageHeight * scale),
        inkScale(pageWidth) * scale,
      );
    }
    final image = await _renderLayer(
      recorder.endRecording(),
      (pageWidth * scale).ceil(),
      (pageHeight * scale).ceil(),
    );
    try {
      return await _cropLayer(
        image,
        scale,
        pageHeight,
        strings.renderHandwritingError,
      );
    } finally {
      image.dispose();
    }
  }

  Future<_PdfRaster> _textAnnotationsPng(
    AppLocalizations strings,
    List<BookTextAnnotation> annotations,
    double pageWidth,
    double pageHeight,
  ) async {
    final scale = _exportScale(pageWidth, pageHeight);
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.scale(scale);
    for (final annotation in annotations) {
      final painter = _annotationPainter(annotation);
      final field = _annotationField(annotation, painter);
      final center = field.center(Offset(annotation.x, annotation.y));
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..rotate(annotation.rotation);
      painter.paint(canvas, Offset(3 - field.width / 2, 3 - field.height / 2));
      canvas.restore();
      painter.dispose();
    }
    final image = await _renderLayer(
      recorder.endRecording(),
      (pageWidth * scale).ceil(),
      (pageHeight * scale).ceil(),
    );
    try {
      return await _cropLayer(
        image,
        scale,
        pageHeight,
        strings.renderInsertedTextError,
      );
    } finally {
      image.dispose();
    }
  }

  Future<_PdfRaster> _imageOnPagePng(
    AppLocalizations strings,
    BookImage image,
    Uint8List bytes,
    double pageWidth,
    double pageHeight,
  ) async {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final scale = _exportScale(pageWidth, pageHeight);
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder)
      ..scale(scale)
      ..translate(
        image.x + image.width / 2,
        pageHeight - image.y - image.height / 2,
      )
      ..rotate(image.rotation);
    final destination = Rect.fromCenter(
      center: Offset.zero,
      width: image.width,
      height: image.height,
    );
    canvas.drawImageRect(
      frame.image,
      Rect.fromLTWH(
        0,
        0,
        frame.image.width.toDouble(),
        frame.image.height.toDouble(),
      ),
      destination,
      Paint(),
    );
    frame.image.dispose();
    codec.dispose();
    final rendered = await _renderLayer(
      recorder.endRecording(),
      (pageWidth * scale).ceil(),
      (pageHeight * scale).ceil(),
    );
    try {
      return await _cropLayer(
        rendered,
        scale,
        pageHeight,
        strings.renderMarkupError,
      );
    } finally {
      rendered.dispose();
    }
  }

  Future<_PdfRaster> _markupPng(
    AppLocalizations strings,
    List<BookMarkup> markups,
    int page,
    double pageWidth,
    double pageHeight,
  ) async {
    final scale = _exportScale(pageWidth, pageHeight);
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder)..scale(scale);
    _MarkupPainter(
      markups: markups,
      page: page,
    ).paint(canvas, Size(pageWidth, pageHeight));
    final image = await _renderLayer(
      recorder.endRecording(),
      (pageWidth * scale).ceil(),
      (pageHeight * scale).ceil(),
    );
    try {
      return await _cropLayer(
        image,
        scale,
        pageHeight,
        strings.renderMarkupError,
      );
    } finally {
      image.dispose();
    }
  }

  Future<_PdfRaster> _highlightPng(
    AppLocalizations strings,
    List<(PdfHighlightBox, int)> boxes,
    double pageWidth,
    double pageHeight,
  ) async {
    final scale = _exportScale(pageWidth, pageHeight);
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final paint = ui.Paint();
    for (final (box, color) in boxes) {
      paint.color = Color(color).withValues(alpha: .34);
      final left = box.left * scale;
      final top = (pageHeight - box.top) * scale;
      final width = (box.right - box.left) * scale;
      final height = (box.top - box.bottom) * scale;
      if (width > 0 && height > 0)
        canvas.drawRect(Rect.fromLTWH(left, top, width, height), paint);
    }
    final image = await _renderLayer(
      recorder.endRecording(),
      (pageWidth * scale).ceil(),
      (pageHeight * scale).ceil(),
    );
    try {
      return await _cropLayer(
        image,
        scale,
        pageHeight,
        strings.renderHighlightError,
      );
    } finally {
      image.dispose();
    }
  }

  // Annotations are authoritative. Persist them before waiting for the
  // expensive derived file, even if this is the last action before leaving.
  Future<void> _rebuildPdf() async {
    final reader = widget;
    final book = reader.book;
    final wasDirty = book.pdfOutputDirty;
    final generation = ++book.pdfEditGeneration;
    book.pdfOutputDirty = true;
    final saved = _saveAnnotationEdit();
    _schedulePdfOutput(saved);
    try {
      await saved;
    } catch (_) {
      if (generation == book.pdfEditGeneration) book.pdfOutputDirty = wasDirty;
      rethrow;
    }
  }

  void _schedulePdfOutput([Future<void>? saved]) {
    final reader = widget;
    final book = reader.book;
    final strings = _appStrings(context);
    final pages = [
      for (final p in pdfController.pages) Size(p.width, p.height),
    ];
    final queue = _pdfQueues[book] ??= PdfSaveQueue();
    // Handle metadata errors immediately, even when another edit replaces
    // this callback. The editing command owns rollback and user feedback.
    final ready = saved?.then((_) => true, onError: (Object _) => false);
    final result = queue.schedule(() async {
      if (ready != null && !await ready) {
        await Future<void>.delayed(Duration.zero);
      }
      if (book.pdfOutputDirty) {
        await _rebuildPdfOnce(reader, strings, pages, book.pdfEditGeneration);
      }
    }, deferred: true);
    if (!identical(_observedPdfSave, result)) {
      _observedPdfSave = result;
      unawaited(
        result.catchError((Object error) {
          debugPrint('PDF output: $error');
          if (mounted) {
            ScaffoldMessenger.of(context).showTimedNotice(
              SnackBar(content: Text(strings.saveMarkupPdfError(errorText(error)))),
            );
          }
        }),
      );
    }
  }

  Future<void> _rebuildPdfOnce(
    ReaderPage reader,
    AppLocalizations strings,
    List<Size> pages,
    int generation,
  ) async {
    final book = reader.book;
    Future<void> publish(Uint8List bytes) async {
      if (generation != book.pdfEditGeneration) return;
      await book.savePdfOutput(bytes, () async {
        if (generation == book.pdfEditGeneration) book.pdfOutputDirty = false;
        try {
          await reader.onSave();
        } catch (_) {
          book.pdfOutputDirty = true;
          rethrow;
        }
      });
    }

    final ink = List.of(reader.book.inkStrokes),
        marks = reader.book.markups.where((m) => !m.hidden).toList(),
        texts = List.of(reader.book.textAnnotations);
    // Vectors are written before raster stamps. Once a page needs a stamp,
    // keep all later marks on that page in the same ordered raster pass.
    final rasterPages = {
      for (final h in reader.book.highlights)
        for (final box in h.pdfBoxes) box.page,
    };
    final vectorInk = ink.where((s) => !rasterPages.contains(s.page)).toList();
    final shapes = <BookMarkup>{};
    for (final m in marks) {
      if (!rasterPages.contains(m.page) &&
          const {'line', 'rectangle', 'polyLine', 'ink'}.contains(m.kind) &&
          m.points.isNotEmpty && m.rotation == 0 && m.quads.isEmpty) {
        shapes.add(m);
      } else {
        rasterPages.add(m.page);
      }
    }
    rasterPages.addAll(reader.book.images.map((i) => i.page));
    final typed = <BookTextAnnotation>{};
    for (final a in texts) {
      if (!rasterPages.contains(a.page) && a.rotation == 0 &&
          a.text.runes.every((c) => c <= 255)) {
        typed.add(a);
      } else {
        rasterPages.add(a.page);
      }
    }
    final images = List.of(reader.book.images);

    final groups = pdfHighlightLayers(reader.book.highlights);
    final source = await reader.book.readPdfSource();
    var input = source;
    var vector = false;
    if (kIsWeb && (vectorInk.isNotEmpty || shapes.isNotEmpty || typed.isNotEmpty)) {
      try {
        input = await addPdfVectors(
          source,
          jsonEncode({
            'ink': vectorInk,
            'shapes': shapes.toList(),
            'texts': typed.toList(),
          }),
        );
        vector = true;
      } catch (error) {
        debugPrint('PDF vector fallback: $error');
      }
    }
    final remainingMarks = marks.where((m) => !vector || !shapes.contains(m));
    final remainingText = texts.where((a) => !vector || !typed.contains(a));
    final pdf = pdfm.Pdf();
    final output = pdfm.MemorySink();
    try {
      if (vector &&
          groups.isEmpty &&
          remainingMarks.isEmpty &&
          remainingText.isEmpty &&
          images.isEmpty) {
        await publish(input);
        if (mounted) _setReaderState(() {});
        return;
      }
      Future<void> render(
        Future<void> Function(int, Uint8List, _StampBounds) stamp,
      ) async {
        for (final entry in groups.entries) {
          final boxes = entry.value;
          if (boxes.isEmpty) continue;
          final first = boxes.first.$1;
          final png = await _cachedStamp(
            'highlight', first.pageWidth, first.pageHeight,
            [for (final (box, color) in boxes) [box, color]],
            () => _highlightPng(
              strings,
              boxes,
              first.pageWidth,
              first.pageHeight,
            ),
          );
          await stamp(first.page - 1, png.bytes, png.bounds);
        }
        final inkByPage = <int, List<InkStroke>>{};
        final embedded = vector ? vectorInk.toSet() : const <InkStroke>{};
        for (final stroke in ink) {
          if (!embedded.contains(stroke) && stroke.page >= 1 && stroke.page <= pages.length) {
            inkByPage.putIfAbsent(stroke.page, () => []).add(stroke);
          }
        }
        for (final entry in inkByPage.entries) {
          final page = pages[entry.key - 1];
          final png = await _cachedStamp(
            'ink', page.width, page.height, entry.value,
            () => _inkPng(
              strings,
              entry.value,
              page.width,
              page.height,
            ),
          );
          await stamp(entry.key - 1, png.bytes, png.bounds);
        }
        final markupsByPage = <int, List<BookMarkup>>{};
        for (final markup in remainingMarks) {
          if (markup.page >= 1 && markup.page <= pages.length) {
            markupsByPage.putIfAbsent(markup.page, () => []).add(markup);
          }
        }
        for (final entry in markupsByPage.entries) {
          final page = pages[entry.key - 1];
          final png = await _cachedStamp(
            'markup', page.width, page.height, entry.value,
            () => _markupPng(
              strings,
              entry.value,
              entry.key,
              page.width,
              page.height,
            ),
          );
          await stamp(entry.key - 1, png.bytes, png.bounds);
        }
        for (final image in images) {
          if (image.page < 1 || image.page > pages.length) continue;
          final bytes = base64Decode(image.data);
          if (image.rotation == 0 && canStampImageBytes(bytes)) {
            await stamp(
              image.page - 1,
              bytes,
              (
                x: image.x,
                y: image.y,
                width: image.width,
                height: image.height,
              ),
            );
          } else {
            final page = pages[image.page - 1];
            final png = await _cachedStamp(
              'imageOnPage', page.width, page.height, image,
              () => _imageOnPagePng(
                strings,
                image,
                bytes,
                page.width,
                page.height,
              ),
            );
            await stamp(image.page - 1, png.bytes, png.bounds);
          }
        }
        final textByPage = <int, List<BookTextAnnotation>>{};
        for (final annotation in remainingText) {
          if (annotation.page >= 1 && annotation.page <= pages.length) {
            textByPage.putIfAbsent(annotation.page, () => []).add(annotation);
          }
        }
        for (final entry in textByPage.entries) {
          final page = pages[entry.key - 1];
          final png = await _cachedStamp(
            'textAnnotations', page.width, page.height, entry.value,
            () => _textAnnotationsPng(
              strings,
              entry.value,
              page.width,
              page.height,
            ),
          );
          await stamp(entry.key - 1, png.bytes, png.bounds);
        }
      }

      PdfStamps? transformed;
      if (kIsWeb) {
        final indices = <int>{
          for (final page in groups.keys) page - 1,
          if (!vector) for (final stroke in ink) stroke.page - 1,
          for (final mark in remainingMarks) mark.page - 1,
          for (final text in remainingText) text.page - 1,
          for (final image in images) image.page - 1,
        }..removeWhere((i) => i < 0 || i >= pages.length);
        if (indices.isNotEmpty) {
          try {
            transformed = await pdfStamps(input, indices);
          } catch (error) {
            // Keep the existing editor available for PDFs unsupported by pdf-lib.
            debugPrint('PDF geometry fallback: $error');
          }
        }
      }
      final session = transformed;
      if (session != null) {
        await render((index, bytes, b) =>
            session.add(index, bytes, b.x, b.y, b.width, b.height));
        await publish(await session.save());
      } else {
        await pdf.rewrite(pdfm.PdfInput(pdfm.MemorySource(input)), output, (
          editor,
        ) async {
          await render((index, bytes, b) async {
            await editor.addImageStamp(
              pdfm.MemorySource(bytes),
              bounds: pdfm.PdfRect(x: b.x, y: b.y, width: b.width, height: b.height),
              pages: pdfm.PdfPages.single(index),
            );
          });
        });
        await publish(output.takeBytes());
      }
      if (mounted) _setReaderState(() {});
    } finally {
      await pdf.dispose();
    }
  }

  Future<void> _insertImage() async {
    late final Uint8List imageBytes;
    late final String imageName;
    late final ui.Image decodedImage;
    try {
      final picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['png', 'jpg', 'jpeg'],
      );
      if (picked.isEmpty) return;
      final file = picked.first;
      imageBytes = await file.readAsBytes();
      imageName = file.name;
      final codec = await ui.instantiateImageCodec(imageBytes);
      try {
        decodedImage = (await codec.getNextFrame()).image;
      } finally {
        codec.dispose();
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.openImageError(errorText(error))),
          ),
        );
      }
      return;
    }
    if (!mounted || !pdfController.isReady) {
      decodedImage.dispose();
      return;
    }
    final pageNumber = pdfController.pageNumber ?? 1;
    if (pageNumber < 1 || pageNumber > pdfController.pages.length) {
      decodedImage.dispose();
      return;
    }
    final page = pdfController.pages[pageNumber - 1];
    final size = Size(
      decodedImage.width.toDouble(),
      decodedImage.height.toDouble(),
    );
    decodedImage.dispose();
    if (!mounted) return;
    final scale = math.min(
      (page.width * .35) / size.width,
      (page.height * .35) / size.height,
    );
    final width = size.width * scale;
    final height = size.height * scale;
    final image = BookImage(
      name: imageName,
      page: pageNumber,
      x: (page.width - width) / 2,
      y: (page.height - height) / 2,
      width: width,
      height: height,
      data: base64Encode(imageBytes),
    );
    final images = widget.book.images;
    images.add(image);
    selectedImageIndex = widget.book.images.length - 1;
    _setReaderState(() {});
    try {
      await _rebuildPdf();
    } catch (e) {
      final index = images.indexOf(image);
      if (index >= 0) {
        images.removeAt(index);
        if (selectedImageIndex == index) selectedImageIndex = null;
        if (mounted) _setReaderState(() {});
      }
      if (mounted)
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.insertImageError(errorText(e))),
          ),
        );
    }
  }
}

String pdfTextInBoxes(
  String text,
  List<PdfRect> rects,
  List<PdfHighlightBox> boxes,
) {
  final indices = <int>[];
  for (var i = 0; i < math.min(rects.length, text.length); i++) {
    final r = rects[i];
    if (r.isEmpty) continue;
    final x = (r.left + r.right) / 2;
    final y = (r.top + r.bottom) / 2;
    if (boxes.any(
      (b) => x >= b.left && x <= b.right && y >= b.bottom && y <= b.top,
    )) {
      indices.add(i);
    }
  }
  if (indices.isEmpty) throw FormatException(appMessages.missingPdfMatch);
  return text.substring(indices.first, indices.last + 1).trim();
}
