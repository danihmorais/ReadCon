import 'dart:convert';
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/gestures.dart'
    show kPrimaryStylusButton, kSecondaryButton, kSecondaryStylusButton;

import 'package:flutter/rendering.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:pdf_manipulator/pdf_manipulator.dart' as pdfm;
import 'package:record/record.dart';

import 'pwa_update_stub.dart'
    if (dart.library.js_interop) 'pwa_update_web.dart';

import 'anki_sqlite_native.dart'
    if (dart.library.js_interop) 'anki_sqlite_web.dart' as anki_sqlite;

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart' show sha1;
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqlite3/common.dart'
    show CommonDatabase, CommonSqlite3, InMemoryFileSystem, OpenMode, SqliteException;
import 'package:typed_data/typed_buffers.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unseal/unseal.dart' as unseal;
import 'package:xml/xml.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'l10n/app_localizations.dart';
import 'desktop_google_auth_stub.dart'
    if (dart.library.io) 'desktop_google_auth.dart';
import 'preferences_store.dart';
import 'comic_ocr.dart';
import 'audio_recording.dart';
import 'google_sign_in_flow.dart';

export 'pdf_markup_operations.dart';
export 'l10n/app_localizations.dart';
import 'pdf_markup_operations.dart';

part 'models.dart';
part 'appearance_preferences.dart';
part 'appearance_settings.dart';
part 'backup_sync.dart';
part 'library_page.dart';
part 'reader_utils.dart';
part 'reader_page.dart';
part 'reader_markup_tools.dart';
part 'reader_pdf_tools.dart';
part 'reader_audio_tools.dart';
part 'study_page.dart';
part 'flashcards_page.dart';
part 'anki_apkg.dart';
part 'reader_painters.dart';

bool get isAndroidPlatform =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
bool get isIOSPlatform =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
bool get isWindowsPlatform =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

const googleDriveWebClientId = String.fromEnvironment(
  'GOOGLE_OAUTH_WEB_CLIENT_ID',
);
const googleDriveDesktopClientId = String.fromEnvironment(
  'GOOGLE_OAUTH_DESKTOP_CLIENT_ID',
);
const readConFeedbackEndpoint = String.fromEnvironment(
  'READCON_FEEDBACK_ENDPOINT',
);

final readingNotifications = FlutterLocalNotificationsPlugin();
Future<void>? _notificationsInitFuture;

Future<void> _ensureNotificationsInitialized() {
  return _notificationsInitFuture ??= _initializeNotifications();
}

Future<void> _initializeNotifications() async {
  if (kIsWeb) return;
  try {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('America/Sao_Paulo'));
    await readingNotifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(),
      ),
    );
  } catch (e) {
    debugPrint('Notification initialization failed: $e');
  }
}

class ReadConTts {
  final FlutterTts _pluginTts = FlutterTts();
  Future<void>? _configuration;
  Completer<void>? _speechCompletion;
  Object? _speechError;
  bool _isPaused = false;

  ReadConTts() {
    _pluginTts.setStartHandler(() => _isPaused = false);
    _pluginTts.setContinueHandler(() => _isPaused = false);
    _pluginTts.setCompletionHandler(_completeSpeech);
    _pluginTts.setCancelHandler(() {
      if (!_isPaused) _completeSpeech();
    });
    _pluginTts.setErrorHandler(_handleSpeechError);
  }

  void _completeSpeech() {
    if (_isPaused) return;
    final completion = _speechCompletion;
    if (completion != null && !completion.isCompleted) completion.complete();
  }

  void _handleSpeechError(dynamic message) {
    _speechError = StateError(message.toString());
    _isPaused = false;
    _completeSpeech();
  }

  void _validateSpeakStatus(dynamic status) {
    if (status is int && status != 1) {
      throw StateError('System speech synthesis failed: $status');
    }
  }

  Future<void> _ensureConfigured() {
    return _configuration ??= _configure();
  }

  Future<void> _configure() async {
    try {
      await _pluginTts.awaitSpeakCompletion(false);
      if (isIOSPlatform) {
        await _pluginTts.setIosAudioCategory(
          IosTextToSpeechAudioCategory.playback,
          [
            IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
            IosTextToSpeechAudioCategoryOptions.allowBluetooth,
            IosTextToSpeechAudioCategoryOptions.allowBluetoothA2DP,
          ],
        );
      }
    } catch (_) {
      // Best-effort platform configuration.
    }
  }

  Future<void> setSpeechRate(double rate) async {
    await _ensureConfigured();
    await _pluginTts.setSpeechRate(rate.clamp(0.0, 1.0).toDouble());
  }

  Future<void> awaitSpeakCompletion(bool _) async {
    await _ensureConfigured();
    await _pluginTts.awaitSpeakCompletion(false);
  }

  Future<void> speak(String text, {bool waitForCompletion = false}) async {
    await _ensureConfigured();
    if (text.trim().isEmpty) return;
    final completion = Completer<void>();
    _speechCompletion = completion;
    _speechError = null;
    try {
      final status = await _pluginTts.speak(text, focus: true);
      _validateSpeakStatus(status);
      if (waitForCompletion) {
        await completion.future;
        final error = _speechError;
        if (error != null) throw error;
      }
    } finally {
      if (!waitForCompletion && identical(_speechCompletion, completion)) {
        _speechCompletion = null;
      }
    }
  }

  Future<void> pause() async {
    await _ensureConfigured();
    _isPaused = true;
    await _pluginTts.pause();
  }

  Future<void> resume(String currentText) async {
    await _ensureConfigured();
    if (currentText.trim().isEmpty) return;
    final status = await _pluginTts.speak(currentText, focus: true);
    _validateSpeakStatus(status);
  }

  Future<void> stop() async {
    await _ensureConfigured();
    _isPaused = false;
    await _pluginTts.stop();
    _completeSpeech();
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ReadConApp());
  if (!kIsWeb) unawaited(_ensureNotificationsInitialized());
}
