// ignore_for_file: curly_braces_in_flow_control_structures

part of 'main.dart';

Widget _highlightSwatch(int value, Color border) => Container(
  width: 20,
  height: 20,
  decoration: BoxDecoration(
    color: Color(value),
    shape: BoxShape.circle,
    border: Border.all(color: border),
  ),
);

// Stored ellipse corners bound the oval but are not on its outline.
// Edge crossings are checked separately by _hitMarkup.
bool readerOutlineInside(BookMarkup mark, bool Function(Offset) inside) {
  final points = mark.points;
  if (points.isEmpty) return false;
  if (mark.kind == 'ellipse') {
    return inside(Rect.fromPoints(points.first, points.last).centerRight);
  }
  if (mark.kind == 'polygon' && points.length == 2) {
    return _trianglePoints(points.first, points.last).any(inside);
  }
  return points.any(inside);
}

Set<Object> expandReaderSelection(Set<Object> hits, List<BookMarkup> marks) {
  final groups = {
    for (final m in hits.whereType<BookMarkup>())
      if (m.selectionId?.isNotEmpty == true)
        (m.page, m.selectionId, m.hidden, m.protected),
  };
  if (groups.isEmpty) return hits;
  return {
    ...hits,
    for (final m in marks)
      if (groups.contains((m.page, m.selectionId, m.hidden, m.protected))) m,
  };
}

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

// Transform the gesture into the object's axes. An axis-aligned bounding
// box also includes four empty corners when the object is rotated.
bool readerBoxHit(Rect box, double angle, List<Offset> path, double radius,
    {Rect? selection}) {
  if (path.isEmpty || box.isEmpty) return false;
  final c = math.cos(angle), s = math.sin(angle);
  Offset rotate(Offset p, double sine) {
    final d = p - box.center;
    return box.center + Offset(c * d.dx - sine * d.dy, sine * d.dx + c * d.dy);
  }
  final corners = [box.topLeft, box.topRight, box.bottomRight, box.bottomLeft];
  if (selection != null && corners.any((p) => selection.contains(rotate(p, s)))) {
    return true;
  }
  final local = angle == 0 ? path : path.map((p) => rotate(p, -s)).toList();
  return local.any(box.contains) ||
      _pathsAreNear(local, [...corners, corners.first], radius);
}

List<Offset> simplifyMarkupPoints(List<Offset> points, Size size) {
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

List<Offset> readerArrowHead(Offset start, Offset tip) {
  final angle = (tip - start).direction;
  return [
    tip - Offset.fromDirection(angle - math.pi / 6, 14),
    tip,
    tip - Offset.fromDirection(angle + math.pi / 6, 14),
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
                  hintText: hint ?? (link ? strings.urlExample : strings.enterContent),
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
                    hintText: strings.unitExamples,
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

String readerMeasurePreview(
  ReaderTool tool,
  String value,
  String unit,
  AppLocalizations strings,
) => switch (tool) {
  ReaderTool.volume => '${strings.volumeBaseArea} · $value $unit²',
  ReaderTool.area || ReaderTool.rectangleArea => '$value $unit²',
  _ => '$value $unit',
};

bool readerGestureHasExtent(ReaderTool tool, List<Offset> points, Size area) {
  if (tool == ReaderTool.lassoSelect) {
    if (points.length < 2) return false;
    final delta = points.last - points.first;
    return delta.dx.abs() * area.width >= 4 && delta.dy.abs() * area.height >= 4;
  }
  final box = const {ReaderTool.rectangle, ReaderTool.ellipse, ReaderTool.polygon,
      ReaderTool.cloud, ReaderTool.rectangleArea, ReaderTool.volume}.contains(tool);
  final multi = const {ReaderTool.polyLine, ReaderTool.polyLength,
      ReaderTool.area, ReaderTool.perimeter}.contains(tool);
  if (!box && !multi && !const {ReaderTool.line, ReaderTool.arrow,
      ReaderTool.length, ReaderTool.tape, ReaderTool.calibration}.contains(tool)) return true;
  if (points.length < 2) return false;
  Offset delta(Offset p) => (p - points.first).scale(area.width, area.height);
  if (multi) return points.any((p) => delta(p).distance >= 2);
  final d = delta(points.last);
  return box ? d.dx.abs() >= 2 && d.dy.abs() >= 2 : d.distance >= 2;
}

extension _ReaderMarkupTools on _ReaderPageState {
  Future<void> _finishMarkupGesture(
    ReaderTool tool,
    List<Offset> points,
    int? pageNumber,
    Size pageArea, {
    bool precise = false,
  }) async {
    if (points.isEmpty || !mounted) return;
    if (tool == ReaderTool.lassoSelect &&
        !readerGestureHasExtent(tool, points, pageArea)) {
      _setReaderState(_clearObjectSelection);
      return;
    }
    var page =
        pageNumber ?? _markupPageNumber(MediaQuery.sizeOf(context), null);
    if (tool == ReaderTool.eraser ||
        tool == ReaderTool.eraserSelect ||
        tool == ReaderTool.select ||
        tool == ReaderTool.lassoSelect) {
      await _selectOrEraseMarkup(tool, page, points, pageArea);
      return;
    }

    // A shape keeps a single coordinate system across virtual page seams.
    // Anchor it to its top page so either visible half can be painted.
    if (_verticalMarkupFlow && !_freeStroke(tool)) {
      final shift = points.map((p) => p.dy).reduce(math.min).floor();
      page += shift;
      points = [for (final p in points) p.translate(0, -shift.toDouble())];
    }

    if ({
      ReaderTool.note,
      ReaderTool.callout,
      ReaderTool.pin,
      ReaderTool.hyperlink,
      ReaderTool.stamp,
    }.contains(tool)) {
      if (_verticalMarkupFlow) {
        final shift = points.last.dy.floor();
        page += shift;
        points = [points.last.translate(0, -shift.toDouble())];
      }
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
      _deactivateMarkupTool();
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
      ScaffoldMessenger.of(context).showTimedNotice(
        SnackBar(content: Text(AppLocalizations.of(context)!.pdfMeasureOnly)),
      );
      return;
    }
    final vertexTool = const {
      ReaderTool.area, ReaderTool.perimeter, ReaderTool.polyLength,
    }.contains(tool);
    if (!precise && vertexTool && (_vertices.isNotEmpty ||
        !readerGestureHasExtent(tool, points, pageArea))) {
      _setReaderState(() {
        if (_vertexPage != page) _vertices.clear();
        _vertexPage = page;
        _vertexArea = pageArea;
        if (_vertices.isEmpty || _vertices.last != points.last) {
          _vertices.add(points.last);
        }
      });
      return;
    }
    if (!readerGestureHasExtent(tool, points, pageArea)) return;
    if (tool == ReaderTool.calibration) {
      await _calibrateMarkup(page, points, pageArea);
      return;
    }

    final kind = tool == ReaderTool.highlighter ? 'highlighter' : tool.name;
    final color = _markupColorFor(tool);
    if (!precise && const {
      ReaderTool.polyLine, ReaderTool.polyLength,
      ReaderTool.perimeter, ReaderTool.area,
    }.contains(tool)) {
      points = simplifyMarkupPoints(points, pageArea);
    }
    if (tool == ReaderTool.polygon && points.length == 2) {
      points = _trianglePoints(points.first, points.last);
    }
    String measurementLabel;
    if (isTransientMeasurementTool(tool)) {
      final decimal = _decimal(context);
      var measurement = _markupMeasurement(tool, points, page, pageArea);
      final calibration = widget.book.calibrationScales[page];
      final calibrated = calibration != null;
      double? depth;
      final strings = AppLocalizations.of(context)!;
      final unit = calibrated
          ? (widget.book.calibrationUnits[page] ?? strings.customUnit)
          : strings.pointsUnit;
      if (tool == ReaderTool.volume) {
        depth = await _askMeasurementDepth(unit);
        if (depth == null || !mounted) return;
        measurement *= depth;
        measurementLabel = '${decimal.format(measurement)} $unit³';
      } else if (tool == ReaderTool.area || tool == ReaderTool.perimeter) {
        if (points.length < 3) return;
        final area = _markupMeasurement(
          ReaderTool.area,
          points,
          page,
          pageArea,
        );
        final perimeter = _markupMeasurement(
          ReaderTool.perimeter,
          points,
          page,
          pageArea,
        );
        measurementLabel =
            '${decimal.format(area)} $unit² · ${decimal.format(perimeter)} $unit';
      } else if (tool == ReaderTool.rectangleArea) {
        measurementLabel = '${decimal.format(measurement)} $unit²';
      } else {
        measurementLabel = '${decimal.format(measurement)} $unit';
      }
      ScaffoldMessenger.of(context).showTimedNotice(
        SnackBar(
          action: SnackBarAction(
            label: _appStrings(context).uiKeepOnPage,
            onPressed: () {
              if (mounted)
                unawaited(
                  _saveMarkup(
                    BookMarkup(
                      page: page,
                      kind: kind,
                      points: points,
                      color: color,
                      width: _markupWidthFor(tool),
                      text: measurementLabel,
                      measurement: SavedMeasurement(
                        measurement, unit, calibration ?? 1, depth, measurementLabel,
                      ),
                    ),
                  ),
                );
            },
          ),
          content: Text(
            '${tool.localizedLabel(AppLocalizations.of(context)!)}: $measurementLabel',
          ),
        ),
      );
      return;
    }
    if (tool == ReaderTool.redaction) {
      if (widget.book.ext != 'pdf') {
        ScaffoldMessenger.of(context).showTimedNotice(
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
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.redactionRegionTooSmall,
            ),
          ),
        );
        return;
      }
      _setReaderState(() => _regions.putIfAbsent(page, () => []).add(normalizedBounds));
      final strings = _appStrings(context);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(strings.redactPermanently),
          content: SingleChildScrollView(child: Text(
            '${strings.redactionWarning}\n\n${_regions.entries.map((e) => "${e.key} × ${e.value.length}").join(" · ")}',
          )),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(strings.cancel),
            ),
            OutlinedButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(strings.addRedaction),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(strings.redactAndExportCopy),
            ),
          ],
        ),
      );
      if (!mounted || confirmed == false) return;
      final pending = Map.of(_regions);
      _setReaderState(_regions.clear);
      if (confirmed == true) await _applySecureRedactionCopy(pending);
      return;
    }
    if (_freeStroke(tool) && points.any((p) => p.dy < 0 || p.dy > 1)) {
      final pieces = splitInkPages(InkStroke(page: page, points: points));
      await _saveMarkups([
        for (final piece in pieces)
          BookMarkup(page: piece.page, kind: kind, points: piece.points, color: color, width: _markupWidthFor(tool)),
      ]);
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
    final scale = applyCalibration
        ? widget.book.calibrationScales[page] ?? 1
        : 1;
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
    var length = 0.0;
    for (var index = 1; index < pagePoints.length; index++) {
      length += distance(pagePoints[index - 1], pagePoints[index]);
    }
    return length +
        (tool == ReaderTool.perimeter
            ? distance(pagePoints.last, pagePoints.first)
            : 0);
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
      ScaffoldMessenger.of(context).showTimedNotice(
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
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.calibrationSaveError(errorText(error)),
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

  Size _calloutSize(BookMarkup m) {
    if (_textMetrics.length >= 512) _textMetrics.clear();
    return _textMetrics.putIfAbsent((m.text, m.kind, m.fontSize), () {
      final painter = _calloutPainter(m);
      try {
        return painter.size;
      } finally {
        painter.dispose();
      }
    });
  }

  bool _hitMarkup(BookMarkup m, List<Offset> path, Size size, double radius) {
    if (m.hidden || size.isEmpty || path.isEmpty) return false;
    final scale = markupScale(size.width);
    Offset pixel(Offset p) => Offset(p.dx * size.width, p.dy * size.height);
    final points = m.points.map(pixel).toList();
    bool touches(Rect box, List<Offset> samples) =>
        samples.any(box.inflate(radius).contains) ||
        _pathsAreNear(samples, [
          box.topLeft,
          box.topRight,
          box.bottomRight,
          box.bottomLeft,
          box.topLeft,
        ], radius);
    for (final quad in m.quads) {
      final corners = quad.points.map(pixel);
      if (touches(corners.map((p) => Rect.fromPoints(p, p))
          .reduce((a, b) => a.expandToInclude(b)), path)) return true;
    }
    if (points.isEmpty) return false;
    final first = points.first;
    if (m.hasTextBox) {
      final layout = readerCalloutLayout(m, size, _calloutSize(m));
      final c = math.cos(m.rotation), sin = math.sin(m.rotation);
      final local = path.map((p) {
        final d = p - layout.anchor;
        return Offset(c * d.dx + sin * d.dy, c * d.dy - sin * d.dx);
      }).toList();
      return touches(
        Offset.zero & (layout.box * layout.factor),
        local,
      );
    }
    final tolerance = radius + readerStrokeWidth(m, size.width) / 2;
    if (m.kind == 'cloud') {
      final rect = Rect.fromPoints(first, points.last);
      if (!rect.inflate(tolerance + rect.longestSide * .15).overlaps(
          path.map((p) => Rect.fromCircle(center: p, radius: 1)).reduce((a,b) => a.expandToInclude(b)))) return false;
      for (final metric in readerCloudPath(rect).computeMetrics()) {
        final n = math.max(16, (metric.length / 3).ceil());
        final contour = [
          for (var i = 0; i <= n; i++)
            metric.getTangentForOffset(metric.length * i / n)!.position,
        ];
        if (_pathsAreNear(path, contour, tolerance)) return true;
      }
      return false;
    }
    if (m.kind == 'arrow') {
      return _pathsAreNear(path, [first, points.last], tolerance) ||
          _pathsAreNear(path, readerArrowHead(first / scale, points.last / scale).map((p) => p * scale).toList(), tolerance);
    }
    if (m.kind == 'polygon' && points.length == 2) {
      // Legacy triangles store opposite bounds, not a diagonal stroke.
      final triangle = _trianglePoints(first, points.last);
      points
        ..clear()
        ..addAll(triangle);
    }
    if (m.kind == 'pin') return _pathsAreNear(path, points, radius + 9 * scale);
    if (const {'ellipse', 'rectangle', 'rectangleArea', 'volume'}.contains(m.kind)) {
      final rect = Rect.fromPoints(first, points.last);

      if (m.kind != 'ellipse') {
        return _pathsAreNear(path, [rect.topLeft, rect.topRight, rect.bottomRight, rect.bottomLeft, rect.topLeft], tolerance);
      }
      final n = math.max(48, (math.sqrt(rect.longestSide) * 8).ceil());
      return _pathsAreNear(path, [
        for (var i = 0; i <= n; i++)
          rect.center + Offset(math.cos(i * 2 * math.pi / n) * rect.width / 2,
              math.sin(i * 2 * math.pi / n) * rect.height / 2),
      ], tolerance);
    }
    final bounds = m.bounds;
    if (!const {
          'line',
          'polyLine',
          'ink',
          'highlighter',
          'signature',
          'length',
          'polyLength',
          'tape',
          'area',
          'perimeter',
          'polygon',
        }.contains(m.kind) &&
        bounds != null) {
      return touches(
        Rect.fromPoints(pixel(bounds.topLeft), pixel(bounds.bottomRight)),
        path,
      );
    }
    if (const {'area', 'perimeter'}.contains(m.kind)) points.add(first);
    return _pathsAreNear(
      path,
      points,
      tolerance,
    );
  }

  void _previewEraser(Size pageArea) {
    if (_activeMarkupPointerTool != ReaderTool.eraser &&
        _activeMarkupPointerTool != ReaderTool.eraserSelect)
      return;
    final points = activeMarkupPoints!;
    final page = activeMarkupPage!;
    final normalized = points.length > 1
        ? [points[points.length - 2], points.last]
        : points;
    _collectHits(page, normalized, pageArea, _eraserRadius, _eraserHits);
    if (_shortcutInk.isNotEmpty) {
      _eraserHits.removeAll(_shortcutInk);
      final tip = normalized.last;
      if (!_shortcutInk.any((stroke) => inkTouches(stroke, pageArea, [
        Offset(tip.dx * pageArea.width, (tip.dy + page - stroke.page) * pageArea.height),
      ], _eraserRadius))) {
        _shortcutInk.clear();
      }
    }
  }

  void _collectHits(int origin, List<Offset> points, Size area,
      double radius, Set<Object> hits, {bool selecting = false, bool box = false}) {
    if (area.isEmpty) return;
    final margin = radius / area.height;
    final first = _verticalMarkupFlow
        ? math.max(0, origin + (points.map((p) => p.dy).reduce(math.min) - margin).floor())
        : origin;
    final last = _verticalMarkupFlow
        ? origin + (points.map((p) => p.dy).reduce(math.max) + margin).floor()
        : origin;
    final routes = <int, List<Offset>>{};
    final regions = <int, Rect>{};
    for (var page = first - (_verticalMarkupFlow && first > 0 ? 1 : 0);
        page <= last; page++) {
      final path = [
        for (final p in points)
          Offset(p.dx * area.width, (p.dy + origin - page) * area.height),
      ];
      final region = box ? Rect.fromPoints(path.first, path.last) : null;
      final edges = region == null ? path : [
        region.topLeft, region.topRight, region.bottomRight,
        region.bottomLeft, region.topLeft,
      ];
      routes[page] = edges;
      if (region != null) regions[page] = region;
      if (page >= first) {
        _pageHits(page, edges, area, radius, hits, selecting, region);
      }
    }
    // Include shapes anchored on the previous page, without splitting outlines.
    for (final m in widget.book.markups.reversed) {
      final path = routes[m.page];
      if (path == null || m.hidden || (!selecting && m.protected)) continue;
      final rect = regions[m.page];
      if (rect != null) {
        bool inside(Offset p) =>
            rect.contains(Offset(p.dx * area.width, p.dy * area.height));
        if ((!m.hasTextBox && m.kind != 'cloud' && readerOutlineInside(m, inside)) ||
            (m.kind == 'cloud' && m.points.isNotEmpty && rect.contains(
                readerCloudStart(Rect.fromPoints(m.points.first, m.points.last))
                    .scale(area.width, area.height))) ||
            (m.hasTextBox && m.points.isNotEmpty && rect.contains(readerCalloutLayout(m, area, _calloutSize(m)).anchor)) ||
            m.quads.any((q) => q.points.any(inside))) {
          hits.add(m);
          continue;
        }
      }
      if (_hitMarkup(m, path, area, radius)) hits.add(m);
    }
  }

  void _pageHits(int page, List<Offset> selectionPoints, Size pageArea,
      double tolerance, Set<Object> hits, bool selecting, Rect? region) {
    Offset pixel(Offset p) =>
        Offset(p.dx * pageArea.width, p.dy * pageArea.height);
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
      return (region?.overlaps(rect) ?? false) || selectionPoints.any(expanded.contains) ||
          _pathsAreNear(selectionPoints, perimeter, tolerance);
    }

    for (final stroke in _inkIndex.candidates(
      widget.book.inkStrokes, page, pageArea, selectionPoints, tolerance,
    )) {
      if (!hits.contains(stroke) &&
          ((region != null && stroke.points.any((p) => region.contains(pixel(p)))) ||
              inkTouches(stroke, pageArea, selectionPoints, tolerance))) {
        hits.add(stroke);
      }
    }
    if (!selecting || region != null) {
      if (!pageSize.isEmpty) {
        final sx = pageArea.width / pageSize.width;
        final sy = pageArea.height / pageSize.height;
        for (final image in widget.book.images.reversed) {
          if (image.page != page || hits.contains(image)) continue;
          final box = Rect.fromLTWH(image.x * sx,
              (pageSize.height - image.y - image.height) * sy,
              image.width * sx, image.height * sy);
          if (readerBoxHit(box, image.rotation, selectionPoints, tolerance,
              selection: region)) hits.add(image);
        }
      }
      for (final a in widget.book.textAnnotations.reversed) {
        if (a.page != page || hits.contains(a) || a.pageWidth <= 0 ||
            a.pageHeight <= 0 || a.width <= 0) continue;
        final sx = pageArea.width / a.pageWidth, sy = pageArea.height / a.pageHeight;
        final size = _annotationSize(a);
        final scale = math.min(sx, sy);
        final box = Rect.fromLTWH(a.x * sx, a.y * sy, size.width * scale, size.height * scale);
        if (readerBoxHit(box, a.rotation, selectionPoints, tolerance,
            selection: region)) hits.add(a);
      }
    }

    // Reflowable books store character offsets instead of PDF rectangles.
    // Convert glyph boxes back to the same virtual page as the pen stroke.
    if (_flowing && !pageArea.isEmpty && widget.book.highlights.isNotEmpty) {
      final paginated = _usesPaginatedText;
      final range = paginated
          ? _textPageRanges.elementAtOrNull(page)
          : TextRange(start: 0, end: text.length);
      BuildContext? scope = _textBodyKey.currentContext;
      if (paginated) {
        final surface = _penSurfaces.where((s) => s.widget.page == page).firstOrNull;
        surface?.context.visitAncestorElements((element) {
          if (element.widget is! Stack) return true;
          scope = element;
          return false;
        });
      }
      final editable = _findEditable(scope);
      final viewport = (paginated ? scope : _snapshotBoundaryKey.currentContext)
          ?.findRenderObject();
      if (range != null && editable != null && viewport is RenderBox &&
          editable.hasSize && viewport.hasSize) {
        final dy = paginated ? 0.0 :
            (_readerScrollPosition?.pixels ?? 0.0) - page * pageArea.height;
        Offset normalizedPoint(Offset local) {
          final pos = viewport.globalToLocal(editable.localToGlobal(local));
          return Offset(pos.dx / pageArea.width, (pos.dy + dy) / pageArea.height);
        }
        for (final highlight in widget.book.highlights) {
          if (highlight.pdfBoxes.isNotEmpty || hits.contains(highlight)) continue;
          final start = math.max(range.start, highlight.start);
          final end = math.min(range.end, highlight.end);
          if (end <= start) continue;
          final boxes = editable.getBoxesForSelection(TextSelection(
            baseOffset: _displayOffset(start) - _displayOffset(range.start),
            extentOffset: _displayOffset(end) - _displayOffset(range.start),
          ));
          if (boxes.any((box) => touchesRect(Rect.fromPoints(
            normalizedPoint(box.toRect().topLeft),
            normalizedPoint(box.toRect().bottomRight),
          )))) {
            hits.add(highlight);
          }
        }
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
        hits.add(highlight);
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
      final targets = Set<Object>.of(_eraserHits);
      _eraserHits.clear();
      await _eraseItems(targets, onlyPage: page);
      return;
    }
    final box = tool == ReaderTool.lassoSelect;
    final hits = <Object>{};
    _collectHits(page, box ? selectionPoints : [point], pageArea,
        box ? 1 : 5, hits, selecting: true, box: box);
    final selected = hits.whereType<BookMarkup>().firstOrNull;
    if (selected == null || (box && hits.length > 1)) {
      _setReaderState(() {
        _clearObjectSelection();
        if (hits.isNotEmpty) {
          _selectObject('marks', page);
          _selectedMarks = box
              ? expandReaderSelection(hits, widget.book.markups)
              : {hits.first};
        }
      });
      return;
    }
    final matchIndex = widget.book.markups.indexWhere((markup) => markup.id == selected.id);
    final match = matchIndex < 0 ? null : widget.book.markups[matchIndex];
    if (match == null) return;
    if (tool.isMarkupSelection) {
      _setReaderState(() {
        selectedMarkupIndex = matchIndex;
        if (match.hasTextBox || match.kind == 'pin') activeTool = null;
      });
      if (match.kind == ReaderTool.hyperlink.name) {
        final uri = Uri.tryParse(match.text);
        if (uri != null &&
            {'https', 'http'}.contains(uri.scheme) &&
            uri.host.isNotEmpty) {
          ScaffoldMessenger.of(context).showTimedNotice(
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
      return;
    }
    await _removeMarkup(matchIndex);
  }

  Future<void> _openMarkupHyperlink(Uri uri) async {
    try {
      final opened = await openLibraryLink(uri);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.openHyperlinkError),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.openHyperlinkErrorDetails(errorText(error)),
            ),
          ),
        );
      }
    }
  }

  Future<void> _removeMarkup(int index) async {
    if (index < 0 || index >= widget.book.markups.length) return;
    await _eraseItems({widget.book.markups[index]});
  }

  Future<void> _saveMarkup(BookMarkup markup) => _saveMarkups([markup]);

  Future<void> _saveMarkups(List<BookMarkup> items) async {
    final annotations = widget.book.markups;
    final operations = PdfMarkupOperations(annotations);
    for (final item in items) {
      operations.addAnnotation(item);
    }
    try {
      await _persistReaderChanges();
      if (mounted) _setReaderState(() {});
    } catch (error) {
      annotations.removeWhere(items.contains);
      if (mounted) {
        _setReaderState(() {});
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.saveMarkupError(errorText(error))),
          ),
        );
      }
    }
  }

  Future<void> _editMarkup(BookMarkup markup) async {
    if (markup.protected) return;
    var deleting = false;
    final replies = List.of(markup.replies);
    var contents = markup.text;
    String? inputError;
    var author = markup.author;
    var reply = '';
    var strokeColor = markup.color;
    var strokeWidth = markup.width;
    var validColor = true;
    var opacity = markup.opacity.clamp(.1, 1.0);
    var fontSize = markup.fontSize
        .clamp(kMinAnnotationFont, kMaxAnnotationFont)
        .toDouble();
    var rotation = markup.rotation;
    void updatePreview() {
      final index = widget.book.markups.indexWhere(
        (item) => item.id == markup.id,
      );
      if (index < 0) return;
      _markupPreview = markup.copyWith(
        text: contents,
        author: author,
        color: strokeColor,
        width: strokeWidth,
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
                if (markup.hasTextBox) ...[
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
                ExpansionTile(
                  title: Text(_appStrings(context).uiAdvanced),
                  children: [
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
                  ],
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
                                setDialogState(() { strokeColor = color; validColor = true; });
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
                TextFormField(
                  key: ValueKey(strokeColor),
                  initialValue: '#${(strokeColor & 0xffffff).toRadixString(16).padLeft(6, '0')}',
                  decoration: InputDecoration(
                    labelText: _appStrings(context).customHex,
                    errorText: validColor ? null : '#RRGGBB',
                  ),
                  onChanged: (value) {
                    final hex = value.trim().replaceFirst(RegExp(r'^#'), '');
                    setDialogState(() {
                      validColor = RegExp(r'^[a-fA-F0-9]{6}$').hasMatch(hex);
                      if (validColor) strokeColor = 0xff000000 | int.parse(hex, radix: 16);
                    });
                    if (validColor) updatePreview();
                  },
                ),
                Text('${_appStrings(context).markupStrokeWidth} · ${strokeWidth.toStringAsFixed(1)}'),
                Slider(
                  min: math.min(.5, markup.width),
                  max: math.max(26.0, markup.width),
                  value: strokeWidth,
                  onChanged: (value) {
                    setDialogState(() => strokeWidth = value);
                    updatePreview();
                  },
                ),
                Text(AppLocalizations.of(context)!.opacityLabel),
                Slider(
                  min: .1,
                  value: opacity,
                  onChanged: (value) {
                    setDialogState(() => opacity = value);
                    updatePreview();
                  },
                ),
                for (final r in replies)
                  ListTile(
                    title: Text(r.contents),
                    subtitle: Text(r.author),
                    trailing: IconButton(
                      tooltip: _appStrings(context).deleteButton,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => setDialogState(() => replies.remove(r)),
                    ),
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
            IconButton(
              tooltip: _appStrings(context).deleteButton,
              icon: const Icon(Icons.delete_outline),
              onPressed: () {
                deleting = true;
                Navigator.pop(dialogContext, false);
              },
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            FilledButton(
              onPressed: () {
                if (!validColor) return;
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
                if ((markup.hasTextBox || markup.kind == 'pin' ||
                    ReaderTool.values.any((t) => t.name == markup.kind && isTransientMeasurementTool(t))) &&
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
    _markupPreview = null;
    if (mounted) _setReaderState(() {});
    contents = contents.trim();
    author = author.trim();
    reply = reply.trim();
    if (!mounted) return;
    final index = widget.book.markups.indexWhere(
      (item) => item.id == markup.id,
    );
    if (index < 0) return;
    if (accepted != true) {
      if (deleting) {
        await _eraseItems(widget.book.markups.where(markup.sharesSelectionWith).toSet());
      }
      return;
    }
    final previous = markup;
    final annotations = widget.book.markups;
    final recolored = <BookMarkup, BookMarkup>{};
    if ((strokeColor != markup.color || strokeWidth != markup.width || opacity != markup.opacity) && markup.selectionId != null) {
      for (var i = 0; i < annotations.length; i++) {
        final line = annotations[i];
        if (i == index || !markup.sharesSelectionWith(line)) continue;
        final next = line.copyWith(color: strokeColor, width: strokeWidth, opacity: opacity);
        recolored[next] = line;
        annotations[i] = next;
      }
    }
    final operations = PdfMarkupOperations(annotations);
    widget.book.markups[index] = markup.copyWith(replies: replies);
    operations.setContents(markup.id, contents);
    operations.setAuthor(markup.id, author);
    operations.setAppearance(
      markup.id,
      PdfMarkupAppearance(
        strokeColor: strokeColor,
        fillColor: markup.fillColor,
        strokeWidth: strokeWidth,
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
      final current = annotations.indexWhere((item) => item.id == previous.id);
      if (current >= 0) annotations[current] = previous;
      for (var i = 0; i < annotations.length && recolored.isNotEmpty; i++) {
        final original = recolored[annotations[i]];
        if (original != null) annotations[i] = original;
      }
      if (mounted) {
        _setReaderState(() {});
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.saveMarkupPropertiesError(errorText(error)),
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
      await _saveAnnotationEdit();
    }
  }

  Future<void> _applySecureRedactionCopy(Map<int, List<Rect>> pending) async {
    try {
      final book = widget.book;
      if (book.pdfOutputDirty) _schedulePdfOutput();
      await _pdfQueues[book]?.finish();
      if (!mounted) return;
      if (book.pdfOutputDirty) throw StateError(appMessages.pendingPdf);
      var source = await DocumentStorage.readAll(
        book.pdfOutputStorageId ?? book.storageId,
      );
      var removed = 0;
      for (final entry in pending.entries) {
        if (!mounted) return;
        final index = entry.key - 1;
        final pageSize = pdfController.pages[index];
        final geometry = kIsWeb ? await pdfPageGeometry(source, index) : null;
        final result = await const PdfSecureRedactor().apply(
          source: source,
          page: index,
          regions: [
            for (final bounds in entry.value)
              pdfRectFromNormalizedBounds(
                bounds,
                pageWidth: geometry?[2] ?? pageSize.width,
                pageHeight: geometry?[3] ?? pageSize.height,
                cropX: geometry?[0] ?? 0,
                cropY: geometry?[1] ?? 0,
                rotation: geometry?[4] ?? 0,
              ),
          ],
        );
        source = result.bytes;
        removed += result.report.glyphsRemoved + result.report.imagesModified +
            result.report.imagesRemoved + result.report.pathsPruned;
      }
      if (!mounted) return;
      final baseName = widget.book.name
          .replaceFirst(RegExp(r'\.pdf$', caseSensitive: false), '')
          .replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
      final fileName =
          '${baseName.isEmpty ? 'document' : baseName}-${_appStrings(context).redactedSuffix}-${DateTime.now().millisecondsSinceEpoch}.pdf';
      final saved = await FilePicker.saveFile(
        fileName: fileName,
        mimeType: 'application/pdf',
        bytes: source,
      );
      if (!mounted) return;
      if (saved == null && !kIsWeb) {
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.redactionExportCanceled,
            ),
          ),
        );
        return;
      }
      ScaffoldMessenger.of(context).showTimedNotice(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.redactedCopySaved(removed),
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.applySecureRedactionError(errorText(error)),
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
    final selectionId = DocumentStorage.createId();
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
          color: _preferences.readerMarkupColor,
          width: _preferences.readerMarkupWidth,
          selectionId: selectionId,
          text: box.rangeText ?? selectedQuote,
          quads: [quad],
        ),
      );
    }
    if (added.isEmpty) return;
    final annotations = widget.book.markups;
    final operations = PdfMarkupOperations(annotations);
    for (final item in added) {
      operations.addAnnotation(item);
    }
    try {
      _pdfSelectionRequestId++;
      _setReaderState(_clearTextSelection);
      // Persistence must not depend on a selection controller being alive.
      await Future.wait([
        _persistReaderChanges(),
        () async {
          try {
            await pdfController.textSelectionDelegate.clearTextSelection();
          } catch (error) {
            debugPrint('Could not clear PDF selection: $error');
          }
        }(),
      ]);
      if (mounted) _setReaderState(() {});
    } catch (error) {
      annotations.removeWhere(added.contains);
      if (mounted) {
        _setReaderState(() {});
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.applyMarkupError(errorText(error)),
            ),
          ),
        );
      }
    }
  }

  Future<void> _chooseHighlightColor() async {
    final strings = _appStrings(context);
    final color = await showDialog<int>(
      context: context,
      builder: (c) => SimpleDialog(
        title: Text(strings.chooseHighlighterColor),
        children: [
          for (final entry in [
            (0xffffeb3b, strings.swatchYellow),
            (0xff80cbc4, strings.uiTeal),
            (0xffffab91, strings.uiCoral),
            (0xffce93d8, strings.uiLilac),
          ])
            ListTile(
              leading: _highlightSwatch(entry.$1, Theme.of(c).colorScheme.outline),
              title: Text(entry.$2),
              onTap: () => Navigator.pop(c, entry.$1),
            ),
        ],
      ),
    );
    if (color == null || !mounted) return;
    _setReaderState(() => _highlightColor = color);
    await _saveReaderPreference(_highlightKey, color);
  }

  Future<void> _addHighlight() async {
    if (_addingHighlight) return;
    _setReaderState(() => _addingHighlight = true);
    try {
      await _saveSelectedHighlight();
    } finally {
      if (mounted) _setReaderState(() => _addingHighlight = false);
    }
  }

  Future<void> _saveSelectedHighlight() async {
    final strings = _appStrings(context);
    if (!_canHighlightSelection) {
      ScaffoldMessenger.of(context)
          .showTimedNotice(SnackBar(content: Text(strings.selectTextToHighlight)));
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
          .showTimedNotice(SnackBar(content: Text(strings.selectTextToHighlight)));
      return;
    }
    final pdfBoxes = List<PdfHighlightBox>.of(selectedPdfBoxes);
    final color = _highlightColor ?? 0xffffeb3b;
    final highlight = BookHighlight(
      start: start ?? 0,
      end: end ?? quote.length,
      quote: quote,
      color: color,
      note: '',
      pdfBoxes: widget.book.ext == 'pdf' ? pdfBoxes : [],
    );
    final request = _pdfSelectionRequestId;
    final highlights = widget.book.highlights;
    highlights.add(highlight);
    try {
      await _persistReaderChanges();
      if (mounted) {
        if (request == _pdfSelectionRequestId && start == selectionStart && end == selectionEnd) {
          _setReaderState(_clearTextSelection);
        }
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(strings.highlight),
            action: SnackBarAction(
              label: _appStrings(context).uiAddNote,
              onPressed: () async {
                if (!mounted || !widget.book.highlights.contains(highlight))
                  return;
                final value = await _readerInput(
                  context,
                  strings.toolNote,
                  multiline: true,
                );
                if (value == null || !mounted) return;
                final old = highlight.note;
                highlight.note = value.text;
                try {
                  await _persistReaderChanges();
                } catch (e) {
                  highlight.note = old;
                  if (mounted)
                    ScaffoldMessenger.of(context).showTimedNotice(
                      SnackBar(content: Text(strings.saveHighlightError(errorText(e)))),
                    );
                }
              },
            ),
          ),
        );
      }
    } catch (error) {
      highlights.remove(highlight);
      if (mounted) {
        _setReaderState(() {});
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(content: Text(strings.saveHighlightError(errorText(error)))),
        );
      }
    }
  }
}

bool inkTouches(InkStroke stroke, Size size, List<Offset> path, double radius) {
  final points = stroke.points.map((p) => Offset(p.dx * size.width, p.dy * size.height)).toList();
  final half = stroke.width * inkScale(size.width) / 2;
  final factors = stroke.widthFactors;
  if (points.isEmpty) return false;
  if (factors.length != points.length) return _pathsAreNear(path, points, radius + half);
  if (points.length == 1) return _pathsAreNear(path, points, radius + half * factors.first);
  for (var i = 1; i < points.length; i++) {
    final local = half * (factors[i - 1] + factors[i]) / 2;
    if (_pathsAreNear(path, [points[i - 1], points[i]], radius + local)) return true;
  }
  return false;
}


/// Saved strokes are immutable. Replace snapshots on edits so old painters
/// retain their original lists for shouldRepaint and undo.
class InkPageIndex {
  List<InkStroke>? _source;
  int _length = -1;
  final _pages = <int, List<InkStroke>>{};
  final _cells = <int, List<InkStroke>>{};
  (int, Size)? _geometry;

  void invalidate() {
    _source = null;
    _pages.clear();
    _cells.clear();
    _geometry = null;
  }

  List<InkStroke> page(List<InkStroke> source, int number) {
    if (!identical(source, _source) || source.length != _length) {
      invalidate();
      _source = source;
      _length = source.length;
      for (final stroke in source) {
        (_pages[stroke.page] ??= []).add(stroke);
      }
    }
    return _pages[number] ?? const [];
  }

  Iterable<int> _keys(Rect rect, Size size) sync* {
    int cell(double value, double extent) =>
        (16 * value / extent).clamp(0, 15).floor();
    final right = cell(rect.right, size.width);
    final bottom = cell(rect.bottom, size.height);
    for (var y = cell(rect.top, size.height); y <= bottom; y++) {
      for (var x = cell(rect.left, size.width); x <= right; x++) {
        yield y * 16 + x;
      }
    }
  }

  Iterable<InkStroke> candidates(List<InkStroke> source, int number,
      Size size, List<Offset> path, double radius) {
    final items = page(source, number);
    if (items.isEmpty || path.isEmpty || size.isEmpty) return items;
    if (_geometry != (number, size)) {
      _cells.clear();
      for (final stroke in items) {
        if (stroke.points.isEmpty) continue;
        var factor = 1.0;
        for (final value in stroke.widthFactors) {
          factor = math.max(factor, value.abs());
        }
        final half = stroke.width.abs() * inkScale(size.width) * factor / 2;
        final points = stroke.points.map(
          (p) => Offset(p.dx * size.width, p.dy * size.height),
        );
        final bounds = _bounds(points).inflate(half);
        for (final key in _keys(bounds, size)) {
          (_cells[key] ??= []).add(stroke);
        }
      }
      _geometry = (number, size);
    }
    return <InkStroke>{
      for (final key in _keys(_bounds(path).inflate(radius), size))
        ...?_cells[key],
    };
  }

  Rect _bounds(Iterable<Offset> points) {
    final first = points.first;
    var result = Rect.fromPoints(first, first);
    for (final point in points) {
      result = result.expandToInclude(Rect.fromPoints(point, point));
    }
    return result;
  }
}
