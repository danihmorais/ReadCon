import 'package:shared_preferences/shared_preferences.dart';

class PreferencesStore {
  PreferencesStore._(this._preferences);

  final SharedPreferences _preferences;

  static Future<PreferencesStore> getInstance() async {
    final preferences = await SharedPreferences.getInstance();
    return PreferencesStore._(preferences);
  }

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

  Future<void> clear() async {
    await _preferences.clear();
  }
}
