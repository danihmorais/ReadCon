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

  test('legacy books stay at root and backups reconstruct nested folders', () {
    final book = Book.fromJson({'name': 'A', 'ext': 'txt', 'storageId': 'a'});
    expect(book.folderPath, isEmpty);
    book.folderPath = 'Curso/Leituras';
    book.collection = 'Provas';
    final copy = Book.fromJson(book.toJson());
    expect(copy.collection, 'Provas');
    expect(copy.folderPath, book.folderPath);
    expect(ReadingFolders.restore(['Vazia', 'Curso'], [copy]),
        unorderedEquals(['Curso', 'Curso/Leituras', 'Vazia']));
    expect(ReadingFolders.relocate('Curso/A/B', 'Curso', 'X/Y'), 'X/Y/A/B');
    expect(ReadingFolders.relocate('Curso/A/B', 'Curso', ''), 'A/B');
    expect(ReadingFolders.relocate('Cursos/A', 'Curso', 'X'), 'Cursos/A');
  });

  testWidgets('create, move, reopen and remove a folder without losing the book',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1100, 1320);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final book = Book(
      name: 'Leitura.txt', ext: 'txt', storageId: 'persisted',
      progress: .42, note: 'Nota', collection: 'Provas',
    );
    SharedPreferences.setMockInitialValues({
      'books': [jsonEncode(book.toJson())],
      'install.reminder.hidden': true,
    });
    Future<void> tap(Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }
    await tester.pumpWidget(const ReadConApp());
    await tester.pumpAndSettle();
    final sort = find.byIcon(Icons.sort);
    final folder = find.text('Nova pasta');
    final sortMenu = find.ancestor(
      of: sort,
      matching: find.byType(PopupMenuButton<int>),
    );
    expect(tester.getSize(sortMenu), const Size.square(48));
    expect(tester.getRect(sort).right, closeTo(tester.getRect(folder).right, 1));
    await tap(folder);
    await tester.enterText(find.byType(TextFormField).last, 'Direito');
    await tester.pumpAndSettle();
    await tap(find.text('Salvar'));
    final folderCard = find.widgetWithText(Card, 'Direito');
    final bookCard = find.widgetWithText(Card, 'Leitura.txt');
    expect(folderCard, findsOneWidget);
    expect(bookCard, findsOneWidget);
    expect(
      tester.widget<Card>(folderCard).margin,
      tester.widget<Card>(bookCard).margin,
    );
    expect(tester.getRect(folderCard).width, tester.getRect(bookCard).width);
    await tap(find.descendant(
      of: find.widgetWithText(ListTile, 'Leitura.txt'),
      matching: find.byIcon(Icons.more_vert),
    ));
    await tap(find.text('Mover para pasta'));
    await tap(find.text('Direito').last);
    expect(find.text('Leitura.txt'), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('readingFolders'), ['Direito']);
    expect(jsonDecode(prefs.getStringList('books')!.single)['folderPath'], 'Direito');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(const ReadConApp());
    await tester.pumpAndSettle();
    await tap(find.text('Direito'));
    expect(find.text('Leitura.txt'), findsOneWidget);
    await tap(find.byTooltip('Pasta anterior'));
    await tap(find.descendant(
      of: find.widgetWithText(ListTile, 'Direito'),
      matching: find.byType(PopupMenuButton<String>),
    ));
    await tap(find.text('Excluir pasta'));
    await tap(find.widgetWithText(FilledButton, 'Excluir pasta'));
    expect(find.text('Leitura.txt'), findsOneWidget);
    expect(prefs.getStringList('readingFolders'), isEmpty);
    expect(jsonDecode(prefs.getStringList('books')!.single), book.toJson());
  });
}
