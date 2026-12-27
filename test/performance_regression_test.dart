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

  InkStroke stroke(int page) => InkStroke(page: page,
    points: const [Offset.zero, Offset(0.5, 0.5)], widthFactors: const [1, 2]);
  test('large indexes migrate, retry, repair and delete per page', () async {
    final book = Book(name: 'A', ext: 'pdf', storageId: 'a',
      inkStrokes: List.generate(1023, (i) => stroke(i ~/ 50)));
    final hashes = AnnotationDigests();
    final state = BookPages.of(book);
    final store = <String, Object?>{};
    state.prepare(book, store, hashes, paged: true).commit();
    expect(state.index!['keys'], hasLength(1023));
    book.inkStrokes.add(stroke(21));
    final split = state.prepare(book, store, hashes, paged: true, dirty: true);
    split.commit();
    expect(state.committedDigests, hasLength(1024));
    final data = jsonDecode(split.row);
    final copy = Book.fromJson(data);
    final lazy = BookPages.of(copy)..attach(copy, split.row, data['readconPages'],
        readHashes: (key) => store[key] as List<String>?);
    expect(lazy.digests, orderedEquals(state.committedDigests!));
    expect(lazy.needsHashRepair, isFalse);
    final repair = Book.fromJson(data);
    final missing = BookPages.of(repair)..attach(repair, split.row, data['readconPages']);
    expect(missing.needsHashRepair, isTrue);
    await missing.load(repair, (key) async => store[key] as String?);
    final fixed = <String, Object?>{};
    missing.prepare(repair, fixed, hashes, paged: true, dirty: true).commit();
    expect(fixed, hasLength(22));
    expect(missing.needsHashRepair, isFalse);
    expect(missing.committedDigests, orderedEquals(state.committedDigests!));
    book.inkStrokes.removeLast();
    for (var attempt = 0; attempt < 2; attempt++) {
      final changes = <String, Object?>{};
      final edit = state.prepare(book, changes, hashes, paged: true, dirty: true);
      expect(changes, {'readcon_layers:a:21': null, 'readcon_layer_keys:a:21': null});
      expect(state.committedDigests, hasLength(1024));
      if (attempt == 1) edit.commit();
    }
    expect(state.committedDigests, hasLength(1023));
    expect(state.keys(book), hasLength(42));
  });

  test('incremental backup counts preserve duplicates, edits and removals', () {
    final original = stroke(1);
    final other = stroke(2);
    final book = Book(name: 'A', ext: 'pdf', storageId: 'a',
        inkStrokes: [original, other]);
    final hashes = AnnotationDigests();
    final counter = AnnotationCounter(hashes);
    final backup = [hashes.key('a', original), hashes.key('a', other)];
    int count() => counter.count([book], backup, 2, book);
    expect(count(), 0);
    book.inkStrokes.insert(1, original);
    expect(count(), 1);
    book.inkStrokes.removeLast();
    expect(count(), 1);
    book.inkStrokes[0] = other;
    expect(count(), 0);
    final highlight = BookHighlight(start: 0, end: 1, quote: 'a');
    book.highlights.add(highlight);
    backup.add(hashes.key('a', highlight));
    expect(counter.count([book], backup, 3), 0);
    highlight.note = 'edited';
    expect(count(), 1);
    book.highlights.clear();
    expect(count(), 0);
  });


  test('page order survives separation and failed writes remain dirty', () {
    final book = Book(name: 'A', ext: 'pdf', storageId: 'abc',
      inkStrokes: [stroke(1), stroke(2), stroke(1)]);
    final state = BookPages.of(book);
    final hashes = AnnotationDigests();
    final changes = <String, Object?>{};
    final first = state.prepare(book, changes, hashes, paged: true);
    expect(changes.length, 2);
    first.commit();
    final index = jsonDecode(first.row)['readconPages'];
    expect(BookPages.combine(index['order'], {
      for (final page in ['1', '2']) page: jsonDecode(changes[BookPages.key(book, page)] as String),
    })['inkStrokes'], book.toJson()['inkStrokes']);
    changes.clear();
    expect(state.prepare(book, changes, hashes, paged: true).row, same(first.row));
    book.inkStrokes.add(stroke(2));
    for (var i = 0; i < 2; i++) {
      changes.clear();
      state.prepare(book, changes, hashes, paged: true, dirty: true);
      expect(changes.keys, [BookPages.key(book, '2')]);
    }
  });

  test('lazy layers retry atomically and share concurrent reads', () async {
    final book = Book(
      name: 'A', ext: 'pdf', storageId: 'abc',
      inkStrokes: [stroke(1), stroke(2), stroke(1)],
    );
    final layers = <String, Object?>{};
    final row = BookPages.of(book)
        .prepare(book, layers, AnnotationDigests(), paged: true).row;
    final data = jsonDecode(row) as Map<String, dynamic>;
    final lazy = Book.fromJson(data);
    final state = BookPages.of(lazy)..attach(lazy, row, data['readconPages']);
    final second = BookPages.key(book, '2');
    await expectLater(
      state.load(lazy, (key) async => key == second ? 'damaged' : layers[key] as String),
      throwsFormatException,
    );
    expect(lazy.inkStrokes, isEmpty);
    expect(state.pending, isTrue);

    var reads = 0;
    Future<String?> read(String key) async {
      reads++;
      return layers[key] as String?;
    }

    await Future.wait([state.load(lazy, read), state.load(lazy, read)]);
    await state.load(lazy, read);
    expect(reads, 2);
    expect(state.pending, isFalse);
    expect(lazy.toJson()['inkStrokes'], book.toJson()['inkStrokes']);
  });

  test('deferred header advances exact due counts without loading the deck', () {
    final now = DateTime.fromMillisecondsSinceEpoch(DateTime.now().millisecondsSinceEpoch + 60000);
    final one = now.add(const Duration(seconds: 1));
    final two = now.add(const Duration(seconds: 2));
    final deck = FlashcardDeck(name: 'Schedule', cards: [
      BookFlashcard(front: 'one', back: '', dueAt: one),
      BookFlashcard(front: 'two', back: '', dueAt: two),
      BookFlashcard(front: 'new', back: ''),
      BookFlashcard(front: 'suspended', back: '', dueAt: one, suspended: true),
    ]);
    final row = encodeLocalDeck(deck);
    var loads = 0;
    final lazy = FlashcardDeck.deferred(jsonDecode(deck.header()), () {
      loads++;
      return row;
    });
    expect(DeckSummary(lazy, now).due, 0);
    final first = DeckSummary(lazy, one);
    expect(first.due, 1);
    expect(first.next, two);
    expect(first.fresh, 1);
    expect(DeckSummary(lazy, two).due, 2);
    expect(lazy.loaded, isFalse);
    expect(loads, 0);
  });

  test('deferred deck retains raw data without loading cards', () {
    final deck = FlashcardDeck(name: 'A', cards: [BookFlashcard(front: 'B', back: 'C')]);
    final row = encodeLocalDeck(deck);
    final lazy = FlashcardDeck.deferred(jsonDecode(deck.header()), () => row);
    expect(encodeLocalDeck(lazy), same(row));
    expect(lazy.loaded, isFalse);
    lazy.name = 'D';
    expect(jsonDecode(encodeLocalDeck(lazy))['name'], 'D');
  });

  testWidgets('pdf generation waits for flush and takes latest edit', (tester) async {
    final queue = PdfSaveQueue();
    final writes = <int>[];
    final first = queue.schedule(() async => writes.add(1), deferred: true);
    final next = queue.schedule(() async => writes.add(2), deferred: true);
    await tester.pump(const Duration(minutes: 1));
    expect(writes, isEmpty);
    await queue.finish();
    await Future.wait([first, next]);
    expect(writes, [2]);
  });

  test('completed ink reuses picture until stroke changes', () {
    final pictures = InkPagePictures();
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    final ink = stroke(1);
    for (final s in [ink, ink, stroke(1)]) {
      pictures.paint(canvas, 1, const Size.square(100), [s]);
    }
    expect(pictures.recordings, 2);
    recorder.endRecording().dispose();
    pictures.dispose();
  });

  test('cloud rows reuse uploads and reject damaged blocks', () async {
    final cache = CloudJsonCache();
    final remote = <String, String>{};
    var uploads = 0;
    Future<void> save(String hash, Future<Uint8List> Function() read) async {
      if (remote.containsKey(hash)) return;
      uploads++;
      remote[hash] = jsonEncode({'data': base64Encode(await read())});
    }
    Future<String> read(String hash) async => remote[hash]!;
    const source = '{"name":"Revisão"}';
    final ref = await cache.put('deck', source, save);
    expect(await cache.put('deck', source, save), ref);
    expect(uploads, 1);
    expect(await CloudJsonCache.restore(ref, read), jsonDecode(source));
    remote[remote.keys.first] = '{"data":"AQ=="}';
    await expectLater(CloudJsonCache.restore(ref, read), throwsFormatException);
  });
}
