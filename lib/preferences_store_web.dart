import 'package:sembast_web/sembast_web.dart';

class PreferencesStore {
  PreferencesStore._(this._database);

  final Database _database;
  final StoreRef<String, Object?> _store = StoreRef<String, Object?>.main();
  final Map<String, Object?> _values;

  static Future<PreferencesStore>? _instance;

  static Future<PreferencesStore> getInstance() =>
      _instance ??= _open();

  static Future<PreferencesStore> _open() async {
    final database = await databaseFactoryWeb.openDatabase(
      'readcon-library-v1',
    );
    final store = StoreRef<String, Object?>.main();
    final records = await store.find(database);
    final values = <String, Object?>{
      for (final record in records) record.key: record.value,
    };
    return PreferencesStore._(database)._withValues(values);
  }

  PreferencesStore._withValues(this._database, this._values)
      : _store = StoreRef<String, Object?>.main();

  PreferencesStore _withValues(Map<String, Object?> values) =>
      PreferencesStore._withValues(_database, values);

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
      _put(key, List<String>.from(value));

  Future<void> remove(String key) async {
    await _store.record(key).delete(_database);
    _values.remove(key);
  }

  Future<void> clear() async {
    await _store.delete(_database);
    _values.clear();
  }
}
