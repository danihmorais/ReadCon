part of 'main.dart';

Iterable<List<BookMarkup>> readerMarkupGroups(Iterable<BookMarkup> marks) {
  final groups = <(int, String, bool, bool, bool), List<BookMarkup>>{};
  for (final mark in marks) {
    final selection = mark.selectionId;
    final grouped = selection != null && selection.isNotEmpty;
    final key = (mark.page, grouped ? selection : mark.id, grouped, mark.hidden, mark.protected);
    (groups[key] ??= []).add(mark);
  }
  return groups.values;
}

void retainVisibleAnnotations(Set<Object> selected, Iterable<Object> visible) {
  if (selected.isEmpty) return;
  final current = visible.toSet();
  selected.removeWhere((item) =>
      !current.contains(item) || (item is BookMarkup && item.protected));
}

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
      appMessages.emptySearchQuery,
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
      appMessages.unsupportedSearchTool,
    ),
  };
}

Future<void> _launchExternalTextSearch(
  BuildContext context,
  ReaderTool tool,
  String query,
) async {
  if (query.trim().isEmpty) return;
  final uri = externalSearchUri(tool, query);
  try {
    if (await openLibraryLink(uri)) return;
  } catch (error) {
    debugPrint('External search failed: $error');
  }
  if (!context.mounted) return;
  final strings = _appStrings(context);
  ScaffoldMessenger.of(context).showTimedNotice(
    SnackBar(
      content: Text(strings.browserPopupBlockedHint),
      action: SnackBarAction(
        label: strings.openButton,
        onPressed: () async {
          try {
            if (await launchUrl(uri)) return;
          } catch (error) {
            debugPrint('External search retry failed: $error');
          }
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showTimedNotice(
            SnackBar(content: Text(strings.uiUnableToOpenLink)),
          );
        },
      ),
    ),
  );
}

int compareSemanticVersions(String left, String right) {
  final pattern = RegExp(
    r'^v?(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)(?:-([0-9A-Za-z.-]+))?(?:\+[0-9A-Za-z.-]+)?$',
  );
  final leftMatch = pattern.firstMatch(left.trim());
  final rightMatch = pattern.firstMatch(right.trim());
  if (leftMatch == null || rightMatch == null) {
    throw FormatException(appMessages.invalidVersion, left);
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

  // Keep matches that begin on the previous page and extend onto this one.
  int seekPage(int pageStart) {
    var low = 0, high = starts.length;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      if (starts[mid] + length <= pageStart) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    _cursor = low;
    return low;
  }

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

double readerSpeechRate(String saved) {
  final rate = double.tryParse(saved);
  if (rate == null || !rate.isFinite) return 1;
  return rate.clamp(.25, 1.5).toDouble();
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
