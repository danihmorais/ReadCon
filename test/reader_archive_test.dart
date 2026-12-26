import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idb_shim/idb_shim.dart';
import 'package:readcon/document_storage.dart';
import 'package:readcon/reader_archive.dart';

void main() {
  test('HTML keeps paragraph boundaries without shifting legacy highlights', () {
    const markup = '<p>Um <i>dois</i></p> \n <div>três<br>quatro</div>';
    final text = readerHtmlText(markup);
    expect(text, 'Um dois\ntrês\nquatro');
    expect(text.indexOf('quatro'), 'Um dois três quatro'.indexOf('quatro'));
  });

  DocumentStorage.useFactoryForTesting(newIdbFactoryMemory());

  test('Read chapters in spine order and fetch comic pages independently', () async {
    final archive = Archive();
    void add(String name, String data) {
      archive.addFile(ArchiveFile.bytes(name, utf8.encode(data)));
    }
    add('META-INF/container.xml', '<container><rootfile full-path="OPS/book.opf"/></container>');
    add('OPS/book.opf', '<package><manifest>'
        '<item id="a" href="A%201.htm"/><item id="b" href="B.xhtml"/>'
        '</manifest><spine><itemref idref="a"/><itemref idref="b"/></spine></package>');
    add('OPS/B.xhtml', '<p>Segundo</p>');
    add('OPS/nav.xhtml', '<p>Índice</p>');
    add('OPS/A 1.htm', '<p>Primeiro &amp; mais</p>');
    add('10.jpg', 'last');
    add('2.png', 'first');
    final compressed = ZipEncoder().encode(archive);
    for (final extra in [0, 2]) {
      final id = DocumentStorage.createId();
      await DocumentStorage.writeBytes(id, Uint8List(compressed.length + extra)..setAll(0, compressed));
      final source = ReaderArchive(id);
      await source.open();
      expect(source.comics(), ['2.png', '10.jpg']);
      expect(utf8.decode(await source.bytes('2.png')), 'first');
      expect(await source.epub(), epubReadingText(archive));
      expect(utf8.decode(await source.bytes('10.jpg')), 'last');
      await DocumentStorage.delete(id);
    }
  });
}
