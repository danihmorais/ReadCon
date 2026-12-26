import 'dart:typed_data';

import 'l10n/active_messages.dart';

Future<String> recognizeComicImage(
  Uint8List bytes,
  String language, {
  required String fileExtension,
}) async {
  throw UnsupportedError(appMessages.ocrWebOnly);
}
