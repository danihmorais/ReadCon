import 'dart:js_interop';
import 'dart:typed_data';

@JS('readconPdfVectors')
external JSPromise<JSUint8Array> _vectors(JSUint8Array source, JSString data);

Future<Uint8List> addPdfVectors(Uint8List source, String data) async =>
    (await _vectors(source.toJS, data.toJS).toDart).toDart;

@JS('readconPdfGeometry')
external JSPromise<JSFloat64Array> _geometry(JSUint8Array source, JSNumber page);

Future<Float64List> pdfPageGeometry(Uint8List source, int page) async =>
    (await _geometry(source.toJS, page.toJS).toDart).toDart;

@JS('readconPdfStamps')
external JSPromise<PdfStamps?> _openStamps(JSUint8Array source, JSInt32Array pages);

Future<PdfStamps?> pdfStamps(Uint8List source, Set<int> pages) =>
    _openStamps(source.toJS, Int32List.fromList(pages.toList()).toJS).toDart;

extension type PdfStamps._(JSObject _) implements JSObject {
  @JS('add')
  external JSPromise<JSAny?> _add(
    JSNumber page, JSUint8Array bytes, JSNumber x, JSNumber y,
    JSNumber width, JSNumber height,
  );

  @JS('save')
  external JSPromise<JSUint8Array> _save();

  Future<void> add(int page, Uint8List bytes, double x, double y,
      double width, double height) async {
    await _add(page.toJS, bytes.toJS, x.toJS, y.toJS, width.toJS, height.toJS).toDart;
  }

  Future<Uint8List> save() async => (await _save().toDart).toDart;
}
