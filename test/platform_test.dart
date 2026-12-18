import 'dart:convert';
import 'dart:typed_data';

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
}
