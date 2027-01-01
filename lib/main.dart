import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'pdf_vectors_stub.dart'
    if (dart.library.js_interop) 'pdf_vectors_web.dart';
import 'notebook_stub.dart' if (dart.library.js_interop) 'notebook_web.dart';
import 'pen_probe.dart';
import 'device_stub.dart' if (dart.library.js_interop) 'device_web.dart';
import 'card_voices_stub.dart'
    if (dart.library.js_interop) 'card_voices_web.dart';
import 'card_render_stub.dart'
    if (dart.library.js_interop) 'card_render_web.dart';
import 'card_editor_bridge_stub.dart'
    if (dart.library.js_interop) 'card_editor_bridge_web.dart'
    as card_editor;

import 'package:html/parser.dart' as html;
import 'package:html/dom.dart' as dom;
import 'package:fsrs/fsrs.dart' as fs;

import 'dart:convert';
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/gestures.dart'
    show
        GestureBinding,
        Drag,
        DragStartBehavior,
        EagerGestureRecognizer,
        kLongPressTimeout,
        kPrimaryStylusButton,
        kSecondaryStylusButton;
import 'package:flutter/services.dart' as keys;
import 'package:flutter/services.dart' show FilteringTextInputFormatter;

import 'package:flutter/rendering.dart';
import 'package:flutter/foundation.dart' show kIsWeb, listEquals, defaultTargetPlatform;
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:pdf_manipulator/pdf_manipulator.dart' as pdfm;
import 'package:record/record.dart';

import 'pwa_update_stub.dart'
    if (dart.library.js_interop) 'pwa_update_web.dart';

import 'reader_search_window_stub.dart'
    if (dart.library.js_interop) 'reader_search_window_web.dart'
    as reader_search_window;

import 'anki_sqlite_native.dart'
    if (dart.library.js_interop) 'anki_sqlite_web.dart'
    as anki_sqlite;

import 'package:archive/archive.dart';
import 'reader_archive.dart';
export 'reader_archive.dart' show compareComicPaths, readerHtmlText, epubReadingText;
import 'archive_client.dart' if (dart.library.js_interop) 'archive_client_web.dart';
import 'package:crypto/crypto.dart' show sha1, sha256;
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqlite3/common.dart'
    show CommonDatabase, InMemoryFileSystem, OpenMode, SqliteException;
import 'package:typed_data/typed_buffers.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unseal/unseal.dart' as unseal;

import 'opds_catalog.dart';
import 'serial_tasks.dart';
import 'drive_schedule.dart';
import 'drive_upload.dart';
import 'sync_conflict_dialog.dart';

import 'l10n/app_localizations.dart';
import 'l10n/active_messages.dart';
import 'l10n/storage_failure.dart';
import 'preferences_store.dart';
import 'document_storage.dart';
import 'document_backup.dart';
import 'comic_ocr.dart';
import 'audio_recording.dart';
import 'google_sign_in_flow.dart';
import 'onedrive_auth.dart';

export 'pdf_markup_operations.dart';
export 'l10n/app_localizations.dart';
import 'pdf_markup_operations.dart';

part 'models.dart';
part 'reader_navigation.dart';
part 'reading_sync.dart';
part 'book_pages.dart';
part 'srs_course.dart';
part 'srs_awards.dart';
part 'srs_calendar.dart';
part 'srs_stats.dart';
part 'srs_library.dart';
part 'srs_controls.dart';
part 'srs_session.dart';
part 'srs_dashboard.dart';
part 'srs_scheduler.dart';
part 'deck_storage.dart';
part 'deck_layout.dart';
part 'card_capture.dart';
part 'card_exercises.dart';
part 'card_note.dart';
part 'card_speech.dart';
part 'card_content.dart';
part 'card_grid.dart';
part 'rating_filter.dart';
part 'error_text.dart';
part 'study_options.dart';
part 'deck_tree.dart';
part 'study_schema.dart';
part 'flashcard_repository.dart';
part 'appearance_preferences.dart';
part 'appearance_settings.dart';
part 'device_settings.dart';
part 'study_notifications.dart';
part 'library_page.dart';
part 'reading_folders.dart';
part 'tablet_workspace.dart';
part 'notebooks.dart';
part 'notebook_actions.dart';
part 'notebook_stats.dart';
part 'reading_stats.dart';
part 'pwa_dialogs.dart';
part 'reader_utils.dart';
part 'reader_page.dart';
part 'reader_markup_tools.dart';
part 'reader_pdf_tools.dart';
part 'reader_history.dart';
part 'reader_audio_tools.dart';
part 'study_page.dart';
part 'flashcards_page.dart';
part 'anki_apkg.dart';
part 'reader_painters.dart';
part 'reader_pen.dart';

const googleDriveWebClientId = String.fromEnvironment(
  'GOOGLE_OAUTH_WEB_CLIENT_ID',
);
const readConFeedbackEndpoint = String.fromEnvironment(
  'READCON_FEEDBACK_ENDPOINT',
);
const microsoftOneDriveWebClientId = String.fromEnvironment(
  'MICROSOFT_OAUTH_WEB_CLIENT_ID',
);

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
      throw StateError(appMessages.systemSpeechError(status));
    }
  }

  Future<void> _ensureConfigured() {
    return _configuration ??= _configure();
  }

  Future<void> _configure() async {
    try {
      await _pluginTts.awaitSpeakCompletion(false);
    } catch (_) {
      // Best-effort platform configuration.
    }
  }

  Future<void> setSpeechRate(double rate) async {
    if (kIsWeb) {
      controlVoice('rate', rate);
      return;
    }
    await _ensureConfigured();
    await _pluginTts.setSpeechRate(rate.clamp(0.0, 1.5).toDouble());
  }

  Future<void> awaitSpeakCompletion(bool _) async {
    await _ensureConfigured();
    await _pluginTts.awaitSpeakCompletion(false);
  }

  Future<void> speak(
    String text, {
    bool waitForCompletion = false,
    String language = 'pt-BR',
  }) async {
    if (kIsWeb) {
      await narrateText(text, language);
      return;
    }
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
    if (kIsWeb) {
      controlVoice('pause');
      return;
    }
    await _ensureConfigured();
    _isPaused = true;
    await _pluginTts.pause();
  }

  Future<void> resume(String currentText) async {
    if (kIsWeb) {
      controlVoice('resume');
      return;
    }
    await _ensureConfigured();
    if (currentText.trim().isEmpty) return;
    final status = await _pluginTts.speak(currentText, focus: true);
    _validateSpeakStatus(status);
  }

  Future<void> stop() async {
    if (kIsWeb) {
      controlVoice('stop');
      return;
    }
    await _ensureConfigured();
    _isPaused = false;
    await _pluginTts.stop();
    _completeSpeech();
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ReadConApp());
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(pdfStartup.ready().catchError((Object error) {
      debugPrint('PDF initialization: ${error.runtimeType}');
    }));
  });
}

final pdfStartup = PdfStartup(() async {
  await pdfrxFlutterInitialize();
});

class PdfStartup {
  PdfStartup(this.initialize);
  final Future<void> Function() initialize;
  Future<void>? _pending;

  Future<void> ready() => _pending ??= Future.sync(initialize).catchError(
    (Object error, StackTrace trace) {
      _pending = null;
      Error.throwWithStackTrace(error, trace);
    },
  );
}
