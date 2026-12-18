import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:fsrs/fsrs.dart' as fs;
import 'package:readcon/main.dart';

void main() {
  test(
    'FSRS matches reference across grades, time zones and JSON restores',
    () {
      for (final target in [80, 90, 95]) {
        final deck = FlashcardDeck(
          name: 'D',
          settings: {'algorithm': 'fsrs', 'retention': target},
        );
        var now = DateTime(2026, 5, 1, 11);
        var c = BookFlashcard(front: 'Q', back: 'A');
        final ref = fs.Scheduler(
          desiredRetention: target / 100,
          enableFuzzing: false,
        );
        var expected = fs.Card(cardId: 1, due: now.toUtc());
        for (final rating in [
          FlashcardRating.good,
          FlashcardRating.good,
          FlashcardRating.easy,
          FlashcardRating.again,
          FlashcardRating.hard,
          FlashcardRating.good,
        ]) {
          expected = ref
              .reviewCard(
                expected,
                fs.Rating.values[rating.index],
                reviewDateTime: now.toUtc(),
              )
              .card;
          deck.review(c, rating, now);
          expect(c.dueAt!.toUtc(), expected.due);
          expect(
            c.reviews.last.intervalSeconds,
            expected.due.difference(now).inSeconds,
          );
          c = BookFlashcard.fromJson(jsonDecode(jsonEncode(c.toJson())));
          now = c.dueAt!;
        }
      }
    },
  );
  test('migration keeps due and SM-2 can resume without stale memory', () {
    final now = DateTime(2026);
    final c = BookFlashcard(
      front: 'Q',
      back: 'A',
      dueAt: now,
      reviewCount: 3,
      intervalDays: 8,
    );
    final d = FlashcardDeck(
      name: 'D',
      settings: {'algorithm': 'fsrs'},
      cards: [c],
    );
    d.migrateSchedules(now);
    expect(c.fsrsState!['stability'], 8);
    expect(c.dueAt, now);
    d.settings['algorithm'] = 'sm2';
    d.review(c, FlashcardRating.good, now);
    expect(c.fsrsState, isNull);
    expect(c.intervalDays, 20);
  });
}
