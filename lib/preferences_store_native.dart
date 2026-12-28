import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/active_messages.dart';
import 'preferences_store.dart';
export 'preferences_store.dart';

final _instances = Expando<Future<PreferencesStore>>();

Future<PreferencesStore> openPreferences() async {
  final prefs = await SharedPreferences.getInstance();
  // Widget tests supply a new in-memory preferences backend per test.
  if (Platform.environment.containsKey('FLUTTER_TEST')) {
    return _MemoryPreferences(prefs);
  }
  return _instances[prefs] ??= _open(prefs).onError(
    (Object error, StackTrace stack) {
      _instances[prefs] = null;
      Error.throwWithStackTrace(error, stack);
    },
  );
}

Future<PreferencesStore> _open(SharedPreferences prefs) async {
  final directory = await getApplicationSupportDirectory();
  final db = await databaseFactoryIo.openDatabase('${directory.path}/readcon-library.db');
  return migratePreferences(db, prefs);
}

Future<PreferencesStore> migratePreferences(Database db, SharedPreferences prefs) async {
  final store = StoreRef<String, Object?>.main();
  final marker = StoreRef<String, int>('migration').record('preferences');
  final cleanup = StoreRef<String, Object?>('migration_cleanup').record('keys');
  await db.transaction((txn) async {
    if (await marker.get(txn) != null) return;
    final keys = prefs.getKeys().toList();
    for (final key in keys) {
      final value = prefs.get(key);
      if (value != null) await store.record(key).put(txn, value);
    }
    await cleanup.put(txn, keys);
    await marker.put(txn, 1);
  });
  final result = await PreferencesStore.fromDatabase(db);
  // Cleanup can be interrupted. The committed marker prevents replay even
  // after the user has subsequently cleared the library.
  final pending = await cleanup.get(db) as List?;
  if (pending == null) return result;
  final retry = <String>[];
  for (final key in pending.cast<String>()) {
    if (!prefs.containsKey(key)) continue;
    try {
      if (!await prefs.remove(key)) retry.add(key);
    } catch (_) {
      retry.add(key);
    }
  }
  if (retry.isEmpty) {
    await cleanup.delete(db);
  } else {
    await cleanup.put(db, retry);
  }
  return result;
}

class _MemoryPreferences implements PreferencesStore {
  _MemoryPreferences(this._preferences);

  final SharedPreferences _preferences;

  @override
  Future<void> loadPages(List<String> keys) async {}

  @override
  Future<String?> readLayer(String key) async => getString(key);

  @override
  Future<void> writeBook(int index, String value, Map<String, Object?> meta) async {
    final books = List.of(getStringList('books')!);
    books[index] = value;
    await writeBatch({'books': books, ...meta});
  }

  @override
  Future<void> writeDeck(int index, String row, String header, Map<String, Object?> meta) async {
    final rows = List.of(getStringList('flashcard_decks')!);
    rows[index] = row;
    await writeBatch({'flashcard_decks': rows, ...meta});
  }

  @override
  List<(String, String Function())>? deckIndex({void Function(String)? onInvalid}) => null;

  @override
  String? getString(String key) =>
      expandNotebookAssets(key, _preferences.getString(key), _preferences.getString);
  @override
  int? getInt(String key) => _preferences.getInt(key);
  @override
  bool? getBool(String key) => _preferences.getBool(key);
  @override
  List<String>? getStringList(String key) => _preferences.getStringList(key);

  @override
  Future<void> setString(String key, String value) async {
    if (!await _preferences.setString(key, value)) {
      throw StateError(appMessages.failedWrite(key));
    }
  }

  @override
  Future<void> setInt(String key, int value) async {
    if (!await _preferences.setInt(key, value)) {
      throw StateError(appMessages.failedWrite(key));
    }
  }

  @override
  Future<void> setBool(String key, bool value) async {
    if (!await _preferences.setBool(key, value)) {
      throw StateError(appMessages.failedWrite(key));
    }
  }

  @override
  Future<void> setStringList(String key, List<String> value) async {
    if (!await _preferences.setStringList(key, value)) {
      throw StateError(appMessages.failedWrite(key));
    }
  }

  @override
  Future<void> remove(String key) async {
    if (!await _preferences.remove(key)) {
      throw StateError(appMessages.failedWrite(key));
    }
  }

  @override
  Future<void> writeNotebook(Map<String, String?> batch) => writeBatch(batch);

  @override
  Future<void> writeBatch(Map<String, Object?> batch) async {
    final before = {for (final k in batch.keys) k: _preferences.get(k)};
    Future<void> put(String key, Object? value) async {
      final ok = await (switch (value) {
        null => _preferences.remove(key),
        bool b => _preferences.setBool(key, b),
        int n => _preferences.setInt(key, n),
        String s => _preferences.setString(key, s),
        List<String> l => _preferences.setStringList(key, l),
        _ => throw ArgumentError.value(value),
      });
      if (!ok) throw StateError(appMessages.failedWrite(key));
    }
    final attempted = <String>[];
    try {
      for (final e in batch.entries) {
        attempted.add(e.key);
        await put(e.key, e.value);
      }
    } catch (_) {
      // A failed setter can already have changed the in-memory preferences.
      // Continue restoring earlier rows if one key still cannot be written.
      for (final key in attempted.reversed) {
        try {
          await put(key, before[key]);
        } catch (_) {
          // Preserve the original failure for the caller.
        }
      }
      rethrow;
    }
  }

  @override
  Future<void> clear() async {
    await _preferences.clear();
  }
}
