import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/l10n/app_localizations.dart';
import 'package:readcon/sync_conflict_dialog.dart';

void main() {
  for (final oneDrive in [false, true]) {
    final provider = oneDrive ? 'OneDrive' : 'Google Drive';
    for (final local in [false, true]) {
      final choice = local ? 'local' : 'remote';
      testWidgets('$provider requires confirmation for $choice', (tester) async {
        String? result = 'pending';
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('pt'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    result = await showSyncConflictDialog(
                      context,
                      localTime: local ? '2026-12-20T11:03:15' : null,
                      cloudTime: DateTime(2026, 12, 19, 9, 5, 4)
                          .toUtc()
                          .toIso8601String(),
                      oneDrive: oneDrive,
                    );
                  },
                  child: const Text('Sync'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        Future<void> tap(String label) async {
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
        }

        await tap('Sync');
        expect(find.text('$provider\n19/12/2026 09:05:04'), findsOneWidget);
        expect(
          find.textContaining(
            local ? '20/12/2026 11:03:15' : 'Data e hora indisponíveis',
          ),
          findsOneWidget,
        );
        await tap('Cancelar');
        expect(result, isNull);

        for (final confirm in [false, true]) {
          result = 'pending';
          await tap('Sync');
          await tap(local ? 'Usar biblioteca local' : 'Usar $provider');
          expect(result, 'pending');
          expect(find.textContaining('irreversível'), findsOneWidget);
          expect(
            find.textContaining(
              local ? 'substituirá a versão na nuvem' : 'substituirá a biblioteca',
            ),
            findsOneWidget,
          );
          await tap(confirm ? 'Confirmar substituição' : 'Cancelar');
          expect(result, confirm ? choice : isNull);
        }
      });
    }
  }
}
