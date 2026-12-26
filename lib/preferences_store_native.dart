import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/active_messages.dart';

class PreferencesStore {
  PreferencesStore._(this._preferences);

  final SharedPreferences _preferences;

  static Future<PreferencesStore> getInstance() async {
    final preferences = await SharedPreferences.getInstance();
    return PreferencesStore._(preferences);
  }

  Future<void> loadPages(List<String> keys) async {}

  Future<String?> readLayer(String key) async => null;

  Future<void> writeBook(int index, String value, Map<String, Object?> meta) async {
    final books = List.of(getStringList('books')!);
    books[index] = value;
    await writeBatch({'books': books, ...meta});
  }

  Future<void> writeDeck(int index, String row, String header, Map<String, Object?> meta) async {
    final rows = List.of(getStringList('flashcard_decks')!);
    rows[index] = row;
    await writeBatch({'flashcard_decks': rows, ...meta});
  }

  List<(String, String Function())>? deckIndex() => null;

  String? getString(String key) => _preferences.getString(key);
  int? getInt(String key) => _preferences.getInt(key);
  bool? getBool(String key) => _preferences.getBool(key);
  List<String>? getStringList(String key) => _preferences.getStringList(key);

  Future<void> setString(String key, String value) async {
    await _preferences.setString(key, value);
  }

  Future<void> setInt(String key, int value) async {
    await _preferences.setInt(key, value);
  }

  Future<void> setBool(String key, bool value) async {
    await _preferences.setBool(key, value);
  }

  Future<void> setStringList(String key, List<String> value) async {
    await _preferences.setStringList(key, value);
  }

  Future<void> remove(String key) async {
    await _preferences.remove(key);
  }

  Future<void> writeNotebook(Map<String, String?> batch) async {
    for (final e in batch.entries) {
      if (e.value == null) {
        await remove(e.key);
      } else {
        await setString(e.key, e.value!);
      }
    }
  }

  Future<void> writeBatch(Map<String, Object?> batch) async {
    final before = {for (final k in batch.keys) k: _preferences.get(k)};
    Future<void> put(String key, Object? value) async {
      final ok = await (switch (value) {
        null => _preferences.remove(key),
        int n => _preferences.setInt(key, n),
        String s => _preferences.setString(key, s),
        List<String> l => _preferences.setStringList(key, l),
        _ => throw ArgumentError.value(value),
      });
      if (!ok) throw StateError(appMessages.failedWrite(key));
    }
    try {
      for (final e in batch.entries) {
        await put(e.key, e.value);
      }
    } catch (_) {
      for (final e in before.entries) {
        await put(e.key, e.value);
      }
      rethrow;
    }
  }

  Future<void> clear() async {
    await _preferences.clear();
  }
}
