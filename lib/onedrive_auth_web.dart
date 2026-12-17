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
