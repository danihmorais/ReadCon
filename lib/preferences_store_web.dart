import 'package:sembast_web/sembast_web.dart';

class PreferencesStore {
  PreferencesStore._(this._database, this._values);

  final Database _database;
  final StoreRef<String, Object?> _store = StoreRef<String, Object?>.main();
  final Map<String, Object?> _values;

  static Future<PreferencesStore>? _instance;

  static Future<PreferencesStore> getInstance() => _instance ??= _open();

  static Future<PreferencesStore> _open() async {
    final database = await databaseFactoryWeb.openDatabase(
      'readcon-library-v1',
    );
    return fromDatabase(database);
  }

  static Future<PreferencesStore> fromDatabase(Database database) async {
    final store = StoreRef<String, Object?>.main();
    // Notebook bodies are needed only by the editor, export and search.
    final records = await store.find(
      database,
      finder: Finder(filter: Filter.custom(
        (record) => !record.key.toString().startsWith('readcon_notebook_page_'),
      )),
    );
    final values = <String, Object?>{
      for (final record in records) record.key: record.value,
    };
    // Legacy lists remain a base snapshot. Apply atomic per-row updates.
    for (final key in _collections) {
      final list = values[key];
      if (list is! List) continue;
      values[key] = [
        for (var i = 0; i < list.length; i++)
          values[_row(key, i)] ?? list[i],
      ];
    }
    return PreferencesStore._(database, values);
  }

  static const _collections = {'books', 'flashcard_decks'};
  static String _row(String key, int i) => 'readcon_delta:$key:$i';

  Future<void> loadPages(List<String> keys) async {
    final missing = keys.where((key) => !_values.containsKey(key)).toList();
    if (missing.isEmpty) return;
    final root = _values['readcon_notebooks_v1'];
    final rows = await _database.transaction((txn) async {
      if (await _store.record('readcon_notebooks_v1').get(txn) != root) {
        throw StateError('Cadernos alterados em outra aba. Reabra antes de ler.');
      }
      return _store.records(missing).get(txn);
    });
    if (root != _values['readcon_notebooks_v1']) {
      throw StateError('Cadernos alterados durante a leitura.');
    }
    for (var i = 0; i < missing.length; i++) {
      if (rows[i] != null) _values[missing[i]] = rows[i];
    }
  }

  Future<void> writeBook(
    int index, String value, Map<String, Object?> meta,
  ) async {
    final books = _values['books'] as List;
    await writeBatch({...meta, _row('books', index): value});
    books[index] = value;
  }

  String? getString(String key) => _values[key] as String?;
  int? getInt(String key) => (_values[key] as num?)?.toInt();
  bool? getBool(String key) => _values[key] as bool?;
  List<String>? getStringList(String key) {
    final value = _values[key];
    return value is List ? value.map((item) => item.toString()).toList() : null;
  }

  Future<void> _put(String key, Object value) async {
    await _store.record(key).put(_database, value);
    _values[key] = value;
  }

  Future<void> setString(String key, String value) => _put(key, value);
  Future<void> setInt(String key, int value) => _put(key, value);
  Future<void> setBool(String key, bool value) => _put(key, value);
  Future<void> setStringList(String key, List<String> value) =>
      writeBatch({key: List<String>.from(value)});

  Future<void> remove(String key) async {
    if (_collections.contains(key)) return writeBatch({key: null});
    await _store.record(key).delete(_database);
    _values.remove(key);
  }

  Future<void> writeNotebook(Map<String, String?> batch) => writeBatch(batch);

  Future<void> writeBatch(Map<String, Object?> batch) async {
    const root = 'readcon_notebooks_v1';
    final expected = _values[root];
    final changes = Map<String, Object?>.of(batch);
    for (final key in _collections) {
      if (!batch.containsKey(key)) continue;
      final before = _values[key];
      final after = batch[key];
      if (before is! List) continue;
      if (after is List && before.length == after.length &&
          !batch.containsKey('readcon_document_storage_version')) {
        changes.remove(key);
        for (var i = 0; i < after.length; i++) {
          if (before[i] != after[i]) changes[_row(key, i)] = after[i];
        }
      } else {
        // Compact on structural changes and full library replacement.
        for (var i = 0; i < before.length; i++) {
          final row = _row(key, i);
          if (_values.containsKey(row)) changes[row] = null;
        }
      }
    }
    await _database.transaction((txn) async {
      if (batch.containsKey(root) &&
          await _store.record(root).get(txn) != expected) {
        throw StateError('Cadernos alterados em outra aba. Reabra antes de editar.');
      }
      for (final e in changes.entries) {
        final record = _store.record(e.key);
        if (e.value == null) {
          await record.delete(txn);
        } else {
          await record.put(txn, e.value);
        }
      }
    });
    for (final e in changes.entries) {
      if (e.value == null) {
        _values.remove(e.key);
      } else {
        _values[e.key] = e.value;
      }
    }
    for (final key in _collections) {
      if (batch.containsKey(key)) _values[key] = batch[key];
    }
  }

  Future<void> clear() async {
    await _store.delete(_database);
    _values.clear();
  }
}
