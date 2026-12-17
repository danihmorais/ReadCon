import 'dart:js_interop';

@JS('readConCheckForUpdates')
external JSPromise<JSString> _readConCheckForUpdates();

@JS('readConActivatePwaUpdate')
external JSPromise<JSBoolean> _readConActivatePwaUpdate();

@JS('readConIsPwaUpdateAvailable')
external JSPromise<JSBoolean> _readConIsPwaUpdateAvailable();

Future<String> checkForPwaUpdate() async {
  final result = await _readConCheckForUpdates().toDart;
  return result.toDart;
}

Future<bool> activatePwaUpdate() async =>
    (await _readConActivatePwaUpdate().toDart).toDart;

Future<bool> isPwaUpdateAvailable() async =>
    (await _readConIsPwaUpdateAvailable().toDart).toDart;
