import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdfrx/pdfrx.dart' show PdfDest, PdfDestCommand, PdfOutlineNode;
import 'package:readcon/main.dart';
import 'package:readcon/reader_archive.dart' show readEpubBook, EpubBook;

void main() {
  test(
    'PDF groups inherit a valid child and skip unavailable destinations',
    () {
      const target = PdfDest(3, PdfDestCommand.fit, null);
      final chapters = ReaderChapter.fromOutline(const [
        PdfOutlineNode(
          title: 'Parte',
          dest: null,
          children: [
            PdfOutlineNode(
              title: 'Inválido',
              dest: PdfDest(9, PdfDestCommand.fit, null),
              children: [],
            ),
            PdfOutlineNode(title: 'Válido', dest: target, children: []),
          ],
        ),
      ], 4);
      expect(chapters.map((c) => c.title), ['Parte', 'Válido']);
      expect(chapters.map((c) => c.depth), [0, 1]);
      expect(chapters.map((c) => c.position), [2, 2]);
      expect(chapters.last.dest, target);
    },
  );

  for (final nav in [true, false]) {
    test(
      'EPUB ${nav ? 3 : 2} links point into original text after worker transfer',
      () async {
        final item = nav
            ? '<item properties="nav" href="toc.xhtml"/>'
            : '<item media-type="application/x-dtbncx+xml" href="toc.ncx"/>';
        final files = {
          'OPS/toc.xhtml':
              '<nav epub:type="toc"><ol><li><a href="a.xhtml">A</a>'
              '<ol><li><a href="a.xhtml#part">B</a></li></ol></li></ol></nav>',
          'OPS/toc.ncx':
              '<ncx><navMap><navPoint><navLabel><text>A</text></navLabel>'
              '<content src="a.xhtml"/><navPoint><navLabel><text>B</text></navLabel>'
              '<content src="a.xhtml#part"/></navPoint></navPoint></navMap></ncx>',
          'OPS/a.xhtml':
              '<p>Um <b>dois</b></p><h2 id="part">Três</h2><p>Fim</p>',
        };
        final book = await readEpubBook(
          ['OPS/a.xhtml'],
          {'OPS/book.opf': '<package><manifest>$item</manifest></package>'},
          (path) async => files[path]!,
        );
        final restored = EpubBook.decode(book.encode());
        expect(restored.text, 'Um dois\nTrês\nFim');
        expect(restored.sections.map((c) => c.title), ['A', 'B']);
        expect(restored.sections.last.depth, 1);
        expect(restored.sections.last.offset, restored.text.indexOf('Três'));
      },
    );
  }

  test('missing navigation falls back to headings in spine order', () async {
    final book = await readEpubBook(
      ['b', 'a'],
      {},
      (name) async => '<h1>$name</h1>',
    );
    expect(book.sections.map((e) => e.offset), [0, 2]);
    expect(book.sections.map((e) => e.title), ['b', 'a']);
  });

  test('PT lookup excludes examples and other languages', () {
    expect(
      portugueseDefinitions(
        '<h1>English</h1><ol><li>house</li></ol>'
        '<h1 id="Português">PT</h1><ol><li>moradia<ul><li>Exemplo</li></ul></li></ol>'
        '<h1>Italiano</h1><ol><li>altro</li></ol>',
      ),
      ['moradia'],
    );
  });

  test('hyphens preserve UTF-16 selection, search and pagination offsets', () {
    const source = '😀 administração federal brasileira';
    final breaks = ReaderHyphens(source);
    final shown = breaks.slice(source, 0, source.length);
    expect(shown, contains('\u00ad'));
    expect(shown.replaceAll('\u00ad', ''), source);
    for (var i = 0; i <= source.length; i++) {
      expect(breaks.original(breaks.display(i)), i);
      expect(
        breaks.slice(source, 0, i) + breaks.slice(source, i, source.length),
        shown,
      );
    }
  });

  test('estimates adapt after one minute and ignore reverse movement', () {
    expect(readerMinutes(1320, flowing: true), 1);
    expect(readerMinutes(10, flowing: false, advanced: 2, seconds: 60), 5);
    expect(readerMinutes(10, flowing: false, advanced: -1, seconds: 60), 10);
    expect(readerMinutes(0, flowing: true), 0);
  });

  test('manual destinations and display choices survive backup', () {
    final book = Book(
      name: 'A',
      storageId: 'a',
      ext: 'pdf',
      readingOptions: {
        'trim': 10,
        'seconds': 40,
        'chapters': [
          {'title': 'Direito', 'at': 8},
        ],
      },
    );
    final copy = Book.fromJson(jsonDecode(jsonEncode(book.toJson())));
    expect(copy.readingOptions, book.readingOptions);
    expect(
      Book.fromJson({'name': 'B', 'ext': 'txt', 'storageId': 'b'})
          .readingOptions,
      isEmpty,
    );
  });
}
