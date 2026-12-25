import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readcon/main.dart';

import 'card_test_assets.dart';

void main() {
  configureCardTests();
  test('modern and legacy paths share folders and preserve parent cards', () {
    final root = FlashcardDeck(
      name: 'Saúde',
      cards: [BookFlashcard(front: 'A', back: 'B')],
    );
    final decks = importDeckPaths([
      root,
      FlashcardDeck(name: 'Saúde\u001fAnatomia\u001fOssos'),
      FlashcardDeck(name: 'Saúde::Anatomia::Músculos'),
    ], []);
    expect(root.pathIn(decks), 'Saúde::Geral');
    expect(root.cards.single.front, 'A');
    expect(decks.where((d) => d.folder), hasLength(2));
    expect(decks.last.pathIn(decks), 'Saúde::Anatomia::Músculos');
    final legacy = FlashcardDeck(name: 'Saúde\u001fAnatomia\u001fNervos');
    final recovered = withInbox([...decks, legacy]);
    expect(legacy.pathIn(recovered), 'Saúde::Anatomia::Nervos');
    expect(withInbox(recovered).length, recovered.length);
    final parent = FlashcardDeck(name: 'Curso');
    final migrated = withInbox([parent, FlashcardDeck(name: 'Curso\u001fA')]);
    expect(parent.pathIn(migrated), 'Curso::Geral');
  });

  test('empty folders and decks survive an APKG round trip', () async {
    final folder = FlashcardDeck(name: 'Curso', type: 'folder');
    final bytes = await buildAnkiApkg([
      folder,
      FlashcardDeck(name: 'Extra', type: 'folder', parentId: folder.id),
      FlashcardDeck(name: 'Teste', parentId: folder.id),
    ]);
    final restored = importDeckPaths(await parseAnkiApkg(bytes), []);
    expect(
      restored.map((d) => d.pathIn(restored)),
      unorderedEquals(['Curso', 'Curso::Extra', 'Curso::Teste']),
    );
    expect(restored.where((d) => d.folder), hasLength(2));
  });

  test('folder queue respects ancestry, suspension, archive and limits', () {
    final now = DateTime(2026, 1, 1);
    final decks = importDeckPaths([
      FlashcardDeck(
        name: 'A::B::C',
        settings: {'limit': 1},
        cards: [
          BookFlashcard(front: 'new', back: '1'),
          BookFlashcard(front: 'due', back: '2', dueAt: now),
        ],
      ),
      FlashcardDeck(
        name: 'A::D',
        cards: [
          BookFlashcard(front: 'off', back: '3', suspended: true),
          BookFlashcard(front: 'new', back: '4'),
        ],
      ),
      FlashcardDeck(name: 'A::E', settings: {'archived': true}),
      FlashcardDeck(name: 'F'),
    ], []);
    final scope = studyScope(decks, decks.first);
    expect(scope.map((d) => d.name), ['C', 'D']);
    expect(scopeQueue(scope, now).map((t) => t.card!.back), ['2', '4']);
  });

  testWidgets('folder opens with scoped statistics and review', (tester) async {
    final decks = importDeckPaths([
      FlashcardDeck(name: 'Curso::Unidade::Tema'),
      FlashcardDeck(name: 'Outro'),
    ], []);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('pt'),
        home: FlashcardsPage(decks: decks, onSave: () async {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Revisar agora'), findsOneWidget);
    final folder = find.widgetWithText(ListTile, 'Curso');
    await Scrollable.ensureVisible(tester.element(folder), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(folder.hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Revisar pasta'), findsOneWidget);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('Nova subpasta'), findsOneWidget);
    await tester.tap(find.text('Nova subpasta'));
    await tester.pumpAndSettle();
    expect(find.text('Nome do baralho'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(lookupAppLocalizations(const Locale('pt')).statistics));
    await tester.pumpAndSettle();
    final dashboard = tester.widget<StudyDashboard>(
      find.byType(StudyDashboard),
    );
    expect(dashboard.decks.single.name, 'Tema');
  });

  testWidgets('frame statistics callback is scoped to the open folder', (
    tester,
  ) async {
    final decks = importDeckPaths([
      FlashcardDeck(name: 'Curso::Unidade::Tema'),
      FlashcardDeck(name: 'Outro'),
    ], []);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('pt'),
        home: FlashcardsPage(
          decks: decks,
          onSave: () async {},
          frame: (body, menu, statistics) => Scaffold(
            appBar: AppBar(
              actions: [
                IconButton(
                  tooltip: 'Stats',
                  icon: const Icon(Icons.insights_outlined),
                  onPressed: statistics,
                ),
              ],
            ),
            body: body,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final folder = find.widgetWithText(ListTile, 'Curso');
    await Scrollable.ensureVisible(tester.element(folder), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(folder.hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Stats'));
    await tester.pumpAndSettle();
    final dashboard = tester.widget<StudyDashboard>(
      find.byType(StudyDashboard),
    );
    expect(dashboard.decks.single.name, 'Tema');
    expect(dashboard.title, 'Curso');
  });
}
