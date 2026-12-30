import 'dart:convert';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_test/flutter_test.dart';
import 'package:idb_shim/idb_shim.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readcon/document_storage.dart';
import 'package:readcon/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  DocumentStorage.useFactoryForTesting(newIdbFactoryMemory());

  Future<void> start(
    WidgetTester tester,
    Size size, {
    Book? book,
    Map<String, Object> stored = const {},
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      ...stored,
      if (book != null) 'books': [jsonEncode(book.toJson())],
    });
    await tester.pumpWidget(const ReadConApp());
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> waitForBook(WidgetTester tester) async {
    // DocumentStorage uses real async I/O outside the widget test clock.
    for (
      var i = 0;
      i < 50 && find.byType(SelectableText).evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(find.byType(SelectableText), findsWidgets);
  }

  Future<void> restart(WidgetTester tester, {bool withBook = false}) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(const ReadConApp());
    if (withBook) await waitForBook(tester);
    await tester.pumpAndSettle();
  }

  testWidgets('library restores the last book order after each restart', (tester) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    final books = [
      Book(name: 'C.txt', ext: 'txt', storageId: 'c', progress: .2),
      Book(name: 'A.txt', ext: 'txt', storageId: 'a', progress: .5),
      Book(name: 'B.txt', ext: 'txt', storageId: 'b', progress: .8),
    ];
    await start(tester, const Size(900, 1200), stored: {
      'books': books.map((book) => jsonEncode(book.toJson())).toList(),
      BookOpeningHistory.key: ['b', 'c'],
      'readcon_library_book_order': 'unknown',
    });
    void expectOrder(String names) {
      final positions = [
        for (final name in names.split(''))
          tester.getTopLeft(find.text('$name.txt')).dy,
      ];
      expect(positions[0], lessThan(positions[1]));
      expect(positions[1], lessThan(positions[2]));
    }

    expectOrder('CAB');
    for (final (label, names) in [
      (strings.sortTitle, 'ABC'),
      (strings.sortProgress, 'BAC'),
      (strings.sortLastOpened, 'CBA'),
      (strings.importOrder, 'CAB'),
    ]) {
      final prefs = await SharedPreferences.getInstance();
      final revision = prefs.getInt('readcon_content_revision') ?? 0;
      await tap(tester, find.byTooltip(strings.sortBy));
      await tap(tester, find.text(label));
      expectOrder(names);
      expect(prefs.getInt('readcon_content_revision'), greaterThan(revision));
      await restart(tester);
      expectOrder(names);
    }
  });

  testWidgets('mobile theme opens from each home menu', (tester) async {
    await start(tester, const Size(320, 760));
    final s = lookupAppLocalizations(const Locale('pt'));
    for (final icon in [null, Icons.style_outlined, Icons.auto_stories_outlined]) {
      if (icon != null) await tap(tester, find.byIcon(icon).last);
      final material = MaterialLocalizations.of(tester.element(find.byType(LibraryPage)));
      await tap(tester, find.byTooltip(material.moreButtonTooltip));
      if (icon == null) {
        expect(find.text('Personalização de leitura'), findsOneWidget);
      }
      await tap(tester, find.text(s.appTheme));
      final sheet = find.byType(AppThemeSettingsSheet);
      expect(sheet, findsOneWidget);
      Navigator.of(tester.element(sheet)).pop();
      await tester.pumpAndSettle();
    }
    expect(find.widgetWithText(FloatingActionButton, s.uiNewNotebook), findsOneWidget);
  });

  testWidgets('wrapped book filters have a compact gap', (tester) async {
    await start(
      tester,
      const Size(320, 760),
      book: Book(name: 'Livro.txt', ext: 'txt', storageId: 'filters'),
    );
    final s = lookupAppLocalizations(const Locale('pt'));
    final first = tester.getRect(find.widgetWithText(ChoiceChip, s.allBooks));
    final next = find.byType(ChoiceChip).evaluate()
        .map((e) => tester.getRect(find.byWidget(e.widget)))
        .firstWhere((rect) => rect.top > first.top);
    expect(next.top - first.bottom, inInclusiveRange(0, 8));
    expect(first.height, lessThan(48));
  });

  testWidgets('Tab menus use horizontal dots on iOS', (tester) async {
    await start(tester, const Size(390, 760));
    await tap(tester, find.byIcon(Icons.style_outlined).last);
    final strings = lookupAppLocalizations(const Locale('pt'));
    expect(find.byTooltip(strings.transfer), findsNothing);
    expect(find.byIcon(Icons.more_horiz), findsOneWidget);
    expect(
      find.descendant(
        of: find.byTooltip(
      MaterialLocalizations.of(tester.element(find.byType(LibraryPage))).moreButtonTooltip,
    ),
        matching: find.byIcon(Icons.more_horiz),
      ),
      findsOneWidget,
    );
    final board = find.byTooltip('Quadro de avisos');
    final dots = find.byIcon(Icons.more_horiz).first;
    final boardPosition = tester.getCenter(board);
    final menuPosition = tester.getCenter(dots);
    await tester.tap(find.byIcon(Icons.auto_stories_outlined).last);
    await tester.pump();
    expect(find.byType(NotebooksPage), findsOneWidget);
    expect(tester.getCenter(board), boardPosition);
    expect(tester.getCenter(dots), menuPosition);
    await tester.pumpAndSettle();
    expect(tester.getCenter(board), boardPosition);
    expect(tester.getCenter(dots), menuPosition);
    await tap(tester, dots);
    expect(find.text('Importar cadernos'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  for (final width in [320.0, 390.0]) {
    testWidgets('shared mobile header and titles at $width', (tester) async {
      await start(tester, Size(width, 760));
      final strings = lookupAppLocalizations(const Locale('pt'));
      for (final (icon, title) in [
        (null, strings.myLibrary),
        (Icons.style_outlined, strings.flashcardLibraryTitle),
        (Icons.auto_stories_outlined, 'Cadernos'),
      ]) {
        if (icon != null) await tap(tester, find.byIcon(icon).last);
        final board = tester.getCenter(find.byTooltip('Quadro de avisos'));
        final cloud = tester.getCenter(find.byTooltip(strings.backupSyncUpdates));
        final about = tester.getCenter(find.byTooltip('Sobre o ReadCon'));
        final brand = tester.getRect(find.text('ReadCon').first);
        expect(about.dx - brand.right, inInclusiveRange(0, 26));
        expect(about.dy, closeTo(board.dy, 1));
        final update = tester.getCenter(find.byTooltip(strings.checkForUpdates));
        expect(about.dx, lessThan(update.dx));
        expect(update.dx, lessThan(cloud.dx));
        expect(cloud.dx, lessThan(board.dx));
        final heading = find.text(title).first;
        expect(tester.getTopLeft(heading).dx, closeTo(16, 1));
        if (icon == Icons.style_outlined) {
          expect(find.byTooltip(strings.transfer), findsNothing);
          expect(find.byIcon(Icons.more_vert).hitTestable(), findsWidgets);
          final transfer = find.byTooltip(
      MaterialLocalizations.of(tester.element(find.byType(LibraryPage))).moreButtonTooltip,
    );
          expect(transfer, findsOneWidget);
          expect(find.byIcon(Icons.import_export), findsNothing);
          final menu = tester.getCenter(transfer);
          expect(menu.dx, greaterThan(board.dx));
          expect(menu.dy, closeTo(board.dy, 1));
          await tap(tester, transfer);
          expect(find.text(strings.importAnkiPackage), findsOneWidget);
          expect(find.text(strings.exportAnkiPackage), findsOneWidget);
          expect(find.text(strings.importFlashcards), findsOneWidget);
          expect(find.text(strings.exportFlashcards), findsOneWidget);
          await tester.tapAt(const Offset(12, 500));
          await tester.pumpAndSettle();
        }
        if (title == 'Cadernos') {
          expect(find.text('Neste dispositivo'), findsNothing);
          final menu = tester.getCenter(find.byIcon(Icons.more_vert).first);
          expect(menu.dx, greaterThan(board.dx));
          expect(menu.dy, closeTo(board.dy, 1));
          await tap(tester, find.byIcon(Icons.more_vert).first);
          expect(find.text('Importar cadernos'), findsOneWidget);
          await tester.tapAt(const Offset(12, 500));
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('Flashcards statistics open card study stats, not reading stats', (
    tester,
  ) async {
    await start(tester, const Size(800, 500));
    final strings = lookupAppLocalizations(const Locale('pt'));
    await tap(tester, find.byIcon(Icons.style_outlined).last);
    await tap(tester, find.byTooltip(strings.statistics));
    expect(find.byType(StudyDashboard), findsOneWidget);
    expect(find.text(strings.weekly), findsWidgets);
    expect(find.text(strings.readingStatisticsTitle), findsNothing);
    await tester.scrollUntilVisible(
      find.text(strings.forecastTitle),
      300,
      scrollable: find
          .descendant(
            of: find.byType(StudyDashboard),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text(strings.forecastTitle), findsOneWidget);
    Navigator.of(tester.element(find.byType(StudyDashboard))).pop();
    await tester.pumpAndSettle();
    await tap(tester, find.byIcon(Icons.menu_book_outlined).last);
    await tap(tester, find.byTooltip(strings.readingStatisticsTitle));
    expect(find.byType(ReadingStatsPage), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text(strings.readingStatisticsTitle), findsOneWidget);
    expect(find.text(strings.flashcardsCount(0)), findsNothing);
    expect(find.text(strings.flashcardReviewsCount(0)), findsNothing);
    expect(find.byType(StudyDashboard), findsNothing);
  });

  testWidgets('Flashcards mobile more menu opens card study stats', (
    tester,
  ) async {
    await start(tester, const Size(390, 760));
    final strings = lookupAppLocalizations(const Locale('pt'));
    await tap(tester, find.byIcon(Icons.style_outlined).last);
    final page = find.byType(FlashcardsPage);
    await tap(
      tester,
      find.byTooltip(
        MaterialLocalizations.of(tester.element(page)).moreButtonTooltip,
      ),
    );
    expect(find.text(strings.readingStatisticsTitle), findsNothing);
    expect(find.text(strings.statistics), findsNothing);
    await tester.tapAt(const Offset(12, 500));
    await tester.pumpAndSettle();
  });

  testWidgets(
    'Wide cloud menu keeps provider headings and hides unavailable installation',
    (tester) async {
      await start(tester, const Size(1200, 900));
      final strings = lookupAppLocalizations(const Locale('pt'));
      await tap(tester, find.byTooltip(strings.backupSyncUpdates));
      expect(find.text(strings.pwaInstall), findsNothing);
      expect(find.text(strings.sendFeedback), findsOneWidget);
      for (final provider in ['Google Drive', 'OneDrive']) {
        final header = tester.widget<PopupMenuItem<String>>(
          find.ancestor(
            of: find.text(provider),
            matching: find.byType(PopupMenuItem<String>),
          ),
        );
        expect(header.enabled, isFalse);
        expect(header.height, 32);
      }
    },
  );

  testWidgets(
    'A page can be deleted in its list and undone only in its pane for five seconds',
    (tester) async {
      await start(tester, const Size(1200, 800));
      await tap(tester, find.byIcon(Icons.vertical_split_outlined));
      await tap(
        tester,
        find.descendant(
          of: find.byType(SimpleDialog),
          matching: find.text('Cadernos'),
        ),
      );
      expect(find.text('Fechar Cadernos'), findsOneWidget);
      final notes = find.byType(NotebooksPage);
      final strings = lookupAppLocalizations(const Locale('pt'));
      expect(find.byTooltip(strings.backupSyncUpdates), findsNWidgets(2));
      await tap(tester, find.byTooltip(strings.backupSyncUpdates).first);
      expect(find.text('Google Drive'), findsOneWidget);
      expect(find.text('OneDrive'), findsOneWidget);
      await tester.tapAt(const Offset(12, 500));
      await tester.pumpAndSettle();
      for (final name in ['Novo caderno', 'Nova seção', 'Nova página']) {
        await tap(tester, find.text(name));
        if (name == 'Nova página') {
          expect(find.text('Página 1'), findsOneWidget);
        } else if (name == 'Nova seção') {
          expect(find.text('Seção 01'), findsOneWidget);
        } else {
          await tester.enterText(find.byType(TextFormField), name);
        }
        await tap(tester, find.text('Salvar'));
      }
      await tap(
        tester,
        find.descendant(of: notes, matching: find.byType(BackButton)),
      );
      await tap(tester, find.byTooltip('Excluir página'));
      await tap(tester, find.text('Cancelar'));
      expect(find.text('Página 1'), findsOneWidget);
      await tap(tester, find.byTooltip('Excluir página'));
      await tap(tester, find.text('Excluir'));
      expect(find.text('Item excluído'), findsOneWidget);
      expect(tester.getCenter(find.text('Item excluído')).dx, greaterThan(600));
      expect(find.text('5 s'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('4 s'), findsOneWidget);
      await tap(tester, find.text('Desfazer'));
      expect(find.text('Página 1'), findsOneWidget);
      await tap(tester, find.byTooltip('Excluir página'));
      await tap(tester, find.text('Excluir'));
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('Item excluído'), findsNothing);
      expect(find.text('Página 1'), findsNothing);
      for (final level in ['seção', 'caderno']) {
        await tap(
          tester,
          find.descendant(of: notes, matching: find.byType(BackButton)),
        );
        await tap(tester, find.byTooltip('Excluir $level'));
        await tap(tester, find.text('Cancelar'));
        await tap(tester, find.byTooltip('Excluir $level'));
        await tap(tester, find.text('Excluir'));
        expect(find.byTooltip('Excluir $level'), findsNothing);
      }
    },
  );

  testWidgets('No split action on phones', (tester) async {
    await start(tester, const Size(390, 844));
    expect(find.byIcon(Icons.vertical_split_outlined), findsNothing);
  });

  testWidgets('Desktop enables split after resizing and accepts mouse drags', (
    tester,
  ) async {
    await start(tester, const Size(480, 800));
    final action = find.byIcon(Icons.vertical_split_outlined);
    expect(action, findsNothing);
    tester.view.physicalSize = const Size(1280, 560);
    await tester.pumpAndSettle();
    await tap(tester, action);
    await tap(
      tester,
      find.descendant(
        of: find.byType(SimpleDialog),
        matching: find.text('Cadernos'),
      ),
    );
    final notes = find.byType(NotebooksPage);
    final state = tester.state(notes);
    await tester.drag(
      find.byKey(const ValueKey('pane-divider')),
      const Offset(100, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(notes).width, closeTo(528, 1));
    tester.view.physicalSize = const Size(800, 1200);
    await tester.pumpAndSettle();
    expect(tester.state(notes), same(state));
    expect(tester.getSize(notes).width, 800);
  }, variant: TargetPlatformVariant.desktop());

  testWidgets('A linked book opens over notes and leaves flashcards visible', (
    tester,
  ) async {
    const speech = MethodChannel('flutter_tts');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      speech,
      (call) async => call.method == 'stop' ? 1 : null,
    );
    final id = DocumentStorage.createId();
    await tester.runAsync(
      () => DocumentStorage.writeBytes(id, utf8.encode('Conteúdo do livro')),
    );
    final book = Book(name: 'Livro.txt', ext: 'txt', storageId: id);
    Map<String, dynamic> node(String name, List<Object> children) => {
      'id': name,
      'name': name,
      'board': false,
      'blocks': [],
      'ink': [],
      'children': children,
    };
    final page = node('Página', [])..['book'] = id;
    final tree = node('Root', [
      node('Caderno', [
        node('Seção', [page]),
      ]),
    ])..['path'] = [0, 0, 0];
    await start(
      tester,
      const Size(1280, 900),
      book: book,
      stored: {
        'readcon_notebooks_v1': jsonEncode(tree),
        'readcon_tablet_workspace_v1': jsonEncode({
          'primary': 'flashcards',
          'secondary': 'notebooks',
          'reversed': true,
        }),
      },
    );
    final cards = find.byType(FlashcardsPage);
    final state = tester.state(cards);
    await tester.tap(find.text(book.name));
    await waitForBook(tester);
    await tester.pumpAndSettle();
    expect(tester.state(cards), same(state));
    expect(tester.getTopLeft(find.byType(ReaderPage)).dx, 0);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(book.name), findsOneWidget);
    expect(tester.state(cards), same(state));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'Portrait keyboard leaves room below the divider until dismissed',
    (tester) async {
      await start(tester, const Size(800, 1200));
      await tap(tester, find.byIcon(Icons.vertical_split_outlined));
      await tap(
        tester,
        find.descendant(
          of: find.byType(SimpleDialog),
          matching: find.text('Cadernos'),
        ),
      );
      final notes = find.byType(NotebooksPage);
      final divider = find.byKey(const ValueKey('pane-divider'));
      await tester.drag(divider, const Offset(0, 240));
      await tester.pumpAndSettle();
      final original = tester.getTopLeft(notes).dy;
      addTearDown(tester.view.resetViewInsets);
      tester.view.viewInsets = const FakeViewPadding(bottom: 420);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(notes).dy, lessThanOrEqualTo(520));
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(notes).dy, closeTo(original, 1));
    },
  );

  testWidgets('Wide reader pane retains actions when the sidebar is hidden', (
    tester,
  ) async {
    await start(tester, const Size(1600, 900));
    await tap(tester, find.byIcon(Icons.vertical_split_outlined));
    await tap(
      tester,
      find.descendant(
        of: find.byType(SimpleDialog),
        matching: find.text('Cadernos'),
      ),
    );
    final divider = find.byKey(const ValueKey('pane-divider'));
    await tester.drag(divider, const Offset(300, 0));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(divider).dx, greaterThan(1024));
    expect(find.byIcon(Icons.manage_search), findsNothing);
    expect(find.byIcon(Icons.track_changes), findsNothing);
    final page = find.byType(LibraryPage);
    await tap(
      tester,
      find.byTooltip(
        MaterialLocalizations.of(tester.element(page)).moreButtonTooltip,
      ).first,
    );
    final strings = lookupAppLocalizations(const Locale('pt'));
    expect(find.text(strings.searchAnnotations), findsOneWidget);
    expect(find.text(strings.dailyGoal), findsOneWidget);
  });

  testWidgets('Restores the last split and double-tap reset after restart', (
    tester,
  ) async {
    await start(tester, const Size(1200, 800));
    final divider = find.byKey(const ValueKey('pane-divider'));
    final notes = find.byType(NotebooksPage);

    Future<void> split() async {
      await tap(tester, find.byIcon(Icons.vertical_split_outlined));
      await tap(
        tester,
        find.descendant(
          of: find.byType(SimpleDialog),
          matching: find.text('Cadernos'),
        ),
      );
    }

    await split();
    await tester.drag(divider, const Offset(180, 0));
    await tester.pumpAndSettle();
    expect(tester.getSize(notes).width, closeTo(408, 1));
    await tester.drag(divider, const Offset(-60, 0));
    await tester.pumpAndSettle();
    expect(tester.getSize(notes).width, closeTo(468, 1));

    await restart(tester);
    expect(tester.getSize(notes).width, closeTo(468, 1));
    await tester.tap(divider);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(divider);
    await tester.pumpAndSettle();
    await restart(tester);
    expect(tester.getSize(notes).width, 588);
  });

  testWidgets(
    'Reopens the swapped areas in order and remembers leaving split',
    (tester) async {
      await start(tester, const Size(1200, 800));
      await tap(tester, find.byIcon(Icons.style_outlined));
      await tap(tester, find.byIcon(Icons.vertical_split_outlined));
      await tap(
        tester,
        find.descendant(
          of: find.byType(SimpleDialog),
          matching: find.text('Cadernos'),
        ),
      );
      await tap(tester, find.byIcon(Icons.swap_horiz));
      await tester.drag(
        find.byKey(const ValueKey('pane-divider')),
        const Offset(120, 0),
      );
      await tester.pumpAndSettle();
      final notes = find.byType(NotebooksPage);
      final cards = find.byType(FlashcardsPage);
      await restart(tester);
      expect(tester.getTopLeft(notes).dx, 0);
      expect(tester.getSize(notes).width, closeTo(708, 1));
      expect(tester.getTopLeft(cards).dx, closeTo(732, 1));

      tester.view.physicalSize = const Size(800, 1200);
      await restart(tester);
      expect(
        tester.getTopLeft(notes).dy,
        lessThan(tester.getTopLeft(cards).dy),
      );
      await tap(tester, find.byKey(const ValueKey('close-1')));
      await restart(tester);
      expect(notes, findsOneWidget);
      expect(cards, findsNothing);
      expect(find.byKey(const ValueKey('pane-divider')), findsNothing);
    },
  );

  testWidgets('Split, swap, rotate and expand without restarting notebooks', (
    tester,
  ) async {
    await start(tester, const Size(1200, 800));
    await tap(tester, find.byIcon(Icons.vertical_split_outlined));
    await tap(
      tester,
      find.descendant(
        of: find.byType(SimpleDialog),
        matching: find.text('Cadernos'),
      ),
    );
    final notes = find.byType(NotebooksPage);
    final state = tester.state(notes);
    expect(tester.getSize(notes).width, 588);
    expect(tester.getTopLeft(notes).dx, 612);
    final divider = find.byKey(const ValueKey('pane-divider'));
    await tester.drag(divider, const Offset(180, 0));
    await tester.pumpAndSettle();
    final resizedWidth = tester.getSize(notes).width;
    expect(resizedWidth, closeTo(408, 1));
    expect(tester.state(notes), same(state));
    await tap(tester, find.byIcon(Icons.swap_horiz));
    expect(tester.getTopLeft(notes).dx, 0);
    tester.view.physicalSize = const Size(800, 1200);
    await tester.pumpAndSettle();
    expect(tester.getSize(notes).width, 800);
    final height = tester.getSize(notes).height;
    final total = 1200 - tester.getTopLeft(notes).dy - 24;
    expect(height / total, closeTo(1 - resizedWidth / 1176, 0.001));
    await tester.drag(
      divider,
      const Offset(0, -160),
      kind: PointerDeviceKind.stylus,
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(notes).height, closeTo(height - 160, 1));
    await tester.tap(divider);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(divider);
    await tester.pumpAndSettle();
    expect(tester.getSize(notes).height, closeTo(total / 2, 1));
    await tap(tester, find.byKey(const ValueKey('close-0')));
    expect(tester.state(notes), same(state));
    await tap(tester, find.byIcon(Icons.vertical_split_outlined));
    await tap(
      tester,
      find.descendant(
        of: find.byType(SimpleDialog),
        matching: find.text('Flashcards'),
      ),
    );
    expect(find.byType(FlashcardsPage), findsOneWidget);
    expect(tester.state(notes), same(state));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(FlashcardsPage), findsNothing);
    expect(tester.state(notes), same(state));
  });

  testWidgets('Open a second area while reading and keep the book mounted', (
    tester,
  ) async {
    // Closing the reader stops speech, even when no narration is active.
    const speech = MethodChannel('flutter_tts');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      speech,
      (call) async => call.method == 'stop' ? 1 : null,
    );
    final id = DocumentStorage.createId();
    await tester.runAsync(
      () => DocumentStorage.writeBytes(id, utf8.encode('Conteúdo do livro')),
    );
    final book = Book(name: 'Livro.txt', ext: 'txt', storageId: id);
    await start(tester, const Size(1280, 900), book: book);
    await tester.ensureVisible(find.text(book.name));
    await tester.tap(find.text(book.name));
    await waitForBook(tester);
    await tester.pumpAndSettle();
    final reader = find.byType(ReaderPage);
    final state = tester.state(reader);
    final strings = lookupAppLocalizations(const Locale('pt'));
    final cloud = find.descendant(
      of: reader,
      matching: find.byTooltip(strings.backupSyncUpdates),
    );
    expect(cloud, findsOneWidget);
    final update = find.descendant(
      of: reader,
      matching: find.byTooltip(strings.checkForUpdates),
    );
    expect(tester.getCenter(update).dx, lessThan(tester.getCenter(cloud).dx));
    await tap(tester, cloud);
    expect(find.text(strings.syncGoogleDrive), findsOneWidget);
    expect(find.text(strings.oneDriveSync), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(tester.state(reader), same(state));
    final more = find.descendant(
      of: reader,
      matching: find.byTooltip(
        MaterialLocalizations.of(tester.element(reader)).moreButtonTooltip,
      ),
    );
    await tap(tester, more);
    await tap(tester, find.text(strings.uiSplitScreen));
    await tap(
      tester,
      find.descendant(
        of: find.byType(SimpleDialog),
        matching: find.text('Flashcards'),
      ),
    );
    expect(tester.state(reader), same(state));
    expect(tester.getSize(reader).width, 628);
    expect(cloud, findsOneWidget);
    expect(find.byType(FlashcardsPage), findsOneWidget);
    await tester.drag(
      find.byKey(const ValueKey('pane-divider')),
      const Offset(-180, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(reader).width, closeTo(448, 1));
    expect(tester.state(reader), same(state));
    await tap(tester, find.byIcon(Icons.swap_horiz));
    await restart(tester, withBook: true);
    expect(tester.widget<ReaderPage>(reader).book.storageId, id);
    expect(tester.getTopLeft(reader).dx, closeTo(472, 1));
    expect(find.byType(FlashcardsPage), findsOneWidget);
    final reopened = tester.state(reader);
    await tap(tester, find.byKey(const ValueKey('close-1')));
    expect(tester.state(reader), same(reopened));
    expect(tester.getSize(reader).width, 1280);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Discover opens as a modal from the Library menu', (
    tester,
  ) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    for (final size in [const Size(390, 760), const Size(1280, 900)]) {
      await start(tester, size);
      final page = find.byType(LibraryPage);
      expect(find.byIcon(Icons.explore_outlined), findsNothing);
      final more = find.descendant(
        of: page,
        matching: find.byTooltip(
          MaterialLocalizations.of(tester.element(page)).moreButtonTooltip,
        ),
      );
      expect(more, findsOneWidget);
      await tap(tester, more);
      expect(find.text(strings.discover), findsOneWidget);
      await tap(tester, find.text(strings.discover));
      expect(find.text(strings.webReaderTitle), findsOneWidget);
      expect(find.text(strings.saveArticleByUrl), findsOneWidget);
      expect(find.text(strings.opdsCatalogs), findsOneWidget);
      expect(find.text(strings.addCatalog), findsOneWidget);
      await tap(tester, find.text(strings.saveArticleByUrl));
      expect(find.text(strings.saveArticleTitle), findsOneWidget);
      await tap(tester, find.text(strings.cancel));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }
  });

  testWidgets('Changing area closes the open folder frame on phone and desktop', (
    tester,
  ) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    final folder = FlashcardDeck(name: 'Curso', type: 'folder');
    final deck = FlashcardDeck(
      name: 'Tema',
      parentId: folder.id,
      cards: [BookFlashcard(front: 'Q', back: 'A')],
    );
    for (final size in [const Size(390, 760), const Size(1280, 900)]) {
      await start(
        tester,
        size,
        stored: {
          'flashcard_decks': [
            jsonEncode(folder.toJson()),
            jsonEncode(deck.toJson()),
          ],
        },
      );
      if (size.width < 600) {
        await tap(tester, find.byIcon(Icons.style_outlined).last);
      } else {
        await tap(tester, find.text(strings.flashcardLibraryTitle).first);
      }
      await tap(tester, find.text('Curso').first);
      expect(find.text('Revisar pasta'), findsOneWidget);

      if (size.width < 600) {
        await tap(tester, find.byIcon(Icons.menu_book_outlined).last);
      } else {
        await tap(tester, find.widgetWithText(ListTile, strings.library));
      }
      expect(find.text('Revisar pasta'), findsNothing);
      expect(find.text('Minha biblioteca'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }
  });

  Map<String, dynamic> notebookNode(String name, List<Object> children) => {
    'id': name,
    'name': name,
    'board': false,
    'blocks': <Object>[],
    'ink': <Object>[],
    'children': children,
  };

  Map<String, dynamic> notebookTree() {
    final page = notebookNode('Página 1', [])
      ..['blocks'] = [
        {
          'kind': 'text',
          'x': 0.0,
          'y': 0.0,
          'text': 'ab cd',
          'checked': false,
        },
      ]
      ..['book'] = 'book-1'
      ..['favorite'] = true
      ..['links'] = ['outra-pagina']
      ..['versions'] = [
        {
          'time': 1,
          'name': 'Página 1',
          'board': false,
          'blocks': <Object>[],
          'ink': <Object>[],
          'links': <Object>[],
          'book': null,
          'rich': null,
          'text': '',
        },
      ];
    return notebookNode('Root', [
      notebookNode('Estudos', [
        notebookNode('Seção A', [page]),
      ]),
    ])..['path'] = [0, 0, 0];
  }

  testWidgets('Notebook statistics open from the mobile more menu', (
    tester,
  ) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    await start(
      tester,
      const Size(390, 760),
      stored: {'readcon_notebooks_v1': jsonEncode(notebookTree())},
    );
    await tap(tester, find.byIcon(Icons.auto_stories_outlined).last);
    final page = find.byType(NotebooksPage);
    await tap(
      tester,
      find.byTooltip(
        MaterialLocalizations.of(tester.element(page)).moreButtonTooltip,
      ),
    );
    expect(find.text(strings.notebookStatisticsTitle), findsNothing);
    await tester.tapAt(const Offset(12, 500));
    await tester.pumpAndSettle();
  });

  testWidgets('Notebook statistics open from the desktop header button', (
    tester,
  ) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    await start(
      tester,
      const Size(1280, 900),
      stored: {'readcon_notebooks_v1': jsonEncode(notebookTree())},
    );
    await tap(tester, find.text('Cadernos').first);
    expect(find.byType(NotebooksPage), findsOneWidget);
    await tap(tester, find.byTooltip(strings.notebookStatisticsTitle));
    expect(find.byType(NotebookStatsPage), findsOneWidget);
    expect(find.text('Estudos'), findsOneWidget);
  });

  testWidgets('Backup status is shown in the cloud menu, not the library', (
    tester,
  ) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    await start(tester, const Size(390, 760));
    expect(find.text(strings.uiNoBackupRecorded), findsNothing);
    await tap(tester, find.byTooltip(strings.backupSyncUpdates));
    expect(find.text(strings.uiNoBackupRecorded), findsOneWidget);
  });

  testWidgets('Cloud menu warns about pending annotations and audio', (
    tester,
  ) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    final book = Book(name: 'Livro.txt', ext: 'txt', storageId: 'livro-1')
      ..highlights.addAll(
        List.generate(
          20,
          (i) => BookHighlight(start: i, end: i + 1, quote: 'trecho $i'),
        ),
      )
      ..audioNotes.add(
        BookAudioNote(
          id: 'audio-1',
          page: 1,
          data: base64Encode([1, 2, 3]),
          durationMs: 100,
        ),
      );
    await start(
      tester,
      const Size(390, 760),
      book: book,
      stored: {
        'lastBackup': DateTime(2026, 1, 2).millisecondsSinceEpoch,
        'backedUpCount': 0,
      },
    );
    expect(find.textContaining(strings.uiLastBackup), findsNothing);
    await tap(tester, find.byTooltip(strings.backupSyncUpdates));
    expect(find.textContaining(strings.uiLastBackup), findsOneWidget);
    expect(
      find.textContaining(strings.uiBackUpYourNewAnnotations),
      findsOneWidget,
    );
    expect(find.textContaining(strings.fieldAudio), findsOneWidget);
  });

  testWidgets('An old Discover workspace falls back to the Library', (
    tester,
  ) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    await start(
      tester,
      const Size(1280, 900),
      stored: {
        'readcon_tablet_workspace_v1': jsonEncode({
          'primary': 'discover',
          'reversed': false,
        }),
      },
    );
    expect(find.byType(LibraryPage), findsOneWidget);
    expect(find.text(strings.myLibrary), findsOneWidget);
    expect(find.byIcon(Icons.explore_outlined), findsNothing);
  });
}
