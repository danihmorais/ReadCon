import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart';

void main() {
  test(
    'shared CSV opens as a new deck without losing quotes, lines or tags',
    () async {
      final original = FlashcardDeck(
        name: 'A',
        cards: [
          BookFlashcard(front: '#Q, "item"', back: 'a;b\nc', tags: ['a', 'b']),
        ],
      );
      final csv = exportAnkiText(original, csv: true);
      final parsed = await openedDecks('A.CSV', utf8.encode(csv));
      expect(importDeckPaths(parsed, [original]).single.name, 'A (2)');
      final card = parsed.single.cards.single;
      expect(card.front, original.cards.single.front);
      expect(card.back, original.cards.single.back);
      expect(card.tags, ['a', 'b']);
    },
  );
  test('rejects unsupported and empty files', () async {
    for (final name in ['A.pdf', 'A.csv']) {
      await expectLater(openedDecks(name, Uint8List(0)), throwsFormatException);
    }
  });
  test('only web URLs without embedded credentials open in a popup', () async {
    expect(supportsLinkWindow(Uri.parse('https://example.org/book')), isTrue);
    for (final url in [
      'javascript:alert(1)',
      'data:text/html,test',
      'https://user@example.org',
      '/file',
    ]) {
      final uri = Uri.parse(url);
      expect(supportsLinkWindow(uri), isFalse);
      expect(await openLibraryLink(uri), isFalse);
    }
  });
  testWidgets('desktop bars adapt at 1024 logical pixels', (tester) async {
    for (final width in [1023.0, 1024.0]) {
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(size: Size(width, 800)),
          child: Builder(
            builder: (ctx) {
              expect(desktopBars(ctx), width >= 1024);
              expect(barVisible(ctx, 'code'), isTrue);
              return const SizedBox();
            },
          ),
        ),
      );
    }
  });
}
