import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:idb_shim/idb_shim.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readcon/document_storage.dart';
import 'package:readcon/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  DocumentStorage.useFactoryForTesting(newIdbFactoryMemory());

  Future<void> start(WidgetTester tester, Size size, {Book? book}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      if (book != null) 'books': [jsonEncode(book.toJson())],
    });
    await tester.pumpWidget(const ReadConApp());
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('No split action on phones', (tester) async {
    await start(tester, const Size(390, 844));
    expect(find.byIcon(Icons.vertical_split_outlined), findsNothing);
  });

  testWidgets('Split, swap, rotate and expand without restarting notebooks',
      (tester) async {
    await start(tester, const Size(1200, 800));
    await tap(tester, find.byIcon(Icons.vertical_split_outlined));
    await tap(tester, find.descendant(
      of: find.byType(SimpleDialog), matching: find.text('Cadernos'),
    ));
    final notes = find.byType(NotebooksPage);
    final state = tester.state(notes);
    expect(tester.getSize(notes).width, 599);
    expect(tester.getTopLeft(notes).dx, 601);
    await tap(tester, find.byIcon(Icons.swap_horiz));
    expect(tester.getTopLeft(notes).dx, 0);
    tester.view.physicalSize = const Size(800, 1200);
    await tester.pumpAndSettle();
    expect(tester.getSize(notes).width, 800);
    expect(tester.getSize(notes).height, lessThan(600));
    await tap(tester, find.byKey(const ValueKey('expand-3')));
    expect(tester.state(notes), same(state));
    await tap(tester, find.byIcon(Icons.vertical_split_outlined));
    await tap(tester, find.descendant(
      of: find.byType(SimpleDialog), matching: find.text('Flashcards'),
    ));
    expect(find.byType(FlashcardsPage), findsOneWidget);
    expect(tester.state(notes), same(state));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(FlashcardsPage), findsNothing);
    expect(tester.state(notes), same(state));
  });

  testWidgets('Open a second area while reading and keep the book mounted',
      (tester) async {
    final id = DocumentStorage.createId();
    await tester.runAsync(
      () => DocumentStorage.writeBytes(id, utf8.encode('Conteúdo do livro')),
    );
    final book = Book(name: 'Livro.txt', ext: 'txt', storageId: id);
    await start(tester, const Size(1280, 900), book: book);
    await tester.ensureVisible(find.text(book.name));
    await tester.tap(find.text(book.name));
    for (var i = 0; i < 50 && find.byType(SelectableText).evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pumpAndSettle();
    final reader = find.byType(ReaderPage);
    final state = tester.state(reader);
    await tap(tester, find.byIcon(Icons.vertical_split_outlined));
    await tap(tester, find.descendant(
      of: find.byType(SimpleDialog), matching: find.text('Flashcards'),
    ));
    expect(tester.state(reader), same(state));
    expect(tester.getSize(reader).width, 639);
    expect(find.byType(FlashcardsPage), findsOneWidget);
    await tap(tester, find.byKey(const ValueKey('expand-0')));
    expect(tester.state(reader), same(state));
    expect(tester.getSize(reader).width, 1280);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
