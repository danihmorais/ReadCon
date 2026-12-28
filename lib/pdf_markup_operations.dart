import 'dart:math' as math;
import 'dart:ui' show Offset, Rect;
import 'dart:typed_data';

import 'package:pdf_manipulator/pdf_manipulator.dart' as pdfm;

import 'l10n/active_messages.dart';

class PdfSecureRedactionResult {
  const PdfSecureRedactionResult({required this.bytes, required this.report});

  final Uint8List bytes;
  final pdfm.PdfRedactionReport report;
}

class PdfSecureRedactor {
  const PdfSecureRedactor();

  Future<PdfSecureRedactionResult> apply({
    required Uint8List source,
    required int page,
    required List<pdfm.PdfRect> regions,
    pdfm.PdfRedactionOverlay overlay = const pdfm.PdfRedactionOverlay.fill(
      pdfm.PdfColor.black,
    ),
  }) async {
    if (page < 0) throw ArgumentError.value(page, 'page', 'must be >= 0');
    if (regions.isEmpty ||
        regions.any((region) => region.width <= 0 || region.height <= 0)) {
      throw ArgumentError.value(regions, 'regions', 'must not be empty');
    }
    if (source.isEmpty) {
      throw ArgumentError.value(source, 'source', 'must not be empty');
    }

    final pdf = pdfm.Pdf();
    final output = pdfm.MemorySink();
    pdfm.PdfRedactionReport? report;
    try {
      await pdf.rewrite(pdfm.PdfInput(pdfm.MemorySource(source)), output, (
        editor,
      ) async {
        report = await editor.redact(page, regions, overlay: overlay);
      });
      final bytes = output.takeBytes();
      if (bytes.isEmpty ||
          report == null ||
          report!.regionCount != regions.length) {
        throw StateError(
          appMessages.redactionUnconfirmed,
        );
      }
      return PdfSecureRedactionResult(bytes: bytes, report: report!);
    } finally {
      await pdf.dispose();
    }
  }
}

pdfm.PdfRect pdfRectFromNormalizedBounds(
  Rect bounds, {
  required double pageWidth,
  required double pageHeight,
  double cropX = 0,
  double cropY = 0,
  double rotation = 0,
}) {
  if (!cropX.isFinite || !cropY.isFinite || rotation % 90 != 0 ||
      !pageWidth.isFinite ||
      !pageHeight.isFinite ||
      pageWidth <= 0 ||
      pageHeight <= 0 ||
      bounds.isEmpty ||
      !bounds.left.isFinite ||
      !bounds.top.isFinite ||
      !bounds.right.isFinite ||
      !bounds.bottom.isFinite ||
      bounds.left < 0 ||
      bounds.top < 0 ||
      bounds.right > 1 ||
      bounds.bottom > 1) {
    throw ArgumentError.value(
      bounds,
      'bounds',
      'must be a non-empty normalized page rectangle',
    );
  }
  // Undo clockwise display rotation before applying the CropBox origin.
  Offset toPdf(Offset point) {
    final x = point.dx, y = point.dy;
    final unit = switch (rotation % 360) {
      90 => Offset(y, x),
      180 => Offset(1 - x, y),
      270 => Offset(1 - y, 1 - x),
      _ => Offset(x, 1 - y),
    };
    return Offset(cropX + unit.dx * pageWidth, cropY + unit.dy * pageHeight);
  }
  final a = toPdf(bounds.topLeft);
  final b = toPdf(bounds.bottomRight);
  return pdfm.PdfRect.fromEdges(
    left: math.min(a.dx, b.dx),
    bottom: math.min(a.dy, b.dy),
    right: math.max(a.dx, b.dx),
    top: math.max(a.dy, b.dy),
  );
}

class PdfMarkupReply {
  PdfMarkupReply({
    String? id,
    required this.author,
    required this.contents,
    DateTime? createdAt,
  }) : id = id ?? _newMarkupId(),
       createdAt = createdAt ?? DateTime.now();

  final String id;
  final String author;
  final String contents;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'author': author,
    'contents': contents,
    'createdAt': createdAt.toIso8601String(),
  };

  factory PdfMarkupReply.fromJson(Map<String, dynamic> json) => PdfMarkupReply(
    id: json['id']?.toString(),
    author: (json['author'] ?? '').toString(),
    contents: (json['contents'] ?? '').toString(),
    createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()),
  );
}

class PdfMarkupQuad {
  PdfMarkupQuad(List<Offset> points) : points = List.unmodifiable(points) {
    if (points.length != 4) {
      throw ArgumentError.value(
        points.length,
        'points',
        'a quad needs 4 points',
      );
    }
  }

  final List<Offset> points;

  Map<String, dynamic> toJson() => {
    'points': points.map((point) => [point.dx, point.dy]).toList(),
  };

  factory PdfMarkupQuad.fromJson(Map<String, dynamic> json) => PdfMarkupQuad(
    (json['points'] as List).map((point) {
      final values = point as List;
      return Offset(
        (values[0] as num).toDouble(),
        (values[1] as num).toDouble(),
      );
    }).toList(),
  );
}

class PdfMarkupAppearance {
  const PdfMarkupAppearance({
    required this.strokeColor,
    this.fillColor,
    this.strokeWidth = 3,
    this.opacity = 1,
    this.fontSize = 13,
    this.rotation = 0,
  }) : assert(strokeWidth >= 0),
       assert(opacity >= 0 && opacity <= 1),
       assert(fontSize > 0);

  final int strokeColor;
  final int? fillColor;
  final double strokeWidth;
  final double opacity;
  final double fontSize;
  final double rotation;
}

class SavedMeasurement {
  const SavedMeasurement(this.value, this.unit, this.scale, this.depth, this.label);
  final double value;
  final String unit;
  final double scale;
  final double? depth;
  final String label;

  Map<String, dynamic> toJson() => {
    'value': value, 'unit': unit, 'scale': scale,
    if (depth != null) 'depth': depth, 'label': label,
  };

  static SavedMeasurement? decode(Object? data) {
    if (data is! Map) return null;
    if (data case {'value': num value, 'unit': String unit,
        'scale': num scale, 'label': String label}) {
      return SavedMeasurement(value.toDouble(), unit, scale.toDouble(),
          data['depth'] is num ? (data['depth'] as num).toDouble() : null, label);
    }
    return null;
  }
}

class BookMarkup {
  // Only a transient preview may borrow the active gesture's mutable list.
  BookMarkup({
    bool preview = false,
    String? id,
    required this.page,
    required this.kind,
    required List<Offset> points,
    this.color = 0xff185d9b,
    this.fillColor,
    this.width = 3,
    this.opacity = 1,
    this.fontSize = 13,
    this.rotation = 0,
    this.text = '',
    this.author = '',
    this.flags = 0,
    this.selectionId,
    this.measurement,
    this.layer = 'Default',
    List<PdfMarkupReply>? replies,
    List<PdfMarkupQuad>? quads,
  }) : id = id ?? _newMarkupId(),
       points = preview ? points : List.of(points),
       replies = List.of(replies ?? const []),
       quads = List.of(quads ?? const []) {
    if (page < 0) throw ArgumentError.value(page, 'page', 'must be >= 0');
    if (width < 0) throw ArgumentError.value(width, 'width', 'must be >= 0');
    if (opacity < 0 || opacity > 1) {
      throw ArgumentError.value(opacity, 'opacity', 'must be between 0 and 1');
    }
    if (fontSize <= 0) {
      throw ArgumentError.value(fontSize, 'fontSize', 'must be > 0');
    }
  }

  final String id;
  final int page;
  final String kind;
  final List<Offset> points;
  final int color;
  final int? fillColor;
  final double width;
  final double opacity;
  final double fontSize;
  final double rotation;
  final String text;
  final String author;
  final int flags;
  bool get hidden => flags & PdfMarkupOperations.flagHidden != 0;
  bool get protected =>
      flags &
          (PdfMarkupOperations.flagLocked | PdfMarkupOperations.flagReadOnly) !=
      0;
  bool get hasTextBox =>
      const {'note', 'callout', 'stamp', 'hyperlink'}.contains(kind);
  final SavedMeasurement? measurement;
  final String? selectionId;

  bool sharesSelectionWith(BookMarkup other) =>
      identical(this, other) ||
      (selectionId != null &&
          selectionId!.isNotEmpty &&
          selectionId == other.selectionId &&
          page == other.page &&
          hidden == other.hidden &&
          protected == other.protected);
  final String layer;
  final List<PdfMarkupReply> replies;
  final List<PdfMarkupQuad> quads;

  Rect? get bounds {
    final allPoints = <Offset>[
      ...points,
      for (final quad in quads) ...quad.points,
    ];
    if (allPoints.isEmpty) return null;
    var left = allPoints.first.dx;
    var top = allPoints.first.dy;
    var right = left;
    var bottom = top;
    for (final point in allPoints.skip(1)) {
      left = math.min(left, point.dx);
      top = math.min(top, point.dy);
      right = math.max(right, point.dx);
      bottom = math.max(bottom, point.dy);
    }
    return Rect.fromLTRB(left, top, right, bottom);
  }

  PdfMarkupAppearance get appearance => PdfMarkupAppearance(
    strokeColor: color,
    fillColor: fillColor,
    strokeWidth: width,
    opacity: opacity,
    fontSize: fontSize,
    rotation: rotation,
  );

  BookMarkup copyWith({
    String? newSelectionId,
    String? id,
    int? page,
    String? kind,
    List<Offset>? points,
    int? color,
    int? fillColor,
    double? width,
    double? opacity,
    double? fontSize,
    double? rotation,
    String? text,
    String? author,
    int? flags,
    String? layer,
    List<PdfMarkupReply>? replies,
    List<PdfMarkupQuad>? quads,
  }) => BookMarkup(
    id: id ?? this.id,
    page: page ?? this.page,
    kind: kind ?? this.kind,
    points: points ?? this.points,
    color: color ?? this.color,
    fillColor: fillColor ?? this.fillColor,
    width: width ?? this.width,
    opacity: opacity ?? this.opacity,
    fontSize: fontSize ?? this.fontSize,
    rotation: rotation ?? this.rotation,
    text: text ?? this.text,
    author: author ?? this.author,
    flags: flags ?? this.flags,
    measurement: measurement,
    selectionId: newSelectionId ?? (id == null ? selectionId : null),
    layer: layer ?? this.layer,
    replies: replies ?? this.replies,
    quads: quads ?? this.quads,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'page': page,
    'kind': kind,
    'points': points.map((point) => [point.dx, point.dy]).toList(),
    'quads': quads.map((quad) => quad.toJson()).toList(),
    'color': color,
    'fillColor': fillColor,
    'width': width,
    'opacity': opacity,
    'fontSize': fontSize,
    'rotation': rotation,
    'text': text,
    'author': author,
    'flags': flags,
    if (measurement != null) 'measurement': measurement!.toJson(),
    if (selectionId != null) 'selectionId': selectionId,
    'layer': layer,
    'replies': replies.map((reply) => reply.toJson()).toList(),
  };

  factory BookMarkup.fromJson(Map<String, dynamic> json) => BookMarkup(
    id: json['id']?.toString(),
    page: (json['page'] as num).toInt(),
    kind: (json['kind'] ?? 'ink').toString(),
    points: (json['points'] as List? ?? const [])
        .map(
          (point) => Offset(
            ((point as List)[0] as num).toDouble(),
            (point[1] as num).toDouble(),
          ),
        )
        .toList(),
    quads: (json['quads'] as List? ?? const [])
        .map((quad) => PdfMarkupQuad.fromJson(Map<String, dynamic>.from(quad)))
        .toList(),
    color: (json['color'] as num?)?.toInt() ?? 0xff185d9b,
    fillColor: (json['fillColor'] as num?)?.toInt(),
    width: (json['width'] as num?)?.toDouble() ?? 3,
    opacity: (json['opacity'] as num?)?.toDouble() ?? 1,
    fontSize: (json['fontSize'] as num?)?.toDouble() ?? 13,
    rotation: (json['rotation'] as num?)?.toDouble() ?? 0,
    text: (json['text'] ?? '').toString(),
    author: (json['author'] ?? '').toString(),
    flags: (json['flags'] as num?)?.toInt() ?? 0,
    measurement: SavedMeasurement.decode(json['measurement']),
    selectionId: json['selectionId'] as String?,
    layer: (json['layer'] ?? 'Default').toString(),
    replies: (json['replies'] as List? ?? const [])
        .map(
          (reply) => PdfMarkupReply.fromJson(Map<String, dynamic>.from(reply)),
        )
        .toList(),
  );
}

class PdfMarkupOperations {
  PdfMarkupOperations(this.annotations);

  static const int flagHidden = 1 << 0;
  static const int flagLocked = 1 << 1;
  static const int flagReadOnly = 1 << 2;
  static const int flagPrint = 1 << 3;

  final List<BookMarkup> annotations;

  BookMarkup createAnnotation({
    required int page,
    required String kind,
    required List<Offset> points,
    int color = 0xff185d9b,
    String text = '',
    String author = '',
  }) {
    final annotation = BookMarkup(
      page: page,
      kind: kind,
      points: points,
      color: color,
      text: text,
      author: author,
    );
    addAnnotation(annotation);
    return annotation;
  }

  void addAnnotation(BookMarkup annotation, {int? index}) {
    if (this.annotation(annotation.id) != null) {
      throw ArgumentError.value(annotation.id, 'annotation', 'duplicate id');
    }
    if (index == null) {
      annotations.add(annotation);
    } else {
      annotations.insert(
        index.clamp(0, annotations.length).toInt(),
        annotation,
      );
    }
  }

  bool removeAnnotation(String id) {
    final index = _indexOf(id);
    if (index < 0) return false;
    annotations.removeAt(index);
    return true;
  }

  BookMarkup? annotation(String id) {
    final index = _indexOf(id);
    return index < 0 ? null : annotations[index];
  }

  List<BookMarkup> onPage(int page) =>
      List.unmodifiable(annotations.where((item) => item.page == page));

  List<BookMarkup> intersecting(int page, Rect area) => List.unmodifiable(
    annotations.where((item) {
      final bounds = item.bounds;
      return item.page == page && bounds != null && bounds.overlaps(area);
    }),
  );

  BookMarkup? atPoint(int page, Offset point, {double tolerance = .04}) {
    for (final item in annotations.reversed) {
      final bounds = item.bounds;
      if (item.page == page &&
          bounds != null &&
          bounds.inflate(tolerance).contains(point)) {
        return item;
      }
    }
    return null;
  }

  Rect? boundingBox(String id) => annotation(id)?.bounds;

  bool containsPoint(String id, Offset point, {double tolerance = 0}) {
    final bounds = boundingBox(id);
    return bounds != null && bounds.inflate(tolerance).contains(point);
  }

  bool intersects(String id, Rect area) {
    final bounds = boundingBox(id);
    return bounds != null && bounds.overlaps(area);
  }

  void setContents(String id, String contents) =>
      _update(id, (item) => item.copyWith(text: contents));

  String? contents(String id) => annotation(id)?.text;

  void setAuthor(String id, String author) =>
      _update(id, (item) => item.copyWith(author: author));

  String? author(String id) => annotation(id)?.author;

  void setFlags(String id, int flags) =>
      _update(id, (item) => item.copyWith(flags: flags));

  int? flags(String id) => annotation(id)?.flags;

  PdfMarkupAppearance? getAppearance(String id) => annotation(id)?.appearance;

  void setAppearance(String id, PdfMarkupAppearance appearance) => _update(
    id,
    (item) => item.copyWith(
      color: appearance.strokeColor,
      fillColor: appearance.fillColor,
      width: appearance.strokeWidth,
      opacity: appearance.opacity,
      fontSize: appearance.fontSize,
      rotation: appearance.rotation,
    ),
  );

  int quadCount(String id) => annotation(id)?.quads.length ?? 0;

  PdfMarkupQuad? quadAt(String id, int index) {
    final item = annotation(id);
    if (item == null || index < 0 || index >= item.quads.length) return null;
    return item.quads[index];
  }

  void addQuad(String id, PdfMarkupQuad quad) =>
      _update(id, (item) => item.copyWith(quads: [...item.quads, quad]));

  bool removeQuad(String id, int index) {
    final item = annotation(id);
    if (item == null || index < 0 || index >= item.quads.length) return false;
    final quads = List<PdfMarkupQuad>.of(item.quads)..removeAt(index);
    _update(id, (current) => current.copyWith(quads: quads));
    return true;
  }

  PdfMarkupReply addReply(
    String id, {
    required String author,
    required String contents,
  }) {
    final reply = PdfMarkupReply(author: author, contents: contents);
    _update(id, (item) => item.copyWith(replies: [...item.replies, reply]));
    return reply;
  }

  List<PdfMarkupReply> replies(String id) =>
      List.unmodifiable(annotation(id)?.replies ?? const []);

  bool removeReply(String annotationId, String replyId) {
    final item = annotation(annotationId);
    if (item == null) return false;
    final replies = List<PdfMarkupReply>.of(item.replies)
      ..removeWhere((reply) => reply.id == replyId);
    if (replies.length == item.replies.length) return false;
    _update(annotationId, (current) => current.copyWith(replies: replies));
    return true;
  }

  // Preserve line spacing and keep a copy independent of the original group.
  List<BookMarkup> duplicateSelection(BookMarkup target) {
    final group = annotations.where(target.sharesSelectionWith).toList();
    if (group.isEmpty) return [];
    final bounds = group.map((m) => m.bounds).whereType<Rect>()
        .fold<Rect?>(null, (area, r) => area?.expandToInclude(r) ?? r);
    double shift(double start, double end) =>
        end <= .975 ? .025 : -math.min(.025, math.max(0.0, start));
    final delta = bounds == null ? Offset.zero :
        Offset(shift(bounds.left, bounds.right), shift(bounds.top, bounds.bottom));
    final selection = group.length > 1 ? _newMarkupId() : null;
    final temporary = PdfMarkupOperations(List.of(group));
    return [
      for (final item in group)
        temporary.copyAnnotation(item.id, offset: delta, newSelectionId: selection),
    ];
  }

  BookMarkup copyAnnotation(String id, {Offset offset = Offset.zero, String? newSelectionId}) {
    final source = annotation(id);
    if (source == null) {
      throw ArgumentError.value(id, 'id', 'unknown annotation');
    }
    final copy = source.copyWith(
      id: _newMarkupId(),
      newSelectionId: newSelectionId,
      points: source.points.map((point) => point + offset).toList(),
      quads: source.quads
          .map(
            (quad) => PdfMarkupQuad(
              quad.points.map((point) => point + offset).toList(),
            ),
          )
          .toList(),
      replies: source.replies
          .map(
            (reply) => PdfMarkupReply(
              author: reply.author,
              contents: reply.contents,
              createdAt: reply.createdAt,
            ),
          )
          .toList(),
    );
    addAnnotation(copy);
    return copy;
  }

  int _indexOf(String id) => annotations.indexWhere((item) => item.id == id);

  void _update(String id, BookMarkup Function(BookMarkup) update) {
    final index = _indexOf(id);
    if (index < 0) throw ArgumentError.value(id, 'id', 'unknown annotation');
    annotations[index] = update(annotations[index]);
  }
}

class InkStrokeModeler {
  InkStrokeModeler({this.minimumPointDistance = .0015});

  final double minimumPointDistance;
  final List<Offset> _rawPath = [];

  List<Offset> get rawPath => List.unmodifiable(_rawPath);

  double get optimizationAmount =>
      _rawPath.isEmpty ? 0 : 1 - optimizedPath.length / _rawPath.length;

  void addPoint(Offset point) {
    if (_rawPath.isNotEmpty &&
        (_rawPath.last - point).distance < minimumPointDistance) {
      return;
    }
    _rawPath.add(point);
  }

  List<Offset> get optimizedPath {
    if (_rawPath.length < 3) return List.unmodifiable(_rawPath);
    final result = <Offset>[_rawPath.first];
    for (var index = 1; index < _rawPath.length - 1; index++) {
      final before = _rawPath[index - 1];
      final current = _rawPath[index];
      final after = _rawPath[index + 1];
      result.add(
        Offset(
          before.dx * .2 + current.dx * .6 + after.dx * .2,
          before.dy * .2 + current.dy * .6 + after.dy * .2,
        ),
      );
    }
    result.add(_rawPath.last);
    return List.unmodifiable(result);
  }
}

String _newMarkupId() =>
    '${DateTime.now().microsecondsSinceEpoch}-${_markupIdCounter++}';

int _markupIdCounter = 0;
