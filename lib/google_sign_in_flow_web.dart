import 'dart:js_interop';

@JS('readConDriveToken')
external JSPromise<JSString> _driveToken(
  JSString clientId,
  JSBoolean interactive,
);

@JS('readConForgetDriveToken')
external void _forgetToken(JSString token);

Future<String> getGoogleDriveToken(String clientId, bool interactive) async =>
    (await _driveToken(clientId.toJS, interactive.toJS).toDart).toDart;

void forgetGoogleDriveToken(String token) => _forgetToken(token.toJS);

@JS('readConDisconnectDrive')
external JSPromise<JSAny?> _disconnectDrive(JSString clientId);

Future<void> disconnectGoogleDrive(String clientId) async {
  await _disconnectDrive(clientId.toJS).toDart;
}
