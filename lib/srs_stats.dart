part of 'main.dart';

class StudyDayStats {
  final cards = <(String, String)>{};
}

class StudyStats {
  StudyStats(List<FlashcardDeck> decks, DateTime now)
    : today = studyDay(now),
      goal = decks.fold<int>(0, (a, d) => a + d.option('goal')) {
    for (final deck in decks) {
      for (final card in deck.cards) {
        for (final r in card.reviews) {
          final day = studyDay(r.reviewedAt);
          if (day.isAfter(today)) continue;
          final row = days.putIfAbsent(day, StudyDayStats.new);
          row.cards.add((deck.id, card.id));
        }
      }
    }
  }
  final days = <DateTime, StudyDayStats>{};
  final DateTime today;
  final int goal;
  int get progress => days[today]?.cards.length ?? 0;
  int get streak {
    var day = today;
    const one = Duration(days: 1);
    if (!days.containsKey(day)) day = day.subtract(one);
    var n = 0;
    while (days.containsKey(day)) {
      n++;
      day = day.subtract(one);
    }
    return n;
  }

  String get summary =>
      '$progress${goal > 0 ? "/$goal" : ""} cartões hoje · $streak dias seguidos';
}
