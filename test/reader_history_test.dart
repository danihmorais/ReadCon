import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart';

void main() {
  test(
    'parallel two-finger drag preserves the full displacement at fixed zoom',
    () {
      const pan = Offset(-300, -300);
      expect(
        penZoomTranslation(
          pan,
          const Offset(80, 100),
          const Offset(80, 300),
          1,
        ),
        const Offset(-300, -100),
      );
      expect(
        penZoomTranslation(
          pan,
          const Offset(80, 100),
          const Offset(90, 120),
          2,
        ),
        const Offset(-670, -680),
      );
    },
  );

  test('undo restores notes and geometry and a new edit discards redo', () {
    final book = Book(name: 'A', ext: 'pdf', storageId: 'a');
    final history = ReaderHistory(book);
    final note = BookHighlight(start: 0, end: 3, quote: 'abc', note: 'A');
    book.highlights.add(note);
    history.record(book);
    note.note = 'B';
    book.inkStrokes.add(InkStroke(page: 1, points: const [Offset.zero]));
    history.record(book);
    history.move(book, redo: false);
    expect(note.note, 'A');
    expect(book.inkStrokes, isEmpty);
    history.move(book, redo: true);
    expect(note.note, 'B');
    expect(book.inkStrokes, hasLength(1));
    history.move(book, redo: false);
    book.markups.add(
      BookMarkup(
        page: 1,
        kind: 'line',
        points: const [Offset.zero, Offset(1, 1)],
      ),
    );
    history.record(book);
    expect(history.canRedo, isFalse);
    expect(editablePdfSubtype(book.markups.single), 'Line');
    expect(
      editablePdfSubtype(book.markups.single.copyWith(rotation: .5)),
      'Stamp',
    );
    history.move(book, redo: false);
    expect(book.markups, isEmpty);
    history.move(book, redo: false);
    expect(book.highlights, isEmpty);
    expect(history.canUndo, isFalse);
  });
}
