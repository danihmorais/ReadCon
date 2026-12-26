import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readcon/main.dart';

void main() {
  testWidgets('Reading week crosses years and preserves yesterday’s streak', (
    tester,
  ) async {
    const locale = Locale('pt');
    final strings = lookupAppLocalizations(locale);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ReadingStatsPage(
          books: [
            for (final progress in [0.0, 0.5, 1.0])
              Book(
                name: 'Book $progress',
                ext: 'pdf',
                storageId: '$progress',
                progress: progress,
              ),
          ],
          minutes: 90,
          dailyGoal: 20,
          today: DateTime(2027, 1, 1),
          days: const {'2026-12-31', '2026-12-30', '2026-12-26', '2026-12-25'},
          dailyMinutes: const {
            '2026-12-31': 30,
            '2026-12-30': 10,
            '2026-12-26': 5,
            '2026-12-25': 45,
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('90'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('${strings.weekly} · 45 min'), findsOneWidget);
    expect(find.text(strings.minutesAndGoal(0, 20)), findsOneWidget);
    expect(
      tester
          .widgetList<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .map((bar) => bar.value),
      [0, 1, 0.5, 0, 0, 0, 0.25],
    );
    for (final label in [strings.readingNow, strings.finishedBooks]) {
      final card = find.ancestor(of: find.text(label), matching: find.byType(Card));
      expect(find.descendant(of: card, matching: find.text('1')), findsOneWidget);
    }
  });
}
