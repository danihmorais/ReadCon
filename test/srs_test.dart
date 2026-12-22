import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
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
  test(
    'forecast includes overdue and day 29 but excludes day 30 and suspended',
    () {
      final now = DateTime(2026, 12, 15, 12);
      final d = FlashcardDeck(
        name: 'A',
        cards: [
          for (final i in [-1, 0, 29, 30])
            BookFlashcard(
              front: 'x',
              back: '',
              dueAt: now.add(Duration(days: i)),
            ),
          BookFlashcard(front: 'x', back: '', suspended: true, dueAt: now),
        ],
      );
      final result = forecast([d], now);
      expect(result.length, 30);
      expect(result.first, 2);
      expect(result.last, 1);
      expect(result.reduce((a, b) => a + b), 3);
    },
  );
  test('restore keeps paused answer, elapsed time and queue', () {
    final d = FlashcardDeck(
      name: 'D',
      cards: [BookFlashcard(front: 'F', back: 'B')],
    );
    final r = StudyRun([StudyTarget(d, d.cards.first.id)])
      ..revealed = true
      ..paused = true
      ..elapsedMs = 900
      ..answers = {
        'a': ['x', true, []],
      };
    final saved = r.snapshot();
    final copy = StudyRun.restore(saved, [d])!;
    expect(copy.snapshot(), saved);
    d.review(d.cards.first, FlashcardRating.good, DateTime.now());
    expect(StudyRun.restore(saved, [d]), isNull);
  });
  test('custom shortcuts survive JSON and duplicates fall back', () {
    final d = FlashcardDeck(
      name: 'D',
      settings: {
        'shortcuts': [' ', 'a', 's', 'd', 'f'],
      },
    );
    expect(
      studyKeys(
        FlashcardDeck.fromJson(jsonDecode(jsonEncode(d.toJson()))).settings,
      )[1],
      'A',
    );
    expect(
      studyKeys({
        'shortcuts': ['a', 'A', '2', '3', '4'],
      }),
      defaultStudyKeys,
    );
  });
  test('interval previews leave state untouched and match next grade', () {
    for (final alg in ['fsrs', 'sm2']) {
      final deck = FlashcardDeck(name: 'D', settings: {'algorithm': alg});
      final c = BookFlashcard(front: 'Q', back: 'A');
      final time = DateTime(2026);
      for (final rating in FlashcardRating.values) {
        final data = jsonEncode(c.toJson());
        final delay = prediction(deck, c, rating, time);
        expect(jsonEncode(c.toJson()), data);
        deck.review(c, rating, time);
        expect(c.dueAt, time.add(delay));
      }
    }
  });
  test('cross-deck queue keeps origin even with identical card ids', () {
    final decks = [
      for (final n in ['A', 'B', 'C', 'D'])
        FlashcardDeck(
          name: n,
          cards: [
            BookFlashcard(id: 'x', front: n, back: 'B', tags: ['Bio']),
            BookFlashcard(front: 'Q', back: 'B'),
          ],
        ),
    ];
    final q = StudyFilter(
      decks.take(3).map((d) => d.id).toSet(),
      ' bio,other',
    ).select(decks, DateTime.now());
    expect(q.map((t) => t.card!.front), ['A', 'B', 'C']);
  });
  test('saved quick filter selects only oldest due eligible cards', () {
    final now = DateTime(2026);
    final d = FlashcardDeck(
      name: 'A',
      cards: [
        BookFlashcard(front: 'new', back: ''),
        for (final i in [0, 2, 1, -1, 3])
          BookFlashcard(
            front: '$i',
            back: '',
            reviewCount: 1,
            dueAt: now.subtract(Duration(days: i)),
            suspended: i == 3,
          ),
      ],
    );
    final filter = StudyFilter({d.id}, '', 2);
    final saved = StudyFilter.read(jsonDecode(jsonEncode(filter)));
    expect(saved.select([d], now).map((t) => t.card!.front), ['2', '1']);
    expect(StudyFilter({d.id}, '', 5).select([d], now).map((t) => t.card!.front),
        ['2', '1', '0', 'new']);
    d.cards.removeWhere((card) => !card.isNew);
    expect(saved.select([d], now).single.card!.front, 'new');
  });
  test('daily goals count distinct cards and allow today to be pending', () {
    final now = DateTime(2026, 5, 10, 12);
    final d = FlashcardDeck(
      name: 'd',
      settings: {'goal': 3},
      cards: [BookFlashcard(front: 'F', back: 'A')],
    );
    for (final days in [4, 2, 1, 1]) {
      d.review(
        d.cards.first,
        FlashcardRating.good,
        now.subtract(Duration(days: days)),
      );
    }
    final stats = StudyStats([d], now);
    expect(stats.streak, 2);
    expect(stats.progress, 0);
    expect(d.studiedCards(now.subtract(const Duration(days: 1))), 1);
    expect(StudyStats([d], now.add(const Duration(days: 1))).streak, 0);
  });
  test('daily logs include retries and exclude first exposure from recall', () {
    final now = DateTime(2026, 1, 1, 12);
    final d = FlashcardDeck(
      name: 'D',
      settings: {'goal': 2},
      cards: [BookFlashcard(front: 'X', back: 'Y')],
    );
    for (final grade in [
      FlashcardRating.good,
      FlashcardRating.again,
      FlashcardRating.hard,
    ]) {
      d.review(
        d.cards.single,
        grade,
        now,
        duration: const Duration(seconds: 30),
      );
    }
    final stats = StudyStats([d], now);
    final row = stats.days.values.single;
    expect(row.grades, [1, 1, 1, 0]);
    expect(row.reviews, 3);
    expect(row.minutes, 1.5);
    expect(row.retention, 50);
    expect(stats.completion(row), 50);
  });
  test(
    'FSRS week links logs, calendar and scheduled workload across years',
    () {
      final d = FlashcardDeck(name: 'D', settings: {'algorithm': 'fsrs'});
      final start = DateTime(2025, 12, 28, 12);
      for (int i = 0; i < 7; i++) {
        final now = start.add(Duration(days: i));
        d.cards.add(BookFlashcard(front: '$i', back: 'B'));
        for (final c in d.cards.where((c) => c.isDue(now))) {
          d.review(c, FlashcardRating.good, now);
        }
      }
      final end = start.add(const Duration(days: 6));
      final stats = StudyStats([d], end);
      expect(stats.streak, 7);
      expect(
        stats.days.values.fold<int>(0, (n, r) => n + r.reviews),
        d.cards.fold<int>(0, (n, c) => n + c.reviewCount),
      );
      expect(
        [
          ...calendarCells(2025),
          ...calendarCells(2026),
        ].where(stats.days.containsKey).length,
        7,
      );
      expect(calendarCells(2024, 2).whereType<DateTime>().length, 29);
      final load = forecast([d], end);
      for (final (i, n) in load.indexed) {
        expect(
          n,
          d.cards
              .where(
                (c) => studyDay(c.dueAt!) == stats.today.add(Duration(days: i)),
              )
              .length,
        );
      }
      expect(load.reduce((a, b) => a + b), 7);
    },
  );
  test(
    'milestone dates are stable after backup and removal of log entries',
    () {
      final d = FlashcardDeck(
        name: 'D',
        cards: [BookFlashcard(front: 'x', back: 'y')],
      );
      for (int i = 1; i <= 8; i++) {
        d.review(
          d.cards.single,
          FlashcardRating.good,
          DateTime(2026, 1, i, 12),
        );
      }
      final now = DateTime(2026, 2);
      final unlocked = studyAwards(d, now);
      expect(unlocked, {'r1': '2026-01-01', 's7': '2026-01-07'});
      d.settings['awards'] = unlocked;
      final copy = FlashcardDeck.fromJson(jsonDecode(jsonEncode(d.toJson())))
        ..cards.clear();
      expect(studyAwards(copy, now), unlocked);
    },
  );
  test('three sections round-trip and cannot advance out of sequence', () {
    final d = FlashcardDeck(
      name: 'd',
      cards: [
        for (final t in ['a', 'b', 'c'])
          BookFlashcard(front: t, back: 'x', tags: [t]),
      ],
    );
    var plan = StudyCourse('Course', [
      for (final t in ['a', 'b', 'c']) StudySection(t, d.id, t),
    ]);
    expect(plan.advance(2).position, 0);
    for (int i = 0; i < 3; i++) {
      final part = plan.sections[i];
      expect(part.queue([d]).single.card!.front, part.title);
      plan = StudyCourse.read(jsonDecode(jsonEncode(plan.advance(i))));
      expect(plan.position, i + 1);
      expect(plan.advance(i).position, i + 1);
    }
    expect(plan.done, isTrue);
  });
  testWidgets(
    'final grade rolls back on failure and retries using mapped keys',
    (tester) async {
      final d = FlashcardDeck(
        name: 'D',
        settings: {
          'shortcuts': ['x', 'a', 'b', 'c', 'd'],
        },
        cards: [BookFlashcard(front: 'Q', back: 'A')],
      );
      int attempts = 0;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: StudyPage(
            deck: d,
            onSave: () async => fail('expected final save'),
            onFinish: () async {
              if (++attempts == 1) throw StateError('offline');
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyX);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
      await tester.pumpAndSettle();
      expect(attempts, 1);
      expect(d.cards.single.reviewCount, 0);
      expect(d.settings['awards'], isNull);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
      await tester.pumpAndSettle();
      expect(attempts, 2);
      expect(d.cards.single.reviewCount, 1);
      expect(d.cards.single.reviews.single.rating, FlashcardRating.good);
    },
  );
  testWidgets(
    'mixed review resumes a paused answer then grades all three decks',
    (tester) async {
      final decks = [
        for (final name in ['A', 'B', 'C'])
          FlashcardDeck(
            name: name,
            cards: [
              BookFlashcard(
                id: 'same',
                front: name,
                back: 'answer',
                tags: ['test'],
              ),
            ],
          ),
      ];
      String? saved;
      Widget host(StudyRun run) => MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: StudyPage(
          key: ObjectKey(run),
          deck: decks.first,
          run: run,
          onSave: () async {},
          checkpoint: (s) async {
            saved = s;
          },
        ),
      );
      await tester.pumpWidget(
        host(
          StudyRun(
            StudyFilter(
              decks.map((d) => d.id).toSet(),
              'test',
            ).select(decks, DateTime.now()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.pause));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(host(StudyRun.restore(saved, decks)!));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(
          AppLocalizations.of(tester.element(find.byType(StudyPage)))!
              .studyResume,
        ),
      );
      await tester.pumpAndSettle();
      for (final d in decks) {
        if (d != decks.first) {
          await tester.sendKeyEvent(LogicalKeyboardKey.space);
          await tester.pumpAndSettle();
        }
        await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
        await tester.pumpAndSettle();
        expect(d.cards.single.reviews.single.rating, FlashcardRating.good);
      }
      expect(saved, isNull);
    },
  );
}
