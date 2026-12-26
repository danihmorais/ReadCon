import 'dart:js_interop';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'l10n/active_messages.dart';

@JS('URL.revokeObjectURL')
external void _revokeObjectUrl(JSString url);

class RecordedAudio {
  const RecordedAudio(this.bytes, this.mimeType);

  final Uint8List bytes;
  final String mimeType;
}

String createAudioRecordingPath() =>
    'readcon-${DateTime.now().microsecondsSinceEpoch}.webm';

Future<RecordedAudio> readAudioRecording(String path) async {
  final response = await http.get(Uri.parse(path));
  if (response.statusCode != 200) {
    throw FormatException(
      appMessages.recordingReadError(response.statusCode),
    );
  }
  final mimeType = response.headers['content-type']?.split(';').first ??
      'audio/webm';
  return RecordedAudio(response.bodyBytes, mimeType);
}

Future<void> deleteAudioRecording(String? path) async {
  if (path == null || !path.startsWith('blob:')) return;
  _revokeObjectUrl(path.toJS);
}
