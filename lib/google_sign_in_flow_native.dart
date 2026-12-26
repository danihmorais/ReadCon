import 'package:google_sign_in/google_sign_in.dart';

Future<void>? _initialization;
GoogleSignInAccount? _account;

Future<String> getGoogleDriveToken(String clientId, bool interactive) async {
  final google = GoogleSignIn.instance;
  await (_initialization ??= google.initialize(clientId: clientId));
  _account ??= await google.attemptLightweightAuthentication();
  if (_account == null && interactive && google.supportsAuthenticate()) {
    _account = await google.authenticate();
  }
  final client = _account?.authorizationClient;
  if (client == null) return '';
  const scopes = ['https://www.googleapis.com/auth/drive.appdata'];
  var authorization = await client.authorizationForScopes(scopes);
  if (authorization == null && interactive) {
    authorization = await client.authorizeScopes(scopes);
  }
  return authorization?.accessToken ?? '';
}

void forgetGoogleDriveToken(String token) {
  _account = null;
}

Future<void> disconnectGoogleDrive(String clientId) async {
  _account = null;
  if (_initialization != null) await GoogleSignIn.instance.signOut();
}

String returningDrive() => '';
