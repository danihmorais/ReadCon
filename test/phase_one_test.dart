import 'card_test_assets.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart';

void main() {
  configureCardTests();
  test('tree disallows ancestor cycles and preserves paths', () {
    final a = FlashcardDeck(name: 'A', type: 'folder');
    final b = FlashcardDeck(name: 'B', type: 'folder', parentId: a.id);
    final c = FlashcardDeck(name: 'C', parentId: b.id);
    final all = [c, b, a];
    expect(b.accepts(a, all), isFalse);
    expect(orderedDecks(all), [a, b, c]);
    expect(c.pathIn(all), 'A::B::C');
  });
  test('filtered sessions prioritize due cards and respect limits', () {
    final deck = FlashcardDeck(
      name: 'A',
      settings: {'limit': 1, 'tags': 'PT'},
      cards: [
        BookFlashcard(front: 'a', back: 'b', tags: ['pt']),
        BookFlashcard(
          id: 'due',
          front: 'c',
          back: 'd',
          tags: ['pt'],
          reviewCount: 1,
        ),
      ],
    );
    expect(deck.session(DateTime.now()), ['due']);
    deck.settings['tags'] = 'fr';
    expect(deck.session(DateTime.now()), isEmpty);
  });
  test(
    'missing destinations use Inbox and archived decks retain history',
    () async {
      final repo = FlashcardRepository();
      final a = FlashcardDeck(name: 'A');
      repo.decks.add(a);
      final card = BookFlashcard(front: 'a', back: 'b');
      await repo.add('', card, () async {});
      expect(repo.decks.first.inbox, isTrue);
      expect(withInbox(repo.decks).length, 2);
      a.cards.add(card);
      a.settings['archived'] = true;
      expect(a.session(DateTime.now()), isEmpty);
      expect(a.newCount, 0);
      expect(a.cards.single, card);
    },
  );
  test('grid filters and copies 150 independent cards', () {
    final d = FlashcardDeck(
      name: 'A',
      cards: List.generate(
        150,
        (i) => BookFlashcard(front: 'item $i', back: 'v', tags: ['red']),
      ),
    );
    final rows = gridCards(d, 'red item', 0, false);
    expect(rows.length, 150);
    final copies = rows.map(duplicateCard).toList();
    expect({...rows, ...copies}.map((c) => c.id).toSet().length, 300);
    copies.first.tags.clear();
    expect(rows.first.tags, ['red']);
  });
  test('rich fields survive consecutive Anki exports', () async {
    final d = FlashcardDeck(
      name: 'Teste',
      cards: [
        BookFlashcard(
          front: '<b>Oi</b> &amp; <i>você</i>',
          back: '<ul><li>ok</li></ul>',
        ),
      ],
    );
    final first = await parseAnkiApkg(await buildAnkiApkg([d]));
    final next = await parseAnkiApkg(await buildAnkiApkg(first));
    expect(next.single.cards.single.front, d.cards.single.front);
    expect(next.single.cards.single.back, d.cards.single.back);
  });
  test('math delimiters survive mixed text', () {
    expect(texPattern.allMatches(r'a \(x^2\) b $$y$$ \[z\]').length, 3);
  });
  test(
    'three field model regenerates both directions and validates placeholders',
    () {
      final note = CardNote.read(null)..reverse = true;
      for (final f in note.fields) {
        f.value = f.name;
      }
      final pair = note.generate([]);
      expect(pair.length, 2);
      expect(pair.first.front, pair.last.back);
      expect(pair.first.fields!['@group'], pair.last.fields!['@group']);
      final draft = CardNote.read(pair.first.fields);
      draft.fields.first.value = 'new';
      expect(draft.generate([]).last.back, 'new');
      draft.question = '{{missing}}';
      expect(() => draft.generate([]), throwsFormatException);
    },
  );
  test('answers and image annotations survive a round trip', () {
    final f = FieldDraft('Capital', 'choice', 'Paris | Roma');
    expect(f.matches(' PARIS '), isTrue);
    expect(f.matches('Roma'), isFalse);
    final n = CardNote([f], '{{Capital}}', 'França', false);
    expect(n.generate([]).single.back, contains('Paris'));
    f.value = 'a|a';
    expect(() => n.generate([]), throwsFormatException);
    f
      ..kind = 'image'
      ..x = .2
      ..y = .8
      ..caption = 'Ponto';
    expect(CardNote.read(n.encode()).fields.first.x, .2);
  });
  test('voice survives JSON and APKG with correct side', () async {
    final c = BookFlashcard(
      front: 'a',
      back: '[sound:a.webm]',
      media: [
        const FlashcardMedia(
          name: 'a.webm',
          data: 'AAAA',
          mimeType: 'audio/webm',
          side: 'back',
        ),
      ],
    );
    final parsed = await parseAnkiApkg(
      await buildAnkiApkg([
        FlashcardDeck(name: 'a', cards: [BookFlashcard.fromJson(c.toJson())]),
      ]),
    );
    expect(
      parsed.single.cards.single.media.single.toJson(),
      c.media.single.toJson(),
    );
  });
  test(
    'deck layout can override only one side without changing card content',
    () {
      final d = FlashcardDeck(
        name: 'Lang',
        type: 'language',
        settings: {'backStyle': 'code'},
        cards: [BookFlashcard(front: 'a', back: 'b')],
      );
      expect(d.layout(false), 'large');
      expect(FlashcardDeck.fromJson(d.toJson()).layout(true), 'code');
      expect(d.cards.first.back, 'b');
    },
  );
  test('storage accounts for encoded media without modifying cards', () {
    final d = FlashcardDeck(
      name: 'A',
      cards: [BookFlashcard(front: 'ç', back: 'b')],
    );
    final base = deckBytes(d);
    d.cards.single.media.add(
      const FlashcardMedia(
        name: 'img.png',
        mimeType: 'image/png',
        data: 'AAAA',
      ),
    );
    expect(deckBytes(d), greaterThan(base));
    expect(d.cards.single.front, 'ç');
  });
}
