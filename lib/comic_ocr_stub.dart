import 'dart:typed_data';

Future<String> recognizeComicImage(
  Uint8List bytes,
  String language, {
  required String fileExtension,
}) async {
  throw UnsupportedError('Comic OCR is available in the ReadCon PWA only.');
}
