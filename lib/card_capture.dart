part of 'main.dart';

Future<FlashcardMedia?> recordCardAudio(
  BuildContext context,
  String side,
) async {
  final recorder = AudioRecorder();
  String? path;
  Timer? limit;
  try {
    if (!await recorder.hasPermission()) {
      throw StateError('Permita o acesso ao microfone');
    }
    if (!context.mounted) return null;
    await recorder.start(
      RecordConfig(
        encoder: AudioEncoder.opus,
        bitRate: 64000,
        sampleRate: 22050,
        numChannels: 1,
      ),
      path: createAudioRecordingPath(),
    );
    if (!context.mounted) return null;
    final keep = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        limit ??= Timer(const Duration(seconds: 90), () {
          if (ctx.mounted && ModalRoute.of(ctx)?.isCurrent == true) {
            Navigator.pop(ctx, true);
          }
        });
        return AlertDialog(
          title: const Text('Gravando áudio · até 90 s'),
          content: const LinearProgressIndicator(),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Descartar'),
            ),
            FilledButton.icon(
              icon: const Icon(Icons.stop),
              onPressed: () => Navigator.pop(ctx, true),
              label: const Text('Concluir'),
            ),
          ],
        );
      },
    );
    limit?.cancel();
    path = await recorder.stop();
    if (keep != true || path == null) return null;
    final result = await readAudioRecording(path);
    final ext = switch (result.mimeType) {
      'audio/ogg' => 'ogg',
      'audio/mp4' => 'm4a',
      _ => 'webm',
    };
    return FlashcardMedia(
      name: '${_newFlashcardId()}.$ext',
      data: base64Encode(result.bytes),
      mimeType: result.mimeType,
      side: side,
    );
  } finally {
    limit?.cancel();
    await recorder.dispose();
    await deleteAudioRecording(path);
  }
}
