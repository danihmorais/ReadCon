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
