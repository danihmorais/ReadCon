import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart';
import 'package:sqlite3/common.dart';
import 'package:sqlite3/sqlite3.dart' as native;
import 'package:typed_data/typed_buffers.dart';

void main() {
  test('an invalid cloze cannot silently disappear from an export', () async {
    for (final front in ['plain', '{{c0::x}}', '{{c1::}}', '{{c2::x']) {
      await expectLater(buildAnkiApkg([
        FlashcardDeck(name: 'Study', cards: [
          BookFlashcard(front: front, back: '', type: 'cloze'),
        ]),
      ]), throwsFormatException);
    }
  });

  test('first exposure stays out of retention after APKG round trip', () async {
    final now = DateTime(2026, 1, 1, 12);
    final card = BookFlashcard(front: 'A', back: 'B')
      ..scheduleReview(FlashcardRating.good, now);
    final decks = await parseAnkiApkg(await buildAnkiApkg([
      FlashcardDeck(name: 'Study', cards: [card]),
    ]));
    expect(StudyStats(decks, now).days.values.single.retention, isNull);
  });

  test('modern unicase tables, templates, nested conditions, empty paths and ungraded events', () async {
    final pkg = await buildAnkiApkg([
      FlashcardDeck(name: 'Study', cards: [
        BookFlashcard(front: 'A', back: 'B'),
      ]),
    ]);
    final zip = ZipDecoder().decodeBytes(pkg);
    final vfs = InMemoryFileSystem(name: 'audit-modern');
    final sqlite = native.sqlite3;
    sqlite.registerVirtualFileSystem(vfs);
    try {
      const path = '/collection.anki2';
      vfs.fileData[path] = Uint8Buffer()..addAll(zip.findFile('collection.anki2')!.content);
      final db = sqlite.open(path, vfs: vfs.name);
      try {
        db.createCollation(
          name: 'unicase',
          function: (a, b) => (a ?? '').compareTo(b ?? ''),
        );
        db.execute("""
          UPDATE col SET models = '{}', crt = 1767268800;
          CREATE TABLE decks(id INTEGER, name TEXT);
          INSERT INTO decks VALUES (3, 'Study::Empty');
          CREATE TABLE notetypes(id INTEGER, config BLOB);
          INSERT INTO notetypes SELECT mid, x'' FROM notes;
          CREATE TABLE fields(
            ntid INTEGER, ord INTEGER, name TEXT NOT NULL COLLATE unicase,
            PRIMARY KEY (ntid, ord)
          ) WITHOUT ROWID;
          CREATE UNIQUE INDEX idx_fields_name_ntid ON fields(name, ntid);
          INSERT INTO fields SELECT mid, 0, 'A' FROM notes;
          INSERT INTO fields SELECT mid, 1, 'B' FROM notes;
          INSERT INTO fields SELECT mid, 2, 'Answer' FROM notes;
          CREATE TABLE templates(
            ntid INTEGER, ord INTEGER, name TEXT NOT NULL COLLATE unicase,
            config BLOB, PRIMARY KEY (ntid, ord)
          ) WITHOUT ROWID;
          CREATE UNIQUE INDEX idx_templates_name_ntid ON templates(name, ntid);
          -- Unused metadata left behind by deleted note types.
          INSERT INTO fields VALUES (-1, 0, 'Orphan');
          INSERT INTO templates VALUES (-1, 0, 'Orphan', x'ff');
          UPDATE cards SET ord = 1, odid = did, did = 987654, odue = 12,
            due = 1, queue = -2, type = 2, factor = 0, reps = 3;
          INSERT INTO revlog SELECT 1000,id,0,0,1,1,2500,0,4 FROM cards;
        """);
        db.execute('UPDATE notes SET flds=?', ['A\x1f\x1fParis']);
        for (final (i, q) in ['wrong', '{{#A}}{{#B}}{{Answer}}{{/B}}{{^B}}OK{{/B}}{{/A}}'].indexed) {
          final a = utf8.encode('{{Answer}}');
          final config = Uint8List.fromList([10, q.length, ...utf8.encode(q), 18, a.length, ...a]);
          db.execute(
            'INSERT INTO templates SELECT mid, ?, ?, ? FROM notes',
            [i, 'Card $i', config],
          );
        }
      } finally {
        db.close();
      }
      final bytes = vfs.fileData[path]!;
      final archive = Archive()..addFile(ArchiveFile('collection.anki2', bytes.length, bytes));
      final decks = await parseAnkiApkg(Uint8List.fromList(ZipEncoder().encode(archive)));
      expect(decks.map((d) => d.name), contains('Study::Empty'));
      final card = decks.expand((d) => d.cards).single;
      expect(decks.singleWhere((d) => d.cards.isNotEmpty).name, 'Study');
      expect(card.easeFactor, 2.5);
      expect(card.dueAt, isNotNull);
      final creation = DateTime.fromMillisecondsSinceEpoch(1767268800000);
      expect(card.dueAt, DateTime(creation.year, creation.month, creation.day + 12));
      expect(card.front, 'OK');
      expect(card.back, 'Paris');
      expect(card.reviews, isEmpty);
    } finally {
      sqlite.unregisterVirtualFileSystem(vfs);
    }
  });

  test('PDF range text survives storage and boxes do not duplicate notebook lines', () {
    final box = PdfHighlightBox(page: 1, pageWidth: 10, pageHeight: 10,
        left: 0, bottom: 0, right: 2, top: 2, rangeText: 'Part one');
    expect(PdfHighlightBox.fromJson(box.toJson()).rangeText, 'Part one');
    BookMarkup mark(int page) => BookMarkup(page: page, kind: 'textHighlight',
        points: [], text: 'Page $page');
    expect(notebookPdfHighlights([mark(1), mark(1), mark(2)]), ['Page 1', 'Page 2']);
  });
}
