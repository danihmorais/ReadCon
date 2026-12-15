import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:url_launcher/url_launcher.dart';

String createPkceVerifier() {
  final random = Random.secure();
  return base64Url
      .encode(List<int>.generate(32, (_) => random.nextInt(256)))
      .replaceAll('=', '');
}

String createPkceChallenge(String verifier) => base64Url
    .encode(sha256.convert(ascii.encode(verifier)).bytes)
    .replaceAll('=', '');

class _GoogleTokenException implements Exception {
  const _GoogleTokenException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => message;
}

class DesktopGoogleDriveAuth {
  DesktopGoogleDriveAuth({
    FlutterSecureStorage? secureStorage,
    Future<bool> Function(Uri)? launchAuthorization,
  }) : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
       _launchAuthorization =
           launchAuthorization ??
           ((uri) => launchUrl(uri, mode: LaunchMode.externalApplication));

  static const _refreshTokenKey = 'google_drive_refresh_token';
  static const _scope = 'https://www.googleapis.com/auth/drive.appdata';

  final FlutterSecureStorage _secureStorage;
  final Future<bool> Function(Uri) _launchAuthorization;

  Future<String> getAccessToken({
    required String clientId,
    required bool interactiveAuth,
  }) async {
    if (clientId.isEmpty) {
      throw const HttpException(
        'Google Drive no Windows requer o ID de um cliente OAuth do tipo Desktop app. '
        'Configure GOOGLE_OAUTH_DESKTOP_CLIENT_ID na compilação; não use um ID Web.',
      );
    }

    final storedRefreshToken = await _secureStorage.read(key: _refreshTokenKey);
    if (storedRefreshToken != null) {
      try {
        return await _refreshAccessToken(clientId, storedRefreshToken);
      } on _GoogleTokenException catch (error) {
        if (error.code != 'invalid_grant') rethrow;
        await _secureStorage.delete(key: _refreshTokenKey);
        if (!interactiveAuth) {
          throw const HttpException(
            'A autorização do Google Drive expirou. Execute a sincronização manual para autorizar novamente.',
          );
        }
      }
    } else if (!interactiveAuth) {
      throw const HttpException(
        'Toque em “Sincronizar Google Drive” para autorizar esta instalação do Windows.',
      );
    }

    final tokens = await _authorize(clientId);
    final refreshToken = tokens['refresh_token'] as String?;
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _secureStorage.write(key: _refreshTokenKey, value: refreshToken);
    }
    final accessToken = tokens['access_token'] as String?;
    if (accessToken == null || accessToken.isEmpty) {
      throw const FormatException(
        'O Google não retornou um token de acesso válido.',
      );
    }
    return accessToken;
  }

  Future<String> _refreshAccessToken(
    String clientId,
    String refreshToken,
  ) async {
    final response = await _postToken({
      'client_id': clientId,
      'refresh_token': refreshToken,
      'grant_type': 'refresh_token',
    });
    final accessToken = response['access_token'] as String?;
    if (accessToken == null || accessToken.isEmpty) {
      throw const FormatException(
        'O Google não retornou um token de acesso válido.',
      );
    }
    return accessToken;
  }

  Future<Map<String, dynamic>> _authorize(String clientId) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final redirectUri = Uri(
      scheme: 'http',
      host: '127.0.0.1',
      port: server.port,
      path: '/',
    );
    final verifier = createPkceVerifier();
    final state = createPkceVerifier();
    final authorizationUri = Uri.https(
      'accounts.google.com',
      '/o/oauth2/v2/auth',
      {
        'client_id': clientId,
        'redirect_uri': redirectUri.toString(),
        'response_type': 'code',
        'scope': _scope,
        'state': state,
        'code_challenge': createPkceChallenge(verifier),
        'code_challenge_method': 'S256',
        'access_type': 'offline',
        'prompt': 'consent',
      },
    );
    final callback = Completer<String>();
    final subscription = server.listen((request) async {
      final code = request.uri.queryParameters['code'];
      final returnedState = request.uri.queryParameters['state'];
      final error = request.uri.queryParameters['error'];
      final validState = returnedState == state;
      request.response
        ..statusCode = code != null && validState ? 200 : 400
        ..headers.contentType = ContentType.html
        ..write(
          code != null && validState
              ? '<!doctype html><meta charset="utf-8"><title>ReadCon</title>'
                    '<p>Autorização concluída. Você pode fechar esta janela.</p>'
              : '<!doctype html><meta charset="utf-8"><title>ReadCon</title>'
                    '<p>Não foi possível concluir a autorização. Volte ao ReadCon.</p>',
        );
      await request.response.close();
      if (!validState) return;
      if (code != null) {
        if (!callback.isCompleted) callback.complete(code);
      } else if (!callback.isCompleted) {
        callback.completeError(
          HttpException(
            error == null
                ? 'A resposta OAuth não corresponde à solicitação.'
                : 'Autorização recusada: $error',
          ),
        );
      }
    });

    try {
      if (!await _launchAuthorization(authorizationUri)) {
        throw const HttpException(
          'Não foi possível abrir o navegador para autorizar o Google Drive.',
        );
      }
      final code = await callback.future.timeout(const Duration(minutes: 3));
      return await _postToken({
        'client_id': clientId,
        'code': code,
        'code_verifier': verifier,
        'grant_type': 'authorization_code',
        'redirect_uri': redirectUri.toString(),
      });
    } on TimeoutException {
      throw const HttpException(
        'A autorização do Google Drive expirou. Tente sincronizar novamente.',
      );
    } finally {
      await subscription.cancel();
      await server.close(force: true);
    }
  }

  Future<Map<String, dynamic>> _postToken(
    Map<String, String> parameters,
  ) async {
    final client = HttpClient();
    try {
      final request = await client.postUrl(
        Uri.https('oauth2.googleapis.com', '/token'),
      );
      request.headers.contentType = ContentType(
        'application',
        'x-www-form-urlencoded',
      );
      request.write(
        parameters.entries
            .map(
              (entry) =>
                  '${Uri.encodeQueryComponent(entry.key)}=${Uri.encodeQueryComponent(entry.value)}',
            )
            .join('&'),
      );
      final response = await request.close();
      final body = await utf8.decoder.bind(response).join();
      final data = jsonDecode(body) as Map<String, dynamic>;
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw _GoogleTokenException(
          data['error']?.toString() ?? 'token_error',
          data['error_description']?.toString() ??
              data['error']?.toString() ??
              body,
        );
      }
      return data;
    } finally {
      client.close();
    }
  }
}
