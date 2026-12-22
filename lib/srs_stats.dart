part of 'main.dart';

class StudyDayStats {
  final grades = List.filled(4, 0);
  int milliseconds = 0, attempts = 0, remembered = 0;
  int get reviews => grades.fold(0, (a, b) => a + b);
  double get minutes => milliseconds / 60000;
  double? get retention => attempts == 0 ? null : 100 * remembered / attempts;
  final cards = <(String, String)>{};
}

class StudyStats {
  StudyStats(List<FlashcardDeck> decks, DateTime now)
    : today = studyDay(now),
      goal = decks.fold<int>(0, (a, d) => a + d.option('goal')) {
    for (final deck in decks) {
      goals[deck.id] = deck.option('goal');
      for (final card in deck.cards) {
        for (final r in card.reviews) {
          final day = studyDay(r.reviewedAt);
          if (day.isAfter(today)) continue;
          final row = days.putIfAbsent(day, StudyDayStats.new);
          row.grades[r.rating.index]++;
          row.milliseconds += r.durationMs ?? 0;
          if (r.before?['reviewCount'] != 0) {
            row.attempts++;
            if (r.rating != FlashcardRating.again) row.remembered++;
          }
          row.cards.add((deck.id, card.id));
        }
      }
    }
  }
  final goals = <String, int>{};
  double? completion(StudyDayStats row) {
    if (goal == 0) return null;
    final met = goals.entries.fold<int>(
      0,
      (a, e) =>
          a + math.min(e.value, row.cards.where((c) => c.$1 == e.key).length),
    );
    return 100 * met / goal;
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

  String summary(AppLocalizations strings) => strings.studyStatsSummary(
    progress,
    goals.length == 1 && goal > 0 ? "/$goal" : "",
    streak,
  );
}
