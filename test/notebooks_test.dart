import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readcon/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Notebook hierarchy, text, tasks and ink survive reopening', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(360, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Future<void> open() async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: NotebooksPage())),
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
}
