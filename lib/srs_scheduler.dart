part of 'main.dart';

extension StudyScheduler on FlashcardDeck {
  bool get usesFsrs => settings['algorithm'] == 'fsrs';
  int get targetRetention => option('retention', 90).clamp(70, 99);
  fs.Scheduler get scheduler => fs.Scheduler(
    desiredRetention: targetRetention / 100,
    enableFuzzing: false,
  );
  void migrateSchedules(DateTime now) {
    if (!usesFsrs) return;
    for (final card in cards) {
      if (!card.isNew && card.fsrsState == null) {
        card.fsrsState = memoryFor(card, now).toMap();
      }
    }
  }

  void review(
    BookFlashcard card,
    FlashcardRating rating,
    DateTime now, {
    Duration duration = Duration.zero,
  }) {
    card.scheduleReview(
      rating,
      now,
      duration: duration,
      maxIntervalDays: option('maxIntervalDays', 365),
      scheduler: usesFsrs ? scheduler : null,
    );
  }
}

fs.Card memoryFor(BookFlashcard card, DateTime now) {
  final saved = card.fsrsState;
  if (saved != null &&
      saved['cardId'] is int &&
      saved['state'] is int &&
      saved['due'] is String) {
    try {
      return fs.Card.fromMap({
        ...saved,
        'difficulty': (saved['difficulty'] as num?)?.toDouble(),
        'stability': (saved['stability'] as num?)?.toDouble(),
      });
    } catch (_) {
      return _estimate(card, now);
    }
  }
  return _estimate(card, now);
}

fs.Card _estimate(BookFlashcard card, DateTime now) {
  final id = card.createdAt.millisecondsSinceEpoch;
  final due = (card.dueAt ?? now).toUtc();
  if (card.isNew) return fs.Card(cardId: id, due: due);
  final days = math.max(1, card.intervalDays);
  final last =
      card.lastReviewedAt?.toUtc() ?? due.subtract(Duration(days: days));
  return fs.Card(
    cardId: id,
    state: fs.State.review,
    due: due,
    lastReview: last.isAfter(now) ? now.toUtc() : last,
    stability: days.toDouble(),
    difficulty: (10 - (card.easeFactor - 1.3) * 9 / 1.7).clamp(1.0, 10.0),
  );
}
