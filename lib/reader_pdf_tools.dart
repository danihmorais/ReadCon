// ignore_for_file: curly_braces_in_flow_control_structures

part of 'main.dart';

extension _ReaderPdfTools on _ReaderPageState {
  Future<void> _captureSnapshot() async {
    final renderObject = _snapshotBoundaryKey.currentContext
        ?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A página ainda não está pronta para captura.'),
        ),
      );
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
        throw const FormatException(
          'Não foi possível gerar a imagem da página.',
        );
      final bytes = data.buffer.asUint8List();
      final result = await FilePicker.saveFile(
        fileName: 'readcon-pagina-${DateTime.now().millisecondsSinceEpoch}.png',
        mimeType: 'image/png',
        bytes: bytes,
      );
      if (result != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Captura da página salva.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível capturar a página: $error')),
        );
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
      if (data == null)
        throw const FormatException('Falha ao renderizar a escrita.');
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
      painter.paint(canvas, Offset(annotation.x * scale, annotation.y * scale));
    }
    final image = await recorder.endRecording().toImage(
      (pageWidth * scale).ceil(),
      (pageHeight * scale).ceil(),
    );
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null)
        throw const FormatException('Falha ao renderizar o texto inserido.');
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<Uint8List> _markupPng(
    List<BookMarkup> markups,
    int page,
    double pageWidth,
    double pageHeight,
  ) async {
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
      if (data == null)
        throw const FormatException('Falha ao renderizar as marcações.');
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
      if (data == null)
        throw const FormatException('Falha ao renderizar o destaque.');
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
    final source = base64Decode(
      widget.book.pdfOriginalData ?? widget.book.data,
    );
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
        }
      });
      widget.book.data = base64Encode(output.takeBytes());
      await widget.onSave();
      if (!mounted) return;

      final currentPage = pdfController.pageNumber ?? 1;
      final nextController = PdfViewerController();
      void restorePage() {
        if (!nextController.isReady) return;
        nextController.removeListener(restorePage);
        if (mounted)
          nextController.goToPage(
            pageNumber: currentPage.clamp(1, nextController.pageCount),
          );
      }

      nextController.addListener(restorePage);
      pdfTextSearcher.removeListener(_onPdfSearchChanged);
      pdfTextSearcher.dispose();
      final nextSearcher = PdfTextSearcher(nextController)
        ..addListener(_onPdfSearchChanged);
      _setReaderState(() {
        bytes = base64Decode(widget.book.data);
        pdfRevision++;
        pdfController = nextController;
        pdfTextSearcher = nextSearcher;
        activeSearchQuery = '';
      });
    } finally {
      await pdf.dispose();
    }
  }

  Future<void> _insertImage({bool fromCamera = false}) async {
    Uint8List imageBytes;
    String imageName;
    try {
      if (fromCamera) {
        final captured = await ImagePicker().pickImage(
          source: ImageSource.camera,
          imageQuality: 90,
        );
        if (captured == null) return;
        imageBytes = await captured.readAsBytes();
        imageName = captured.name;
      } else {
        final picked = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['png', 'jpg', 'jpeg'],
        );
        if (picked.isEmpty) return;
        final file = picked.first;
        imageBytes = await file.readAsBytes();
        imageName = file.name;
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              fromCamera
                  ? 'Não foi possível capturar uma foto: $error'
                  : 'Não foi possível abrir a imagem: $error',
            ),
          ),
        );
      }
      return;
    }
    final pageNumber = pdfController.pageNumber ?? 1;
    if (pageNumber < 1 || pageNumber > pdfController.pages.length) return;
    final page = pdfController.pages[pageNumber - 1];
    final codec = await ui.instantiateImageCodec(imageBytes);
    final frame = await codec.getNextFrame();
    final ratio = frame.image.width / frame.image.height;
    frame.image.dispose();
    codec.dispose();
    if (!mounted) return;
    final widthController = TextEditingController(
      text: (page.width * .35).toStringAsFixed(0),
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('Inserir imagem · página $pageNumber'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'A imagem será centralizada na página. Informe a largura em pontos; a proporção original será mantida.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: widthController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Largura (pt)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Inserir'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final width = double.tryParse(widthController.text.replaceAll(',', '.'));
    if (width == null || width <= 0 || width > page.width) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Informe uma largura válida, menor ou igual à largura da página.',
            ),
          ),
        );
      return;
    }
    final height = width / ratio;
    if (height > page.height) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('A imagem é maior que a página. Reduza a largura.'),
          ),
        );
      return;
    }
    widget.book.images.add(
      BookImage(
        name: imageName,
        page: pageNumber,
        x: (page.width - width) / 2,
        y: (page.height - height) / 2,
        width: width,
        height: height,
        data: base64Encode(imageBytes),
      ),
    );
    try {
      await _rebuildPdf();
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Imagem inserida e salva no PDF.')),
        );
    } catch (e) {
      widget.book.images.removeLast();
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível inserir a imagem: $e')),
        );
    }
  }
}
