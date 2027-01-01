import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readcon/main.dart';

void main() {
  final evening = DateTime(2027, 1, 1, 22);
  final tomorrow = DateTime(2027, 1, 2);
  BookFlashcard card(String id) => BookFlashcard(id: id, front: id, back: 'A');

  test('day intervals become available at local midnight, minutes stay exact', () {
    final daily = card('daily')..scheduleReview(FlashcardRating.good, evening);
    final step = card('step')..scheduleReview(FlashcardRating.hard, evening);
    expect(daily.isDue(DateTime(2027, 1, 1, 23, 59)), isFalse);
    expect(daily.isDue(tomorrow), isTrue);
    expect(step.isDue(DateTime(2027, 1, 1, 22, 9)), isFalse);
    expect(step.isDue(DateTime(2027, 1, 1, 22, 10)), isTrue);
    final deck = FlashcardDeck(name: 'D', cards: [daily]);
    expect(DeckSummary(deck, evening).next, tomorrow);
    expect(deck.nextReviewMillis(evening), tomorrow.millisecondsSinceEpoch);
  });

  test('SM-2 caps repeated easy reviews and previews at the configured limit', () {
    final c = card('a');
    final deck = FlashcardDeck(name: 'D', cards: [c]);
    var now = evening;
    for (var i = 0; i < 10; i++) {
      deck.review(c, FlashcardRating.easy, now);
      now = c.dueAt!;
    }
    expect(c.intervalDays, 365);
    deck.settings['maxIntervalDays'] = 12;
    expect(prediction(deck, c, FlashcardRating.good, now), const Duration(days: 12));
    deck.review(c, FlashcardRating.hard, now);
    expect(c.intervalDays, 12);
  });

  test('new quota survives reopening, repeated grades and mixed study', () {
    final deck = FlashcardDeck(name: 'D', cards: [
      for (var i = 0; i < 22; i++) card('c$i'),
    ]);
    for (final c in deck.cards.take(20)) {
      deck.review(c, FlashcardRating.again, evening);
      deck.review(c, FlashcardRating.good, evening);
    }
    final copy = FlashcardDeck.fromJson(jsonDecode(jsonEncode(deck.toJson())));
    expect(copy.session(evening), isEmpty);
    expect(StudyFilter({copy.id}, '').select([copy], evening), isEmpty);
    expect(copy.session(tomorrow), containsAll(['c20', 'c21']));
    copy.settings['limit'] = 21;
    expect(copy.session(evening), ['c20']);
  });

  test('oldest reviews survive the session cut and folder ordering', () {
    final deck = FlashcardDeck(name: 'D', settings: {'limit': 2}, cards: [
      card('new'),
      for (final day in [3, 1, 2]) card('$day')..dueAt = DateTime(2026, 12, day),
    ]);
    expect(deck.session(evening), ['1', '2']);
    expect(scopeQueue([deck], evening).map((t) => t.cardId), ['1', '2']);
  });

  test('restore keeps repeated and completed mistakes and drops stale ones', () {
    final deck = FlashcardDeck(name: 'D', cards: [card('a'), card('b'), card('c')]);
    final a = StudyTarget(deck, 'a');
    final run = StudyRun([a]);
    run.againCounts.addAll({a: 2, StudyTarget(deck, 'b'): 1, StudyTarget(deck, 'c'): 1});
    final saved = run.snapshot();
    deck.cards.last.suspended = true;
    final restored = StudyRun.restore(saved, [deck])!;
    expect(restored.againCounts[restored.queue.single], 2);
    expect(restored.againCounts.keys.map((t) => t.cardId), ['a', 'b']);
    final legacy = jsonDecode(saved) as Map;
    legacy.remove('again');
    expect(StudyRun.restore(jsonEncode(legacy), [deck])!.againCounts, isEmpty);
  });

  test('Anki text escapes comparisons and keeps intentional markup', () {
    final deck = FlashcardDeck(name: 'D', cards: [
      BookFlashcard(front: 'x<y e y>z & a', back: '<b>A</b>\nB &amp; C'),
    ]);
    for (final csv in [false, true]) {
      final text = exportAnkiText(deck, csv: csv);
      expect(text, contains('x&lt;y e y&gt;z &amp; a'));
      expect(text, contains('<b>A</b><br>B &amp; C'));
    }
  });

  testWidgets('details and statistics suspend the answer clock', (tester) async {
    final deck = FlashcardDeck(name: 'D', cards: [card('a')]);
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: StudyPage(deck: deck, onSave: () async {}),
    ));
    await tester.pumpAndSettle();
    final dynamic state = tester.state(find.byType(StudyPage));
    for (final icon in [Icons.info_outline, Icons.insights_outlined]) {
      await tester.tap(find.byIcon(icon).first);
      await tester.pumpAndSettle();
      final Duration stopped = state.elapsed;
      await tester.pump(const Duration(seconds: 5));
      expect(state.elapsed, stopped);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
      expect(state.elapsed, greaterThan(stopped));
    }
  });
}
