import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/desktop_google_auth.dart';

void main() {
  test('PKCE challenge uses SHA-256 and unpadded base64url', () {
    expect(
      createPkceChallenge('dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk'),
      'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM',
    );
  });

  test('PKCE verifier is a high-entropy base64url value', () {
    final verifier = createPkceVerifier();
    expect(verifier, matches(RegExp(r'^[A-Za-z0-9_-]{43}$')));
    expect(verifier, isNot(contains('=')));
  });

  test('desktop auth requires an explicitly configured desktop client ID', () {
    expect(
      DesktopGoogleDriveAuth().getAccessToken(
        clientId: '',
        interactiveAuth: true,
      ),
      throwsA(
        isA<HttpException>().having(
          (error) => error.message,
          'message',
          contains('Desktop app'),
        ),
      ),
    );
  });
}
