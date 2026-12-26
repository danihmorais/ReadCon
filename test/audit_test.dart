import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart';

void main() {
  test('CBZ pages sort by numeric segments', () {
    final paths = ['10.jpg', '2.jpg', '1.jpg']..sort(compareComicPaths);
    expect(paths, ['1.jpg', '2.jpg', '10.jpg']);
  });

  test('EPUB uses the package spine, resolves paths and skips navigation', () {
    final archive = Archive();
    void add(String path, String value) {
      final bytes = utf8.encode(value);
      archive.addFile(ArchiveFile(path, bytes.length, bytes));
    }

    add('META-INF/container.xml',
        '<container><rootfile full-path="OPS/book.opf"/></container>');
    add('OPS/book.opf', '<package><manifest>'
        '<item id="a" href="A%201.htm"/><item id="b" href="B.xhtml"/>'
        '</manifest><spine><itemref idref="a"/><itemref idref="b"/></spine></package>');
    add('OPS/B.xhtml', '<p>Segundo</p>');
    add('OPS/nav.xhtml', '<p>Índice</p>');
    add('OPS/A 1.htm', '<p>Primeiro &amp; mais</p>');
    expect(epubReadingText(archive), 'Primeiro & mais\nSegundo');
  });

  test('APKG preserves overdue days, history, duration and cloze extras twice', () async {
    final reviewed = DateTime(2020, 1, 2, 12);
    final due = DateTime(2020, 1, 4);
    final card = BookFlashcard(
      type: 'cloze', front: 'Estado {{c1::Minas}}', back: 'Brasil',
      reviewCount: 1, dueAt: due, intervalDays: 2,
      reviews: [ReviewLog(rating: FlashcardRating.good, reviewedAt: reviewed,
          intervalSeconds: 172800, durationMs: 15000)],
    );
    var decks = [FlashcardDeck(name: 'Teste', cards: [card])];
    for (var i = 0; i < 2; i++) {
      decks = await parseAnkiApkg(await buildAnkiApkg(decks));
      final result = decks.expand((d) => d.cards).single;
      expect(result.dueAt, due);
      expect(result.reviews.single.reviewedAt, reviewed);
      expect(result.reviews.single.durationMs, 15000);
      expect(result.back, 'Estado Minas<hr id="answer">Brasil');
    }
  });
}
