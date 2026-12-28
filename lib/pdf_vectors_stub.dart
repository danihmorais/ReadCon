import 'dart:typed_data';

Future<Uint8List> addPdfVectors(Uint8List source, String data) =>
    throw UnsupportedError('PDF web');

Future<Float64List> pdfPageGeometry(Uint8List source, int page) =>
    throw UnsupportedError('PDF web');

Future<PdfStamps?> pdfStamps(Uint8List source, Set<int> pages) async => null;

abstract interface class PdfStamps {
  Future<void> add(int page, Uint8List bytes, double x, double y,
      double width, double height);
  Future<Uint8List> save();
}
