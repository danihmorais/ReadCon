class DesktopGoogleDriveAuth {
  Future<String> getAccessToken({
    required String clientId,
    required bool interactiveAuth,
  }) async {
    throw UnsupportedError(
      'Desktop OAuth is not available in the browser.',
    );
  }
}
