import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:idb_shim/idb_shim.dart';
import 'package:readcon/document_backup.dart';
import 'package:readcon/document_storage.dart';
import 'package:readcon/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  DocumentStorage.useFactoryForTesting(newIdbFactoryMemory());

  testWidgets('PDF waits for idle and flushes on demand', (tester) async {
    final queue = PdfSaveQueue();
    var writes = 0;
    for (var i = 0; i < 4; i++) {
      unawaited(queue.schedule(() async { writes++; }));
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(writes, 0);
    await tester.pump(const Duration(milliseconds: 350));
    expect(writes, 1);
    unawaited(queue.schedule(() async { writes++; }));
    await queue.finish();
    expect(writes, 2);
    await tester.pump(const Duration(seconds: 6));
    expect(writes, 2);
    final book = Book(name: 'Test', storageId: 'source', ext: 'pdf',
      pdfOutputDirty: true, pdfOutputStorageId: 'stale');
    expect(Book.fromJson(book.toJson()).pdfOutputDirty, isTrue);
    expect(Book.fromJson(book.toJson()..remove('pdfOutputDirty')).pdfOutputDirty, isFalse);
  });

  test('PDF batches isolate failures and resume after a failed save', () async {
    final queue = PdfSaveQueue(delay: const Duration(milliseconds: 5));
    final started = Completer<void>();
    final release = Completer<void>();
    final writes = <int>[];
    final first = queue.schedule(() async { writes.add(0); });
    final joined = queue.schedule(() async {
      writes.add(1);
      started.complete();
      await release.future;
    });
    await started.future;
    final second = queue.schedule(() async {
      writes.add(2);
      throw StateError('disk full');
    });
    final failure = expectLater(second, throwsStateError);
    release.complete();
    await Future.wait([first, joined, failure]);
    await queue.schedule(() async { writes.add(3); });
    expect(writes, [1, 2, 3]);
  });

  test('portable and referenced backups preserve chunk boundaries', () async {
    final source = Uint8List(3 * DocumentStorage.chunkSize + 17);
    source[0] = 9;
    source.last = 71;
    final id = DocumentStorage.createId();
    await DocumentStorage.writeBytes(id, source);
    final local = await backupDocument(id, null);
    expect(local, base64Encode(source));
    final remote = <String, String>{};
    final manifest = await backupDocument(id, (hash, bytes) async {
      remote[hash] = jsonEncode({'data': base64Encode(bytes)});
    });
    expect(remote.length, 2);
    for (final data in [local, manifest]) {
      final copy = DocumentStorage.createId();
      await DocumentStorage.writeStream(
        copy,
        restoreDocument(data, (hash) async => remote[hash]!),
      );
      expect(await DocumentStorage.readAll(copy), source);
      await DocumentStorage.delete(copy);
    }
    final broken = DocumentStorage.createId();
    remote[remote.keys.last] = '{"data":"AQ=="}';
    await expectLater(
      DocumentStorage.writeStream(
        broken,
        restoreDocument(manifest, (hash) async => remote[hash]!),
      ),
      throwsFormatException,
    );
    await expectLater(DocumentStorage.length(broken), throwsStateError);
    expect(await DocumentStorage.readAll(id), source);
    await DocumentStorage.delete(id);
  });

  test('reject malformed remote references before any download', () async {
    await expectLater(
      restoreDocument({
        'blocks': ['invalid'],
        'length': 1,
      }, (_) async => fail('unexpected download')).drain<void>(),
      throwsFormatException,
    );
  });

  test('ink index includes crossings and pressure at page edges', () {
    final index = InkPageIndex();
    final items = [
      InkStroke(page: 1, points: [const Offset(0, 0), const Offset(1, 1)]),
      InkStroke(page: 1, points: [const Offset(1, 0)], width: 30, widthFactors: [4]),
      InkStroke(page: 2, points: [const Offset(0, 0)]),
    ];
    for (final size in [const Size(400, 400), const Size(800, 600)]) {
      for (final path in [
        [const Offset(0, 100), const Offset(400, 0)],
        [Offset(size.width - 50, 0)],
        [const Offset(0, 0)],
      ]) {
        final found = index.candidates(items, 1, size, path, 8);
        final hits = items.where((s) => s.page == 1 && inkTouches(s, size, path, 8));
        expect(hits, isNotEmpty);
        expect(found, containsAll(hits));
        expect(found, isNot(contains(items.last)));
      }
    }
    final before = index.page(items, 1);
    items.removeAt(0);
    expect(index.page(items, 1), hasLength(1));
    expect(before, hasLength(2));
  });

  test('summary matches deck rules and expires at the next review', () {
    final now = DateTime.utc(2026);
    final next = now.add(const Duration(seconds: 2));
    final deck = FlashcardDeck(name: 'A', cards: [
      BookFlashcard(front: 'a', back: 'b'),
      BookFlashcard(front: 'a', back: 'b', suspended: true),
      BookFlashcard(front: 'a', back: 'b', dueAt: now),
      BookFlashcard(front: 'a', back: 'b', dueAt: next),
    ]);
    final summary = DeckSummary(deck, now);
    expect(summary.due, deck.dueCount(now));
    expect(summary.fresh, deck.newCount);
    expect(summary.valid(deck, now), isTrue);
    expect(summary.valid(deck, next), isFalse);
    deck.settings['archived'] = true;
    expect(summary.valid(deck, now), isFalse);
  });
}
