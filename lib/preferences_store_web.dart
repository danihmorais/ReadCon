import 'package:sembast_web/sembast_web.dart';

import 'preferences_store.dart';
export 'preferences_store.dart';

Future<PreferencesStore>? _instance;

Future<PreferencesStore> openPreferences() => _instance ??= _open().onError(
  (Object error, StackTrace stack) {
    _instance = null;
    Error.throwWithStackTrace(error, stack);
  },
);

Future<PreferencesStore> _open() async {
  final database = await databaseFactoryWeb.openDatabase('readcon-library-v1');
  return PreferencesStore.fromDatabase(database);
}
