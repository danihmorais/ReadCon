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

@JS('readConInstallMode')
external String pwaInstallMode();

@JS('readConInstall')
external JSPromise<JSBoolean> _install();

Future<bool> installPwa() async => (await _install().toDart).toDart;

@JS('readConUpdateProgress')
external String _progress();

String pwaUpdateProgress() => _progress();

@JS('readConFinishInstall')
external void _finishPwaInstall();

void finishPwaInstall() => _finishPwaInstall();
