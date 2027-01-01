part of 'main.dart';

class _AnnotationSnapshot {
  _AnnotationSnapshot(Book book)
    : ink = List.of(book.inkStrokes),
      shapes = List.of(book.markups),
      texts = List.of(book.textAnnotations),
      images = List.of(book.images),
      highlights = {for (final h in book.highlights) h: _clone(h)};

  final List<InkStroke> ink;
  final List<BookMarkup> shapes;
  final List<BookTextAnnotation> texts;
  final List<BookImage> images;
  final Map<BookHighlight, BookHighlight> highlights;

  static BookHighlight _clone(BookHighlight h) => BookHighlight(
    start: h.start,
    end: h.end,
    quote: h.quote,
    color: h.color,
    note: h.note,
    style: h.style,
    pdfBoxes: h.pdfBoxes,
  );

  bool matches(Book book) =>
      listEquals(ink, book.inkStrokes) &&
      listEquals(shapes, book.markups) &&
      listEquals(texts, book.textAnnotations) &&
      listEquals(images, book.images) &&
      listEquals(highlights.keys.toList(), book.highlights);

  void restore(Book book) {
    book.inkStrokes
      ..clear()
      ..addAll(ink);
    book.markups
      ..clear()
      ..addAll(shapes);
    book.textAnnotations
      ..clear()
      ..addAll(texts);
    book.images
      ..clear()
      ..addAll(images);
    book.highlights.clear();
    for (final entry in highlights.entries) {
      final h = entry.key, saved = entry.value;
      h.quote = saved.quote;
      h.note = saved.note;
      h.color = saved.color;
      h.style = saved.style;
      h.pdfBoxes
        ..clear()
        ..addAll(saved.pdfBoxes);
      book.highlights.add(h);
    }
  }
}

class ReaderHistory {
  ReaderHistory(Book book) : _entries = [_AnnotationSnapshot(book)];
  final List<_AnnotationSnapshot> _entries;
  int _index = 0;
  int _serial = 0;
  int _reserve() => ++_serial;
  final _revisions = [0];
  void _captureBeforeErase(Book book) {
    _entries[_index] = _AnnotationSnapshot(book);
  }

  bool get canUndo => _index > 0;
  bool get canRedo => _index + 1 < _entries.length;

  void record(Book book) => _insert(_reserve(), _AnnotationSnapshot(book));

  void _insert(int revision, _AnnotationSnapshot snapshot) {
    _entries.removeRange(_index + 1, _entries.length);
    _revisions.removeRange(_index + 1, _revisions.length);
    final position = _revisions.lastIndexWhere((r) => r < revision) + 1;
    _entries.insert(position, snapshot);
    _revisions.insert(position, revision);
    if (_entries.length > 51) {
      _entries.removeAt(0);
      _revisions.removeAt(0);
    }
    _index = _entries.length - 1;
  }

  void move(Book book, {required bool redo}) {
    if (redo ? !canRedo : !canUndo) return;
    _index += redo ? 1 : -1;
    _entries[_index].restore(book);
  }
}
