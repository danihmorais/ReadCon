import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart';

void main() {
  test('learning cards recover a valid SM-2 multiplier on load', () {
    final card = BookFlashcard.fromJson({
      'front':'Q', 'back':'A', 'reviewCount':3, 'intervalDays':1, 'easeFactor':0,
    });
    expect(card.easeFactor, 2.5);
    card.scheduleReview(FlashcardRating.good, DateTime(2026));
    expect(card.intervalDays, greaterThan(1));
    expect(BookFlashcard.fromJson({'easeFactor':.2}).easeFactor, 1.3);
  });

  test('cloze ordinals keep braces, hints and repeated blanks', () async {
    final card = BookFlashcard(
      type: 'cloze', front: r'{{c1::\frac{a}{b}::hint}} {{c2::x{}}} {{c1::z}}', back: '',
    );
    final cards = splitClozeCards(card);
    expect(cards, hasLength(2));
    expect(cards.first.displayFront(reveal:false), '[...] x{} [...]');
    expect(cards.last.displayFront(reveal:false), r'\frac{a}{b} [...] z');
    final decks = await parseAnkiApkg(await buildAnkiApkg([
      FlashcardDeck(name:'Cloze', cards:[card]),
    ]));
    expect(decks.single.cards, hasLength(2));
    expect(decks.single.cards.first.displayFront(reveal:true), r'\frac{a}{b} x{} z');
  });

  test('each cloze field has its own question and repeated references stay together', () {
    final cards = CardNote([
      FieldDraft('A', 'cloze', 'um'),
      FieldDraft('B', 'cloze', 'dois'),
    ], '{{A}} {{B}} {{A}}', 'Extra', false).generate([]);
    expect(cards.map((c) => c.displayFront(reveal: false)), ['[...] dois [...]', 'um [...] um']);
    expect(cards.first.id, isNot(cards.last.id));
  });

  test('reimport matches GUID and ordinal, keeps scheduling and rolls back', () async {
    FlashcardDeck source(String text) => FlashcardDeck(name:'A', cards:[
      for (final ord in [0, 1]) BookFlashcard(
        front:'$text $ord', back:'A', ankiGuid:'guid', ankiOrdinal:ord,
      ),
    ]);
    final decks = [source('old')];
    final id = decks.single.cards.last.id;
    decks.single.cards.last.reviewCount = 7;
    await saveImportedDecks([source('new')], decks, () async {});
    expect(decks.single.cards.map((c) => c.front), ['new 0','new 1']);
    expect(decks.single.cards.last.id, id);
    expect(decks.single.cards.last.reviewCount, 7);
    await expectLater(saveImportedDecks([source('bad')], decks, () async {
      throw StateError('disk');
    }), throwsStateError);
    expect(decks.single.cards.first.front, 'new 0');
  });

  test('APKG preserves filename mentions and distinct renamed attachments', () async {
    FlashcardMedia image(String name, int byte) => FlashcardMedia(
      name: name,
      mimeType: 'image/png',
      data: base64Encode([byte]),
      side: 'front',
    );
    final package = await buildAnkiApkg([
      FlashcardDeck(name: 'Imagens', cards: [
        BookFlashcard(
          front: 'Arquivo mapa.png',
          back: 'Um',
          media: [image('mapa.png', 1)],
        ),
        BookFlashcard(
          front: 'mapa.png <img src="mapa.png"><img src="mapa-2.png">',
          back: 'Dois',
          media: [image('mapa.png', 2), image('mapa-2.png', 3)],
        ),
      ]),
    ]);
    final cards = (await parseAnkiApkg(package)).single.cards;
    final first = cards.singleWhere((card) => card.back == 'Um');
    expect(first.media.single.data, base64Encode([1]));
    final second = cards.singleWhere((card) => card.back == 'Dois');
    expect(second.front, startsWith('mapa.png '));
    expect(second.media.map((item) => item.data),
        unorderedEquals([base64Encode([2]), base64Encode([3])]));
  });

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
