import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:pdf_manipulator/pdf_manipulator.dart' as pdfm;
import 'package:record/record.dart';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unseal/unseal.dart' as unseal;
import 'package:xml/xml.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'l10n/app_localizations.dart';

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

const googleDriveWebClientId =
    '1079674733533-4aj1p6q89og76hk845nbl09lb75d8eke.apps.googleusercontent.com';

final readingNotifications = FlutterLocalNotificationsPlugin();
Future<void>? _notificationsInitFuture;

Future<void> _ensureNotificationsInitialized() {
  return _notificationsInitFuture ??= _initializeNotifications();
}

Future<void> _initializeNotifications() async {
  try {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('America/Sao_Paulo'));
    await readingNotifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
      ),
    );
  } catch (e) {
    debugPrint('Notification initialization failed: $e');
  }
}

class ReadConTts {
  static const MethodChannel _channel = MethodChannel('app.readcon.reader/tts');

  Future<void> setSpeechRate(double rate) async {
    try {
      await _channel.invokeMethod<dynamic>('setSpeechRate', rate);
    } on MissingPluginException {
      // Ignored in tests or unsupported platforms.
    }
  }

  Future<void> awaitSpeakCompletion(bool awaitCompletion) async {
    try {
      await _channel.invokeMethod<dynamic>(
        'awaitSpeakCompletion',
        awaitCompletion,
      );
    } on MissingPluginException {
      // Ignored in tests or unsupported platforms.
    }
  }

  Future<void> speak(String text) async {
    try {
      await _channel.invokeMethod<dynamic>('speak', text);
    } on MissingPluginException {
      // Ignored in tests or unsupported platforms.
    }
  }

  Future<void> stop() async {
    try {
      await _channel.invokeMethod<dynamic>('stop');
    } on MissingPluginException {
      // Ignored in tests or unsupported platforms.
    }
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ReadConApp());
  unawaited(_ensureNotificationsInitialized());
}
