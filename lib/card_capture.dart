part of 'main.dart';

FlashcardMedia cardRecordingMedia(Uint8List bytes, String type, String side) {
  if (bytes.isEmpty) throw FormatException(appMessages.audioRecordingNoFile);
  final mime = type.split(';').first.trim().toLowerCase();
  final ext = switch (mime) {
    'audio/ogg' || 'application/ogg' => 'ogg',
    'audio/mp4' || 'audio/x-m4a' || 'audio/m4a' => 'm4a',
    'audio/wav' || 'audio/x-wav' => 'wav',
    'audio/mpeg' => 'mp3',
    _ => 'webm',
  };
  return FlashcardMedia(
    name: '${_newFlashcardId()}.$ext',
    data: base64Encode(bytes),
    mimeType: mime.isEmpty ? 'audio/webm' : mime,
    side: side,
  );
}

Future<FlashcardMedia?> recordCardAudio(
  BuildContext context,
  String side,
) async {
  final strings = _appStrings(context);
  final recorder = AudioRecorder();
  String? path;
  Timer? limit;
  Future<void>? stopping;
  Object? stopError;
  Future<void> finish() async {
    try {
      path = await recorder.stop();
    } catch (error) {
      stopError = error;
    }
  }
  Future<void> stopOnce() => stopping ??= finish();
  try {
    if (!await recorder.hasPermission()) {
      throw StateError(strings.uiAllowMicrophoneAccess);
    }
    if (!context.mounted) return null;
    final encoder = kIsWeb && await recorder.isEncoderSupported(AudioEncoder.opus)
        ? AudioEncoder.opus
        : AudioEncoder.aacLc;
    if (encoder == AudioEncoder.aacLc && !await recorder.isEncoderSupported(encoder)) {
      throw UnsupportedError(encoder.name);
    }
    if (!context.mounted) return null;
    await recorder.start(
      RecordConfig(
        encoder: encoder,
        bitRate: 64000,
        sampleRate: 22050,
        numChannels: 1,
      ),
      path: createAudioRecordingPath(),
    );
    if (!context.mounted) {
      await stopOnce();
      return null;
    }
    final keep = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        limit ??= Timer(const Duration(seconds: 90), () {
          // Another route can cover the dialog without suspending the mic.
          unawaited(stopOnce());
          if (ctx.mounted && ModalRoute.of(ctx)?.isCurrent == true) {
            Navigator.pop(ctx, true);
          }
        });
        return AlertDialog(
          title: Text(_appStrings(ctx).uiRecordingAudioUpTo90S),
          content: const LinearProgressIndicator(),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(_appStrings(ctx).uiDiscard),
            ),
            FilledButton.icon(
              icon: const Icon(Icons.stop),
              onPressed: () => Navigator.pop(ctx, true),
              label: Text(_appStrings(ctx).uiDone),
            ),
          ],
        );
      },
    );
    limit?.cancel();
    await stopOnce();
    final file = path;
    if (keep != true || !context.mounted) return null;
    if (stopError != null) throw stopError!;
    if (file == null) throw FormatException(strings.audioRecordingNoFile);
    final result = await readAudioRecording(file);
    return cardRecordingMedia(result.bytes, result.mimeType, side);
  } finally {
    limit?.cancel();
    try {
      await recorder.dispose();
    } finally {
      await deleteAudioRecording(path);
    }
  }
}
