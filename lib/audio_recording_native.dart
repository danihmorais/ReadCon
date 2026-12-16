import 'dart:io';
import 'dart:typed_data';

class RecordedAudio {
  const RecordedAudio(this.bytes, this.mimeType);

  final Uint8List bytes;
  final String mimeType;
}

String createAudioRecordingPath() =>
    '${Directory.systemTemp.path}${Platform.pathSeparator}readcon-${DateTime.now().microsecondsSinceEpoch}.m4a';

Future<RecordedAudio> readAudioRecording(String path) async {
  final file = File(path);
  if (!await file.exists()) {
    throw const FormatException('The recording file was not found.');
  }
  return RecordedAudio(await file.readAsBytes(), 'audio/mp4');
}

Future<void> deleteAudioRecording(String? path) async {
  if (path == null) return;
  final file = File(path);
  if (await file.exists()) await file.delete();
}
