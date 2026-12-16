part of 'main.dart';

class _InkPainter extends CustomPainter {
  _InkPainter({required this.strokes, required this.page, this.active});
  final List<InkStroke> strokes;
  final int page;
  final InkStroke? active;
  @override
  void paint(Canvas canvas, Size size) {
    final visible = [...strokes.where((s) => s.page == page), ?active];
    for (final stroke in visible) {
      if (stroke.points.isEmpty) continue;
      final paint = Paint()
        ..color = Color(stroke.color)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke.width * (size.width / 400).clamp(.7, 1.5)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      if (stroke.points.length == 1) {
        canvas.drawCircle(
          Offset(
            stroke.points.first.dx * size.width,
            stroke.points.first.dy * size.height,
          ),
          paint.strokeWidth / 2,
          paint..style = PaintingStyle.fill,
        );
        continue;
      }
      final path = Path()
        ..moveTo(
          stroke.points.first.dx * size.width,
          stroke.points.first.dy * size.height,
        );
      for (final point in stroke.points.skip(1)) {
        path.lineTo(point.dx * size.width, point.dy * size.height);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _InkPainter oldDelegate) => true;
}

class _MarkupPainter extends CustomPainter {
  const _MarkupPainter({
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
  bool shouldRepaint(covariant _MarkupPainter oldDelegate) => true;
}

void _paintMarkup(Canvas canvas, Size size, BookMarkup markup) {
  final color = Color(markup.color).withValues(alpha: markup.opacity);
  final strokeWidth = (markup.width * size.width / 400)
      .clamp(1.0, 40.0)
      .toDouble();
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
      ? _simplifyMarkupPoints(markup.points, size)
      : markup.points;
  final points = sourcePoints
      .map((point) => Offset(point.dx * size.width, point.dy * size.height))
      .toList();
  if (markup.kind == 'eraser' || markup.kind == 'eraserSelect') {
    if (points.isEmpty) return;
    final radius = (strokeWidth / 2).clamp(7.0, 24.0).toDouble();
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

  final rotatesCallout = markup.kind == 'callout' && markup.rotation != 0;
  if (rotatesCallout) {
    canvas
      ..save()
      ..translate(first.dx, first.dy)
      ..rotate(markup.rotation)
      ..translate(-first.dx, -first.dy);
  }

  switch (markup.kind) {
    case 'ink':
    case 'signature':
      drawPath(points);
    case 'polyLine':
      drawPath(points);
    case 'lassoSelect':
      drawDashedPath(points);
    case 'highlighter':
      paint
        ..color = color.withValues(alpha: markup.opacity * .28)
        ..strokeWidth = strokeWidth.clamp(8.0, 40.0);
      drawPath(points);
    case 'line':
    case 'tape':
    case 'length':
      drawPath(points);
    case 'polyLength':
      drawPath(points);
    case 'arrow':
      drawPath([first, last]);
      final angle = math.atan2(last.dy - first.dy, last.dx - first.dx);
      const arrowLength = 14.0;
      final left = Offset(
        last.dx - arrowLength * math.cos(angle - math.pi / 6),
        last.dy - arrowLength * math.sin(angle - math.pi / 6),
      );
      final right = Offset(
        last.dx - arrowLength * math.cos(angle + math.pi / 6),
        last.dy - arrowLength * math.sin(angle + math.pi / 6),
      );
      drawPath([left, last, right]);
    case 'rectangle':
    case 'perimeter':
    case 'rectangleArea':
    case 'area':
    case 'volume':
      canvas.drawRect(rect, paint);
    case 'ellipse':
      canvas.drawOval(rect, paint);
    case 'polygon':
      drawPath(
        points.length == 2 ? _trianglePoints(first, last) : points,
      );
    case 'cloud':
      final width = rect.width;
      final height = rect.height;
      final path = Path()
        ..moveTo(rect.left + width * .22, rect.bottom)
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
      final text = markup.text;
      final isLink = markup.kind == 'hyperlink';
      final textPainter = TextPainter(
        text: TextSpan(
          text: text.isEmpty ? markup.kind : text,
          style: TextStyle(
            color: isLink ? Colors.blue.shade800 : const Color(0xff202020),
            fontSize: markup.fontSize,
            decoration: isLink ? TextDecoration.underline : null,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: (size.width - first.dx).clamp(30, 320));
      final box = Rect.fromLTWH(
        first.dx,
        first.dy,
        textPainter.width + 12,
        textPainter.height + 8,
      );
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
      textPainter.paint(canvas, Offset(first.dx + 6, first.dy + 4));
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
        ? '${_formattedMarkupMeasure(markup.kind, points)} pt'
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
  }
  if (rotatesCallout) canvas.restore();
}

String _formattedMarkupMeasure(String kind, List<Offset> points) {
  if (points.length < 2) return '0.0';
  final first = points.first;
  final last = points.last;
  if (kind == 'area' || kind == 'rectangleArea' || kind == 'volume') {
    return ((last.dx - first.dx).abs() * (last.dy - first.dy).abs())
        .toStringAsFixed(1);
  }
  if (kind == 'perimeter') {
    final width = (last.dx - first.dx).abs();
    final height = (last.dy - first.dy).abs();
    return (2 * (width + height)).toStringAsFixed(1);
  }
  if (kind == 'polyLength') {
    var length = 0.0;
    for (var index = 1; index < points.length; index++) {
      length += (points[index] - points[index - 1]).distance;
    }
    return length.toStringAsFixed(1);
  }
  return (last - first).distance.toStringAsFixed(1);
}

class _VirtualPageMarkupPainter extends CustomPainter {
  const _VirtualPageMarkupPainter({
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
  bool shouldRepaint(covariant _VirtualPageMarkupPainter oldDelegate) => true;
}

class _VirtualPageInkPainter extends CustomPainter {
  _VirtualPageInkPainter({
    required this.strokes,
    required this.firstPage,
    required this.pageHeight,
    required this.pageOffset,
    this.active,
  });

  final List<InkStroke> strokes;
  final InkStroke? active;
  final int firstPage;
  final double pageHeight;
  final double pageOffset;

  @override
  void paint(Canvas canvas, Size size) {
    final visible = [
      ...strokes.where(
        (stroke) =>
            stroke.page >= firstPage - 1 && stroke.page <= firstPage + 2,
      ),
      ?active,
    ];
    for (final stroke in visible) {
      if (stroke.points.isEmpty) continue;
      final yOffset = (stroke.page - firstPage) * pageHeight - pageOffset;
      final paint = Paint()
        ..color = Color(stroke.color)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke.width * (size.width / 400).clamp(.7, 1.5)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      Offset pointPosition(Offset point) =>
          Offset(point.dx * size.width, yOffset + point.dy * pageHeight);
      if (stroke.points.length == 1) {
        canvas.drawCircle(
          pointPosition(stroke.points.first),
          paint.strokeWidth / 2,
          paint..style = PaintingStyle.fill,
        );
      } else {
        final path = Path()
          ..moveTo(
            pointPosition(stroke.points.first).dx,
            pointPosition(stroke.points.first).dy,
          );
        for (final point in stroke.points.skip(1)) {
          final position = pointPosition(point);
          path.lineTo(position.dx, position.dy);
        }
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _VirtualPageInkPainter oldDelegate) => true;
}
