part of 'main.dart';

double inkScale(double width) => width / 400;
double polygonArea(List<Offset> points) {
  double sum = 0;
  for (var i = 0; i < points.length; i++) {
    final a = points[i], b = points[(i + 1) % points.length];
    sum += a.dx * b.dy - b.dx * a.dy;
  }
  return sum.abs() / 2;
}

class InkPagePictures {
  final _pages = <int, (Size, List<InkStroke>, ui.Picture)>{};
  int recordings = 0;

  void paint(Canvas canvas, int page, Size size, List<InkStroke> strokes) {
    if (strokes.isEmpty) return;
    final previous = _pages.remove(page);
    if (previous != null && previous.$1 == size && listEquals(previous.$2, strokes)) {
      _pages[page] = previous;
      canvas.drawPicture(previous.$3);
      return;
    }
    previous?.$3.dispose();
    final recorder = ui.PictureRecorder();
    final layer = Canvas(recorder);
    for (final stroke in strokes) {
      _paintInk(layer, stroke, size, inkScale(size.width));
    }
    final picture = recorder.endRecording();
    recordings++;
    _pages[page] = (size, List.of(strokes), picture);
    if (_pages.length > 8) _pages.remove(_pages.keys.first)!.$3.dispose();
    canvas.drawPicture(picture);
  }

  void dispose() {
    for (final entry in _pages.values) {
      entry.$3.dispose();
    }
    _pages.clear();
  }
}

void _paintInk(
  Canvas canvas,
  InkStroke stroke,
  Size size,
  double scale, {
  double top = 0,
}) {
  if (stroke.points.isEmpty) return;
  Offset position(Offset p) =>
      Offset(p.dx * size.width, top + p.dy * size.height);
  final base = stroke.width * scale;
  final paint = Paint()
    ..color = Color(stroke.color)
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = base;
  final factors = stroke.widthFactors;
  final variable = factors.length == stroke.points.length;
  var previous = position(stroke.points.first);
  if (stroke.points.length == 1) {
    canvas.drawCircle(
      previous,
      base * (variable ? factors.first : 1) / 2,
      paint,
    );
    return;
  }
  paint.style = PaintingStyle.stroke;
  if (!variable) {
    final path = Path()..moveTo(previous.dx, previous.dy);
    for (final point in stroke.points.skip(1)) {
      final next = position(point);
      path.lineTo(next.dx, next.dy);
    }
    canvas.drawPath(path, paint);
    return;
  }
  for (var i = 1; i < stroke.points.length; i++) {
    final next = position(stroke.points[i]);
    paint.strokeWidth = base * (factors[i - 1] + factors[i]) / 2;
    canvas.drawLine(previous, next, paint);
    previous = next;
  }
}

class _DrawingLayers extends StatelessWidget {
  const _DrawingLayers({required this.painter});
  final CustomPainter painter;

  @override
  Widget build(BuildContext context) {
    final current = painter;
    final (saved, live) = switch (current) {
      _InkPainter p => (
        _InkPainter(pictures: p.pictures, strokes: p.strokes, page: p.page),
        p.active == null
            ? null
            : _InkPainter(
                pictures: p.pictures,
                strokes: const [],
                page: p.page,
                active: p.active,
                signal: p.signal,
              ),
      ),
      _MarkupPainter p => (
        _MarkupPainter(markups: p.markups, page: p.page),
        p.active == null
            ? null
            : _MarkupPainter(markups: const [], page: p.page, active: p.active),
      ),
      _VirtualPageInkPainter p => (
        _VirtualPageInkPainter(
          pictures: p.pictures,
          strokes: p.strokes,
          firstPage: p.firstPage,
          pageHeight: p.pageHeight,
          pageOffset: p.pageOffset,
        ),
        p.active == null
            ? null
            : _VirtualPageInkPainter(
                pictures: p.pictures,
                strokes: const [],
                firstPage: p.firstPage,
                pageHeight: p.pageHeight,
                pageOffset: p.pageOffset,
                active: p.active,
                signal: p.signal,
              ),
      ),
      _VirtualPageMarkupPainter p => (
        _VirtualPageMarkupPainter(
          markups: p.markups,
          firstPage: p.firstPage,
          pageHeight: p.pageHeight,
          pageOffset: p.pageOffset,
        ),
        p.active == null
            ? null
            : _VirtualPageMarkupPainter(
                markups: const [],
                firstPage: p.firstPage,
                pageHeight: p.pageHeight,
                pageOffset: p.pageOffset,
                active: p.active,
              ),
      ),
      _ => throw StateError('Painter'),
    };
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: CustomPaint(painter: saved)),
        if (live != null) RepaintBoundary(child: CustomPaint(painter: live)),
      ],
    );
  }
}

class _InkPainter extends CustomPainter {
  _InkPainter({
    required this.pictures,
    this.signal,
    required this.strokes,
    required this.page,
    this.active,
  }) : super(repaint: signal);
  final InkPagePictures pictures;
  final Listenable? signal;
  final List<InkStroke> strokes;
  final int page;
  final InkStroke? active;
  @override
  void paint(Canvas canvas, Size size) {
    pictures.paint(canvas, page, size, strokes);
    if (active != null) _paintInk(canvas, active!, size, inkScale(size.width));
  }

  @override
  bool shouldRepaint(covariant _InkPainter oldDelegate) =>
      active != null ||
      oldDelegate.active != null ||
      page != oldDelegate.page ||
      !listEquals(strokes, oldDelegate.strokes);
}

class _MarkupPainter extends CustomPainter {
  _MarkupPainter({
    required this.markups,
    required this.page,
    this.active,
  });

  final List<BookMarkup> markups;
  final int page;
  final BookMarkup? active;

  @override
  void paint(Canvas canvas, Size size) {
    for (final markup in markups.where((markup) => markup.page == page)) {
      _paintMarkup(canvas, size, markup);
    }
    if (active?.page == page) _paintMarkup(canvas, size, active!);
  }

  @override
  bool shouldRepaint(covariant _MarkupPainter oldDelegate) =>
      active != null ||
      oldDelegate.active != null ||
      page != oldDelegate.page ||
      !listEquals(markups, oldDelegate.markups);
}

// Legacy annotations stored fixed pixels with no viewport metadata.
// Use a 595-point reference (A4) to preserve their typical exported size.
double markupScale(double pageWidth) => pageWidth / 595;

double readerStrokeWidth(BookMarkup markup, double pageWidth) =>
    (markup.kind == 'highlighter' ? markup.width :
      (markup.width * 595 / 400).clamp(1.0, 40.0).toDouble()) * markupScale(pageWidth);

Offset readerCloudStart(Rect rect) => rect.bottomLeft.translate(rect.width * .22, 0);

Path readerCloudPath(Rect rect) {
      final start = readerCloudStart(rect);
      final width = rect.width;
      final height = rect.height;
      return Path()
        ..moveTo(start.dx, start.dy)
        ..cubicTo(
          rect.left + width * .04,
          rect.bottom,
          rect.left - width * .04,
          rect.bottom - height * .18,
          rect.left + width * .07,
          rect.bottom - height * .32,
        )
        ..cubicTo(
          rect.left - width * .08,
          rect.bottom - height * .56,
          rect.left + width * .03,
          rect.bottom - height * .82,
          rect.left + width * .26,
          rect.bottom - height * .75,
        )
        ..cubicTo(
          rect.left + width * .27,
          rect.bottom - height * 1.03,
          rect.left + width * .53,
          rect.bottom - height * 1.04,
          rect.left + width * .61,
          rect.bottom - height * .80,
        )
        ..cubicTo(
          rect.left + width * .78,
          rect.bottom - height * 1.01,
          rect.right + width * .05,
          rect.bottom - height * .86,
          rect.right - width * .02,
          rect.bottom - height * .59,
        )
        ..cubicTo(
          rect.right + width * .12,
          rect.bottom - height * .36,
          rect.right + width * .03,
          rect.bottom - height * .13,
          rect.right - width * .17,
          rect.bottom - height * .22,
        )
        ..cubicTo(
          rect.left + width * .76,
          rect.bottom + height * .06,
          rect.left + width * .47,
          rect.bottom + height * .04,
          rect.left + width * .22,
          rect.bottom,
        )
        ..close();
}

TextPainter _calloutPainter(BookMarkup markup) {
      final text = markup.text;
      final isLink = markup.kind == 'hyperlink';
      return TextPainter(
        text: TextSpan(
          text: text.isEmpty ? markup.kind : text,
          style: TextStyle(
            color: isLink ? Colors.blue.shade800 : const Color(0xff202020),
            fontSize: markup.fontSize,
            decoration: isLink ? TextDecoration.underline : null,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 320);
}

// The stored tap remains the preferred anchor. Resolve the visible box for
// every page aspect ratio, including previews, old notes and duplicates.
({Offset anchor, Size box, double factor}) readerCalloutLayout(
    BookMarkup m, Size page, Size text) {
  final box = Size(text.width + 12, text.height + 8);
  final c = math.cos(m.rotation), s = math.sin(m.rotation);
  final bounds = (Offset.zero & box).inflate(.5);
  final rotated = [bounds.topLeft, bounds.topRight, bounds.bottomLeft, bounds.bottomRight]
      .map((p) => Offset(c*p.dx - s*p.dy, s*p.dx + c*p.dy))
      .map((p) => Rect.fromPoints(p, p))
      .reduce((a, b) => a.expandToInclude(b));
  final factor = math.min(markupScale(page.width),
      math.min(page.width / rotated.width, page.height / rotated.height));
  double fit(double tap, double extent, double start, double end) {
    final low = -start * factor;
    return (tap * extent).clamp(low, math.max(low, extent - end * factor)).toDouble();
  }
  final tap = m.points.first;
  return (anchor: Offset(
    fit(tap.dx, page.width, rotated.left, rotated.right),
    fit(tap.dy, page.height, rotated.top, rotated.bottom),
  ), box: box, factor: factor);
}

void _paintMarkup(Canvas canvas, Size size, BookMarkup markup) {
  if (size.isEmpty || markup.hidden) return;
  final fixed = markup.kind == 'eraser' || markup.kind == 'eraserSelect';
  final scale = fixed ? 1.0 : markupScale(size.width);
  canvas.save();
  canvas.scale(scale);
  _paintMarkupAtReferenceSize(canvas, size / scale, markup);
  canvas.restore();
}

void _paintMarkupAtReferenceSize(Canvas canvas, Size size, BookMarkup markup) {
  if (markup.hidden) return;
  final color = Color(markup.color).withValues(alpha: markup.opacity);
  final strokeWidth = readerStrokeWidth(markup, size.width);
  if (markup.quads.isNotEmpty &&
      {
        'textHighlight',
        'textUnderline',
        'textSquiggly',
        'textStrike',
      }.contains(markup.kind)) {
    final quadPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    for (final quad in markup.quads) {
      final points = quad.points
          .map((point) => Offset(point.dx * size.width, point.dy * size.height))
          .toList();
      final left = points.map((point) => point.dx).reduce(math.min).toDouble();
      final right = points.map((point) => point.dx).reduce(math.max).toDouble();
      final top = points.map((point) => point.dy).reduce(math.min).toDouble();
      final bottom = points
          .map((point) => point.dy)
          .reduce(math.max)
          .toDouble();
      final rect = Rect.fromLTRB(left, top, right, bottom);
      if (markup.kind == 'textHighlight') {
        canvas.drawRect(
          rect,
          Paint()
            ..color = Color(markup.fillColor ?? markup.color)
                .withValues(alpha: markup.opacity * .3)
            ..style = PaintingStyle.fill,
        );
      } else if (markup.kind == 'textStrike') {
        canvas.drawLine(
          Offset(left, (top + bottom) / 2),
          Offset(right, (top + bottom) / 2),
          quadPaint,
        );
      } else if (markup.kind == 'textUnderline') {
        canvas.drawLine(Offset(left, bottom), Offset(right, bottom), quadPaint);
      } else {
        final count = ((right - left) / 4).ceil().clamp(2, 200).toInt();
        final wave = List.generate(
          count + 1,
          (index) => Offset(
            left + (right - left) * index / count,
            bottom + (index.isEven ? -2 : 2),
          ),
        );
        final path = Path()..moveTo(wave.first.dx, wave.first.dy);
        for (final point in wave.skip(1)) {
          path.lineTo(point.dx, point.dy);
        }
        canvas.drawPath(path, quadPaint);
      }
    }
    return;
  }
  if (markup.points.isEmpty) return;
  final sourcePoints = markup.kind == 'polyLine'
      ? simplifyMarkupPoints(markup.points, size)
      : markup.points;
  final points = sourcePoints
      .map((point) => Offset(point.dx * size.width, point.dy * size.height))
      .toList();
  if (markup.kind == 'laserPointer') {
    canvas.drawCircle(points.last, math.max(4.0, strokeWidth / 2), Paint()..color = color);
    return;
  }
  if (markup.kind == 'eraser' || markup.kind == 'eraserSelect') {
    if (points.isEmpty) return;
    final radius = markup.width / 2;
    canvas.drawCircle(
      points.last,
      radius,
      Paint()
        ..color = Colors.white.withValues(alpha: .8)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      points.last,
      radius,
      Paint()
        ..color = Colors.black.withValues(alpha: .8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    return;
  }
  final paint = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = strokeWidth
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final first = points.first;
  final last = points.last;
  final rect = Rect.fromPoints(first, last);

  void drawPath(List<Offset> pathPoints) {
    if (pathPoints.isEmpty) return;
    if (pathPoints.length == 1) {
      canvas.drawCircle(
        pathPoints.first,
        strokeWidth / 2,
        paint..style = PaintingStyle.fill,
      );
      paint.style = PaintingStyle.stroke;
      return;
    }
    final path = Path()..moveTo(pathPoints.first.dx, pathPoints.first.dy);
    for (final point in pathPoints.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(path, paint);
  }

  void drawDashedPath(List<Offset> pathPoints) {
    if (pathPoints.length < 2) return;
    final path = Path()..moveTo(pathPoints.first.dx, pathPoints.first.dy);
    for (final point in pathPoints.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    if (pathPoints.length > 2) path.close();
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + 6, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + 4;
      }
    }
  }

  switch (markup.kind) {
    case 'ink':
    case 'signature':
      drawPath(points);
    case 'polyLine':
      drawPath(points);
    case 'lassoSelect':
      drawDashedPath([
        rect.topLeft,
        rect.topRight,
        rect.bottomRight,
        rect.bottomLeft,
      ]);
    case 'highlighter':
      paint
        ..color = color.withValues(alpha: markup.opacity * .28)
        ..strokeWidth = markup.width;
      drawPath(points);
    case 'line':
    case 'tape':
    case 'length':
      drawPath(points);
    case 'polyLength':
      drawPath(points);
    case 'arrow':
      drawPath([first, last]);
      drawPath(readerArrowHead(first, last));
    case 'rectangle':
    case 'rectangleArea':
    case 'volume':
      canvas.drawRect(rect, paint);
    case 'ellipse':
      canvas.drawOval(rect, paint);
    case 'perimeter':
    case 'area':
      drawPath([...points, first]);
    case 'polygon':
      drawPath(points.length == 2 ? _trianglePoints(first, last) : points);
    case 'cloud':
      final path = readerCloudPath(rect);
      canvas.drawPath(path, paint);
    case 'redaction':
      canvas.drawRect(
        rect,
        Paint()
          ..color = Colors.black
          ..style = PaintingStyle.fill,
      );
    case 'textHighlight':
      canvas.drawRect(
        rect,
        Paint()
          ..color = Color(markup.fillColor ?? markup.color)
              .withValues(alpha: markup.opacity * .3)
          ..style = PaintingStyle.fill,
      );
    case 'textUnderline':
      drawPath([Offset(first.dx, last.dy), last]);
    case 'textSquiggly':
      final wave = <Offset>[];
      final y = last.dy;
      final count = ((last.dx - first.dx).abs() / 4).ceil().clamp(2, 200);
      for (var index = 0; index <= count; index++) {
        final x = first.dx + (last.dx - first.dx) * index / count;
        wave.add(Offset(x, y + (index.isEven ? -2 : 2)));
      }
      drawPath(wave);
    case 'textStrike':
      drawPath([
        Offset(first.dx, (first.dy + last.dy) / 2),
        Offset(last.dx, (first.dy + last.dy) / 2),
      ]);
    case 'pin':
      canvas.drawCircle(first, 9, Paint()..color = color);
      canvas.drawCircle(first, 3, Paint()..color = Colors.white);
    case 'note':
    case 'callout':
    case 'stamp':
    case 'hyperlink':
      final textPainter = _calloutPainter(markup);
      final layout = readerCalloutLayout(markup, size, textPainter.size);
      canvas
        ..save()
        ..translate(layout.anchor.dx, layout.anchor.dy)
        ..rotate(markup.rotation)
        ..scale(layout.factor);
      final box = Offset.zero & layout.box;
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(4)),
        Paint()
          ..color = Color(
            markup.fillColor ??
                (markup.kind == 'note' ? 0xfffff3bf : 0xffffffff),
          ).withValues(alpha: markup.opacity)
          ..style = PaintingStyle.fill,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(4)),
        paint..strokeWidth = 1,
      );
      textPainter.paint(canvas, const Offset(6, 4));
      canvas.restore();
      textPainter.dispose();
    default:
      drawPath(points);
  }

  if ({
    'tape',
    'length',
    'perimeter',
    'polyLength',
    'area',
    'volume',
    'rectangleArea',
  }.contains(markup.kind)) {
    final label = markup.text.isEmpty
        ? markup.measurement?.label ?? _formattedMarkupMeasure(markup.kind, points)
        : markup.text;
    final textPainter = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: color,
          backgroundColor: Colors.white.withValues(alpha: .85),
          fontSize: 11,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(canvas, Offset(last.dx + 4, last.dy + 4));
    textPainter.dispose();
  }

}

String _formattedMarkupMeasure(String kind, List<Offset> points) {
  final decimal = NumberFormat.decimalPatternDigits(
    locale: appMessages.localeName,
    decimalDigits: 1,
  );
  if (points.length < 2) return decimal.format(0);
  final first = points.first;
  final last = points.last;
  if (kind == 'area') return decimal.format(polygonArea(points));
  if (kind == 'rectangleArea' || kind == 'volume') {
    return decimal.format((last.dx - first.dx).abs() * (last.dy - first.dy).abs());
  }
  if (kind == 'polyLength' || kind == 'perimeter') {
    var length = 0.0;
    for (var index = 1; index < points.length; index++) {
      length += (points[index] - points[index - 1]).distance;
    }
    if (kind == 'perimeter') length += (last - first).distance;
    return decimal.format(length);
  }
  return decimal.format((last - first).distance);
}

class _VirtualPageMarkupPainter extends CustomPainter {
  _VirtualPageMarkupPainter({
    required this.markups,
    required this.firstPage,
    required this.pageHeight,
    required this.pageOffset,
    this.active,
  });

  final List<BookMarkup> markups;
  final BookMarkup? active;
  final int firstPage;
  final double pageHeight;
  final double pageOffset;

  @override
  void paint(Canvas canvas, Size size) {
    for (final page in [
      firstPage - 1,
      firstPage,
      firstPage + 1,
      firstPage + 2,
    ]) {
      final yOffset = (page - firstPage) * pageHeight - pageOffset;
      canvas.save();
      canvas.translate(0, yOffset);
      _MarkupPainter(
        markups: markups,
        page: page,
        active: active?.page == page ? active : null,
      ).paint(canvas, Size(size.width, pageHeight));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _VirtualPageMarkupPainter oldDelegate) =>
      active != null ||
      oldDelegate.active != null ||
      firstPage != oldDelegate.firstPage ||
      pageHeight != oldDelegate.pageHeight ||
      pageOffset != oldDelegate.pageOffset ||
      !listEquals(markups, oldDelegate.markups);
}

class _VirtualPageInkPainter extends CustomPainter {
  _VirtualPageInkPainter({
    required this.pictures,
    this.signal,
    required this.strokes,
    required this.firstPage,
    required this.pageHeight,
    required this.pageOffset,
    this.active,
  }) : super(repaint: signal);
  final InkPagePictures pictures;
  final Listenable? signal;

  final List<InkStroke> strokes;
  final InkStroke? active;
  final int firstPage;
  final double pageHeight;
  final double pageOffset;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Size(size.width, pageHeight);
    double top(int page) => (page - firstPage) * pageHeight - pageOffset;
    final pages = <int, List<InkStroke>>{};
    for (final stroke in strokes) {
      (pages[stroke.page] ??= []).add(stroke);
    }
    for (final entry in pages.entries) {
      canvas.save();
      canvas.translate(0, top(entry.key));
      pictures.paint(canvas, entry.key, area, entry.value);
      canvas.restore();
    }
    if (active != null) {
      _paintInk(canvas, active!, area, inkScale(size.width), top: top(active!.page));
    }
  }

  @override
  bool shouldRepaint(covariant _VirtualPageInkPainter oldDelegate) =>
      active != null ||
      oldDelegate.active != null ||
      firstPage != oldDelegate.firstPage ||
      pageHeight != oldDelegate.pageHeight ||
      pageOffset != oldDelegate.pageOffset ||
      !listEquals(strokes, oldDelegate.strokes);
}

class PdfLayerIndex {
  final _hidden = Set<Object>.identity();
  final _images = <BookImage>[];
  final _text = <BookTextAnnotation>[];
  final _markups = <BookMarkup>[];
  final _highlights = <Object>[];
  Map<int,List<MapEntry<int,BookImage>>> images = {};
  Map<int,List<MapEntry<int,BookTextAnnotation>>> text = {};
  Map<int,List<BookMarkup>> markups = {};

  void update(Book book, List<BookMarkup> Function() render, Set<Object> hidden, {bool transient = false}) {
    final changed = _hidden.length != hidden.length || !_hidden.containsAll(hidden);
    final affected = changed
        ? {...hidden.difference(_hidden), ..._hidden.difference(hidden)}
        : const <Object>{};
    if (changed) _hidden..clear()..addAll(hidden);
    if (affected.any((v) => v is BookImage) || !listEquals(_images, book.images)) {
      _images..clear()..addAll(book.images);
      images = {};
      for (final entry in _images.asMap().entries) {
        if (!hidden.contains(entry.value)) (images[entry.value.page] ??= []).add(entry);
      }
    }
    if (affected.any((v) => v is BookTextAnnotation) || !listEquals(_text, book.textAnnotations)) {
      _text..clear()..addAll(book.textAnnotations);
      text = {};
      for (final entry in _text.asMap().entries) {
        if (!hidden.contains(entry.value)) (text[entry.value.page] ??= []).add(entry);
      }
    }
    final keys = <Object>[
      for (final h in book.highlights) ...[(h,h.color,h.quote), ...h.pdfBoxes],
    ];
    if (affected.any((v) => v is BookMarkup || v is BookHighlight) ||
        transient || !listEquals(_markups, book.markups) || !listEquals(_highlights, keys)) {
      _markups..clear()..addAll(book.markups);
      _highlights..clear()..addAll(keys);
      final next = <int,List<BookMarkup>>{};
      for (final m in render()) {
        (next[m.page] ??= []).add(m);
      }
      for (final page in next.keys) {
        if (listEquals(next[page],markups[page])) next[page] = markups[page]!;
      }
      markups = next;
    }
  }
}
