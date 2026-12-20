import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readcon/main.dart';
import 'package:readcon/pen_probe.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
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

      await create('New notebook', 'Study');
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
      expect(deck.cards.single.front, 'Triangle');
      expect(deck.cards.single.back, 'Three sides');
      await tap(find.byType(BackButton));
      await create('New page', 'Shapes');
      await menu('Link page');
      await tap(find.text('Study › Math › Triangle'));
      await tap(find.text('Triangle'));
      expect(find.text('Shapes'), findsOneWidget);
      expect(find.text('Three sides'), findsOneWidget);
    },
  );
}
