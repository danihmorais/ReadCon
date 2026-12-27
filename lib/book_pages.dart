part of 'main.dart';

typedef _ReadLayer = Future<String?> Function(String key);

class BookPages {
  static final _states = Expando<BookPages>();
  static BookPages of(Book book) => _states[book] ??= BookPages();
  static const fields = ['inkStrokes', 'highlights', 'markups', 'textAnnotations', 'images'];
  Map<String, dynamic>? index;
  bool pending = false;
  Future<void>? _loading;
  String? row;
  String? savedPosition;
  Object? _metadata;

  static Object metadata(Book b) => (
    b.name, b.collection, b.folderPath, b.favorite, b.note, b.progress,
    b.currentPage, b.textOffset, b.pdfOutputDirty, b.pdfOutputStorageId,
  );

  static String key(Book b, String page) => 'readcon_layers:${b.storageId}:$page';

  Iterable<String> keys(Book b) =>
      (index?['pages'] as Map? ?? const {}).keys.cast<String>().map((p) => key(b, p));

  List<String>? get digests => pending ? (index!['keys'] as List).cast<String>() : null;
  int get highlightCount => (index!['order']['highlights'] as List).length;

  void attach(Book b, String saved, Map<String, dynamic>? data) {
    row = saved;
    savedPosition = b.encodedPosition;
    _metadata = metadata(b);
    index = data;
    pending = data != null;
    if (data != null) {
      if (data['pages'] is! Map || data['keys'] is! List || data['order'] is! Map ||
          (data['pages'] as Map).entries.any((e) =>
              e.key is! String || int.tryParse(e.key) == null || e.value is! String ||
              !RegExp(r'^[a-f0-9]{64}$').hasMatch(e.value)) ||
          (data['keys'] as List).any((key) => key is! String)) {
        throw FormatException(appMessages.invalidBook);
      }
      for (final field in fields) {
        final sequence = data['order'][field];
        if (sequence is! List || sequence.any((key) => !(data['pages'] as Map).containsKey(key))) {
          throw FormatException(appMessages.invalidBook);
        }
      }
    }
  }

  Future<String> read(Book book, String page, _ReadLayer readLayer) async {
    final source = await readLayer(key(book, page));
    if (source == null || sha256.convert(utf8.encode(source)).toString() != index!['pages'][page]) {
      throw FormatException(appMessages.corruptBlock);
    }
    return source;
  }

  static Map<String, dynamic> combine(Map order, Map<String, dynamic> pages) {
    final result = <String, dynamic>{};
    for (final field in fields) {
      final offsets = <String, int>{};
      final items = <dynamic>[];
      for (final page in order[field] as List) {
        final i = offsets[page] ?? 0;
        items.add(pages[page][field][i]);
        offsets[page] = i + 1;
      }
      for (final entry in pages.entries) {
        if ((entry.value[field] as List? ?? []).length != (offsets[entry.key] ?? 0)) {
          throw FormatException(appMessages.invalidBook);
        }
      }
      result[field] = items;
    }
    return result;
  }

  Future<void> load(Book book, _ReadLayer readLayer) =>
      _loading ??= _load(book, readLayer).whenComplete(() => _loading = null);

  Future<void> _load(Book b, _ReadLayer readLayer) async {
    if (!pending) return;
    final pages = <String, dynamic>{};
    for (final page in (index!['pages'] as Map).keys.cast<String>()) {
      pages[page] = jsonDecode(await read(b, page, readLayer));
      if (pages.length % 8 == 0) await Future<void>.delayed(Duration.zero);
    }
    final data = Book.fromJson({
      'name': b.name, 'ext': b.ext, 'storageId': b.storageId,
      ...combine(index!['order'], pages),
    });
    b.inkStrokes.addAll(data.inkStrokes);
    b.highlights.addAll(data.highlights);
    b.markups.addAll(data.markups);
    b.textAnnotations.addAll(data.textAnnotations);
    b.images.addAll(data.images);
    pending = false;
    _snapshot = _groups(b);
  }

  Map<String, Map<String, List<Object>>> _snapshot = {};
  final _highlightKeys = <BookHighlight, String>{};

  static Map<String, Map<String, List<Object>>> _groups(Book b, [Map<String,List<String>>? order]) {
    final groups = <String, Map<String, List<Object>>>{};
    void collect<T extends Object>(String field, List<T> values, int Function(T) pageOf) {
      final sequence = <String>[];
      for (final item in values) {
        final page = pageOf(item).toString();
        ((groups[page] ??= {})[field] ??= []).add(item);
        sequence.add(page);
      }
      order?[field] = sequence;
    }
    collect('inkStrokes', b.inkStrokes, (v) => v.page);
    collect('markups', b.markups, (v) => v.page);
    collect('images', b.images, (v) => v.page);
    collect('textAnnotations', b.textAnnotations, (v) => v.page);
    collect('highlights', b.highlights, (v) => v.pdfBoxes.firstOrNull?.page ?? -1);
    return groups;
  }

  ({String row, void Function() commit}) prepare(Book b, Map<String,Object?> changes,
      AnnotationDigests hashes, {bool dirty = false, bool paged = kIsWeb}) {
    final signature = metadata(b);
    final position = b.encodedPosition;
    if (!dirty && row != null && signature == _metadata) {
      return (row: row!, commit: () {});
    }
    var next = index;
    final order = <String,List<String>>{};
    final groups = paged && !pending ? _groups(b, order) : null;
    final highlightKeys = <BookHighlight,String>{};
    if (groups != null) {
      final pages = <String,String>{};
      final old = index?['pages'] as Map? ?? const {};
      for (final h in b.highlights) {
        highlightKeys[h] = hashes.key(b.storageId, h);
      }
      for (final entry in groups.entries) {
        final page = entry.key;
        final previous = _snapshot[page];
        final unchanged = previous != null && old[page] != null &&
            fields.every((f) => listEquals(previous[f], entry.value[f])) &&
            (entry.value['highlights'] ?? []).every((h) => _highlightKeys[h] == highlightKeys[h]);
        if (unchanged) {
          pages[page] = old[page] as String;
        } else {
          final value = jsonEncode(entry.value);
          final digest = sha256.convert(utf8.encode(value)).toString();
          if (digest != old[page]) changes[key(b, page)] = value;
          pages[page] = digest;
        }
      }
      for (final page in old.keys.cast<String>()) {
        if (!pages.containsKey(page)) changes[key(b, page)] = null;
      }
      next = pages.isEmpty ? null : {
        'pages':pages, 'order':order,
        'keys':[
          for (final item in [...b.inkStrokes,...b.highlights,...b.markups,...b.textAnnotations])
            hashes.key(b.storageId, item),
        ],
      };
    }
    final value = jsonEncode({
      ...b.toJson(includeLayers: !paged),
      'readconPages': ?next,
    });
    return (row: value, commit: () {
      row = value;
      savedPosition = position;
      _metadata = signature;
      index = next;
      if (groups != null) {
        _snapshot = groups;
        _highlightKeys..clear()..addAll(highlightKeys);
      }
    });
  }
}
