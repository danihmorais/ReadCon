import 'dart:convert';
import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';

import 'package:readcon/document_backup.dart';
import 'package:readcon/document_storage.dart';
import 'package:readcon/main.dart'
    show Book, BookPages, AnnotationDigests, InkStroke, AnnotationCounter,
         BookFlashcard, FlashcardDeck, nextStudyReview, ReadingSnapshot,
         AppLocalizations, libraryBookCard, libraryList;
import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/preferences_store_web.dart';
import 'package:sembast_web/sembast_web.dart';

void main() {
  testWidgets('library builds visible cards and routes taps after reordering', (tester) async {
    final books = List.generate(2000, (i) => Book(
      name: 'Book $i', storageId: 'id$i', ext: 'txt',
    ));
    final version = ValueNotifier<int>(0);
    addTearDown(version.dispose);
    var lazy = true, built = 0, size = 200;
    String? opened;
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: ValueListenableBuilder<int>(
        valueListenable: version,
        builder: (context, _, _) {
          Widget card(BuildContext ctx, int i) {
            built++;
            final book = books[i];
            return libraryBookCard(ctx, book, '', toggle: () {}, menu: () {},
                open: () => opened = book.storageId);
          }
          const header = [Text('Library')];
          if (!lazy) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
              children: [
                ...header, const Text('Folder'),
                for (var i = 0; i < size; i++) card(context, i),
              ],
            );
          }
          return libraryList(
            header: header, folderCount: 1, folderBuilder: (_, _) => const Text('Folder'),
            bookCount: size, bookBuilder: card,
          );
        },
      )),
    ));
    await tester.pumpAndSettle();
    for (final n in [200, 2000]) {
      size = n;
      final samples = {false: <int>[], true: <int>[]};
      for (var round = 0; round < 10; round++) {
        for (final mode in round.isEven ? [false, true] : [true, false]) {
          lazy = mode;
          built = 0;
          final clock = Stopwatch()..start();
          version.value++;
          await tester.pump();
          final elapsed = clock.elapsedMicroseconds;
          if (round > 0) samples[mode]!.add(elapsed);
          if (mode) {
            expect(built, inInclusiveRange(1, 40));
          } else {
            expect(built, n);
          }
        }
      }
      for (final entry in samples.entries) {
        final times = entry.value..sort();
        // ignore: avoid_print
        print('RCBENCH shelf books=$n lazy=${entry.key} pump=${times[4] / 1000} ms');
      }
    }
    lazy = true;
    final first = books.removeAt(0);
    books.insert(1, first);
    version.value++;
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Book 1')).dy,
        lessThan(tester.getTopLeft(find.text('Book 0')).dy));
    await tester.tap(find.text('Book 1'));
    expect(opened, 'id1');
    await tester.drag(find.byType(ListView), const Offset(0, -1200));
    await tester.pumpAndSettle();
    expect(find.text('Book 1'), findsNothing);
    expect(find.byType(ListTile), findsWidgets);
  });

  test('measure the snapshot cost avoided by an unchanged sync', () {
    for (final size in [200, 2000]) {
      final books = List.generate(size, (i) => Book(
        name: 'Book $i', storageId: 'id$i', ext: 'pdf', currentPage: i + 1,
      ));
      final times = <int>[];
      for (var i = 0; i < 12; i++) {
        final watch = Stopwatch()..start();
        final snapshot = ReadingSnapshot(books, {});
        final elapsed = watch.elapsedMicroseconds;
        expect(snapshot.positions.length, size);
        if (i >= 3) times.add(elapsed);
      }
      times.sort();
      // ignore: avoid_print
      print('RCBENCH skipped snapshot books=$size cost=${times[4] / 1000} ms');
    }
  });

  test('incomplete indexes preserve reviews, media and settings after reopening', () async {
    final name = 'missing-index-${DateTime.now().microsecondsSinceEpoch}';
    final db = await databaseFactoryWeb.openDatabase(name);
    addTearDown(() async {
      await db.close();
      await databaseFactoryWeb.deleteDatabase(name);
    });
    final store = await PreferencesStore.fromDatabase(db);
    const base = '{"id":"d","settings":{"daily":4},"cards":[{"id":"c","media":["image"]}]}';
    await store.writeBatch({'flashcard_decks': [base], 'readcon_headers': <String>[]});
    await store.writeBatch({
      'readcon_card:0:0': '{"deck":"d","card":{"id":"c","reviewCount":7}}',
    });
    final reopened = await PreferencesStore.fromDatabase(db);
    expect(reopened.deckIndex(), isNull);
    final saved = reopened.getStringList('flashcard_decks')!;
    final deck = jsonDecode(saved.single);
    expect(deck['cards'][0]['reviewCount'], 7);
    expect(deck['cards'][0]['media'], ['image']);
    expect(deck['settings']['daily'], 4);
    await reopened.writeBatch({'readcon_header:0':'{"id":"d","settings":{"daily":9}}'});
    expect(jsonDecode(reopened.getStringList('flashcard_decks')!.single)['settings']['daily'], 9);
    await reopened.writeBatch({'readcon_header:0':'{"id":"other"}'});
    expect(() => reopened.getStringList('flashcard_decks'), throwsStateError);
    await reopened.setStringList('flashcard_decks', saved);
    expect((await PreferencesStore.fromDatabase(db)).getStringList('flashcard_decks'), saved);
  });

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
        if (size == 10000) {
          expect(changes.keys, unorderedEquals([
            'readcon_layers:b10000:200', 'readcon_layer_keys:b10000:200',
          ]));
        }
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

    for (final size in [500, 10000]) {
      await measure(size);
    }

    final now = DateTime.utc(2026);
    final future = now.add(const Duration(days: 1));
    for (final size in [1000, 50000]) {
      final decks = List.generate(50, (i) => FlashcardDeck(name: '$i',
        cards: List.generate(size ~/ 50, (j) => BookFlashcard(
          id: '$i-$j', front: 'a', back: 'b', dueAt: future, createdAt: now,
        ))));
      final times = <int>[];
      for (var i = 0; i < 14; i++) {
        // Each partial save invalidates one deck, leaving the other 49 alone.
        final batch = decks.length;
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
