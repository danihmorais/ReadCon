import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart';

void main() {
  test('favorites persist without duplicating cards or changing grades', () {
    final now = DateTime.now();
    final hard = BookFlashcard(id: 'hard', front: 'q', back: 'a')
      ..scheduleReview(FlashcardRating.hard, now)
      ..favorite = true;
    final deck = FlashcardDeck(name: 'Test', cards: [
      hard,
      BookFlashcard(id: 'new', front: 'q', back: 'a')..favorite = true,
      BookFlashcard(id: 'other', front: 'q', back: 'a'),
      BookFlashcard(id: 'off', front: 'q', back: 'a')
        ..favorite = true
        ..suspended = true,
    ]);
    final restored = FlashcardDeck.deferred(jsonDecode(deck.header()), () => jsonEncode(deck));
    final summary = DeckSummary(restored, DateTime.now());
    expect(summary.favoriteRatings, [1, 0, 1, 0, 0, 0]);
    expect(summary.ratings, [2, 0, 1, 0, 0, 0]);
    expect(restored.loaded, isFalse);
    expect(ratingQueue(restored, {6}), ['hard', 'new']);
    expect(ratingQueue(restored, {0, 2, 6}), ['hard', 'new', 'other']);
    restored.cards.first.favorite = false;
    expect(ratingQueue(restored, {6}), ['new']);
    expect(ratingQueue(restored, {2}), ['hard']);
  });

  test('books default to unstarred and preserve favorites', () {
    final book = Book(name: 'A', ext: 'pdf', storageId: 'a');
    expect(Book.fromJson(book.toJson()).favorite, isFalse);
    book.favorite = true;
    expect(Book.fromJson(book.toJson()).favorite, isTrue);
  });

  test('rating filter combines buckets, ignores due date and suspended', () {
    final now = DateTime(2026, 1, 1);
    BookFlashcard card(String id, [FlashcardRating? rating]) {
      final c = BookFlashcard(id: id, front: id, back: id);
      if (rating != null) c.scheduleReview(rating, now);
      return c;
    }

    final suspended = card('off', FlashcardRating.hard)..suspended = true;
    final deck = FlashcardDeck(
      name: 'D',
      cards: [
        card('new'),
        card('again', FlashcardRating.again),
        card('hard', FlashcardRating.hard),
        card('easy', FlashcardRating.easy),
        suspended,
      ],
    );
    expect(ratingQueue(deck, {0}), ['new']);
    expect(ratingQueue(deck, {1, 2}), ['again', 'hard']);
    expect(ratingQueue(deck, {4}), ['easy']);
    expect(ratingQueue(deck, {}), isEmpty);
    expect(DeckSummary(deck, now).ratings, [1, 1, 1, 0, 1, 0]);
    final other = FlashcardDeck(name: 'E', cards: [card('x')]);
    expect(
      ratingTargets([deck, other], {0}).map((t) => t.cardId),
      ['new', 'x'],
    );
  });
}
