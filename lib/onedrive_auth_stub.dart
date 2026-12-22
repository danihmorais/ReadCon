import 'l10n/active_messages.dart';

Future<String> getOneDriveAccessToken(
  String clientId, {
  required bool interactiveAuth,
}) async {
  throw UnsupportedError(appMessages.syncOneDriveWeb);
}

void forgetOneDriveToken(String token) {}

Future<void> disconnectOneDrive(String clientId) async {}
