part of 'main.dart';

bool isStylusButtonPressed(PointerDeviceKind kind, int buttons) =>
    (kind == PointerDeviceKind.stylus ||
        kind == PointerDeviceKind.invertedStylus) &&
    (buttons & (kPrimaryStylusButton | kSecondaryStylusButton)) != 0;

bool shouldRouteMarkupToolPointer(
  PointerDeviceKind kind, {
  required bool stylusMode,
}) =>
    !stylusMode ||
    kind == PointerDeviceKind.stylus ||
    kind == PointerDeviceKind.invertedStylus;

bool isTextMarkupTool(ReaderTool? tool) => {
  ReaderTool.textHighlight,
  ReaderTool.textUnderline,
  ReaderTool.textSquiggly,
  ReaderTool.textStrike,
}.contains(tool);

bool isTransientMeasurementTool(ReaderTool tool) => {
  ReaderTool.tape,
  ReaderTool.length,
  ReaderTool.perimeter,
  ReaderTool.polyLength,
  ReaderTool.area,
  ReaderTool.volume,
  ReaderTool.rectangleArea,
}.contains(tool);

const externalSearchActions = [
  ReaderTool.searchGoogle,
  ReaderTool.searchChatGpt,
];

bool isExternalSearchTool(ReaderTool? tool) =>
    externalSearchActions.contains(tool);

bool isNativeTextSelectionTool(ReaderTool? tool) =>
    tool == ReaderTool.textSelect || isTextMarkupTool(tool);

Uri externalSearchUri(ReaderTool tool, String selectedText) {
  final query = selectedText.trim();
  if (query.isEmpty) {
    throw ArgumentError.value(
      selectedText,
      'selectedText',
      'Must not be empty.',
    );
  }
  return switch (tool) {
    ReaderTool.searchGoogle => Uri.https('www.google.com', '/search', {
      'q': query,
    }),
    ReaderTool.searchChatGpt => Uri.https('chatgpt.com', '/', {'q': query}),
    _ => throw ArgumentError.value(
      tool,
      'tool',
      'Tool does not search external services.',
    ),
  };
}

int compareSemanticVersions(String left, String right) {
  final pattern = RegExp(
    r'^v?(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)(?:-([0-9A-Za-z.-]+))?(?:\+[0-9A-Za-z.-]+)?$',
  );
  final leftMatch = pattern.firstMatch(left.trim());
  final rightMatch = pattern.firstMatch(right.trim());
  if (leftMatch == null || rightMatch == null) {
    throw FormatException('Invalid version. Use the X.Y.Z format.', left);
  }

  for (var i = 1; i <= 3; i++) {
    final comparison = int.parse(leftMatch.group(i)!)
        .compareTo(int.parse(rightMatch.group(i)!));
    if (comparison != 0) return comparison;
  }

  final leftPrerelease = leftMatch.group(4);
  final rightPrerelease = rightMatch.group(4);
  if (leftPrerelease == null && rightPrerelease == null) return 0;
  if (leftPrerelease == null) return 1;
  if (rightPrerelease == null) return -1;

  final leftParts = leftPrerelease.split('.');
  final rightParts = rightPrerelease.split('.');
  for (var i = 0; i < leftParts.length || i < rightParts.length; i++) {
    if (i >= leftParts.length) return -1;
    if (i >= rightParts.length) return 1;
    final leftPart = leftParts[i];
    final rightPart = rightParts[i];
    if (leftPart == rightPart) continue;

    final leftNumber = int.tryParse(leftPart);
    final rightNumber = int.tryParse(rightPart);
    if (leftNumber != null && rightNumber != null) {
      return leftNumber.compareTo(rightNumber);
    }
    if (leftNumber != null) return -1;
    if (rightNumber != null) return 1;
    return leftPart.compareTo(rightPart);
  }
  return 0;
}

class TextOccurrenceCursor {
  TextOccurrenceCursor(this.starts, this.length, int selected)
      : active = selected < 0 ? null : starts.elementAtOrNull(selected);

  final List<int> starts;
  final int length;
  final int? active;
  int _cursor = 0;

  int match(int start, int end) {
    while (_cursor < starts.length && starts[_cursor] + length <= start) {
      _cursor++;
    }
    final selected = active;
    if (selected != null && selected <= start && selected + length >= end) return 2;
    if (_cursor >= starts.length || starts[_cursor] > start || starts[_cursor] + length < end) return 0;
    return 1;
  }
}

List<int> findTextOccurrences(String source, String query) {
  final needle = query.trim();
  if (needle.isEmpty) return const [];
  final pattern = RegExp(
    '(?=${RegExp.escape(needle)})',
    caseSensitive: false,
    unicode: true,
  );
  return [for (final match in pattern.allMatches(source)) match.start];
}

int compareComicPaths(String a, String b) {
  final parts = RegExp(r'\d+|\D+');
  final left = parts.allMatches(a.toLowerCase()).iterator;
  final right = parts.allMatches(b.toLowerCase()).iterator;
  while (left.moveNext()) {
    if (!right.moveNext()) return 1;
    final x = left.current[0]!, y = right.current[0]!;
    final i = int.tryParse(x), j = int.tryParse(y);
    final order = i != null && j != null ? i.compareTo(j) : x.compareTo(y);
    if (order != 0) return order;
  }
  return right.moveNext() ? -1 : a.compareTo(b);
}

String readerHtmlText(String source) {
  final body = html.parse(source).body;
  if (body == null) return '';
  for (final node in body.querySelectorAll('style,script')) {
    node.remove();
  }
  for (final node in body.querySelectorAll(
    'p,div,li,h1,h2,h3,h4,h5,h6,br,tr',
  )) {
    node.append(dom.Text(' '));
  }
  return body.text.replaceAll(RegExp(r'\s+'), ' ').trim();
}

String epubReadingText(Archive archive) {
  String read(String path) {
    final file = archive.findFile(path);
    if (file == null) throw FormatException('EPUB: $path');
    return utf8.decode(file.content, allowMalformed: true);
  }

  Iterable<xml.XmlElement> elements(xml.XmlDocument doc, String name) => doc
      .descendants
      .whereType<xml.XmlElement>()
      .where((e) => e.name.local == name);
  final chapters = <String>[];
  if (archive.findFile('META-INF/container.xml') != null) {
    final container = xml.XmlDocument.parse(read('META-INF/container.xml'));
    final path = elements(
      container,
      'rootfile',
    ).first.getAttribute('full-path')!;
    final package = xml.XmlDocument.parse(read(path));
    final base = Uri(path: path);
    final items = {
      for (final e in elements(package, 'item')) e.getAttribute('id'): e,
    };
    for (final ref in elements(package, 'itemref')) {
      final item = items[ref.getAttribute('idref')];
      final href = item?.getAttribute('href');
      if (href == null) throw const FormatException('EPUB: spine');
      chapters.add(base.resolve(href).pathSegments.join('/'));
    }
  }
  if (chapters.isEmpty) {
    chapters.addAll(
      archive.files
          .where(
            (f) =>
                f.isFile &&
                RegExp(r'\.x?html?$', caseSensitive: false).hasMatch(f.name),
          )
          .map((f) => f.name),
    );
  }
  return chapters.map((p) => readerHtmlText(read(p))).join('\n');
}

Iterable<String> speechChunks(String text) sync* {
  const limit = 140;
  final separator = RegExp(r'[.!?;:\n]');
  var offset = 0;
  while (offset < text.length) {
    var end = math.min(offset + limit, text.length);
    if (end < text.length) {
      final sample = text.substring(offset, end);
      var split = sample.lastIndexOf(separator);
      if (split < limit ~/ 3) split = sample.lastIndexOf(' ');
      if (split > 0) end = offset + split + 1;
      if (text.codeUnitAt(end - 1) >= 0xd800 &&
          text.codeUnitAt(end - 1) <= 0xdbff) {
        end--;
      }
    }
    final part = text.substring(offset, end).trim();
    if (part.isNotEmpty &&
        RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(part)) {
      yield part;
    }
    offset = end;
  }
}

BookImage fitBookImage(BookImage image, Size page, {
  double scale = 1,
  double rotation = 0,
  Offset delta = Offset.zero,
}) {
  if (image.width <= 0 || image.height <= 0 || page.isEmpty) return image;
  final angle = image.rotation + rotation;
  final c = math.cos(angle).abs(), s = math.sin(angle).abs();
  final w = c * image.width + s * image.height;
  final h = s * image.width + c * image.height;
  final minScale = math.min(1.0, 28.0 / math.max(image.width, image.height));
  final factor = math.min(math.max(scale, minScale), math.min(page.width / w, page.height / h));
  final halfW = math.min(page.width, w * factor) / 2;
  final halfH = math.min(page.height, h * factor) / 2;
  final x = (image.x + image.width / 2 + delta.dx).clamp(halfW, page.width - halfW);
  final y = (image.y + image.height / 2 + delta.dy).clamp(halfH, page.height - halfH);
  return image.copyWith(
    x: x - image.width * factor / 2,
    y: y - image.height * factor / 2,
    width: image.width * factor,
    height: image.height * factor,
    rotation: angle,
  );
}

List<InkStroke> splitInkPages(InkStroke stroke) {
  final source = stroke.points;
  if (source.every((p) => p.dy >= 0 && p.dy <= 1)) return [stroke];
  final result = <InkStroke>[];
  final variable = stroke.widthFactors.length == source.length;
  double width(int i) => variable ? stroke.widthFactors[i] : 1;
  var page = 0;
  var points = [source.first];
  var widths = [width(0)];
  void emit() {
    if (points.length < 2 || points.every((p) => p == points.first)) return;
    result.add(InkStroke(
      page: stroke.page + page,
      color: stroke.color,
      width: stroke.width,
      points: points,
      widthFactors: variable ? widths : const [],
    ));
  }
  for (var i = 1; i < source.length; i++) {
    final a = source[i - 1], b = source[i];
    while (b.dy < page || b.dy > page + 1) {
      final down = b.dy > page + 1;
      final edge = down ? page + 1 : page;
      final t = (edge - a.dy) / (b.dy - a.dy);
      final x = a.dx + t * (b.dx - a.dx);
      final factor = width(i - 1) + t * (width(i) - width(i - 1));
      points.add(Offset(x, down ? 1 : 0));
      widths.add(factor);
      emit();
      page += down ? 1 : -1;
      points = [Offset(x, down ? 0 : 1)];
      widths = [factor];
    }
    points.add(Offset(b.dx, b.dy - page));
    widths.add(width(i));
  }
  emit();
  return result;
}

/// Sorted intervals with prefix maxima keep long overlaps crossing a page.
class ReaderHighlightIndex {
  List<(BookHighlight, String, int)> _inputs = [];
  List<BookHighlight> _sorted = [];
  final _ends = <int>[];

  bool update(List<BookHighlight> marks) {
    if (_inputs.length == marks.length) {
      var same = true;
      for (var i = 0; i < marks.length; i++) {
        final m = marks[i];
        final old = _inputs[i];
        if (old.$1 != m || old.$2 != m.style || old.$3 != m.color) {
          same = false;
          break;
        }
      }
      if (same) return false;
    }
    _inputs = [for (final m in marks) (m, m.style, m.color)];
    _sorted = [...marks]..sort((a, b) => a.start.compareTo(b.start));
    _ends.clear();
    for (final m in _sorted) {
      _ends.add(_ends.isEmpty ? m.end : math.max(_ends.last, m.end));
    }
    return true;
  }

  List<BookHighlight> range(int start, int end) {
    var lo = 0, hi = _ends.length;
    while (lo < hi) {
      final mid = (lo + hi) ~/ 2;
      if (_ends[mid] <= start) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return [
      for (var i = lo; i < _sorted.length && _sorted[i].start < end; i++)
        if (_sorted[i].end > start) _sorted[i],
    ];
  }
}

class ReaderGraphicsIndex {
  ReaderGraphicsIndex(List<BookMarkup> items) {
    for (final (i, item) in items.indexed) {
      (_pages[item.page] ??= []).add(item);
      _order[item] = i;
    }
  }
  final _pages = <int, List<BookMarkup>>{};
  final _order = <BookMarkup, int>{};
  final _windows = <int, List<BookMarkup>>{};
  List<BookMarkup> page(int index) => _pages[index] ?? const [];
  // Preserve z-order for callouts extending past a page boundary.
  List<BookMarkup> window(int first) {
    if (_windows.length >= 4 && !_windows.containsKey(first)) _windows.clear();
    return _windows.putIfAbsent(first, () => [
      for (var p = first - 1; p <= first + 2; p++) ...page(p),
    ]..sort((a, b) => _order[a]!.compareTo(_order[b]!)));
  }
}
