import 'dart:typed_data';

import 'reader_archive.dart';

class ArchiveClient {
  ArchiveClient(String id) : source = ReaderArchive(id);
  final ReaderArchive source;
  late final _ready = source.open();
  Future<EpubBook> epubBook() async {
    await _ready;
    return source.epubBook();
  }

  Future<String> epub() async {
    await _ready;
    return source.epub();
  }

  Future<List<String>> comics() async {
    await _ready;
    return source.comics();
  }

  Future<Uint8List> bytes(String name) async {
    await _ready;
    return source.bytes(name);
  }

  void dispose() {}
}
