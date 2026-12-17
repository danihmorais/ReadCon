part of 'main.dart';

class PdfHighlightBox {
  PdfHighlightBox({
    required this.page,
    required this.pageWidth,
    required this.pageHeight,
    required this.left,
    required this.bottom,
    required this.right,
    required this.top,
  });
  final int page;
  final double pageWidth, pageHeight, left, bottom, right, top;
  Map<String, dynamic> toJson() => {
    'page': page,
    'pageWidth': pageWidth,
    'pageHeight': pageHeight,
    'left': left,
    'bottom': bottom,
    'right': right,
    'top': top,
  };
  factory PdfHighlightBox.fromJson(Map<String, dynamic> j) => PdfHighlightBox(
    page: j['page'],
    pageWidth: (j['pageWidth'] as num).toDouble(),
    pageHeight: (j['pageHeight'] as num).toDouble(),
    left: (j['left'] as num).toDouble(),
    bottom: (j['bottom'] as num).toDouble(),
    right: (j['right'] as num).toDouble(),
    top: (j['top'] as num).toDouble(),
  );
}

class BookHighlight {
  BookHighlight({
    required this.start,
    required this.end,
    required this.quote,
    this.color = 0xffffeb3b,
    this.note = '',
    List<PdfHighlightBox>? pdfBoxes,
  }) : pdfBoxes = pdfBoxes ?? [];
  final int start, end;
  final String quote;
  int color;
  String note;
  final List<PdfHighlightBox> pdfBoxes;
  Map<String, dynamic> toJson() => {
    'start': start,
    'end': end,
    'quote': quote,
    'color': color,
    'note': note,
    'pdfBoxes': pdfBoxes.map((e) => e.toJson()).toList(),
  };
  factory BookHighlight.fromJson(Map<String, dynamic> j) => BookHighlight(
    start: j['start'] ?? 0,
    end: j['end'] ?? 0,
    quote: j['quote'] ?? '',
    color: j['color'] ?? 0xffffeb3b,
    note: j['note'] ?? '',
    pdfBoxes: (j['pdfBoxes'] as List? ?? [])
        .map((e) => PdfHighlightBox.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
  );
}

class BookImage {
  BookImage({
    required this.name,
    required this.page,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.data,
    this.rotation = 0,
  });
  final String name, data;
  final int page;
  final double x, y, width, height, rotation;

  BookImage copyWith({
    double? x,
    double? y,
    double? width,
    double? height,
    double? rotation,
  }) => BookImage(
    name: name,
    page: page,
    x: x ?? this.x,
    y: y ?? this.y,
    width: width ?? this.width,
    height: height ?? this.height,
    data: data,
    rotation: rotation ?? this.rotation,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'page': page,
    'x': x,
    'y': y,
    'width': width,
    'height': height,
    'rotation': rotation,
    'data': data,
  };
  factory BookImage.fromJson(Map<String, dynamic> j) => BookImage(
    name: j['name'] ?? 'image',
    page: j['page'],
    x: (j['x'] as num).toDouble(),
    y: (j['y'] as num).toDouble(),
    width: (j['width'] as num).toDouble(),
    height: (j['height'] as num).toDouble(),
    data: j['data'],
    rotation: (j['rotation'] as num?)?.toDouble() ?? 0,
  );
}

class BookTextAnnotation {
  BookTextAnnotation({
    required this.page,
    required this.pageWidth,
    required this.pageHeight,
    required this.x,
    required this.y,
    required this.width,
    required this.fontSize,
    required this.text,
    this.color = 0xff202020,
    this.rotation = 0,
  });

  final int page;
  final double pageWidth, pageHeight, x, y, width, fontSize, rotation;
  final String text;
  final int color;

  BookTextAnnotation copyWith({
    double? x,
    double? y,
    double? width,
    double? fontSize,
    double? rotation,
    String? text,
  }) => BookTextAnnotation(
    page: page,
    pageWidth: pageWidth,
    pageHeight: pageHeight,
    x: x ?? this.x,
    y: y ?? this.y,
    width: width ?? this.width,
    fontSize: fontSize ?? this.fontSize,
    text: text ?? this.text,
    color: color,
    rotation: rotation ?? this.rotation,
  );

  Map<String, dynamic> toJson() => {
    'page': page,
    'pageWidth': pageWidth,
    'pageHeight': pageHeight,
    'x': x,
    'y': y,
    'width': width,
    'fontSize': fontSize,
    'text': text,
    'color': color,
    'rotation': rotation,
  };

  factory BookTextAnnotation.fromJson(Map<String, dynamic> json) =>
      BookTextAnnotation(
        page: (json['page'] as num).toInt(),
        pageWidth: (json['pageWidth'] as num).toDouble(),
        pageHeight: (json['pageHeight'] as num).toDouble(),
        x: (json['x'] as num).toDouble(),
        y: (json['y'] as num).toDouble(),
        width: (json['width'] as num).toDouble(),
        fontSize: (json['fontSize'] as num?)?.toDouble() ?? 18,
        text: (json['text'] ?? '').toString(),
        color: (json['color'] as num?)?.toInt() ?? 0xff202020,
        rotation: (json['rotation'] as num?)?.toDouble() ?? 0,
      );
}

class _DriveResponse {
  const _DriveResponse(this.statusCode, this.body, this.etag, this.location);
  final int statusCode;
  final Uint8List body;
  final String? etag;
  final String? location;
  String get text => utf8.decode(body, allowMalformed: true);
}

class BookFlashcard {
  BookFlashcard({required this.front, required this.back});
  String front, back;
  Map<String, dynamic> toJson() => {'front': front, 'back': back};
  factory BookFlashcard.fromJson(Map<String, dynamic> j) =>
      BookFlashcard(front: j['front'], back: j['back']);
}

class InkStroke {
  InkStroke({
    required this.page,
    required this.points,
    this.color = 0xff202020,
    this.width = 3,
  });
  final int page;
  final List<Offset> points;
  final int color;
  final double width;
  Map<String, dynamic> toJson() => {
    'page': page,
    'color': color,
    'width': width,
    'points': points.map((p) => [p.dx, p.dy]).toList(),
  };
  factory InkStroke.fromJson(Map<String, dynamic> j) => InkStroke(
    page: j['page'],
    color: j['color'] ?? 0x66ffeb3b,
    width: (j['width'] as num?)?.toDouble() ?? 23,
    points: (j['points'] as List)
        .map((p) => Offset((p[0] as num).toDouble(), (p[1] as num).toDouble()))
        .toList(),
  );
}

class BookAudioNote {
  BookAudioNote({
    required this.id,
    required this.page,
    required this.data,
    required this.durationMs,
    this.name = '',
    this.mimeType = 'audio/mp4',
  });

  final String id;
  final int page;
  final String data;
  final int durationMs;
  final String name;
  final String mimeType;

  Map<String, dynamic> toJson() => {
    'id': id,
    'page': page,
    'data': data,
    'durationMs': durationMs,
    'name': name,
    'mimeType': mimeType,
  };

  factory BookAudioNote.fromJson(Map<String, dynamic> json) => BookAudioNote(
    id: (json['id'] ?? '').toString(),
    page: (json['page'] as num).toInt(),
    data: (json['data'] ?? '').toString(),
    durationMs: (json['durationMs'] as num?)?.toInt() ?? 0,
    name: (json['name'] ?? '').toString(),
    mimeType: (json['mimeType'] ?? 'audio/mp4').toString(),
  );
}

enum ReaderTool {
  ink,
  highlighter,
  eraser,
  lassoSelect,
  textSelect,
  eraserSelect,
  select,
  pan,
  line,
  arrow,
  polyLine,
  rectangle,
  ellipse,
  polygon,
  cloud,
  tape,
  laserPointer,
  text,
  callout,
  textHighlight,
  textUnderline,
  textSquiggly,
  textStrike,
  textCleaner,
  note,
  pin,
  markupLibrary,
  image,
  imgFromCamera,
  hyperlink,
  audio,
  snapshot,
  bookmark,
  signature,
  stamp,
  calibration,
  length,
  perimeter,
  polyLength,
  area,
  volume,
  rectangleArea,
  redaction,
}

ReaderTool? readerToolFromName(String? name) {
  if (name == null) return null;
  if (name == ReaderTool.eraser.name) return ReaderTool.eraserSelect;
  for (final tool in ReaderTool.values) {
    if (tool.name == name) return tool;
  }
  return null;
}

extension ReaderToolDetails on ReaderTool {
  bool get isMarkupSelection =>
      this == ReaderTool.select || this == ReaderTool.lassoSelect;

  String localizedLabel(AppLocalizations strings) {
    return switch (this) {
      ReaderTool.ink => strings.toolPen,
      ReaderTool.highlighter => strings.toolFreeHighlighter,
      ReaderTool.eraser => strings.toolEraser,
      ReaderTool.lassoSelect => strings.toolLassoSelection,
      ReaderTool.textSelect => strings.toolSelectText,
      ReaderTool.eraserSelect => strings.toolEraseSelection,
      ReaderTool.select => strings.toolSelectMarkup,
      ReaderTool.pan => strings.toolMovePage,
      ReaderTool.line => strings.toolLine,
      ReaderTool.arrow => strings.toolArrow,
      ReaderTool.polyLine => strings.toolPolyline,
      ReaderTool.rectangle => strings.toolRectangle,
      ReaderTool.ellipse => strings.toolEllipse,
      ReaderTool.polygon => strings.toolPolygon,
      ReaderTool.cloud => strings.toolCloud,
      ReaderTool.tape => strings.toolLinearMeasure,
      ReaderTool.laserPointer => strings.toolLaserPointer,
      ReaderTool.text => strings.toolInsertText,
      ReaderTool.callout => strings.toolCallout,
      ReaderTool.textHighlight => strings.toolHighlightText,
      ReaderTool.textUnderline => strings.toolUnderlineText,
      ReaderTool.textSquiggly => strings.toolWavyUnderline,
      ReaderTool.textStrike => strings.toolStrikethroughText,
      ReaderTool.textCleaner => strings.toolClearTextMarkups,
      ReaderTool.note => strings.toolNote,
      ReaderTool.pin => strings.toolPin,
      ReaderTool.markupLibrary => strings.toolMarkupLibrary,
      ReaderTool.image || ReaderTool.imgFromCamera => strings.toolInsertImage,
      ReaderTool.hyperlink => strings.toolHyperlink,
      ReaderTool.audio => strings.toolAudioNote,
      ReaderTool.snapshot => strings.toolCapturePage,
      ReaderTool.bookmark => strings.toolBookmark,
      ReaderTool.signature => strings.toolSignature,
      ReaderTool.stamp => strings.toolStamp,
      ReaderTool.calibration => strings.toolCalibrateMeasurement,
      ReaderTool.length => strings.toolMeasureLength,
      ReaderTool.perimeter => strings.toolMeasurePerimeter,
      ReaderTool.polyLength => strings.toolMeasurePolyline,
      ReaderTool.area => strings.toolMeasureArea,
      ReaderTool.volume => strings.toolMeasureVolume,
      ReaderTool.rectangleArea => strings.toolMeasureRectangleArea,
      ReaderTool.redaction => strings.toolRedactSafely,
    };
  }

  IconData get icon => switch (this) {
    ReaderTool.ink => Icons.draw_outlined,
    ReaderTool.highlighter => Icons.brush_outlined,
    ReaderTool.eraser => Icons.auto_fix_normal_outlined,
    ReaderTool.lassoSelect => Icons.gesture,
    ReaderTool.textSelect => Icons.short_text,
    ReaderTool.eraserSelect => Icons.backspace_outlined,
    ReaderTool.select => Icons.select_all,
    ReaderTool.pan => Icons.pan_tool_outlined,
    ReaderTool.line => Icons.horizontal_rule,
    ReaderTool.arrow => Icons.arrow_outward,
    ReaderTool.polyLine => Icons.polyline,
    ReaderTool.rectangle => Icons.crop_din,
    ReaderTool.ellipse => Icons.circle_outlined,
    ReaderTool.polygon => Icons.change_history,
    ReaderTool.cloud => Icons.cloud_outlined,
    ReaderTool.tape => Icons.timeline,
    ReaderTool.laserPointer => Icons.flare,
    ReaderTool.text => Icons.text_fields,
    ReaderTool.callout => Icons.chat_bubble_outline,
    ReaderTool.textHighlight => Icons.highlight,
    ReaderTool.textUnderline => Icons.format_underlined,
    ReaderTool.textSquiggly => Icons.waves,
    ReaderTool.textStrike => Icons.format_strikethrough,
    ReaderTool.textCleaner => Icons.cleaning_services_outlined,
    ReaderTool.note => Icons.sticky_note_2_outlined,
    ReaderTool.pin => Icons.push_pin_outlined,
    ReaderTool.markupLibrary => Icons.library_books_outlined,
    ReaderTool.image => Icons.image_outlined,
    ReaderTool.imgFromCamera => Icons.add_a_photo_outlined,
    ReaderTool.hyperlink => Icons.link,
    ReaderTool.audio => Icons.mic_none,
    ReaderTool.snapshot => Icons.photo_camera_outlined,
    ReaderTool.bookmark => Icons.bookmark_border,
    ReaderTool.signature => Icons.draw,
    ReaderTool.stamp => Icons.approval_outlined,
    ReaderTool.calibration => Icons.straighten,
    ReaderTool.length => Icons.square_foot,
    ReaderTool.perimeter => Icons.crop_free,
    ReaderTool.polyLength => Icons.route,
    ReaderTool.area => Icons.grid_on,
    ReaderTool.volume => Icons.view_in_ar,
    ReaderTool.rectangleArea => Icons.area_chart,
    ReaderTool.redaction => Icons.visibility_off_outlined,
  };
}

class Book {
  Book({
    required this.name,
    required this.ext,
    required this.data,
    this.progress = 0,
    this.currentPage,
    this.note = '',
    List<BookHighlight>? highlights,
    List<BookFlashcard>? flashcards,
    List<InkStroke>? inkStrokes,
    List<BookMarkup>? markups,
    List<int>? bookmarks,
    Map<int, double>? calibrationScales,
    String? pdfOriginalData,
    List<BookImage>? images,
    List<BookTextAnnotation>? textAnnotations,
    List<BookAudioNote>? audioNotes,
  }) : highlights = highlights ?? [],
       flashcards = flashcards ?? [],
       inkStrokes = inkStrokes ?? [],
       markups = markups ?? [],
       bookmarks = bookmarks ?? [],
       calibrationScales = calibrationScales ?? {},
       pdfOriginalData = pdfOriginalData ?? (ext == 'pdf' ? data : null),
       images = images ?? [],
       textAnnotations = textAnnotations ?? [],
       audioNotes = audioNotes ?? [];
  String name, ext, data, note;
  String? pdfOriginalData;
  double progress;
  int? currentPage;
  final List<BookHighlight> highlights;
  final List<BookFlashcard> flashcards;
  final List<InkStroke> inkStrokes;
  final List<BookMarkup> markups;
  final List<int> bookmarks;
  final Map<int, double> calibrationScales;
  final List<BookImage> images;
  final List<BookTextAnnotation> textAnnotations;
  final List<BookAudioNote> audioNotes;
  Map<String, dynamic> toJson({bool includeAudioNotes = true}) => {
    'name': name,
    'ext': ext,
    'data': data,
    'pdfOriginalData': pdfOriginalData,
    'images': images.map((e) => e.toJson()).toList(),
    'textAnnotations': textAnnotations.map((e) => e.toJson()).toList(),
    if (includeAudioNotes)
      'audioNotes': audioNotes.map((e) => e.toJson()).toList(),
    'progress': progress,
    'currentPage': currentPage,
    'note': note,
    'highlights': highlights.map((h) => h.toJson()).toList(),
    'flashcards': flashcards.map((c) => c.toJson()).toList(),
    'inkStrokes': inkStrokes.map((s) => s.toJson()).toList(),
    'markups': markups.map((markup) => markup.toJson()).toList(),
    'bookmarks': bookmarks,
    'calibrationScales': calibrationScales.map(
      (page, scale) => MapEntry(page.toString(), scale),
    ),
  };
  factory Book.fromJson(Map<String, dynamic> j) => Book(
    name: j['name'],
    ext: j['ext'],
    data: j['data'],
    pdfOriginalData: j['pdfOriginalData'],
    images: (j['images'] as List? ?? [])
        .map((e) => BookImage.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    textAnnotations: (j['textAnnotations'] as List? ?? [])
        .map((e) => BookTextAnnotation.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    audioNotes: (j['audioNotes'] as List? ?? [])
        .map((e) => BookAudioNote.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    progress: (j['progress'] as num?)?.toDouble() ?? 0,
    currentPage: (j['currentPage'] as num?)?.toInt(),
    note: j['note'] ?? '',
    highlights: (j['highlights'] as List? ?? [])
        .map((h) => BookHighlight.fromJson(Map<String, dynamic>.from(h)))
        .toList(),
    flashcards: (j['flashcards'] as List? ?? [])
        .map((c) => BookFlashcard.fromJson(Map<String, dynamic>.from(c)))
        .toList(),
    inkStrokes: (j['inkStrokes'] as List? ?? [])
        .map((s) => InkStroke.fromJson(Map<String, dynamic>.from(s)))
        .toList(),
    markups: (j['markups'] as List? ?? [])
        .map((markup) => BookMarkup.fromJson(Map<String, dynamic>.from(markup)))
        .toList(),
    bookmarks: (j['bookmarks'] as List? ?? [])
        .map((page) => (page as num).toInt())
        .toList(),
    calibrationScales: (j['calibrationScales'] as Map? ?? const {}).map(
      (page, scale) =>
          MapEntry(int.parse(page.toString()), (scale as num).toDouble()),
    ),
  );
}
