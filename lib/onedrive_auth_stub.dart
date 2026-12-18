Future<String> getOneDriveAccessToken(
  String clientId, {
  required bool interactiveAuth,
}) async {
  throw UnsupportedError('A sincronização com OneDrive está disponível na versão Web.');
}

void forgetOneDriveToken(String token) {}

Future<void> disconnectOneDrive(String clientId) async {}
