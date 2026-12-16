import 'dart:js_interop';
import 'dart:typed_data';

@JS('ReadConOcr.recognize')
external JSPromise<JSString> _recognizeComicImage(
  JSUint8Array bytes,
  JSString language,
);

Future<String> recognizeComicImage(
  Uint8List bytes,
  String language, {
  required String fileExtension,
}) async {
  final result = await _recognizeComicImage(bytes.toJS, language.toJS).toDart;
  return result.toDart;
}
