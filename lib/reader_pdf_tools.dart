// ignore_for_file: curly_braces_in_flow_control_structures

part of 'main.dart';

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
      if (mark.kind == kind && mark.text == quote)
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

  Future<void> savePdfOutput(Uint8List bytes, Future<void> Function() save) async {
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

extension _ReaderPdfTools on _ReaderPageState {
  Future<void> _captureSnapshot() async {
    final strings = _appStrings(context);
    final renderObject = _snapshotBoundaryKey.currentContext
        ?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.snapshotPageNotReady)));
      return;
    }
    ui.Image? image;
    try {
      final renderedImage = await renderObject.toImage(pixelRatio: 2);
      image = renderedImage;
      final data = await renderedImage.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (data == null)
        throw FormatException(strings.snapshotImageGenerationError);
      final bytes = data.buffer.asUint8List();
      final result = await FilePicker.saveFile(
        fileName: 'readcon-pagina-${DateTime.now().millisecondsSinceEpoch}.png',
        mimeType: 'image/png',
        bytes: bytes,
      );
      if (result != null && mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.snapshotSaved)));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(strings.snapshotError(error))));
      }
    } finally {
      image?.dispose();
    }
  }

  Future<Uint8List> _inkPng(
    List<InkStroke> strokes,
    double pageWidth,
    double pageHeight,
  ) async {
    final strings = _appStrings(context);
    const scale = 2.0;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    for (final stroke in strokes) {
      if (stroke.points.isEmpty) continue;
      final paint = Paint()
        ..color = Color(stroke.color)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke.width * (pageWidth / 400) * scale
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      if (stroke.points.length == 1) {
        canvas.drawCircle(
          Offset(
            stroke.points.first.dx * pageWidth * scale,
            stroke.points.first.dy * pageHeight * scale,
          ),
          paint.strokeWidth / 2,
          paint..style = PaintingStyle.fill,
        );
      } else {
        final path = Path()
          ..moveTo(
            stroke.points.first.dx * pageWidth * scale,
            stroke.points.first.dy * pageHeight * scale,
          );
        for (final point in stroke.points.skip(1)) {
          path.lineTo(
            point.dx * pageWidth * scale,
            point.dy * pageHeight * scale,
          );
        }
        canvas.drawPath(path, paint);
      }
    }
    final image = await recorder.endRecording().toImage(
      (pageWidth * scale).ceil(),
      (pageHeight * scale).ceil(),
    );
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw FormatException(strings.renderHandwritingError);
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<Uint8List> _textAnnotationsPng(
    List<BookTextAnnotation> annotations,
    double pageWidth,
    double pageHeight,
  ) async {
    final strings = _appStrings(context);
    const scale = 2.0;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    for (final annotation in annotations) {
      final painter = TextPainter(
        text: TextSpan(
          text: annotation.text,
          style: TextStyle(
            color: Color(annotation.color),
            fontSize: annotation.fontSize * scale,
            height: 1.2,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: annotation.width * scale);
      final center = Offset(
        (annotation.x + annotation.width / 2) * scale,
        annotation.y * scale + painter.height / 2,
      );
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..rotate(annotation.rotation);
      painter.paint(
        canvas,
        Offset(-annotation.width * scale / 2, -painter.height / 2),
      );
      canvas.restore();
    }
    final image = await recorder.endRecording().toImage(
      (pageWidth * scale).ceil(),
      (pageHeight * scale).ceil(),
    );
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw FormatException(strings.renderInsertedTextError);
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<Uint8List> _imageOnPagePng(
    BookImage image,
    double pageWidth,
    double pageHeight,
  ) async {
    final strings = _appStrings(context);
    final codec = await ui.instantiateImageCodec(base64Decode(image.data));
    final frame = await codec.getNextFrame();
    const scale = 2.0;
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
    final rendered = await recorder.endRecording().toImage(
      (pageWidth * scale).ceil(),
      (pageHeight * scale).ceil(),
    );
    try {
      final data = await rendered.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw FormatException(strings.renderMarkupError);
      return data.buffer.asUint8List();
    } finally {
      rendered.dispose();
    }
  }

  Future<Uint8List> _markupPng(
    List<BookMarkup> markups,
    int page,
    double pageWidth,
    double pageHeight,
  ) async {
    final strings = _appStrings(context);
    const scale = 2.0;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder)..scale(scale);
    _MarkupPainter(
      markups: markups,
      page: page,
    ).paint(canvas, Size(pageWidth, pageHeight));
    final image = await recorder.endRecording().toImage(
      (pageWidth * scale).ceil(),
      (pageHeight * scale).ceil(),
    );
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw FormatException(strings.renderMarkupError);
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<Uint8List> _highlightPng(
    List<PdfHighlightBox> boxes,
    int color,
    double pageWidth,
    double pageHeight,
  ) async {
    final strings = _appStrings(context);
    const scale = 2.0;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final paint = ui.Paint()..color = Color(color).withValues(alpha: .34);
    for (final box in boxes) {
      final left = box.left * scale;
      final top = (pageHeight - box.top) * scale;
      final width = (box.right - box.left) * scale;
      final height = (box.top - box.bottom) * scale;
      if (width > 0 && height > 0)
        canvas.drawRect(Rect.fromLTWH(left, top, width, height), paint);
    }
    final image = await recorder.endRecording().toImage(
      (pageWidth * scale).ceil(),
      (pageHeight * scale).ceil(),
    );
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw FormatException(strings.renderHighlightError);
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<void> _rebuildPdf() {
    _pdfRebuildRequested = true;
    return _pdfRebuildInFlight ??= _drainPdfRebuildQueue();
  }

  Future<void> _drainPdfRebuildQueue() async {
    try {
      while (_pdfRebuildRequested) {
        _pdfRebuildRequested = false;
        await _rebuildPdfOnce();
        if (_pdfRebuildRequested) {
          await WidgetsBinding.instance.endOfFrame;
        }
      }
    } finally {
      _pdfRebuildInFlight = null;
      if (_pdfRebuildRequested) unawaited(_rebuildPdf());
    }
  }

  Future<void> _rebuildPdfOnce() async {
    if (!mounted) return;
    final source = await widget.book.readPdfSource();
    final pdf = pdfm.Pdf();
    final output = pdfm.MemorySink();
    final groups = <String, List<PdfHighlightBox>>{};
    final colors = <String, int>{};
    for (final mark in widget.book.highlights) {
      for (final box in mark.pdfBoxes) {
        final key = '${box.page}:${mark.color}';
        groups.putIfAbsent(key, () => []).add(box);
        colors[key] = mark.color;
      }
    }
    try {
      await pdf.rewrite(pdfm.PdfInput(pdfm.MemorySource(source)), output, (
        editor,
      ) async {
        for (final entry in groups.entries) {
          final boxes = entry.value;
          if (boxes.isEmpty) continue;
          final first = boxes.first;
          final png = await _highlightPng(
            boxes,
            colors[entry.key]!,
            first.pageWidth,
            first.pageHeight,
          );
          await editor.addImageStamp(
            pdfm.MemorySource(png),
            bounds: pdfm.PdfRect(
              x: 0,
              y: 0,
              width: first.pageWidth,
              height: first.pageHeight,
            ),
            pages: pdfm.PdfPages.single(first.page - 1),
          );
        }
        final inkByPage = <int, List<InkStroke>>{};
        for (final stroke in widget.book.inkStrokes) {
          if (stroke.page >= 1 && stroke.page <= pdfController.pages.length) {
            inkByPage.putIfAbsent(stroke.page, () => []).add(stroke);
          }
        }
        for (final entry in inkByPage.entries) {
          final page = pdfController.pages[entry.key - 1];
          final png = await _inkPng(entry.value, page.width, page.height);
          await editor.addImageStamp(
            pdfm.MemorySource(png),
            bounds: pdfm.PdfRect(
              x: 0,
              y: 0,
              width: page.width,
              height: page.height,
            ),
            pages: pdfm.PdfPages.single(entry.key - 1),
          );
        }
        final markupsByPage = <int, List<BookMarkup>>{};
        for (final markup in widget.book.markups) {
          if (markup.page >= 1 && markup.page <= pdfController.pages.length) {
            markupsByPage.putIfAbsent(markup.page, () => []).add(markup);
          }
        }
        for (final entry in markupsByPage.entries) {
          final page = pdfController.pages[entry.key - 1];
          final png = await _markupPng(
            entry.value,
            entry.key,
            page.width,
            page.height,
          );
          await editor.addImageStamp(
            pdfm.MemorySource(png),
            bounds: pdfm.PdfRect(
              x: 0,
              y: 0,
              width: page.width,
              height: page.height,
            ),
            pages: pdfm.PdfPages.single(entry.key - 1),
          );
        }
        final textByPage = <int, List<BookTextAnnotation>>{};
        for (final annotation in widget.book.textAnnotations) {
          if (annotation.page >= 1 &&
              annotation.page <= pdfController.pages.length) {
            textByPage.putIfAbsent(annotation.page, () => []).add(annotation);
          }
        }
        for (final entry in textByPage.entries) {
          final page = pdfController.pages[entry.key - 1];
          final png = await _textAnnotationsPng(
            entry.value,
            page.width,
            page.height,
          );
          await editor.addImageStamp(
            pdfm.MemorySource(png),
            bounds: pdfm.PdfRect(
              x: 0,
              y: 0,
              width: page.width,
              height: page.height,
            ),
            pages: pdfm.PdfPages.single(entry.key - 1),
          );
        }
        for (final image in widget.book.images) {
          if (image.rotation == 0) {
            await editor.addImageStamp(
              pdfm.MemorySource(base64Decode(image.data)),
              bounds: pdfm.PdfRect(
                x: image.x,
                y: image.y,
                width: image.width,
                height: image.height,
              ),
              pages: pdfm.PdfPages.single(image.page - 1),
            );
          } else {
            final page = pdfController.pages[image.page - 1];
            final png = await _imageOnPagePng(image, page.width, page.height);
            await editor.addImageStamp(
              pdfm.MemorySource(png),
              bounds: pdfm.PdfRect(
                x: 0,
                y: 0,
                width: page.width,
                height: page.height,
              ),
              pages: pdfm.PdfPages.single(image.page - 1),
            );
          }
        }
      });
      await widget.book.savePdfOutput(output.takeBytes(), widget.onSave);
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
      final frame = await codec.getNextFrame();
      decodedImage = frame.image;
      codec.dispose();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.openImageError(error)),
          ),
        );
      }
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
    widget.book.images.add(image);
    selectedImageIndex = widget.book.images.length - 1;
    _setReaderState(() {});
    try {
      await _rebuildPdf();
    } catch (e) {
      widget.book.images.remove(image);
      selectedImageIndex = null;
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.insertImageError(e)),
          ),
        );
    }
  }
}
