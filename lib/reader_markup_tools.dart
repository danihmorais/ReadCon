// ignore_for_file: curly_braces_in_flow_control_structures

part of 'main.dart';

bool _pathsAreNear(List<Offset> first, List<Offset> second, double tolerance) {
  if (first.isEmpty || second.isEmpty) return false;

  bool pointNearPath(Offset point, List<Offset> path) {
    if (path.length == 1) return (point - path.first).distance <= tolerance;
    for (var index = 1; index < path.length; index++) {
      final start = path[index - 1];
      final segment = path[index] - start;
      final lengthSquared = segment.dx * segment.dx + segment.dy * segment.dy;
      final projection = lengthSquared == 0
          ? 0.0
          : (((point.dx - start.dx) * segment.dx +
                        (point.dy - start.dy) * segment.dy) /
                    lengthSquared)
                .clamp(0.0, 1.0)
                .toDouble();
      final nearest = start + segment * projection;
      if ((point - nearest).distance <= tolerance) return true;
    }
    return false;
  }

  double cross(Offset a, Offset b) => a.dx * b.dy - a.dy * b.dx;
  bool segmentsCross(Offset a, Offset b, Offset c, Offset d) {
    final ab = b - a;
    final cd = d - c;
    final firstSide = cross(ab, c - a);
    final secondSide = cross(ab, d - a);
    final thirdSide = cross(cd, a - c);
    final fourthSide = cross(cd, b - c);
    return (firstSide < 0 && secondSide > 0 ||
            firstSide > 0 && secondSide < 0) &&
        (thirdSide < 0 && fourthSide > 0 || thirdSide > 0 && fourthSide < 0);
  }

  for (var i = 1; i < first.length; i++) {
    for (var j = 1; j < second.length; j++) {
      if (segmentsCross(first[i - 1], first[i], second[j - 1], second[j])) {
        return true;
      }
    }
  }
  return first.any((point) => pointNearPath(point, second)) ||
      second.any((point) => pointNearPath(point, first));
}

List<Offset> _simplifyMarkupPoints(List<Offset> points, Size size) {
  if (points.length < 3 || size.width <= 0 || size.height <= 0) return points;
  final pixelPoints = points
      .map((point) => Offset(point.dx * size.width, point.dy * size.height))
      .toList();
  final keep = List<bool>.filled(pixelPoints.length, false)
    ..[0] = true
    ..[pixelPoints.length - 1] = true;
  final segments = <(int, int)>[(0, pixelPoints.length - 1)];
  while (segments.isNotEmpty) {
    final (start, end) = segments.removeLast();
    final first = pixelPoints[start];
    final last = pixelPoints[end];
    final direction = last - first;
    final lengthSquared = direction.distanceSquared;
    var farthestDistance = 0.0;
    var farthestIndex = -1;
    for (var index = start + 1; index < end; index++) {
      final point = pixelPoints[index];
      final distanceAlong = lengthSquared == 0
          ? 0.0
          : (((point - first).dx * direction.dx +
                        (point - first).dy * direction.dy) /
                    lengthSquared)
                .clamp(0.0, 1.0)
                .toDouble();
      final distance = (point - (first + direction * distanceAlong)).distance;
      if (distance > farthestDistance) {
        farthestDistance = distance;
        farthestIndex = index;
      }
    }
    if (farthestIndex >= 0 && farthestDistance > 6) {
      keep[farthestIndex] = true;
      segments
        ..add((start, farthestIndex))
        ..add((farthestIndex, end));
    }
  }
  return [
    for (var index = 0; index < points.length; index++)
      if (keep[index]) points[index],
  ];
}

List<Offset> _trianglePoints(Offset first, Offset last) {
  final bounds = Rect.fromPoints(first, last);
  return [
    Offset(bounds.center.dx, bounds.top),
    Offset(bounds.right, bounds.bottom),
    Offset(bounds.left, bounds.bottom),
    Offset(bounds.center.dx, bounds.top),
  ];
}

String? normalizeReaderLink(String raw) {
  final value = raw.trim();
  if (value.isEmpty || RegExp(r'\s|\\').hasMatch(value)) return null;
  final uri = Uri.tryParse(value.contains('://') ? value : 'https://$value');
  if (uri == null ||
      !{'http', 'https'}.contains(uri.scheme) ||
      uri.userInfo.isNotEmpty ||
      uri.host.isEmpty ||
      uri.host.contains('%') ||
      uri.host.startsWith('.') ||
      uri.host.endsWith('.') ||
      uri.host.contains('..'))
    return null;
  return uri.toString();
}

Future<({String text, String unit, bool all})?> _readerInput(
  BuildContext context,
  String title, {
  String initial = '',
  bool allowEmpty = false,
  bool multiline = false,
  bool autofocus = true,
  bool link = false,
  bool numeric = false,
  bool calibration = false,
  String unit = '',
  String? hint,
}) {
  final strings = AppLocalizations.of(context)!;
  var raw = initial, all = false;
  String? error;
  return showDialog<({String text, String unit, bool all})>(
    context: context,
    barrierDismissible: false,
    builder: (dialog) => StatefulBuilder(
      builder: (dialog, refresh) {
        void submit() {
          var value = raw.trim();
          if (!allowEmpty && value.isEmpty) return;
          if (link) {
            final address = normalizeReaderLink(value);
            if (address == null) {
              refresh(() => error = strings.invalidHttpAddress);
              return;
            }
            value = address;
          }
          if (numeric) {
            value = value.replaceAll(',', '.');
            final n = double.tryParse(value);
            if (n == null || !n.isFinite || n <= 0) {
              refresh(
                () => error = calibration
                    ? strings.positiveDistanceRequired
                    : strings.positiveDepthRequired,
              );
              return;
            }
          }
          Navigator.pop(dialog, (text: value, unit: unit.trim(), all: all));
        }

        return AlertDialog(
          scrollable: true,
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: initial,
                autofocus: autofocus,
                minLines: multiline ? 2 : 1,
                maxLines: multiline ? 5 : 1,
                keyboardType: numeric
                    ? const TextInputType.numberWithOptions(decimal: true)
                    : link
                    ? TextInputType.url
                    : null,
                decoration: InputDecoration(
                  errorText: error,
                  errorMaxLines: 3,
                  hintText: hint ?? (link ? 'https://…' : strings.enterContent),
                ),
                onChanged: (v) => refresh(() {
                  raw = v;
                  error = null;
                }),
                onFieldSubmitted: multiline ? null : (_) => submit(),
              ),
              if (calibration) ...[
                TextFormField(
                  initialValue: unit,
                  maxLength: 12,
                  decoration: InputDecoration(
                    labelText: strings.unitName,
                    hintText: 'cm, m, mm',
                  ),
                  onChanged: (v) => unit = v,
                  onFieldSubmitted: (_) => submit(),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(strings.scaleAll),
                  value: all,
                  onChanged: (v) => refresh(() => all = v ?? false),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: Text(strings.cancel),
            ),
            FilledButton(
              onPressed: !allowEmpty && raw.trim().isEmpty ? null : submit,
              child: Text(
                numeric
                    ? (calibration
                          ? strings.calibrate
                          : strings.calculateButton)
                    : strings.saveButton,
              ),
            ),
          ],
        );
      },
    ),
  );
}

extension _ReaderMarkupTools on _ReaderPageState {
  Future<void> _finishMarkupGesture(
    ReaderTool tool,
    List<Offset> points,
    int? pageNumber,
    Size pageArea,
  ) async {
    if (points.isEmpty || !mounted) return;
    final page =
        pageNumber ?? _markupPageNumber(MediaQuery.sizeOf(context), null);
    if (tool == ReaderTool.eraser ||
        tool == ReaderTool.eraserSelect ||
        tool == ReaderTool.select ||
        tool == ReaderTool.lassoSelect) {
      await _selectOrEraseMarkup(tool, page, points, pageArea);
      return;
    }

    if ({
      ReaderTool.note,
      ReaderTool.callout,
      ReaderTool.pin,
      ReaderTool.hyperlink,
      ReaderTool.stamp,
    }.contains(tool)) {
      final strings = AppLocalizations.of(context)!;
      final link = tool == ReaderTool.hyperlink;
      final input = await _readerInput(
        context,
        link ? strings.hyperlinkAddress : tool.localizedLabel(strings),
        link: link,
        autofocus: tool != ReaderTool.callout,
        multiline: tool == ReaderTool.note || tool == ReaderTool.callout,
      );
      if (input == null || !mounted) return;
      final textValue = input.text;
      await _saveMarkup(
        BookMarkup(
          page: page,
          kind: tool.name,
          points: [points.last],
          color: _markupColorFor(tool),
          width: _markupWidthFor(tool),
          text: textValue,
        ),
      );
      return;
    }

    if (tool == ReaderTool.laserPointer) return;
    if ((tool == ReaderTool.calibration || isTransientMeasurementTool(tool)) &&
        widget.book.ext != 'pdf') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.pdfMeasureOnly)),
      );
      return;
    }
    if (tool == ReaderTool.calibration) {
      await _calibrateMarkup(page, points, pageArea);
      return;
    }

    final kind = tool == ReaderTool.highlighter ? 'highlighter' : tool.name;
    final color = _markupColorFor(tool);
    if (tool == ReaderTool.polyLine) {
      points = _simplifyMarkupPoints(points, pageArea);
    }
    if (tool == ReaderTool.polygon && points.length == 2) {
      points = _trianglePoints(points.first, points.last);
    }
    String measurementLabel;
    if (isTransientMeasurementTool(tool)) {
      var measurement = _markupMeasurement(tool, points, page, pageArea);
      final calibrated = widget.book.calibrationScales.containsKey(page);
      final strings = AppLocalizations.of(context)!;
      final unit = calibrated
          ? (widget.book.calibrationUnits[page] ?? strings.customUnit)
          : strings.pointsUnit;
      if (tool == ReaderTool.volume) {
        final depth = await _askMeasurementDepth(unit);
        if (depth == null || !mounted) return;
        measurement *= depth;
        measurementLabel = '${measurement.toStringAsFixed(1)} $unit³';
      } else if (tool == ReaderTool.area || tool == ReaderTool.rectangleArea) {
        measurementLabel = '${measurement.toStringAsFixed(1)} $unit²';
      } else {
        measurementLabel = '${measurement.toStringAsFixed(1)} $unit';
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${tool.localizedLabel(AppLocalizations.of(context)!)}: $measurementLabel',
          ),
        ),
      );
      return;
    }
    if (tool == ReaderTool.redaction) {
      if (widget.book.ext != 'pdf') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.redactionPdfOnly),
          ),
        );
        return;
      }
      if (points.length < 2) return;
      final rawBounds = Rect.fromPoints(points.first, points.last);
      final normalizedBounds = Rect.fromLTRB(
        rawBounds.left.clamp(0.0, 1.0).toDouble(),
        rawBounds.top.clamp(0.0, 1.0).toDouble(),
        rawBounds.right.clamp(0.0, 1.0).toDouble(),
        rawBounds.bottom.clamp(0.0, 1.0).toDouble(),
      );
      if (normalizedBounds.width < .002 || normalizedBounds.height < .002) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.redactionRegionTooSmall,
            ),
          ),
        );
        return;
      }
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(AppLocalizations.of(context)!.redactPermanently),
          content: Text(AppLocalizations.of(context)!.redactionWarning),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(AppLocalizations.of(context)!.redactAndExportCopy),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      await _applySecureRedactionCopy(page, normalizedBounds);
      return;
    }
    await _saveMarkup(
      BookMarkup(
        page: page,
        kind: kind,
        points: points,
        color: color,
        width: _markupWidthFor(tool),
      ),
    );
  }

  double _markupMeasurement(
    ReaderTool tool,
    List<Offset> points,
    int page,
    Size pageArea, {
    bool applyCalibration = true,
  }) {
    double distance(Offset a, Offset b) => (b - a).distance;
    if (points.length < 2) return 0;
    final size = _markupPageSize(page, pageArea);
    final scale = applyCalibration ? widget.book.calibrationScales[page] ?? 1 : 1;
    final pagePoints = points
        .map(
          (point) => Offset(
            point.dx * size.width * scale,
            point.dy * size.height * scale,
          ),
        )
        .toList();
    if (tool == ReaderTool.area) return polygonArea(pagePoints);
    if (tool == ReaderTool.rectangleArea || tool == ReaderTool.volume) {
      final first = pagePoints.first;
      final last = pagePoints.last;
      return (last.dx - first.dx).abs() * (last.dy - first.dy).abs();
    }
    if (tool == ReaderTool.perimeter && points.length >= 2) {
      final vertices = [
        pagePoints.first,
        Offset(pagePoints.last.dx, pagePoints.first.dy),
        pagePoints.last,
        Offset(pagePoints.first.dx, pagePoints.last.dy),
        pagePoints.first,
      ];
      var perimeter = 0.0;
      for (var index = 1; index < vertices.length; index++) {
        perimeter += distance(vertices[index - 1], vertices[index]);
      }
      return perimeter;
    }
    var length = 0.0;
    for (var index = 1; index < pagePoints.length; index++) {
      length += distance(pagePoints[index - 1], pagePoints[index]);
    }
    return length;
  }

  Size _markupPageSize(int page, Size fallback) {
    if (widget.book.ext == 'pdf' &&
        page >= 1 &&
        page <= pdfController.pages.length) {
      final pdfPage = pdfController.pages[page - 1];
      return Size(pdfPage.width, pdfPage.height);
    }
    return fallback;
  }

  Future<void> _calibrateMarkup(
    int page,
    List<Offset> points,
    Size pageArea,
  ) async {
    final distance = _markupMeasurement(
      ReaderTool.length,
      points,
      page,
      pageArea,
      applyCalibration: false,
    );
    if (!distance.isFinite || distance <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.drawLineToCalibrate),
        ),
      );
      return;
    }
    final strings = AppLocalizations.of(context)!;
    final result = await _readerInput(
      context,
      strings.calibratePageScale,
      numeric: true,
      calibration: true,
      unit: widget.book.calibrationUnits[page] ?? '',
      hint: strings.realDistance,
    );
    if (result == null || !mounted) return;
    final pages = result.all
        ? List.generate(pdfController.pages.length, (i) => i + 1)
        : [page];
    await _setScale(pages, double.parse(result.text) / distance, result.unit);
  }

  Future<void> _setScale(List<int> pages, double? scale, String unit) async {
    final b = widget.book,
        scales = Map.of(b.calibrationScales),
        units = Map.of(b.calibrationUnits);
    for (final p in pages) {
      if (scale == null) {
        b.calibrationScales.remove(p);
      } else {
        b.calibrationScales[p] = scale;
      }
      if (unit.isEmpty) {
        b.calibrationUnits.remove(p);
      } else {
        b.calibrationUnits[p] = unit;
      }
    }
    try {
      await widget.onSave();
    } catch (error) {
      b.calibrationScales
        ..clear()
        ..addAll(scales);
      b.calibrationUnits
        ..clear()
        ..addAll(units);
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.calibrationSaveError(error),
            ),
          ),
        );
    }
    if (mounted) _setReaderState(() {});
  }

  Future<double?> _askMeasurementDepth(String unit) async {
    final strings = AppLocalizations.of(context)!;
    final input = await _readerInput(
      context,
      strings.volumeDepthTitle,
      numeric: true,
      hint: '${strings.measurementDepthUnits} ($unit)',
    );
    return input == null ? null : double.parse(input.text);
  }

  Size _measureText(String text, double font, double width) {
    final direction = Directionality.of(context);
    if (_textMetrics.length >= 512) _textMetrics.clear();
    return _textMetrics.putIfAbsent((text, font, width, direction), () {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(fontSize: font),
        ),
        textDirection: direction,
      );
      try {
        return (painter..layout(maxWidth: width)).size;
      } finally {
        painter.dispose();
      }
    });
  }

  void _previewEraser(Size pageArea) {
    if (_activeMarkupPointerTool != ReaderTool.eraser &&
        _activeMarkupPointerTool != ReaderTool.eraserSelect) return;
    final points = activeMarkupPoints!;
    final page = activeMarkupPage!;
    final normalized = points.length > 1
        ? [points[points.length - 2], points.last]
        : points;
    Offset pixel(Offset p) =>
        Offset(p.dx * pageArea.width, p.dy * pageArea.height);
    final selectionPoints = normalized.map(pixel).toList();
    final tolerance = _eraserRadius;
    final pageSize = _markupPageSize(page, pageArea);
    bool touchesRect(Rect rect) {
      if (rect.isEmpty) return false;
      rect = Rect.fromPoints(pixel(rect.topLeft), pixel(rect.bottomRight));
      final expanded = rect.inflate(tolerance);
      final perimeter = [
        rect.topLeft,
        rect.topRight,
        rect.bottomRight,
        rect.bottomLeft,
        rect.topLeft,
      ];
      return selectionPoints.any(expanded.contains) ||
          _pathsAreNear(selectionPoints, perimeter, tolerance);
    }

    Rect rotatedRect(Rect rect, double rotation) {
      if (rotation == 0) return rect;
      final center = rect.center;
      final cosine = math.cos(rotation);
      final sine = math.sin(rotation);
      final corners =
          [rect.topLeft, rect.topRight, rect.bottomRight, rect.bottomLeft].map((
            corner,
          ) {
            final delta = corner - center;
            return center +
                Offset(
                  delta.dx * cosine - delta.dy * sine,
                  delta.dx * sine + delta.dy * cosine,
                );
          }).toList();
      double minimum(Iterable<double> values) =>
          values.reduce((first, second) => first < second ? first : second);
      double maximum(Iterable<double> values) =>
          values.reduce((first, second) => first > second ? first : second);
      return Rect.fromLTRB(
        minimum(corners.map((corner) => corner.dx)),
        minimum(corners.map((corner) => corner.dy)),
        maximum(corners.map((corner) => corner.dx)),
        maximum(corners.map((corner) => corner.dy)),
      );
    }

    for (var index = widget.book.inkStrokes.length - 1; index >= 0; index--) {
      final stroke = widget.book.inkStrokes[index];
      if (stroke.page == page &&
          _pathsAreNear(
            selectionPoints,
            stroke.points.map(pixel).toList(),
            tolerance + stroke.width * inkScale(pageArea.width) / 2,
          )) {
        _eraserHits.add(stroke);
      }
    }
    for (var index = widget.book.markups.length - 1; index >= 0; index--) {
      final markup = widget.book.markups[index];
      if (markup.page != page) continue;
      var bounds = markup.bounds;
      if ({
            ReaderTool.callout.name,
            ReaderTool.note.name,
          }.contains(markup.kind) &&
          markup.points.isNotEmpty &&
          pageArea.width > 0 &&
          pageArea.height > 0) {
        final anchor = markup.points.first;
        final maxWidth = (pageArea.width * (1 - anchor.dx))
            .clamp(1.0, 320.0)
            .toDouble();
        final textPainter = _measureText(
          markup.text,
          markup.fontSize,
          maxWidth,
        );
        bounds = rotatedRect(
          Rect.fromLTWH(
            anchor.dx,
            anchor.dy,
            (textPainter.width + 12) / pageArea.width,
            (textPainter.height + 8) / pageArea.height,
          ),
          markup.rotation,
        );
      }
      final crossesBounds =
          !{
            'line',
            'polyLine',
            'ink',
            'highlighter',
            'signature',
          }.contains(markup.kind) &&
          bounds != null &&
          touchesRect(bounds);
      if (crossesBounds ||
          _pathsAreNear(
            selectionPoints,
            markup.points.map(pixel).toList(),
            tolerance +
                (markup.kind == "highlighter"
                        ? markup.width
                        : markup.width * inkScale(pageArea.width)) /
                    2,
          )) {
        _eraserHits.add(markup);
      }
    }

    if (pageSize.width > 0 && pageSize.height > 0) {
      for (var index = widget.book.images.length - 1; index >= 0; index--) {
        final image = widget.book.images[index];
        if (image.page != page) continue;
        final center = Offset(
          image.x + image.width / 2,
          pageSize.height - image.y - image.height / 2,
        );
        final imageRect = rotatedRect(
          Rect.fromCenter(
            center: center,
            width: image.width,
            height: image.height,
          ),
          image.rotation,
        );
        final imageBounds = Rect.fromLTRB(
          imageRect.left / pageSize.width,
          imageRect.top / pageSize.height,
          imageRect.right / pageSize.width,
          imageRect.bottom / pageSize.height,
        );
        if (touchesRect(imageBounds)) _eraserHits.add(image);
      }
    }

    for (
      var index = widget.book.textAnnotations.length - 1;
      index >= 0;
      index--
    ) {
      final annotation = widget.book.textAnnotations[index];
      if (annotation.page != page ||
          annotation.pageWidth <= 0 ||
          annotation.pageHeight <= 0 ||
          annotation.width <= 0) {
        continue;
      }
      final textPainter = _measureText(
        annotation.text,
        annotation.fontSize,
        annotation.width,
      );
      final bounds = rotatedRect(
        Rect.fromLTWH(
          annotation.x,
          annotation.y,
          textPainter.width + 12,
          textPainter.height + 8,
        ),
        annotation.rotation,
      );
      final normalizedBounds = Rect.fromLTRB(
        bounds.left / annotation.pageWidth,
        bounds.top / annotation.pageHeight,
        bounds.right / annotation.pageWidth,
        bounds.bottom / annotation.pageHeight,
      );
      if (touchesRect(normalizedBounds)) {
        _eraserHits.add(annotation);
      }
    }

    for (var index = widget.book.highlights.length - 1; index >= 0; index--) {
      final highlight = widget.book.highlights[index];
      if (highlight.pdfBoxes.any((box) {
        if (box.page != page || box.pageWidth <= 0 || box.pageHeight <= 0) {
          return false;
        }
        return touchesRect(
          Rect.fromLTRB(
            box.left / box.pageWidth,
            (box.pageHeight - box.top) / box.pageHeight,
            box.right / box.pageWidth,
            (box.pageHeight - box.bottom) / box.pageHeight,
          ),
        );
      })) {
        _eraserHits.add(highlight);
      }
    }
  }

  Future<void> _selectOrEraseMarkup(
    ReaderTool tool,
    int page,
    List<Offset> selectionPoints,
    Size pageArea,
  ) async {
    final point = selectionPoints.last;
    if (tool == ReaderTool.eraser || tool == ReaderTool.eraserSelect) {
      List<(int, T)> hits<T>(List<T> items) => [
        for (var i = items.length - 1; i >= 0; i--)
          if (_eraserHits.contains(items[i])) (i, items[i]),
      ];

      final removedStrokes = hits(widget.book.inkStrokes);
      final removedMarkups = hits(widget.book.markups);
      final removedImages = hits(widget.book.images);
      final removedTextAnnotations = hits(widget.book.textAnnotations);
      final removedHighlights = hits(widget.book.highlights);
      _eraserHits.clear();
      if (removedStrokes.isEmpty &&
          removedMarkups.isEmpty &&
          removedImages.isEmpty &&
          removedTextAnnotations.isEmpty &&
          removedHighlights.isEmpty) {
        return;
      }
      for (final (index, _) in removedStrokes) {
        widget.book.inkStrokes.removeAt(index);
      }
      for (final (index, _) in removedMarkups) {
        widget.book.markups.removeAt(index);
      }
      for (final (index, _) in removedImages) {
        widget.book.images.removeAt(index);
      }
      for (final (index, _) in removedTextAnnotations) {
        widget.book.textAnnotations.removeAt(index);
      }
      for (final (index, _) in removedHighlights) {
        widget.book.highlights.removeAt(index);
      }
      try {
        await _persistReaderChanges();
        if (mounted) _setReaderState(() => selectedMarkupIndex = null);
      } catch (error) {
        for (final (index, stroke) in removedStrokes.reversed) {
          widget.book.inkStrokes.insert(index, stroke);
        }
        for (final (index, markup) in removedMarkups.reversed) {
          widget.book.markups.insert(index, markup);
        }
        for (final (index, image) in removedImages.reversed) {
          widget.book.images.insert(index, image);
        }
        for (final (index, annotation) in removedTextAnnotations.reversed) {
          widget.book.textAnnotations.insert(index, annotation);
        }
        for (final (index, highlight) in removedHighlights.reversed) {
          widget.book.highlights.insert(index, highlight);
        }
        if (mounted) {
          _setReaderState(() {});
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context)!.saveMarkupError(error),
              ),
            ),
          );
        }
      }
      return;
    }
    final selectionLeft = selectionPoints
        .map((value) => value.dx)
        .reduce((a, b) => a < b ? a : b);
    final selectionRight = selectionPoints
        .map((value) => value.dx)
        .reduce((a, b) => a > b ? a : b);
    final selectionTop = selectionPoints
        .map((value) => value.dy)
        .reduce((a, b) => a < b ? a : b);
    final selectionBottom = selectionPoints
        .map((value) => value.dy)
        .reduce((a, b) => a > b ? a : b);
    final operations = PdfMarkupOperations(widget.book.markups);
    final selected = tool == ReaderTool.lassoSelect
        ? operations
              .intersecting(
                page,
                Rect.fromLTRB(
                  selectionLeft,
                  selectionTop,
                  selectionRight,
                  selectionBottom,
                ),
              )
              .lastOrNull
        : operations.atPoint(page, point, tolerance: .04);
    final matchIndex = selected == null
        ? -1
        : widget.book.markups.indexWhere((markup) => markup.id == selected.id);
    final match = matchIndex < 0 ? null : widget.book.markups[matchIndex];
    if (match == null) return;
    if (tool.isMarkupSelection) {
      _setReaderState(() => selectedMarkupIndex = matchIndex);
      final selectedKind =
          ReaderTool.values
              .where((readerTool) => readerTool.name == match.kind)
              .firstOrNull
              ?.localizedLabel(AppLocalizations.of(context)!) ??
          match.kind;
      if (match.kind == ReaderTool.hyperlink.name) {
        final uri = Uri.tryParse(match.text);
        if (uri != null &&
            {'https', 'http'}.contains(uri.scheme) &&
            uri.host.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context)!.hyperlinkPrefix(match.text),
              ),
              action: SnackBarAction(
                label: AppLocalizations.of(context)!.openButton,
                onPressed: () => unawaited(_openMarkupHyperlink(uri)),
              ),
            ),
          );
          return;
        }
      }
      if (mounted) {
        final editableText = {
          ReaderTool.callout.name,
          ReaderTool.note.name,
        }.contains(match.kind);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.selectedMarkup(selectedKind),
            ),
            action: SnackBarAction(
              label: editableText
                  ? AppLocalizations.of(context)!.markupProperties
                  : AppLocalizations.of(context)!.deleteButton,
              onPressed: editableText
                  ? () => unawaited(_editMarkup(match))
                  : () => _removeMarkup(matchIndex),
            ),
          ),
        );
      }
      return;
    }
    await _removeMarkup(matchIndex);
  }

  Future<void> _openMarkupHyperlink(Uri uri) async {
    try {
      final opened = await openLibraryLink(uri);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.openHyperlinkError),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.openHyperlinkErrorDetails(error),
            ),
          ),
        );
      }
    }
  }

  Future<void> _removeMarkup(int index) async {
    if (index < 0 || index >= widget.book.markups.length) return;
    final operations = PdfMarkupOperations(widget.book.markups);
    final removed = widget.book.markups[index];
    operations.removeAnnotation(removed.id);
    try {
      await _persistReaderChanges();
      if (mounted) _setReaderState(() => selectedMarkupIndex = null);
    } catch (error) {
      operations.addAnnotation(removed, index: index);
      if (mounted) {
        _setReaderState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.removeMarkupError(error),
            ),
          ),
        );
      }
    }
  }

  Future<void> _saveMarkup(BookMarkup markup) async {
    final operations = PdfMarkupOperations(widget.book.markups);
    operations.addAnnotation(markup);
    try {
      await _persistReaderChanges();
      if (mounted) _setReaderState(() {});
    } catch (error) {
      operations.removeAnnotation(markup.id);
      if (mounted) {
        _setReaderState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.saveMarkupError(error)),
          ),
        );
      }
    }
  }

  Future<void> _editMarkup(BookMarkup markup) async {
    var contents = markup.text;
    String? inputError;
    var author = markup.author;
    var reply = '';
    var strokeColor = markup.color;
    var opacity = markup.opacity;
    var fontSize = markup.fontSize
        .clamp(kMinAnnotationFont, kMaxAnnotationFont)
        .toDouble();
    var rotation = markup.rotation;
    void updatePreview() {
      final index = widget.book.markups.indexWhere(
        (item) => item.id == markup.id,
      );
      if (index < 0) return;
      widget.book.markups[index] = widget.book.markups[index].copyWith(
        text: contents,
        author: author,
        color: strokeColor,
        opacity: opacity,
        fontSize: fontSize,
        rotation: rotation,
      );
      if (mounted) _setReaderState(() {});
    }

    final accepted = await showDialog<bool>(
      barrierDismissible: false,
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(AppLocalizations.of(context)!.markupProperties),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  initialValue: markup.text,
                  maxLines: 3,
                  onChanged: (value) {
                    contents = value;
                    setDialogState(() => inputError = null);
                    updatePreview();
                  },
                  decoration: InputDecoration(
                    errorText: inputError,
                    labelText: AppLocalizations.of(context)!.contentLabel,
                  ),
                ),
                if (markup.kind == ReaderTool.callout.name) ...[
                  const SizedBox(height: 12),
                  Text(
                    '${AppLocalizations.of(context)!.fontSize}: '
                    '${fontSize.round()}',
                  ),
                  Slider(
                    value: fontSize,
                    min: kMinAnnotationFont,
                    max: kMaxAnnotationFont,
                    divisions: 136,
                    onChanged: (value) {
                      setDialogState(() => fontSize = value);
                      updatePreview();
                    },
                  ),
                  Text(
                    '${AppLocalizations.of(context)!.rotation}: '
                    '${(rotation * 180 / math.pi).round()}°',
                  ),
                  Slider(
                    value: rotation.clamp(-math.pi, math.pi).toDouble(),
                    min: -math.pi,
                    max: math.pi,
                    divisions: 72,
                    onChanged: (value) {
                      setDialogState(() => rotation = value);
                      updatePreview();
                    },
                  ),
                ],
                TextFormField(
                  initialValue: markup.author,
                  onChanged: (value) {
                    author = value;
                    updatePreview();
                  },
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context)!.authorLabel,
                  ),
                ),
                const SizedBox(height: 12),
                Text(AppLocalizations.of(context)!.colorLabel),
                Wrap(
                  spacing: 8,
                  children:
                      [
                            0xff185d9b,
                            0xffc62828,
                            0xff2e7d32,
                            0xff6a1b9a,
                            0xff202020,
                          ]
                          .map(
                            (color) => IconButton(
                              tooltip: AppLocalizations.of(context)!
                                  .selectColorTooltip,
                              onPressed: () {
                                setDialogState(() => strokeColor = color);
                                updatePreview();
                              },
                              icon: Icon(
                                strokeColor == color
                                    ? Icons.check_circle
                                    : Icons.circle,
                                color: Color(color),
                              ),
                            ),
                          )
                          .toList(),
                ),
                Text(AppLocalizations.of(context)!.opacityLabel),
                Slider(
                  value: opacity,
                  onChanged: (value) {
                    setDialogState(() => opacity = value);
                    updatePreview();
                  },
                ),
                TextFormField(
                  maxLines: 2,
                  onChanged: (value) => reply = value,
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context)!
                        .optionalAnswerLabel,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            FilledButton(
              onPressed: () {
                if (markup.kind == 'hyperlink') {
                  final url = normalizeReaderLink(contents);
                  if (url == null) {
                    setDialogState(
                      () =>
                          inputError = AppLocalizations.of(context)!
                              .invalidHttpAddress,
                    );
                    return;
                  }
                  contents = url;
                }
                if ({'note', 'callout', 'stamp', 'pin'}.contains(markup.kind) &&
                    contents.trim().isEmpty) {
                  setDialogState(
                    () =>
                        inputError = AppLocalizations.of(context)!.enterContent,
                  );
                  return;
                }
                Navigator.pop(dialogContext, true);
              },
              child: Text(AppLocalizations.of(context)!.saveButton),
            ),
          ],
        ),
      ),
    );
    contents = contents.trim();
    author = author.trim();
    reply = reply.trim();
    if (!mounted) return;
    final index = widget.book.markups.indexWhere(
      (item) => item.id == markup.id,
    );
    if (index < 0) return;
    if (accepted != true) {
      widget.book.markups[index] = markup;
      _setReaderState(() {});
      return;
    }
    final previous = markup;
    final operations = PdfMarkupOperations(widget.book.markups);
    operations.setContents(markup.id, contents);
    operations.setAuthor(markup.id, author);
    operations.setAppearance(
      markup.id,
      PdfMarkupAppearance(
        strokeColor: strokeColor,
        fillColor: markup.fillColor,
        strokeWidth: markup.width,
        opacity: opacity,
        fontSize: fontSize,
        rotation: rotation,
      ),
    );
    if (reply.isNotEmpty) {
      operations.addReply(markup.id, author: author, contents: reply);
    }
    try {
      await _persistReaderChanges();
      if (mounted) _setReaderState(() {});
    } catch (error) {
      widget.book.markups[index] = previous;
      if (mounted) {
        _setReaderState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.saveMarkupPropertiesError(error),
            ),
          ),
        );
      }
    }
  }

  Future<void> _persistReaderChanges() async {
    if (widget.book.ext == 'pdf') {
      await _rebuildPdf();
    } else {
      await widget.onSave();
    }
  }

  Future<void> _applySecureRedactionCopy(
    int page,
    Rect normalizedBounds,
  ) async {
    final pageNumber = page.clamp(1, pdfController.pages.length).toInt();
    final pageSize = pdfController.pages[pageNumber - 1];
    final region = pdfRectFromNormalizedBounds(
      normalizedBounds,
      pageWidth: pageSize.width,
      pageHeight: pageSize.height,
    );
    try {
      final result = await const PdfSecureRedactor().apply(
        source: await DocumentStorage.readAll(
          widget.book.pdfOutputStorageId ?? widget.book.storageId,
        ),
        page: pageNumber - 1,
        regions: [region],
      );
      final baseName = widget.book.name
          .replaceFirst(RegExp(r'\.pdf$', caseSensitive: false), '')
          .replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
      final fileName =
          '${baseName.isEmpty ? 'document' : baseName}-redigido-${DateTime.now().millisecondsSinceEpoch}.pdf';
      final saved = await FilePicker.saveFile(
        fileName: fileName,
        mimeType: 'application/pdf',
        bytes: result.bytes,
      );
      if (!mounted) return;
      if (saved == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.redactionExportCanceled,
            ),
          ),
        );
        return;
      }
      final removed =
          result.report.glyphsRemoved +
          result.report.imagesModified +
          result.report.imagesRemoved +
          result.report.pathsPruned;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.redactedCopySaved(removed),
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.applySecureRedactionError(error),
            ),
          ),
        );
      }
    }
  }

  void _deactivateMarkupTool() {
    _setReaderState(() {
      activeTool = null;
      _activeMarkupPointerId = null;
      _activeMarkupPointerTool = null;
      _eraserHits.clear();
      activeMarkupPoints = null;
      activeMarkupPage = null;
      selectedMarkupIndex = null;
    });
  }

  Future<void> _addTextMarkup(
    ReaderTool tool, {
    String? quote,
    List<PdfHighlightBox>? boxes,
  }) async {
    final selectedQuote = quote ?? selectedText;
    final selectedBoxes = boxes ?? selectedPdfBoxes;
    if (!mounted ||
        !isTextMarkupTool(tool) ||
        selectedQuote.trim().isEmpty ||
        selectedBoxes.isEmpty) {
      return;
    }
    final added = <BookMarkup>[];
    for (final box in unmarkedPdfBoxes(
      widget.book.markups,
      selectedBoxes,
      tool.name,
      selectedQuote,
    )) {
      if (box.page < 1 || box.page > pdfController.pages.length) continue;
      final quad = box.normalizedQuad;
      added.add(
        BookMarkup(
          page: box.page,
          kind: tool.name,
          points: [quad.points.first, quad.points[2]],
          color: widget.preferences.readerMarkupColor,
          width: widget.preferences.readerMarkupWidth,
          text: selectedQuote,
          quads: [quad],
        ),
      );
    }
    if (added.isEmpty) return;
    final operations = PdfMarkupOperations(widget.book.markups);
    for (final item in added) {
      operations.addAnnotation(item);
    }
    try {
      _pdfSelectionRequestId++;
      _setReaderState(_clearTextSelection);
      await pdfController.textSelectionDelegate.clearTextSelection();
      await _persistReaderChanges();
      if (mounted) _setReaderState(() {});
    } catch (error) {
      widget.book.markups.removeWhere(added.contains);
      if (mounted) {
        _setReaderState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.applyMarkupError(error),
            ),
          ),
        );
      }
    }
  }

  Future<void> _clearCurrentTextMarkups() async {
    final currentPage = widget.book.ext == 'pdf'
        ? pdfController.pageNumber ?? 1
        : _currentInkPage;
    final removed = widget.book.markups
        .where(
          (markup) =>
              markup.page == currentPage && markup.kind.startsWith('text'),
        )
        .toList();
    final removedHighlights = widget.book.highlights
        .where(
          (highlight) =>
              highlight.quote == selectedText ||
              highlight.pdfBoxes.any((box) => box.page == currentPage),
        )
        .toList();
    if (removed.isEmpty && removedHighlights.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.noTextMarkupsThisPage),
        ),
      );
      return;
    }
    widget.book.markups.removeWhere(removed.contains);
    widget.book.highlights.removeWhere(removedHighlights.contains);
    try {
      await _persistReaderChanges();
      if (mounted) _setReaderState(() {});
    } catch (error) {
      widget.book.markups.addAll(removed);
      widget.book.highlights.addAll(removedHighlights);
      if (mounted) {
        _setReaderState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.clearMarkupsError(error),
            ),
          ),
        );
      }
    }
  }

  Future<void> _addHighlight() async {
    final strings = _appStrings(context);
    if (!_canHighlightSelection) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.selectTextToHighlight)));
      return;
    }

    final start = selectionStart;
    final end = selectionEnd;
    final quote = selectedText.trim();
    if (quote.isEmpty ||
        (widget.book.ext != 'pdf' &&
            (start == null ||
                end == null ||
                start < 0 ||
                end > text.length ||
                start >= end))) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.selectTextToHighlight)));
      return;
    }
    final pdfBoxes = List<PdfHighlightBox>.of(selectedPdfBoxes);
    const colors = [0xffffeb3b, 0xff80cbc4, 0xffffab91, 0xffce93d8];
    final color = await showModalBottomSheet<int>(
      context: context,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.chooseHighlighterColor,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 14,
                children: colors
                    .map(
                      (v) => InkWell(
                        onTap: () => Navigator.pop(c, v),
                        child: CircleAvatar(
                          backgroundColor: Color(v),
                          child: const Icon(
                            Icons.edit_note,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    );
    if (color == null || !mounted) return;

    final note = TextEditingController();
    final accepted = await showDialog<bool>(
      barrierDismissible: false,
      context: context,
      builder: (d) => AlertDialog(
        title: Text(strings.saveHighlighterTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              color: Color(color),
              child: Text(quote, maxLines: 5, overflow: TextOverflow.ellipsis),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: note,
              decoration: InputDecoration(labelText: strings.optionalNoteLabel),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: Text(strings.highlight),
          ),
        ],
      ),
    );
    final noteText = note.text.trim();
    note.dispose();
    if (accepted != true || !mounted) return;

    final highlight = BookHighlight(
      start: start ?? 0,
      end: end ?? quote.length,
      quote: quote,
      color: color,
      note: noteText,
      pdfBoxes: widget.book.ext == 'pdf' ? pdfBoxes : [],
    );
    widget.book.highlights.add(highlight);
    try {
      await _persistReaderChanges();
      if (mounted) _setReaderState(_clearTextSelection);
    } catch (error) {
      widget.book.highlights.remove(highlight);
      if (mounted) {
        _setReaderState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.saveHighlightError(error))),
        );
      }
    }
  }
}
