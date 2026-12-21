import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart';
import 'package:readcon/opds_catalog.dart';
import 'package:readcon/pen_probe.dart';

void main() {
  test('Overlapping search gives the selected occurrence priority', () {
    final cursor = TextOccurrenceCursor(findTextOccurrences('banana', 'ana'), 3, 1);
    expect(cursor.match(0, 1), 0);
    expect(cursor.match(1, 3), 1);
    expect(cursor.match(3, 4), 2);
    expect(cursor.match(4, 6), 2);
    for (final size in [1000, 10000]) {
      final query = TextOccurrenceCursor(List.generate(size, (i) => i * 2), 1, size - 1);
      final timer = Stopwatch()..start();
      var total = 0;
      for (var i = 0; i < size * 2; i++) {
        total += query.match(i, i + 1);
      }
      timer.stop();
      expect(total, size + 1);
      debugPrint('Busca com $size ocorrências em ${timer.elapsedMicroseconds} µs');
    }
  });

  test('Anki keeps unquoted image bytes and hides typed answers', () async {
    final deck = FlashcardDeck(
      name: 'Mapa',
      frontTemplate: '{{Front}} {{type:Back}}',
      cards: [
        BookFlashcard(
          front: 'Capital? <img src=mapa.png>',
          back: 'Paris',
          media: [
            FlashcardMedia(name: 'mapa.png', mimeType: 'image/png', data: base64Encode([1, 2, 3]), side: 'front'),
          ],
        ),
      ],
    );
    final imported = await parseAnkiApkg(await buildAnkiApkg([deck]));
    final card = imported.single.cards.single;
    expect(card.front, isNot(contains('Paris')));
    expect(card.back, contains('Paris'));
    final again = await parseAnkiApkg(await buildAnkiApkg(imported));
    expect(base64Decode(again.single.cards.single.media.single.data), [1, 2, 3]);
  });

  test('Only surviving PDF fragments reach the notebook after reload', () {
    BookMarkup fragment(String text) => BookMarkup.fromJson(BookMarkup(
      page: 1, kind: 'textHighlight', points: [], selectionId: 'same', text: text,
    ).toJson());
    final fragments = [fragment('A'), fragment('B'), fragment('C')];
    expect(notebookPdfHighlights(fragments), ['A B C']);
    fragments.removeAt(1);
    expect(notebookPdfHighlights(fragments), ['A C']);
  });

  test('CSV reports physical lines without counting directives or blank rows', () {
    final rejected = <int>[];
    final cards = parseAnkiText('#separator:Comma\nA,"1\n2"\n\nB\nC,3', rejected: rejected);
    expect(cards.length, 2);
    expect(rejected, [5]);
  });

  test('An edited exercise does not restore the previous answer', () {
    final card = BookFlashcard(front: 'A', back: 'B', fields: {'x': 'A|B'});
    final deck = FlashcardDeck(name: 'D', cards: [card]);
    final run = StudyRun([StudyTarget(deck, card.id)])..answers = {'x': 'B'};
    final saved = run.snapshot();
    expect(StudyRun.restore(saved, [deck])!.answers, {'x': 'B'});
    card.fields!['x'] = 'A|C';
    expect(StudyRun.restore(saved, [deck])!.answers, isEmpty);
  });

  test('OPDS uses the next valid acquisition and resolves Atom pagination', () {
    List<OpdsCatalogEntry> parse(String value) => OpdsCatalogParser.parse(
      baseUri: Uri.parse('https://example.org/catalog/start'),
      bodyBytes: utf8.encode(value),
      contentType: 'text/plain',
    );
    expect(parse('{"publications":[{"links":[{"href":"a.zip","rel":"download"},{"href":"b.epub","rel":"download"}]}]}').single.uri.path, '/catalog/b.epub');
    expect(parse('<feed><link rel="next" href="../2"/></feed>').single.uri.path, '/2');
    expect(OpdsCatalogParser.bookExtension(Uri.parse('https://example.org/a.cbr'), ''), isNull);
  });

  test('Hover shortcut survives pen contact', () {
    final events = <String>[];
    final pen = PenHoverButton(() => true, (_) {}, onDrag: (phase, x, y) {
      events.add(phase);
      return true;
    });
    pen.observe('pointermove', -1, 1, 0, 5, 5);
    pen.observe('pointerdown', 0, 1, .5, 5, 5);
    pen.observe('pointermove', -1, 1, .5, 20, 5);
    pen.observe('pointerup', 0, 0, 0, 20, 5);
    expect(events, ['down', 'move', 'up']);
  });

  test('A continuous stroke crosses the virtual page in both directions', () {
    final pieces = splitInkPages(InkStroke(page: 1, points: const [
      Offset(.1, .9375), Offset(.3, 1.0625), Offset(.5, .9375),
    ], widthFactors: const [.5, 1.5, .5]));
    expect(pieces.map((s) => s.page), [1, 2, 1]);
    expect(pieces.first.points.last, const Offset(.2, 1));
    expect(pieces[1].points.first, const Offset(.2, 0));
    expect(pieces[1].widthFactors, [1, 1.5, 1]);
  });

  test('Ink contact follows the painted width', () {
    bool hit(double factor) => inkTouches(InkStroke(page: 1, width: 20,
      points: const [Offset.zero, Offset(1, 0)], widthFactors: [factor, factor]),
      const Size(400, 400), const [Offset(100, 25)], 12);
    expect(hit(1.5), isTrue);
    expect(hit(.5), isFalse);
  });

  test('Translation preserves proportions and rotation fits inside the PDF', () {
    final image = BookImage(name: 'i', page: 1, x: 0, y: 789.5, width: 210, height: 10.5, data: '');
    const size = Size(600, 800);
    final moved = fitBookImage(image, size, delta: const Offset(10, 0));
    expect(moved.height, 10.5);
    expect(moved.x, 10);
    final rotated = fitBookImage(moved, size, rotation: math.pi / 2);
    expect(rotated.y + rotated.height / 2 + rotated.width / 2, closeTo(800, .001));
    expect(rotated.width / rotated.height, closeTo(20, .001));
  });
}
