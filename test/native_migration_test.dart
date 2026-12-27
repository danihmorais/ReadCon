import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Offset;

import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart';
import 'package:readcon/preferences_store_native.dart';
import 'package:sembast/sembast_io.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('legacy book and notebook survive migration, edits and reopening', () async {
    final dir = await Directory.systemTemp.createTemp();
    final path = '${dir.path}/library.db';
    var db = await databaseFactoryIo.openDatabase(path);
    addTearDown(() async {
      await db.close();
      await dir.delete(recursive: true);
    });
    final original = Book(name: 'Example', ext: 'pdf', storageId: 'example',
      inkStrokes: [
        for (final page in [2, 1, 2])
          InkStroke(page: page, points: const [Offset.zero, Offset(0.5, 0.5)]),
      ],
      images: [BookImage(name: 'image', page: 1, x: 1, y: 2,
          width: 10, height: 10, data: 'YWJj')],
    );
    const pageKey = 'readcon_notebook_page_p';
    const page = '{"id":"p","assets":{"a":{"data":"YWJj"}}}';
    SharedPreferences.setMockInitialValues({
      'books': [jsonEncode(original.toJson())],
      'readcon_notebooks_v1': '{"children":[{"pageRef":"p"}]}',
      pageKey: page,
      'readcon_local_revision': 3,
    });
    final prefs = await SharedPreferences.getInstance();
    final store = await migratePreferences(db, prefs);
    expect(prefs.containsKey('books'), isFalse);
    final book = Book.fromJson(jsonDecode(store.getStringList('books')!.single));
    final layers = <String, Object?>{};
    final snapshot = BookPages.of(book).prepare(book, layers, AnnotationDigests(), dirty: true);
    expect(layers.keys, unorderedEquals(['readcon_layers:example:1', 'readcon_layers:example:2']));
    await store.writeBatch({'books': [snapshot.row], ...layers, 'readcon_book_pages_version': 1});
    snapshot.commit();
    await store.loadPages([pageKey]);
    expect(store.getString(pageKey), page);
    final asset = notebookAssetKey(pageKey, 'a');
    await store.writeNotebook({
      pageKey: '{"id":"p","assetRefs":["a"]}',
      asset: '{"data":"YWJj"}',
    });
    // Simulate an interrupted cleanup after the migration committed.
    await StoreRef<String, Object?>('migration_cleanup').record('keys').put(db, ['books']);
    await db.close();
    await prefs.setStringList('books', ['stale']);
    await prefs.setBool('addedAfterMigration', true);
    db = await databaseFactoryIo.openDatabase(path);
    final reopened = await migratePreferences(db, prefs);
    expect(reopened.getInt('readcon_local_revision'), 3);
    expect(prefs.getBool('addedAfterMigration'), isTrue);
    expect(prefs.containsKey('books'), isFalse);
    final row = reopened.getStringList('books')!.single;
    final data = jsonDecode(row);
    final restored = Book.fromJson(data);
    final state = BookPages.of(restored);
    state.attach(restored, row, data['readconPages']);
    await state.load(restored, reopened.readLayer);
    expect(restored.inkStrokes.map((s) => s.page), [2, 1, 2]);
    expect(restored.images.single.data, 'YWJj');
    restored.inkStrokes.removeLast();
    final changes = <String, Object?>{};
    state.prepare(restored, changes, AnnotationDigests(), dirty: true);
    expect(changes.keys, ['readcon_layers:example:2']);
    await reopened.loadPages([pageKey]);
    expect(jsonDecode(reopened.getString(pageKey)!), jsonDecode(page));
    await reopened.writeNotebook({pageKey: null});
    expect(await StoreRef<String, Object?>.main().record(asset).get(db), isNull);
  });
}
