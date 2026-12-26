import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readcon/main.dart';

void main() {
  final strings = lookupAppLocalizations(const Locale('pt'));
  Widget host(Widget child) => MaterialApp(
    locale: const Locale('pt'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );

  testWidgets(
    'manual update shows real file progress then activates only on request',
    (tester) async {
      final result = Completer<String>();
      var snapshot = '2/8';
      var ready = false;
      var activated = false;
      await tester.pumpWidget(
        host(
          PwaUpdateDialog(
            check: () => result.future,
            progress: () => snapshot,
            onReady: () => ready = true,
            activate: () async {
              activated = true;
              return true;
            },
          ),
        ),
      );
      expect(find.text(strings.checkingUpdates), findsOneWidget);
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        isNull,
      );
      result.complete('downloading');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('25%'), findsOneWidget);
      expect(find.text(strings.updateNow), findsNothing);
      snapshot = 'available';
      await tester.pump(const Duration(milliseconds: 400));
      expect(ready, isTrue);
      expect(activated, isFalse);
      await tester.tap(find.text(strings.updateNow));
      await tester.pump();
      expect(activated, isTrue);
      expect(find.text(strings.pwaActivating), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('failed checks can be retried without leaving dialog', (
    tester,
  ) async {
    var tries = 0;
    await tester.pumpWidget(
      host(
        PwaUpdateDialog(
          onReady: () {},
          check: () async => tries++ == 0 ? 'error' : 'current',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.pwaRetry));
    await tester.pumpAndSettle();
    expect(find.text(strings.alreadyUpToDate), findsOneWidget);
    expect(find.text(strings.updateNow), findsNothing);
  });
}
