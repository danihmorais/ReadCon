import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart';

void main() {
  test('01 CSV keeps quoted multiline answers and escaped quotes', () {
    for (final newline in ['\n', '\r\n']) {
      final cards = parseAnkiText([
        '"Capital?","Brasília',
        'Distrito ""Federal"""',
        '"Outra?","Goiânia"',
      ].join(newline));
      expect(cards.map((c) => c.back), ['Brasília\nDistrito "Federal"', 'Goiânia']);
    }
    expect(() => parseAnkiText('#separator:Comma\nA,"B'), throwsFormatException);
  });

  test('02 + 07 text round trips preserve hash and compound tags', () {
    final card = BookFlashcard(
      front: '#1 Regra?',
      back: 'sim',
      tags: ['Direito Civil', 'OAB', 'rc-tag~A%20B'],
    );
    final deck = FlashcardDeck(name: 'D', cards: [card]);
    for (final csv in [true, false]) {
      final copy = parseAnkiText(exportAnkiText(deck, csv: csv)).single;
      expect(copy.front, card.front);
      expect(copy.tags, card.tags);
    }
  });

  test('03 separator detection ignores punctuation in answers', () {
    for (final line in ['"Cores?","azul; verde"', 'Cores?,azul; verde']) {
      final card = parseAnkiText(line).single;
      expect(card.front, 'Cores?');
      expect(card.back, 'azul; verde');
    }
    expect(parseAnkiText('a;b\nc;d').last.back, 'd');
  });

  test('04 + 07 + 09 APKG round trip preserves scheduling, tags and cloze', () async {
    final source = FlashcardDeck(name: 'D', cards: [
      BookFlashcard(front: 'A', back: 'B', easeFactor: 0, tags: ['Direito Civil', 'OAB']),
      BookFlashcard(front: 'C', back: 'D', easeFactor: 2.1),
      BookFlashcard(front: 'Capital é {{c1::Brasília}}', back: 'DF', type: 'cloze'),
    ]);
    final deck = (await parseAnkiApkg(await buildAnkiApkg([source]))).single;
    final card = deck.cards.singleWhere((c) => c.front == 'A');
    expect(card.tags, ['Direito Civil', 'OAB']);
    expect(deck.cards.singleWhere((c) => c.front == 'C').easeFactor, 2.1);
    for (final days in [1, 3, 8]) {
      deck.review(card, FlashcardRating.good, card.dueAt ?? DateTime(2026, 1, 1));
      expect(card.intervalDays, days);
    }
    final cloze = deck.cards.singleWhere((c) => c.isCloze);
    final text = studyCardText(deck.backTemplate, cloze, revealed: true);
    expect('Brasília'.allMatches(text).length, 1);
    expect(text, contains('DF'));
  });

  test('05 restore skips a later card graded elsewhere but keeps planned repeats', () {
    final a = BookFlashcard(front: 'A', back: '1');
    final b = BookFlashcard(front: 'B', back: '2');
    final deck = FlashcardDeck(name: 'D', cards: [a, b]);
    final run = StudyRun([StudyTarget(deck, a.id), StudyTarget(deck, b.id)]);
    final saved = run.snapshot();
    deck.review(b, FlashcardRating.good, DateTime.now());
    expect(StudyRun.restore(saved, [deck])!.queue.single.card, same(a));
    deck.review(a, FlashcardRating.again, DateTime.now());
    expect(StudyRun.restore(saved, [deck]), isNull);
    expect(StudyRun.restore(run.snapshot(), [deck])!.queue, hasLength(2));
  });

  test('06 only expand tokens in the template itself', () {
    final card = BookFlashcard(front: 'Explain {{Back}}', back: 'secret');
    expect(studyCardText('{{Front}}', card, revealed: false), card.front);
    expect(studyCardText('{{Back}}', card, revealed: true), 'secret');
  });

  test('08 only actual image sources suppress standalone attachments', () {
    final card = BookFlashcard(front: 'Veja mapa.png', back: '<img src="outro.png">');
    expect(inlineCardImages(card), {'outro.png'});
  });
}
