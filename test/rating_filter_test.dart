import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart';

void main() {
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
