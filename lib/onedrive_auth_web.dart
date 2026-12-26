import 'dart:js_interop';

@JS('readConOneDriveAcquireToken')
external JSPromise<JSString> _readConOneDriveAcquireToken(
  JSString clientId,
  JSBoolean interactiveAuth,
);

Future<String> getOneDriveAccessToken(
  String clientId, {
  required bool interactiveAuth,
}) async {
  final token = await _readConOneDriveAcquireToken(
    clientId.toJS,
    interactiveAuth.toJS,
  ).toDart;
  return token.toDart;
}

@JS('readConForgetOneDriveToken')
external void _forgetOneDriveToken(JSString token);

void forgetOneDriveToken(String token) => _forgetOneDriveToken(token.toJS);

@JS('readConDisconnectOneDrive')
external JSPromise<JSAny?> _disconnectOneDrive(JSString clientId);

Future<void> disconnectOneDrive(String clientId) async {
  await _disconnectOneDrive(clientId.toJS).toDart;
}
