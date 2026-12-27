import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idb_shim/idb_shim.dart';
import 'package:readcon/document_storage.dart';
import 'package:readcon/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('audio sequence survives renaming, export and language changes', () {
    final note = BookAudioNote(
      id: 'a', page: 1, data: '', durationMs: 100, sequence: 8,
      name: 'Chapter 100',
    );
    final restored = BookAudioNote.fromJson(note.toJson());
    expect(nextAudioNumber([restored]), 9);
    final legacy = BookAudioNote.fromJson(note.toJson()..remove('sequence'));
    expect(nextAudioNumber([legacy]), 1);
    legacy.name = 'Nota de áudio 12';
    expect(nextAudioNumber([legacy, restored]), 13);
  });
  test('reader links require a valid web address', () {
    expect(normalizeReaderLink(' exemplo.com/a '), 'https://exemplo.com/a');
    expect(normalizeReaderLink('http://example.org'), 'http://example.org');
    for (final value in [
      'ftp://host',
      'https://',
      'javascript:alert(1)',
      'bad host',
      'https://user@site.org',
    ]) {
      expect(normalizeReaderLink(value), isNull);
    }
  });
  test('polygon area accounts for the closing edge and winding', () {
    const vertices = [Offset(1, 2), Offset(5, 2), Offset(1, 5)];
    expect(polygonArea(vertices), 6);
    expect(polygonArea(vertices.reversed.toList()), 6);
    expect(polygonArea(vertices.take(2).toList()), 0);
  });
  test('large drawings fit the raster budget', () {
    final scale = annotationRasterScale(3370, 4768);
    expect(scale * 4768, lessThanOrEqualTo(4096));
    expect(scale * 3370 * scale * 4768, lessThanOrEqualTo(8000001));
    expect(inkScale(800), 2);
  });
  test('old strokes keep neutral defaults and reader metadata round trips', () {
    final stroke = InkStroke.fromJson({
      'page': 0,
      'points': [
        [0, 0],
      ],
    });
    expect(stroke.width, 3);
    expect(stroke.color, 0xff202020);
    final book = Book(
      name: 'Test',
      ext: 'txt',
      storageId: 'sample',
      calibrationUnits: {1: 'cm'},
      bookmarkOffsets: {0: 324},
    );
    final copy = Book.fromJson(jsonDecode(jsonEncode(book.toJson())));
    expect(copy.bookmarkOffsets[0], 324);
    expect(copy.calibrationUnits[1], 'cm');
  });
  test('cloud audio is checked before replacement', () {
    final hash = sha256.convert([1, 2, 3]).toString();
    expect(verifiedAudioData('{"data":"AQID"}', hash), 'AQID');
    expect(
      () => verifiedAudioData('{"data":"AQIE"}', hash),
      throwsFormatException,
    );
  });
  test('audio is external locally and portable after export', () async {
    DocumentStorage.useFactoryForTesting(newIdbFactoryMemory());
    final note = BookAudioNote(
      id: 'a',
      page: 1,
      data: base64Encode([1, 2, 3]),
      durationMs: 1000,
    );
    await note.store();
    final id = note.blobId;
    await note.store();
    expect(note.blobId, id);
    expect(note.data, isEmpty);
    final copy = BookAudioNote.fromJson(note.toJson());
    expect(await copy.bytes(), [1, 2, 3]);
    final backup = await copy.portable();
    expect(backup.containsKey('blobId'), isFalse);
    await copy.release();
    expect(await BookAudioNote.fromJson(backup).bytes(), [1, 2, 3]);
  });
}
