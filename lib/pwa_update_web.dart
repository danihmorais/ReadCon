import 'dart:js_interop';

@JS('readConCheckForUpdates')
external JSPromise<JSString> _readConCheckForUpdates();

Future<String> checkForPwaUpdate() async {
  final result = await _readConCheckForUpdates().toDart;
  return result.toDart;
}
