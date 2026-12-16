import 'dart:convert';
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/rendering.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:pdf_manipulator/pdf_manipulator.dart' as pdfm;
import 'package:record/record.dart';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unseal/unseal.dart' as unseal;
import 'package:xml/xml.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'l10n/app_localizations.dart';
import 'desktop_google_auth_stub.dart' if (dart.library.io) 'desktop_google_auth.dart';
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
part 'reader_painters.dart';

bool get isAndroidPlatform => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
bool get isIOSPlatform => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
bool get isWindowsPlatform => !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

const googleDriveWebClientId = String.fromEnvironment(
  'GOOGLE_OAUTH_WEB_CLIENT_ID',
);
const googleDriveDesktopClientId = String.fromEnvironment(
  'GOOGLE_OAUTH_DESKTOP_CLIENT_ID',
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

  Future<void> _ensureConfigured() {
    return _configuration ??= _configure();
  }

  Future<void> _configure() async {
    try {
      await _pluginTts.awaitSpeakCompletion(true);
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

  Future<void> awaitSpeakCompletion(bool awaitCompletion) async {
    await _ensureConfigured();
    await _pluginTts.awaitSpeakCompletion(awaitCompletion);
  }

  Future<void> speak(String text) async {
    await _ensureConfigured();
    final status = await _pluginTts.speak(text);
    if (status is int && status != 1 && status != 0) {
      throw StateError('System speech synthesis failed: $status');
    }
  }

  Future<void> stop() async {
    await _ensureConfigured();
    await _pluginTts.stop();
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ReadConApp());
  if (!kIsWeb) unawaited(_ensureNotificationsInitialized());
}
