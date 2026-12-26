import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readcon/main.dart';

import 'card_library_test.dart' show host;

Future<void> openDeckOption(WidgetTester tester, String option) async {
  await tester.tap(find.byTooltip(option));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('mistake review owns its checkpoint and never undoes a finished course', (t) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    final deck = FlashcardDeck(
      name: 'Course', cards: [BookFlashcard(front: 'Q', back: 'A')],
    );
    var completed = 0;
    String? checkpoint;
    await t.pumpWidget(host(StudyPage(
      deck: deck,
      onSave: () async {},
      onFinish: () async { completed++; },
      undoFinish: () async { completed--; },
      checkpoint: (value) async { checkpoint = value; },
    )));
    await t.pumpAndSettle();
    Future<void> press(String label) async {
      final button = find.text(label).last;
      await t.ensureVisible(button);
      await t.tap(button);
      await t.pumpAndSettle();
    }
    await press(strings.showAnswer);
    await press(strings.gradeAgain);
    expect(completed, 1);
    await press(strings.reviewMistakes);
    expect(checkpoint, isNotNull);
    final review = t.widget<StudyPage>(find.byType(StudyPage));
    expect(review.onFinish, isNull);
    expect(review.undoFinish, isNull);
    await press(strings.showAnswer);
    await press(strings.good);
    await press(strings.undo);
    expect(completed, 1);
    expect(deck.cards.single.reviewCount, 1);
  });

  testWidgets(
    'deck header shows templates, grid and setup centered without About',
    (t) async {
      final deck = FlashcardDeck(name: 'Deck');
      final s = lookupAppLocalizations(const Locale('pt'));
      await t.pumpWidget(
        host(FlashcardDeckPage(deck: deck, onSave: () async {})),
      );
      await t.pumpAndSettle();
      final page = find.byType(FlashcardDeckPage);
      final templates = find.byTooltip(s.cardTemplates);
      final grid = find.byTooltip(s.cardGrid);
      final setup = find.byTooltip(s.studySetup);
      expect(templates, findsOneWidget);
      expect(grid, findsOneWidget);
      expect(setup, findsOneWidget);
      final a = t.getCenter(templates);
      final b = t.getCenter(grid);
      final c = t.getCenter(setup);
      expect(b.dy, closeTo(a.dy, 0.5));
      expect(c.dy, closeTo(a.dy, 0.5));
      expect(b.dx - a.dx, closeTo(c.dx - b.dx, 1));
      final width = t.view.physicalSize.width / t.view.devicePixelRatio;
      expect(b.dx, closeTo(width / 2, 1));
      expect(
        find.descendant(of: page, matching: find.byTooltip('Sobre o ReadCon')),
        findsNothing,
      );
      expect(
        find.descendant(of: page, matching: find.byTooltip(s.transfer)),
        findsNothing,
      );
      expect(
        find.descendant(of: page, matching: find.byIcon(Icons.import_export)),
        findsNothing,
      );
      await t.tap(templates);
      await t.pumpAndSettle();
      expect(find.text(s.cardTemplates), findsWidgets);
    },
  );
  testWidgets('a move preserves card identity and history and can be undone', (
    t,
  ) async {
    final card = BookFlashcard(front: 'Question', back: 'Answer')
      ..scheduleReview(FlashcardRating.good, DateTime.now());
    final before = card.toJson();
    final a = FlashcardDeck(name: 'A', cards: [card]);
    final b = FlashcardDeck(name: 'B');
    int saves = 0;
    await t.pumpWidget(
      host(
        FlashcardDeckPage(
          deck: a,
          decks: [a, b],
          onSave: () async {
            saves++;
          },
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.more_vert).last);
    await t.pumpAndSettle();
    await t.tap(find.text('Mover'));
    await t.pumpAndSettle();
    await t.tap(find.text('B'));
    await t.pumpAndSettle();
    await t.tap(find.text('Mover para aqui'));
    await t.pumpAndSettle();
    expect(a.cards, isEmpty);
    expect(b.cards.single, same(card));
    expect(b.cards.single.toJson(), before);
    await t.tap(find.text('Desfazer'));
    await t.pumpAndSettle();
    expect(a.cards.single, same(card));
    expect(b.cards, isEmpty);
    expect(saves, 2);
  });
  testWidgets(
    'undo final answer restores the queue, grades and previous schedule',
    (t) async {
      final d = FlashcardDeck(
        name: 'D',
        cards: [BookFlashcard(front: 'Q', back: 'A')],
      );
      final run = StudyRun([StudyTarget(d, d.cards.first.id)]);
      final s = lookupAppLocalizations(const Locale('pt'));
      await t.pumpWidget(
        host(StudyPage(deck: d, run: run, onSave: () async {})),
      );
      await t.pumpAndSettle();
      await t.tap(find.text(s.showAnswer));
      await t.pumpAndSettle();
      await t.fling(find.byType(Card).first, const Offset(36, 0), 900);
      await t.pumpAndSettle();
      expect(run.queue, hasLength(1));
      await t.tap(find.text(s.good));
      await t.pumpAndSettle();
      expect(run.queue, isEmpty);
      await t.tap(find.byTooltip(s.undo));
      await t.pumpAndSettle();
      expect(run.queue.single.card!.isNew, isTrue);
      expect(run.grades, [0, 0, 0, 0]);
      expect(run.revealed, isTrue);
      expect(d.cards.single.reviews, isEmpty);
    },
  );
  testWidgets(
    'undo remains available before revealing the next card',
    (t) async {
      final d = FlashcardDeck(
        name: 'D',
        cards: [
          BookFlashcard(front: 'First question', back: 'First answer'),
          BookFlashcard(front: 'Second question', back: 'Second answer'),
        ],
      );
      final run = StudyRun([
        for (final card in d.cards) StudyTarget(d, card.id),
      ]);
      final s = lookupAppLocalizations(const Locale('pt'));
      await t.pumpWidget(
        host(StudyPage(deck: d, run: run, onSave: () async {})),
      );
      await t.pumpAndSettle();
      await t.tap(find.text(s.showAnswer));
      await t.pumpAndSettle();
      await t.tap(find.text(s.good));
      await t.pumpAndSettle();

      expect(run.queue, hasLength(1));
      expect(run.revealed, isFalse);
      expect(find.text(s.showAnswer), findsOneWidget);
      expect(find.byTooltip(s.undo), findsOneWidget);

      await t.tap(find.byTooltip(s.undo));
      await t.pumpAndSettle();

      expect(run.queue, hasLength(2));
      expect(run.queue.first.card!.front, 'First question');
      expect(run.grades, [0, 0, 0, 0]);
      expect(run.revealed, isTrue);
      expect(d.cards.first.reviews, isEmpty);
    },
  );
  testWidgets(
    'card moves can expand nested destination folders without searching',
    (t) async {
      final source = FlashcardDeck(
        name: 'Source',
        cards: [BookFlashcard(front: 'Question', back: 'Answer')],
      );
      final folder = FlashcardDeck(
        name: 'Destination folder',
        type: 'folder',
      );
      final destination = FlashcardDeck(
        name: 'Nested deck',
        parentId: folder.id,
      );
      await t.pumpWidget(
        host(
          FlashcardDeckPage(
            deck: source,
            decks: [source, folder, destination],
            onSave: () async {},
          ),
        ),
      );
      await t.pumpAndSettle();
      await openDeckOption(
        t,
        lookupAppLocalizations(const Locale('pt')).cardGrid,
      );
      await t.pumpAndSettle();
      await t.tap(find.byType(Checkbox).first);
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Mover'));
      await t.pumpAndSettle();

      final folderRow = find.widgetWithText(ListTile, 'Destination folder');
      expect(folderRow, findsOneWidget);
      expect(find.text('Nested deck'), findsNothing);
      expect(
        find.widgetWithText(ActionChip, 'Destination folder'),
        findsNothing,
      );
      await t.tap(folderRow);
      await t.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'Nested deck'), findsOneWidget);
      final moveButton = t.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Mover para aqui'),
      );
      expect(moveButton.onPressed, isNull);

      await t.tap(find.widgetWithText(ListTile, 'Nested deck'));
      await t.pumpAndSettle();
      await t.tap(find.text('Mover para aqui'));
      await t.pumpAndSettle();

      expect(source.cards, isEmpty);
      expect(destination.cards.single.front, 'Question');
      expect(folder.cards, isEmpty);
    },
  );
  testWidgets(
    'system back uses cancel and confirms discarding card-editor changes',
    (t) async {
      final deck = FlashcardDeck(name: 'Editor');
      final s = lookupAppLocalizations(const Locale('pt'));
      await t.pumpWidget(
        host(FlashcardDeckPage(deck: deck, onSave: () async {})),
      );
      await t.pumpAndSettle();
      await t.tap(find.text(s.newCard));
      await t.pumpAndSettle();
      await t.tap(find.text(s.simpleCard));
      await t.pumpAndSettle();
      final editor = find.widgetWithText(AlertDialog, s.addFlashcard);
      expect(editor, findsOneWidget);
      final frontField = find.descendant(
        of: editor,
        matching: find.byType(TextField),
      ).first;
      await t.enterText(frontField, 'Unsaved question');
      expect(
        t.widget<TextField>(frontField).controller!.text,
        'Unsaved question',
      );
      t.testTextInput.hide();
      await t.pumpAndSettle();

      final navigator = Navigator.of(
        t.element(find.byType(FlashcardDeckPage)),
        rootNavigator: true,
      );
      await navigator.maybePop();
      await t.pumpAndSettle();
      expect(find.text(s.discardChangesTitle), findsOneWidget);

      await t.tap(find.text(s.cancel).last);
      await t.pumpAndSettle();
      expect(find.text(s.addFlashcard), findsOneWidget);

      await navigator.maybePop();
      await t.pumpAndSettle();
      expect(find.text(s.discardChangesTitle), findsOneWidget);
      await t.tap(find.text(s.discardChanges));
      await t.pumpAndSettle();

      expect(find.text(s.addFlashcard), findsNothing);
      expect(deck.cards, isEmpty);
    },
  );
  testWidgets(
    'mobile grid moves selected cards and rolls back on save failure',
    (t) async {
      await t.binding.setSurfaceSize(const Size(360, 700));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final cards = [
        for (var i = 0; i < 3; i++) BookFlashcard(front: 'Q$i', back: 'A'),
      ];
      final a = FlashcardDeck(name: 'Source', cards: List.of(cards));
      final b = FlashcardDeck(name: 'Target');
      await t.pumpWidget(
        host(
          FlashcardDeckPage(
            deck: a,
            decks: [a, b],
            onSave: () async => throw StateError('offline'),
          ),
        ),
      );
      await t.pumpAndSettle();
      await openDeckOption(t, lookupAppLocalizations(const Locale('pt')).cardGrid);
      await t.pumpAndSettle();
      expect(find.byType(Checkbox), findsNWidgets(4));
      await t.tap(find.byType(Checkbox).first);
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Mover'));
      await t.pumpAndSettle();
      await t.tap(find.text('Target'));
      await t.pumpAndSettle();
      await t.tap(find.text('Mover para aqui'));
      await t.pumpAndSettle();
      expect(b.cards, isEmpty);
      expect(a.cards, cards);
      expect(find.textContaining('offline'), findsOneWidget);
    },
  );
  testWidgets(
    'folder move avoids collisions and undo restores the original name',
    (t) async {
      final folder = FlashcardDeck(name: 'French', type: 'folder');
      final deck = FlashcardDeck(name: 'Basics');
      final other = FlashcardDeck(name: 'Basics', parentId: folder.id);
      final decks = [folder, deck, other];
      await t.pumpWidget(
        host(FlashcardsPage(decks: decks, onSave: () async {})),
      );
      await t.pumpAndSettle();
      final row = find.widgetWithText(ListTile, 'Basics');
      await Scrollable.ensureVisible(t.element(row), alignment: 0.5);
      await t.pumpAndSettle();
      await t.longPress(row);
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Mover'));
      await t.pumpAndSettle();
      await t.tap(find.text('French').last);
      await t.pumpAndSettle();
      await t.tap(find.text('Mover para aqui'));
      await t.pumpAndSettle();
      expect(deck.parentId, folder.id);
      expect(deck.name, 'Basics (2)');
      await t.tap(find.text('Desfazer'));
      await t.pumpAndSettle();
      expect(deck.parentId, isNull);
      expect(deck.name, 'Basics');
    },
  );
  testWidgets('resetting study choices keeps courses and metadata', (t) async {
    final deck = FlashcardDeck(
      name: 'A',
      settings: {
        'limit': 4,
        'pinned': true,
        'courses': {'test': 1},
        'intervals': false,
      },
    );
    await t.pumpWidget(
      host(FlashcardDeckPage(deck: deck, onSave: () async {})),
    );
    await t.pumpAndSettle();
    await openDeckOption(t, lookupAppLocalizations(const Locale('pt')).studySetup);
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Restaurar padrão'));
    await t.pumpAndSettle();
    await t.tap(find.text('Restaurar padrão'));
    await t.pumpAndSettle();
    await t.tap(find.text('Salvar'));
    await t.pumpAndSettle();
    expect(deck.settings, {
      'pinned': true,
      'courses': {'test': 1},
    });
  });
  testWidgets('undoing a grid move keeps the grid interactive', (t) async {
    final a = FlashcardDeck(
      name: 'Source',
      cards: [BookFlashcard(front: 'Question', back: 'Answer')],
    );
    final b = FlashcardDeck(name: 'Target');
    await t.pumpWidget(
      host(FlashcardDeckPage(deck: a, decks: [a, b], onSave: () async {})),
    );
    await t.pumpAndSettle();
    await openDeckOption(t, lookupAppLocalizations(const Locale('pt')).cardGrid);
    await t.pumpAndSettle();
    await t.tap(find.byType(Checkbox).first);
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Mover'));
    await t.pumpAndSettle();
    await t.tap(find.text('Target'));
    await t.pumpAndSettle();
    await t.tap(find.text('Mover para aqui'));
    await t.pumpAndSettle();
    expect(b.cards, hasLength(1));
    await t.tap(find.text('Desfazer'));
    await t.pumpAndSettle();
    expect(b.cards, isEmpty);
    await t.tap(find.byType(Checkbox).first);
    await t.pumpAndSettle();
    expect(find.byTooltip('Mover'), findsOneWidget);
  });
  testWidgets(
    'course undo reverses completion and preserves the next grade on save failure',
    (t) async {
      final d = FlashcardDeck(
        name: 'Course',
        cards: [BookFlashcard(front: 'Q', back: 'A')],
      );
      final run = StudyRun([StudyTarget(d, d.cards.first.id)]);
      final s = lookupAppLocalizations(const Locale('pt'));
      var completed = false;
      var offline = true;
      await t.pumpWidget(
        host(
          StudyPage(
            deck: d,
            run: run,
            onSave: () async {},
            onFinish: () async {
              completed = true;
            },
            undoFinish: () async {
              if (offline) throw StateError('offline');
              completed = false;
            },
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text(s.showAnswer));
      await t.pumpAndSettle();
      await t.tap(find.text(s.easy));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip(s.undo));
      await t.pumpAndSettle();
      expect(completed, isTrue);
      expect(d.cards.single.reviewCount, 1);
      expect(run.queue, isEmpty);
      offline = false;
      await t.tap(find.byTooltip(s.undo));
      await t.pumpAndSettle();
      expect(completed, isFalse);
      expect(run.queue.single.card!.isNew, isTrue);
    },
  );
  testWidgets(
    'mobile selection removes only the chosen decks and can restore them',
    (t) async {
      await t.binding.setSurfaceSize(const Size(360, 740));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final items = [FlashcardDeck(name: 'One'), FlashcardDeck(name: 'Two')];
      final decks = List.of(items);
      await t.pumpWidget(
        host(FlashcardsPage(decks: decks, onSave: () async {})),
      );
      await t.pumpAndSettle();
      for (final item in items) {
        final row = find.widgetWithText(ListTile, item.name);
        await Scrollable.ensureVisible(t.element(row), alignment: 0.5);
        await t.pumpAndSettle();
        if (item == items.first) {
          await t.longPress(row);
        } else {
          await t.tap(row);
        }
        await t.pumpAndSettle();
      }
      await t.tap(find.byTooltip('Excluir'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, 'Excluir'));
      await t.pumpAndSettle();
      expect(decks, isEmpty);
      await t.tap(find.text('Desfazer'));
      await t.pumpAndSettle();
      expect(decks, items);
    },
  );
  testWidgets(
    'the move picker excludes descendants and searches nested destinations',
    (t) async {
      final a = FlashcardDeck(name: 'A', type: 'folder');
      final sub = FlashcardDeck(name: 'Hidden', type: 'folder', parentId: a.id);
      final b = FlashcardDeck(name: 'B', type: 'folder');
      final dest = FlashcardDeck(name: 'Music', type: 'folder', parentId: b.id);
      await t.pumpWidget(
        host(FlashcardsPage(decks: [a, sub, b, dest], onSave: () async {})),
      );
      await t.pumpAndSettle();
      final row = find.widgetWithText(ListTile, 'A');
      await Scrollable.ensureVisible(t.element(row), alignment: 0.5);
      await t.pumpAndSettle();
      await t.longPress(row);
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Mover'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).last, 'Hidden');
      await t.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'A › Hidden'), findsNothing);
      await t.enterText(find.byType(TextField).last, 'music');
      await t.pumpAndSettle();
      await t.tap(find.text('B › Music'));
      await t.pumpAndSettle();
      await t.tap(find.text('Mover para aqui'));
      await t.pumpAndSettle();
      expect(a.parentId, dest.id);
      expect(sub.parentId, a.id);
    },
  );
  testWidgets('review buttons remain usable on small displays', (t) async {
    await t.binding.setSurfaceSize(const Size(320, 540));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final deck = FlashcardDeck(
      name: 'Study',
      settings: {'reverse': true, 'background': 0xff17191d},
      cards: [BookFlashcard(front: 'Q', back: 'A')],
    );
    final s = lookupAppLocalizations(const Locale('pt'));
    await t.pumpWidget(host(StudyPage(deck: deck, onSave: () async {})));
    await t.pumpAndSettle();
    await t.tap(find.text(s.showAnswer));
    await t.pumpAndSettle();
    for (final text in [s.gradeAgain, s.hard, s.good, s.easy]) {
      expect(find.text(text).hitTestable(), findsOneWidget);
    }
    expect(find.text('1 d'), findsOneWidget);
  });
}
