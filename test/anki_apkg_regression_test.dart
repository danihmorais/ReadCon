import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart';

void main() {
  test('Hard ratings increase short review intervals', () {
    for (final interval in [1, 2]) {
      final card = BookFlashcard(
        front: 'Pergunta',
        back: 'Resposta',
        intervalDays: interval,
        reviewCount: 1,
        dueAt: DateTime.utc(2026, 12, 18),
      );

      card.scheduleReview(
        FlashcardRating.hard,
        DateTime.utc(2026, 12, 17),
      );

      expect(card.intervalDays, greaterThan(interval));
    }
  });

  test('Anki export retains cloze ordinals, media placement and review units', () async {
    final now = DateTime.utc(2026, 12, 17, 10);
    final cloze = BookFlashcard(
      front: 'Uma {{c1::primeira lacuna}} e {{c2::segunda lacuna}}.',
      back: 'Explicação adicional.',
      type: 'cloze',
      intervalDays: 2,
      reviewCount: 2,
      dueAt: now.add(const Duration(days: 2)),
      reviews: [
        FlashcardReview(
          rating: FlashcardRating.hard,
          reviewedAt: now.subtract(const Duration(days: 2)),
          intervalSeconds: 600,
        ),
        FlashcardReview(
          rating: FlashcardRating.good,
          reviewedAt: now.subtract(const Duration(days: 1)),
          intervalSeconds: 172800,
        ),
      ],
      media: [
        FlashcardMedia(
          name: 'answer.png',
          mimeType: 'image/png',
          data: base64Encode([1, 2, 3]),
          side: 'back',
        ),
      ],
    );

    final plainText = BookFlashcard(
      front: 'a<b\nsegunda linha & fim',
      back: 'x<y',
    );
    final package = await buildAnkiApkg([
      FlashcardDeck(name: 'Regressões', cards: [cloze, plainText]),
    ]);
    final imported = await parseAnkiApkg(package);
    final cards = imported.single.cards;
    final clozeCards = cards.where((card) => card.isCloze).toList();
    final plainCard = cards.singleWhere((card) => !card.isCloze);

    expect(clozeCards, hasLength(2));
    expect(
      clozeCards.any((card) => card.front.contains('{{c1::')),
      isTrue,
    );
    expect(
      clozeCards.any((card) => card.front.contains('{{c2::')),
      isTrue,
    );
    for (final card in clozeCards) {
      expect(card.front, isNot(contains('answer.png')));
      expect(card.back, contains('answer.png'));
      expect(card.media.single.side, 'back');
    }
    expect(clozeCards.expand((c) => c.reviews).map((r) => r.intervalSeconds),
        [600, 172800]);
    expect(clozeCards.fold<int>(0, (n, c) => n + c.reviewCount), 2);

    expect(plainCard.front, contains('a&lt;b<br>segunda linha &amp; fim'));
    expect(plainCard.back, contains('x&lt;y'));
    final mixedMarkup = BookFlashcard(
      front: 'a<b com <b>ênfase</b> & fim',
      back: 'Resposta',
    );
    final mixedPackage = await buildAnkiApkg([
      FlashcardDeck(name: 'HTML misto', cards: [mixedMarkup]),
    ]);
    final mixedImported = await parseAnkiApkg(mixedPackage);
    expect(
      mixedImported.single.cards.single.front,
      contains('a&lt;b com <b>ênfase</b> &amp; fim'),
    );
  });
}
