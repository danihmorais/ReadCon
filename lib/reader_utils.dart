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
    throw ArgumentError.value(selectedText, 'selectedText', 'Must not be empty.');
  }
  return switch (tool) {
    ReaderTool.searchGoogle => Uri.https(
      'www.google.com',
      '/search',
      {'q': query},
    ),
    ReaderTool.searchChatGpt => Uri.https(
      'chatgpt.com',
      '/',
      {'q': query},
    ),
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

List<int> findTextOccurrences(String source, String query) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return const [];
  final searchable = source.toLowerCase();
  final matches = <int>[];
  var cursor = 0;
  while (cursor <= searchable.length - needle.length) {
    final position = searchable.indexOf(needle, cursor);
    if (position < 0) break;
    matches.add(position);
    cursor = position + 1;
  }
  return matches;
}
