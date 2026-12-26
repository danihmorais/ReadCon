import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart';

void main() {
  test('digests reuse unchanged annotations and track editable highlights', () {
    final h = BookHighlight(start: 0, end: 1, quote: 'a');
    final cache = AnnotationDigests();
    String key() => cache.key('book', h);
    final first = key();
    expect(
      first,
      sha256.convert(utf8.encode(jsonEncode(['book', h]))).toString(),
    );
    expect(key(), first);
    expect(cache.computed, 1);
    h.note = 'other';
    expect(key(), isNot(first));
    expect(cache.key('other', h), isNot(key()));
  });

  test(
    'page layers reuse stable lists, refresh changed pages and handle undo',
    () {
      final book = Book(name: 'x', storageId: '1', ext: 'pdf');
      final layers = PdfLayerIndex();
      var calls = 0;
      void refresh() => layers.update(book, () {
        calls++;
        return book.markups;
      }, {});
      book.markups.add(BookMarkup(page: 1, kind: 'ink', points: []));
      refresh();
      final saved = layers.markups[1];
      refresh();
      expect(calls, 1);
      book.markups.add(BookMarkup(page: 2, kind: 'ink', points: []));
      refresh();
      expect(layers.markups[1], same(saved));
      book.markups.removeLast();
      refresh();
      expect(layers.markups.containsKey(2), isFalse);
      book.highlights.add(BookHighlight(start: 0, end: 1, quote: 'a'));
      refresh();
      book.highlights.first.color = 123;
      refresh();
      expect(calls, 5);
    },
  );
}
