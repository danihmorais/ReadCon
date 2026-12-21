import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/preferences_store_web.dart';
import 'package:sembast_web/sembast_web.dart';

void main() {
  test('legacy lists, deltas, notebook loading and compaction survive reopening', () async {
    final name = 'performance-test-${DateTime.now().microsecondsSinceEpoch}';
    final db = await databaseFactoryWeb.openDatabase(name);
    addTearDown(() async {
      await db.close();
      await databaseFactoryWeb.deleteDatabase(name);
    });
    const page = 'readcon_notebook_page_example';
    const root = 'readcon_notebooks_v1';
    final store = StoreRef<String, Object?>.main();
    await store.record('books').put(db, ['A', 'B']);
    await store.record('flashcard_decks').put(db, ['X', 'Y']);
    await store.record(root).put(db, 'revision1');
    await store.record(page).put(db, 'original');
    final first = await PreferencesStore.fromDatabase(db);
    expect(first.getString(page), isNull);
    await first.writeBook(1, 'B2', {'revision': 2});
    await first.setStringList('flashcard_decks', ['X2', 'Y']);
    final second = await PreferencesStore.fromDatabase(db);
    expect(second.getStringList('books'), ['A', 'B2']);
    expect(second.getStringList('flashcard_decks'), ['X2', 'Y']);
    expect(second.getInt('revision'), 2);
    await second.loadPages([page]);
    expect(second.getString(page), 'original');
    await second.writeNotebook({root: 'revision2', page: 'new'});
    await expectLater(first.loadPages([page]), throwsStateError);
    await expectLater(
      first.writeNotebook({root: 'stale', page: 'lost'}),
      throwsStateError,
    );
    await second.writeBatch({
      'books': ['B2'],
      'flashcard_decks': ['Y'],
    });
    final third = await PreferencesStore.fromDatabase(db);
    expect(third.getStringList('books'), ['B2']);
    expect(third.getStringList('flashcard_decks'), ['Y']);
    await third.loadPages([page]);
    expect(third.getString(page), 'new');
    await third.setStringList('books', ['B2', 'C']);
    final last = await PreferencesStore.fromDatabase(db);
    expect(last.getStringList('books'), ['B2', 'C']);
  });
}
