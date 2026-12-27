import 'dart:math' as math;
import 'package:crypto/crypto.dart' show sha256;
import 'package:readcon/l10n/active_messages.dart';
import 'package:flutter/foundation.dart' show listEquals, kIsWeb;
import 'dart:convert';
import 'dart:typed_data';

import 'package:readcon/document_backup.dart';
import 'package:readcon/document_storage.dart';
import 'package:readcon/main.dart' show Book, BookHighlight, BookPages, AnnotationDigests, InkStroke, AnnotationCounter, BookFlashcard, FlashcardDeck, nextStudyReview;
import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/preferences_store_web.dart';
import 'package:sembast_web/sembast_web.dart';

void main() {
  test('measure incremental annotation saves and study reminders', () async {
    final name = 'measurement-${DateTime.now().microsecondsSinceEpoch}';
    final db = await databaseFactoryWeb.openDatabase(name);
    addTearDown(() async {
      await db.close();
      await databaseFactoryWeb.deleteDatabase(name);
    });
    final store = await PreferencesStore.fromDatabase(db);
    String median(List<int> samples) {
      samples.sort();
      return (samples[samples.length ~/ 2] / 1000).toStringAsFixed(3);
    }

    Future<void> measure(int size) async {
      InkStroke stroke(int i) => InkStroke(page: i ~/ 50, points: const [], color: i);
      final book = Book(name: 'test', storageId: 'b$size', ext: 'pdf',
          inkStrokes: List.generate(size, stroke));
      final pages = BookPages.of(book);
      final hashes = AnnotationDigests();
      final counter = AnnotationCounter(hashes);
      final layers = <String, Object?>{};
      final first = pages.prepare(book, layers, hashes);
      await store.writeBatch({'books': [first.row], ...layers});
      first.commit();
      final books = [book];
      expect(counter.count(books, null, 0), size);
      final prep = <int>[], write = <int>[], count = <int>[], total = <int>[];
      var bytes = 0;
      for (var i = 0; i < 26; i++) {
        book.inkStrokes.add(stroke(size + i));
        final changes = <String, Object?>{};
        final clock = Stopwatch()..start();
        final edit = pages.prepare(book, changes, hashes, dirty: true);
        final prepared = clock.elapsedMicroseconds;
        await store.writeBook(0, edit.row, changes);
        edit.commit();
        final written = clock.elapsedMicroseconds;
        final current = counter.count(books, null, 0, book);
        final end = clock.elapsedMicroseconds;
        expect(current, size + i + 1);
        if (i >= 5) {
          prep.add(prepared);
          write.add(written - prepared);
          count.add(end - written);
          total.add(end);
        }
        bytes = utf8.encode(edit.row).length;
      }
      // ignore: avoid_print
      print('RCBENCH D2 n=$size row=$bytes prep=${median(prep)} write=${median(write)} count=${median(count)} total=${median(total)} ms');
      final reopened = await PreferencesStore.fromDatabase(db);
      final row = reopened.getStringList('books')!.single;
      final data = jsonDecode(row);
      final copy = Book.fromJson(data);
      final state = BookPages.of(copy)..attach(copy, row, data['readconPages'],
          readHashes: reopened.getStringList);
      expect(state.digests, hasLength(size + 26));
      await state.load(copy, reopened.readLayer);
      expect(copy.inkStrokes.length, size + 26);
      expect(copy.inkStrokes.last.color, size + 25);
    }

    Future<void> measureOld(int size) async {
      InkStroke stroke(int i) => InkStroke(page: i ~/ 50, points: const [], color: i);
      final book = Book(name: 'test', storageId: 'b$size', ext: 'pdf',
          inkStrokes: List.generate(size, stroke));
      final pages = LegacyBookPages.of(book);
      final hashes = AnnotationDigests();
      final counter = LegacyAnnotationCounter(hashes);
      final layers = <String, Object?>{};
      final first = pages.prepare(book, layers, hashes);
      await store.writeBatch({'books': [first.row], ...layers});
      first.commit();
      final books = [book];
      expect(counter.count(books, null, 0), size);
      final prep = <int>[], write = <int>[], count = <int>[], total = <int>[];
      var bytes = 0;
      for (var i = 0; i < 26; i++) {
        book.inkStrokes.add(stroke(size + i));
        final changes = <String, Object?>{};
        final clock = Stopwatch()..start();
        final edit = pages.prepare(book, changes, hashes, dirty: true);
        final prepared = clock.elapsedMicroseconds;
        await store.writeBook(0, edit.row, changes);
        edit.commit();
        final written = clock.elapsedMicroseconds;
        final current = counter.count(books, null, 0, book);
        final end = clock.elapsedMicroseconds;
        expect(current, size + i + 1);
        if (i >= 5) {
          prep.add(prepared);
          write.add(written - prepared);
          count.add(end - written);
          total.add(end);
        }
        bytes = utf8.encode(edit.row).length;
      }
      // ignore: avoid_print
      print('RCBENCH old D2 n=$size row=$bytes prep=${median(prep)} write=${median(write)} count=${median(count)} total=${median(total)} ms');
      final reopened = await PreferencesStore.fromDatabase(db);
      final row = reopened.getStringList('books')!.single;
      final data = jsonDecode(row);
      final copy = Book.fromJson(data);
      final state = LegacyBookPages.of(copy)..attach(copy, row, data['readconPages']);
      expect(state.digests, hasLength(size + 26));
      await state.load(copy, reopened.readLayer);
      expect(copy.inkStrokes.length, size + 26);
      expect(copy.inkStrokes.last.color, size + 25);
    }

    for (final size in [500, 10000]) {
      await measureOld(size);
      await measure(size);
      await measure(size);
      await measureOld(size);
    }

    final now = DateTime.utc(2026);
    final future = now.add(const Duration(days: 1));
    for (final size in [1000, 50000]) {
      final decks = List.generate(50, (i) => FlashcardDeck(name: '$i',
        cards: List.generate(size ~/ 50, (j) => BookFlashcard(
          id: '$i-$j', front: 'a', back: 'b', dueAt: future, createdAt: now,
        ))));
      {
      final times = <int>[];
      for (var i = 0; i < 14; i++) {
        // Each partial save invalidates one deck, leaving the other 49 alone.
        const batch = 50;
        var sum = 0;
        final clock = Stopwatch()..start();
        for (final deck in decks) {
          deck.invalidateStats();
          sum += legacyNextStudyReview(decks, now);
        }
        final elapsed = (clock.elapsedMicroseconds / batch).round();
        expect(sum, batch * (future.millisecondsSinceEpoch ~/ 1000));
        if (i >= 3) times.add(elapsed);
      }
      // ignore: avoid_print
      print('RCBENCH old D4 n=$size due=${median(times)} ms');
      }
      final times = <int>[];
      for (var i = 0; i < 14; i++) {
        // Each partial save invalidates one deck, leaving the other 49 alone.
        const batch = 50;
        var sum = 0;
        final clock = Stopwatch()..start();
        for (final deck in decks) {
          deck.invalidateStats();
          sum += nextStudyReview(decks, now);
        }
        final elapsed = (clock.elapsedMicroseconds / batch).round();
        expect(sum, batch * (future.millisecondsSinceEpoch ~/ 1000));
        if (i >= 3) times.add(elapsed);
      }
      // ignore: avoid_print
      print('RCBENCH D4 n=$size due=${median(times)} ms');
    }
  });

  test('a stale tab cannot overwrite newer library data or orphan a page', () async {
    final name = 'stale-library-${DateTime.now().microsecondsSinceEpoch}';
    final db = await databaseFactoryWeb.openDatabase(name);
    addTearDown(() async {
      await db.close();
      await databaseFactoryWeb.deleteDatabase(name);
    });
    const revision = 'readcon_local_revision';
    const root = 'readcon_notebooks_v1';
    const page = 'readcon_notebook_page_a';
    final first = await PreferencesStore.fromDatabase(db);
    await first.writeBatch({revision: 1, root: 'original', page: 'body'});
    final stale = await PreferencesStore.fromDatabase(db);
    await first.writeBatch({revision: 2, 'books': ['new']});
    await expectLater(stale.writeBatch({
      revision: 2, 'books': ['old'], root: 'stale', page: null,
    }), throwsStateError);
    expect(stale.getInt(revision), 1);
    final reopened = await PreferencesStore.fromDatabase(db);
    await reopened.loadPages([page]);
    expect(reopened.getStringList('books'), ['new']);
    expect(reopened.getString(root), 'original');
    expect(reopened.getString(page), 'body');
    await reopened.writeBatch({revision: 3, root: 'edited', page: 'updated'});
    final saved = await PreferencesStore.fromDatabase(db);
    await saved.loadPages([page]);
    expect(saved.getInt(revision), 3);
    expect(saved.getString(page), 'updated');
  });

  test('web range reads reuse IndexedDB chunks and one entry metadata lookup', () async {
    final id = DocumentStorage.createId();
    addTearDown(() async {
      DocumentStorage.readTransactionForTesting = null;
      await DocumentStorage.delete(id);
    });
    final bytes = Uint8List(DocumentStorage.chunkSize + 31)..[0] = 45;
    await DocumentStorage.writeBytes(id, bytes);
    final transactions = <String>[];
    DocumentStorage.readTransactionForTesting = transactions.add;
    final range = await DocumentStorage.rangeReader(id);
    final header = Uint8List(30);
    final entry = Uint8List(100);
    expect(await range.read(header, 0, header.length), header.length);
    expect(await range.read(entry, 0, entry.length), entry.length);
    expect(entry.first, 45);
    expect(transactions, ['documents', 'document_chunks']);
    transactions.clear();
    await DocumentStorage.readRange(id, header, 0, header.length);
    expect(transactions, ['documents']);
    bytes[0] = 87;
    await DocumentStorage.writeBytes(id, bytes);
    await DocumentStorage.readRange(id, header, 0, header.length);
    expect(header.first, 87);
    transactions.clear();
    expect(await DocumentStorage.readAll(id), bytes);
    expect(transactions.where((store) => store == 'documents'), hasLength(2));
  });

  test('web cover cache is derived from the current document revision', () async {
    final id = DocumentStorage.createId();
    addTearDown(() => DocumentStorage.delete(id));
    await DocumentStorage.writeBytes(id, Uint8List.fromList([1, 2]));
    final before = await DocumentStorage.coverInfo(id);
    expect(before.bytes, isNull);
    final png = Uint8List.fromList([137, 80, 78, 71]);
    await DocumentStorage.writeCover(id, before.revision, png);
    expect((await DocumentStorage.coverInfo(id)).bytes, png);
    await DocumentStorage.writeBytes(id, Uint8List.fromList([3, 4]));
    await DocumentStorage.writeCover(id, before.revision, png);
    expect((await DocumentStorage.coverInfo(id)).bytes, isNull);
    await DocumentStorage.delete(id);
    await expectLater(DocumentStorage.coverInfo(id), throwsStateError);
  });

  test('editing a deck preserves another deck review and lazy book layers', () async {
    final name = 'deck-edit-${DateTime.now().microsecondsSinceEpoch}';
    final db = await databaseFactoryWeb.openDatabase(name);
    addTearDown(() async {
      await db.close();
      await databaseFactoryWeb.deleteDatabase(name);
    });
    final store = await PreferencesStore.fromDatabase(db);
    await store.writeBatch({
      'flashcard_decks': ['{"id":"a"}', '{"id":"b","cards":[{"id":"c","media":[1]}]}'],
      'readcon_headers': ['{"id":"a"}', '{"id":"b"}'],
      'readcon_layers:A:1': 'page',
    });
    await store.writeBatch({'readcon_card:1:0':'{"deck":"b","card":{"id":"c","reviewCount":5}}'});
    await store.writeDeck(0, '{"id":"a","name":"A"}', '{"id":"a"}', {});
    final book = Book(name: 'Test', ext: 'pdf', storageId: 'test',
        inkStrokes: [InkStroke(page: 2, points: const [])]);
    final layers = <String, Object?>{};
    final snapshot = BookPages.of(book).prepare(book, layers, AnnotationDigests());
    await store.writeBatch({'books': [snapshot.row], ...layers});
    final reopened = await PreferencesStore.fromDatabase(db);
    final row = reopened.getStringList('books')!.single;
    final decoded = jsonDecode(row);
    final lazy = Book.fromJson(decoded);
    BookPages.of(lazy).attach(lazy, row, decoded['readconPages']);
    expect(lazy.inkStrokes, isEmpty);
    await BookPages.of(lazy).load(lazy, reopened.readLayer);
    expect(lazy.inkStrokes.single.page, 2);
    final rows = reopened.getStringList('flashcard_decks')!;
    expect(jsonDecode(rows.first)['name'], 'A');
    expect(jsonDecode(rows.last)['cards'][0], {'id':'c','media':[1],'reviewCount':5});
    expect(reopened.getString('readcon_layers:A:1'), isNull);
    expect(await reopened.readLayer('readcon_layers:A:1'), 'page');
  });

  test('individual card patches survive restart, undo and compaction', () async {
    final name = 'card-patch-${DateTime.now().microsecondsSinceEpoch}';
    final db = await databaseFactoryWeb.openDatabase(name);
    addTearDown(() async {
      await db.close();
      await databaseFactoryWeb.deleteDatabase(name);
    });
    final first = await PreferencesStore.fromDatabase(db);
    const base = '{"id":"d","cards":[{"id":"a","media":["image"]},{"id":"b"}]}';
    await first.writeBatch({
      'flashcard_decks':[base],
      'readcon_headers':['{"id":"d"}'],
    });
    await first.writeBatch({
      'readcon_card:0:0':'{"deck":"d","card":{"id":"a","reviewCount":4}}',
      'readcon_header:0':'{"id":"d","settings":{"awards":1}}',
    });
    final second = await PreferencesStore.fromDatabase(db);
    final deck = jsonDecode(second.deckIndex()!.single.$2());
    expect(deck['cards'][0]['media'], ['image']);
    expect(deck['cards'][0]['reviewCount'], 4);
    expect(deck['cards'][1]['id'], 'b');
    expect(deck['settings']['awards'], 1);
    await second.writeBatch({
      'readcon_card:0:0':'{"deck":"d","card":{"id":"a","reviewCount":3}}',
    });
    expect(jsonDecode(second.deckIndex()!.single.$2())['cards'][0]['reviewCount'],3);
    await second.setStringList('flashcard_decks',[base]);
    final third = await PreferencesStore.fromDatabase(db);
    expect(third.deckIndex(),isNull);
    expect(third.getString('readcon_card:0:0'),isNull);
    expect(third.getStringList('flashcard_decks'),[base]);
  });

  test('web review rows preserve media, then compact on replacement', () async {
    final name = 'review-test-${DateTime.now().microsecondsSinceEpoch}';
    final db = await databaseFactoryWeb.openDatabase(name);
    addTearDown(() async {
      await db.close();
      await databaseFactoryWeb.deleteDatabase(name);
    });
    final first = await PreferencesStore.fromDatabase(db);
    const base = '{"id":"d","cards":[{"id":"c","media":["image"]}]}';
    const review = '{"id":"d","cards":[{"id":"c","reviewCount":3}]}';
    await first.setStringList('flashcard_decks', [base]);
    await first.writeBatch({'readcon_review:0': review, 'revision': 3});
    final second = await PreferencesStore.fromDatabase(db);
    final card = jsonDecode(second.getStringList('flashcard_decks')!.single)['cards'][0];
    expect(card['media'], ['image']);
    expect(card['reviewCount'], 3);
    await second.setStringList('flashcard_decks', [base]);
    final last = await PreferencesStore.fromDatabase(db);
    expect(last.getStringList('flashcard_decks'), [base]);
    expect(last.getString('readcon_review:0'), isNull);
  });

  test('IndexedDB retains backup hashes only for the current file', () async {
    final id = DocumentStorage.createId();
    addTearDown(() => DocumentStorage.delete(id));
    final bytes = Uint8List.fromList([42, 19]);
    await DocumentStorage.writeBytes(id, bytes);
    final remote = <String>{};
    Future<void> save(String hash, Future<Uint8List> Function() read) async {
      if (remote.add(hash)) expect(await read(), bytes);
    }

    for (final audio in [true, false]) {
      final first = await backupStoredFile(id, save, audio: audio);
      final again = await backupStoredFile(id, save, audio: audio);
      expect(again, first);
      final key = audio ? 'audioSha256' : 'blockSha256-${3 * DocumentStorage.chunkSize}';
      expect((await DocumentStorage.backupInfo(id, key)).hashes, remote.toList());
    }
    bytes[0]++;
    await DocumentStorage.writeBytes(id, bytes);
    await backupStoredFile(id, save);
    expect(remote, hasLength(2));
  });


  test('legacy lists, deltas, notebook loading and compaction survive reopening', () async {
    final name = 'performance-test-${DateTime.now().microsecondsSinceEpoch}';
    final db = await databaseFactoryWeb.openDatabase(name);
    addTearDown(() async {
      await db.close();
      await databaseFactoryWeb.deleteDatabase(name);
    });
    const page = 'readcon_notebook_page_example';
    const root = 'readcon_notebooks_v1';
    final store = StoreRef<String, Object?>.main();
    await store.record('books').put(db, ['A', 'B']);
    await store.record('flashcard_decks').put(db, ['X', 'Y']);
    await store.record(root).put(db, 'revision1');
    await store.record(page).put(db, 'original');
    final first = await PreferencesStore.fromDatabase(db);
    expect(first.getString(page), isNull);
    await first.writeBook(1, 'B2', {'revision': 2});
    await first.setStringList('flashcard_decks', ['X2', 'Y']);
    final second = await PreferencesStore.fromDatabase(db);
    expect(second.getStringList('books'), ['A', 'B2']);
    expect(second.getStringList('flashcard_decks'), ['X2', 'Y']);
    expect(second.getInt('revision'), 2);
    await second.loadPages([page]);
    expect(second.getString(page), 'original');
    await second.writeNotebook({root: 'revision2', page: 'new'});
    await expectLater(first.loadPages([page]), throwsStateError);
    await expectLater(
      first.writeNotebook({root: 'stale', page: 'lost'}),
      throwsStateError,
    );
    await second.writeBatch({
      'books': ['B2'],
      'flashcard_decks': ['Y'],
    });
    final third = await PreferencesStore.fromDatabase(db);
    expect(third.getStringList('books'), ['B2']);
    expect(third.getStringList('flashcard_decks'), ['Y']);
    await third.loadPages([page]);
    expect(third.getString(page), 'new');
    await third.setStringList('books', ['B2', 'C']);
    final last = await PreferencesStore.fromDatabase(db);
    expect(last.getStringList('books'), ['B2', 'C']);
  });
}


typedef _ReadLayer = Future<String?> Function(String key);

class LegacyBookPages {
  static final _states = Expando<LegacyBookPages>();
  static LegacyBookPages of(Book book) => _states[book] ??= LegacyBookPages();
  static const fields = ['inkStrokes', 'highlights', 'markups', 'textAnnotations', 'images'];
  Map<String, dynamic>? index;
  bool pending = false;
  Future<void>? _loading;
  String? row;
  String? savedPosition;
  Object? _metadata;

  static Object metadata(Book b) => (
    b.name, b.collection, b.folderPath, b.favorite, b.note, b.progress,
    b.currentPage, b.textOffset, b.pdfOutputDirty, b.pdfOutputStorageId,
  );

  static String key(Book b, String page) => 'readcon_layers:${b.storageId}:$page';

  Iterable<String> keys(Book b) =>
      (index?['pages'] as Map? ?? const {}).keys.cast<String>().map((p) => key(b, p));

  List<String>? get digests => pending ? (index!['keys'] as List).cast<String>() : null;
  int get highlightCount => (index!['order']['highlights'] as List).length;

  void attach(Book b, String saved, Map<String, dynamic>? data) {
    row = saved;
    savedPosition = b.encodedPosition;
    _metadata = metadata(b);
    index = data;
    pending = data != null;
    if (data != null) {
      if (data['pages'] is! Map || data['keys'] is! List || data['order'] is! Map ||
          (data['pages'] as Map).entries.any((e) =>
              e.key is! String || int.tryParse(e.key) == null || e.value is! String ||
              !RegExp(r'^[a-f0-9]{64}$').hasMatch(e.value)) ||
          (data['keys'] as List).any((key) => key is! String)) {
        throw FormatException(appMessages.invalidBook);
      }
      for (final field in fields) {
        final sequence = data['order'][field];
        if (sequence is! List || sequence.any((key) => !(data['pages'] as Map).containsKey(key))) {
          throw FormatException(appMessages.invalidBook);
        }
      }
    }
  }

  Future<String> read(Book book, String page, _ReadLayer readLayer) async {
    final source = await readLayer(key(book, page));
    if (source == null || sha256.convert(utf8.encode(source)).toString() != index!['pages'][page]) {
      throw FormatException(appMessages.corruptBlock);
    }
    return source;
  }

  static Map<String, dynamic> combine(Map order, Map<String, dynamic> pages) {
    final result = <String, dynamic>{};
    for (final field in fields) {
      final offsets = <String, int>{};
      final items = <dynamic>[];
      for (final page in order[field] as List) {
        final i = offsets[page] ?? 0;
        items.add(pages[page][field][i]);
        offsets[page] = i + 1;
      }
      for (final entry in pages.entries) {
        if ((entry.value[field] as List? ?? []).length != (offsets[entry.key] ?? 0)) {
          throw FormatException(appMessages.invalidBook);
        }
      }
      result[field] = items;
    }
    return result;
  }

  Future<void> load(Book book, _ReadLayer readLayer) =>
      _loading ??= _load(book, readLayer).whenComplete(() => _loading = null);

  Future<void> _load(Book b, _ReadLayer readLayer) async {
    if (!pending) return;
    final pages = <String, dynamic>{};
    for (final page in (index!['pages'] as Map).keys.cast<String>()) {
      pages[page] = jsonDecode(await read(b, page, readLayer));
      if (pages.length % 8 == 0) await Future<void>.delayed(Duration.zero);
    }
    final data = Book.fromJson({
      'name': b.name, 'ext': b.ext, 'storageId': b.storageId,
      ...combine(index!['order'], pages),
    });
    b.inkStrokes.addAll(data.inkStrokes);
    b.highlights.addAll(data.highlights);
    b.markups.addAll(data.markups);
    b.textAnnotations.addAll(data.textAnnotations);
    b.images.addAll(data.images);
    pending = false;
    _snapshot = _groups(b);
  }

  Map<String, Map<String, List<Object>>> _snapshot = {};
  final _highlightKeys = <BookHighlight, String>{};

  static Map<String, Map<String, List<Object>>> _groups(Book b, [Map<String,List<String>>? order]) {
    final groups = <String, Map<String, List<Object>>>{};
    void collect<T extends Object>(String field, List<T> values, int Function(T) pageOf) {
      final sequence = <String>[];
      for (final item in values) {
        final page = pageOf(item).toString();
        ((groups[page] ??= {})[field] ??= []).add(item);
        sequence.add(page);
      }
      order?[field] = sequence;
    }
    collect('inkStrokes', b.inkStrokes, (v) => v.page);
    collect('markups', b.markups, (v) => v.page);
    collect('images', b.images, (v) => v.page);
    collect('textAnnotations', b.textAnnotations, (v) => v.page);
    collect('highlights', b.highlights, (v) => v.pdfBoxes.firstOrNull?.page ?? -1);
    return groups;
  }

  ({String row, void Function() commit}) prepare(Book b, Map<String,Object?> changes,
      AnnotationDigests hashes, {bool dirty = false, bool paged = kIsWeb}) {
    final signature = metadata(b);
    final position = b.encodedPosition;
    if (!dirty && row != null && signature == _metadata) {
      return (row: row!, commit: () {});
    }
    var next = index;
    final order = <String,List<String>>{};
    final groups = paged && !pending ? _groups(b, order) : null;
    final highlightKeys = <BookHighlight,String>{};
    if (groups != null) {
      final pages = <String,String>{};
      final old = index?['pages'] as Map? ?? const {};
      for (final h in b.highlights) {
        highlightKeys[h] = hashes.key(b.storageId, h);
      }
      for (final entry in groups.entries) {
        final page = entry.key;
        final previous = _snapshot[page];
        final unchanged = previous != null && old[page] != null &&
            fields.every((f) => listEquals(previous[f], entry.value[f])) &&
            (entry.value['highlights'] ?? []).every((h) => _highlightKeys[h] == highlightKeys[h]);
        if (unchanged) {
          pages[page] = old[page] as String;
        } else {
          final value = jsonEncode(entry.value);
          final digest = sha256.convert(utf8.encode(value)).toString();
          if (digest != old[page]) changes[key(b, page)] = value;
          pages[page] = digest;
        }
      }
      for (final page in old.keys.cast<String>()) {
        if (!pages.containsKey(page)) changes[key(b, page)] = null;
      }
      next = pages.isEmpty ? null : {
        'pages':pages, 'order':order,
        'keys':[
          for (final item in [...b.inkStrokes,...b.highlights,...b.markups,...b.textAnnotations])
            hashes.key(b.storageId, item),
        ],
      };
    }
    final value = jsonEncode({
      ...b.toJson(includeLayers: !paged),
      'readconPages': ?next,
    });
    return (row: value, commit: () {
      row = value;
      savedPosition = position;
      _metadata = signature;
      index = next;
      if (groups != null) {
        _snapshot = groups;
        _highlightKeys..clear()..addAll(highlightKeys);
      }
    });
  }
}

class LegacyAnnotationCounter {
  LegacyAnnotationCounter(this._digests);
  final AnnotationDigests _digests;
  int _count = 0;
  List<String> _bookKeys(Book b) => [
    ...?LegacyBookPages.of(b).digests,
    for (final item in [
      ...b.inkStrokes, ...b.highlights, ...b.markups, ...b.textAnnotations,
      ...b.audioNotes,
    ])
      _digests.key(b.storageId, item),
  ];
  final _keysByBook = Map<Book, List<String>>.identity();
  // Current multiplicity minus the backup multiplicity, including duplicates.
  final _balance = <String, int>{};
  int count(List<Book> books, List<String>? backup, int backedUpCount, [Book? changed]) {
    var added = _count;
    void adjust(String key, int delta) {
      final before = _balance[key] ?? 0;
      final after = before + delta;
      added += math.max(0, after) - math.max(0, before);
      if (after == 0) {
        _balance.remove(key);
      } else {
        _balance[key] = after;
      }
    }

    if (changed == null || !_keysByBook.containsKey(changed)) {
      changed = null;
      _keysByBook.clear();
      _balance.clear();
      added = backup == null ? -backedUpCount : 0;
      for (final key in backup ?? const <String>[]) {
        adjust(key, -1);
      }
    }
    for (final book in changed == null ? books : [changed]) {
      for (final key in _keysByBook[book] ?? const <String>[]) {
        adjust(key, -1);
      }
      final keys = _keysByBook[book] = _bookKeys(book);
      for (final key in keys) {
        adjust(key, 1);
      }
    }
    return _count = added;
  }
}

int legacyNextStudyReview(List<FlashcardDeck> decks, DateTime now) {
  var review = -1;
  for (final deck in decks) {
    if (review == 0) break;
    if (deck.archived) continue;
    if (!deck.loaded) {
      final ms = deck.deferredDue;
      if (ms != null) {
        final due = ms <= now.millisecondsSinceEpoch ? 0 : (ms + 999) ~/ 1000;
        if (review < 0 || due < review) review = due;
      }
      continue;
    }
    for (final card in deck.cards) {
      if (card.isNew || card.suspended) continue;
      if (card.isDue(now)) {
        review = 0;
        break;
      }
      final due = (card.dueAt!.millisecondsSinceEpoch + 999) ~/ 1000;
      if (review < 0 || due < review) review = due;
    }
  }
  return review;
}
