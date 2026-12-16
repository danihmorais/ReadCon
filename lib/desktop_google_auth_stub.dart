class DesktopGoogleDriveAuth {
  Future<String> getAccessToken({
    required String clientId,
    required bool interactiveAuth,
  }) async {
    throw UnsupportedError(
      'A autenticação OAuth Desktop não está disponível no navegador.',
    );
  }
}
