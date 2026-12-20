import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readcon/main.dart';
import 'package:readcon/pen_probe.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'Unreadable pages survive migration and healthy siblings still open',
    (tester) async {
      Map<String, dynamic> node(String name, List children) => {
        'name': name,
        'id': name,
        'board': false,
        'blocks': [],
        'ink': [],
        'children': children,
      };
      final broken = node('Incomplete', [])..['rich'] = {'files': []};
      final tree = node('', [
        node('Notebook', [
          node('Section', [broken, node('Reunião', [])]),
        ]),
      ])..['path'] = [0, 0, 1];
      SharedPreferences.setMockInitialValues({
        'readcon_notebooks_v1': jsonEncode(tree),
      });
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: NotebooksPage())),
      );
      await tester.pumpAndSettle();
      expect(find.text('Export raw data'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'reuniao');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reunião'));
      await tester.pumpAndSettle();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('readcon_notebooks_v1'), contains('Incomplete'));
      expect(
        prefs.getString('readcon_notebook_page_Reunião'),
        contains('Reunião'),
      );
    },
  );

  testWidgets(
    'Typing coalesces writes and flushing never rewrites sibling pages',
    (tester) async {
      final writes = <Map<String, String?>>[];
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NotebooksPage(
              persist: (data) async {
                writes.add(data);
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final label in ['New notebook', 'New section', 'New page']) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField), label);
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
      }
      writes.clear();
      await tester.enterText(find.byType(TextFormField), 'One');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.enterText(find.byType(TextFormField), 'Two');
      await tester.pump(const Duration(milliseconds: 500));
      expect(writes, isEmpty);
      expect(find.byIcon(Icons.sync), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 310));
      await tester.pumpAndSettle();
      expect(writes.single.values.whereType<String>().join(), contains('Two'));
      await tester.enterText(find.byType(TextFormField), 'Three');
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(writes.last.values.whereType<String>().join(), contains('Three'));
    },
  );
  testWidgets('Notebook hierarchy, text, tasks and ink survive reopening', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(360, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    late PenHoverButton pen;
    Future<void> open() async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NotebooksPage(
              observe: (shortcut) {
                pen = shortcut;
                return () {};
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> tap(Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await open();
    for (final item in [
      ('New notebook', 'Study'),
      ('New section', 'Math'),
      ('New page', 'Algebra'),
    ]) {
      await tap(find.text(item.$1));
      await tester.enterText(find.byType(TextFormField), item.$2);
      await tap(find.text('Save'));
    }
    await tester.enterText(find.byType(TextFormField), 'Quadratic equations');
    await tap(find.byTooltip('Task'));
    await tap(find.byType(Checkbox));
    await tap(find.text('Canvas'));
    final handle = find.byIcon(Icons.drag_handle).first;
    final before = tester.getCenter(handle);
    await tester.drag(handle, const Offset(46, 0));
    await tester.pumpAndSettle();
    final moved = tester.getCenter(handle);
    expect(moved.dx, greaterThan(before.dx));
    await tap(find.byTooltip('Pen'));
    await tester.dragFrom(
      tester.getBottomLeft(find.byType(InteractiveViewer)) +
          const Offset(40, -80),
      const Offset(80, 20),
    );
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await open();
    expect(find.text('Algebra'), findsOneWidget);
    expect(tester.getCenter(handle), moved);
    expect(find.text('Quadratic equations'), findsOneWidget);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
    await tap(find.text('Page'));
    expect(find.text('Show drawings on canvas'), findsOneWidget);
    await tap(find.text('Canvas'));
    await tap(find.byTooltip('Pen'));
    final corner = tester.getBottomLeft(find.byType(InteractiveViewer));
    void hover(String type, int buttons, double dy) {
      pen.observe(type, -1, buttons, 0, corner.dx + 80, corner.dy + dy);
    }

    hover('pointermove', 0, -70);
    expect(pen.tracking, isFalse);
    hover('pointerrawupdate', 1, -120);
    expect(pen.tracking, isTrue);
    hover('pointermove', 1, -20);
    hover('pointercancel', 0, -20);
    await tester.pumpAndSettle();
    await tap(find.text('Page'));
    expect(find.text('Show drawings on canvas'), findsOneWidget);
    await tap(find.text('Canvas'));
    await tap(find.byTooltip('Pen'));
    // Only the segment between the raw pen and mouse events crosses the ink.
    hover('pointerrawupdate', 1, -120);
    hover('mousemove', 1, -20);
    hover('pointermove', 0, -20);
    expect(pen.tracking, isFalse);
    await tester.pumpAndSettle();
    await tap(find.text('Page'));
    expect(find.text('Show drawings on canvas'), findsNothing);
    await tap(find.text('Canvas'));
    await tap(find.byTooltip('Pen'));
    await tester.dragFrom(corner + const Offset(40, -80), const Offset(80, 20));
    await tester.pumpAndSettle();
    await tap(find.byTooltip('Eraser'));
    await tester.tapAt(
      tester.getBottomLeft(find.byType(InteractiveViewer)) +
          const Offset(40, -80),
    );
    await tester.pumpAndSettle();
    await tap(find.text('Page'));
    expect(find.text('Show drawings on canvas'), findsNothing);
    for (int i = 0; i < 3; i++) {
      await tap(find.byType(BackButton));
    }
    await tester.enterText(find.byType(TextField), 'quadratic');
    await tester.pumpAndSettle();
    await tap(find.text('Algebra'));
    expect(find.text('Quadratic equations'), findsOneWidget);
  });

  testWidgets(
    'Version recovery, backlinks, books and cards use the same page',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final source = Book(name: 'Geometry.pdf', ext: 'pdf', storageId: 'book1');
      final deck = FlashcardDeck(name: 'Proofs');
      Book? opened;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NotebooksPage(
              books: [source],
              decks: [deck],
              onBook: (b) => opened = b,
              onCard: (id, card) async {
                expect(id, deck.id);
                deck.cards.add(card);
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      Future<void> create(String kind, String name) async {
        await tap(find.text(kind));
        await tester.enterText(find.byType(TextFormField), name);
        await tap(find.text('Save'));
      }

      Future<void> menu(String action) async {
        await tap(find.byType(PopupMenuButton<String>));
        await tap(find.text(action));
      }

      await create('New notebook', 'Study notes');
      await create('New section', 'Math');
      await create('New page', 'Triangle');
      await tester.enterText(find.byType(TextFormField), 'Three sides');
      await menu('Save version');
      await tester.enterText(find.byType(TextFormField), 'Revised');
      await menu('Version history');
      await tap(find.textContaining('· Triangle'));
      await tap(find.text('Restore'));
      expect(find.text('Three sides'), findsOneWidget);
      await menu('Link book');
      await tap(find.text('Geometry.pdf'));
      await tap(find.text('Geometry.pdf'));
      expect(opened, source);
      await menu('Create flashcard');
      await tap(find.text('Proofs'));
      await tap(find.text('Create'));
      expect(deck.cards.single.tags, ['Study_notes']);
      expect(deck.cards.single.front, 'Triangle');
      expect(deck.cards.single.back, 'Three sides');
      await tap(find.byType(BackButton));
      await create('New page', 'Shapes');
      await menu('Link page');
      await tap(find.text('Study notes › Math › Triangle'));
      await tap(find.text('Triangle'));
      expect(find.text('Shapes'), findsOneWidget);
      expect(find.text('Three sides'), findsOneWidget);
    },
  );
}
