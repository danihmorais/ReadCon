import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart';

void main() {
  test('reminders follow time, edits, suspension and archival', () {
    final now = DateTime.utc(2026);
    final due = now.add(const Duration(milliseconds: 1250));
    final card = BookFlashcard(front: 'Q', back: 'A', dueAt: due);
    final deck = FlashcardDeck(name: 'deck', cards: [card]);
    int check(DateTime at) => nextStudyReview([deck], at);
    final seconds = now.millisecondsSinceEpoch ~/ 1000;
    expect(check(now), seconds + 2);
    expect(check(due), 0);
    deck.invalidateStats();
    expect(check(due), 0);
    expect(check(now), seconds + 2);
    deck.settings['archived'] = true;
    expect(check(now), -1);
    deck.settings['archived'] = false;
    card.suspended = true;
    deck.invalidateStats();
    expect(check(now), -1);
    card.suspended = false;
    card.dueAt = null;
    deck.invalidateStats();
    expect(check(now), -1);
    card.reviewCount = 1;
    deck.invalidateStats();
    expect(check(now), 0);
    deck.cards.clear();
    expect(check(now), -1);
  });

  test('metadata is enough to open the library and read the next due date', () {
    final deck = FlashcardDeck(
      name: 'A',
      cards: [
        BookFlashcard(
          front: 'B',
          back: 'C',
          dueAt: DateTime.fromMillisecondsSinceEpoch(42),
        ),
      ],
    );
    var reads = 0;
    final lazy = FlashcardDeck.deferred(jsonDecode(deck.header()), () {
      reads++;
      return encodeLocalDeck(deck);
    });
    expect(lazy.name, 'A');
    expect(lazy.deferredDue, 0);
    expect(nextStudyReview([lazy], DateTime.now()), 0);
    expect(DeckSummary(lazy, DateTime.now()).due, 1);
    expect(reads, 0);
    expect(lazy.cards.first.front, 'B');
    expect(lazy.cards.first.back, 'C');
    expect(reads, 1);
  });
  test(
    'timer belongs to its checkpoint, queue index survives reordering and undo',
    () {
      final a = BookFlashcard(front: 'A', back: '1');
      final b = BookFlashcard(front: 'B', back: '2');
      final deck = FlashcardDeck(name: 'Deck', cards: [a, b]);
      final run = StudyRun([StudyTarget(deck, a.id)])..elapsedMs = 1;
      final data = run.snapshot(checkpointId: 'one');
      expect(StudyRun.restore(data, [deck], clock: 'two|99')!.elapsedMs, 1);
      expect(StudyRun.restore(data, [deck], clock: 'one|99')!.elapsedMs, 99);
      deck.cards
        ..clear()
        ..addAll([b, a]);
      expect(run.queue.first.card, same(a));
      deck.cards[1] = BookFlashcard.fromJson(a.toJson());
      expect(run.queue.first.card, same(deck.cards.last));
    },
  );
}
