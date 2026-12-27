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
    if (!await _preferences.setString(key, value)) {
      throw StateError(appMessages.failedWrite(key));
    }
  }

  Future<void> setInt(String key, int value) async {
    if (!await _preferences.setInt(key, value)) {
      throw StateError(appMessages.failedWrite(key));
    }
  }

  Future<void> setBool(String key, bool value) async {
    if (!await _preferences.setBool(key, value)) {
      throw StateError(appMessages.failedWrite(key));
    }
  }

  Future<void> setStringList(String key, List<String> value) async {
    if (!await _preferences.setStringList(key, value)) {
      throw StateError(appMessages.failedWrite(key));
    }
  }

  Future<void> remove(String key) async {
    if (!await _preferences.remove(key)) {
      throw StateError(appMessages.failedWrite(key));
    }
  }

  Future<void> writeNotebook(Map<String, String?> batch) => writeBatch(batch);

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

  Future<void> clear() async {
    await _preferences.clear();
  }
}
