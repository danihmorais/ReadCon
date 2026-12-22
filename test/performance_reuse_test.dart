import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idb_shim/idb_shim.dart';
import 'package:readcon/document_backup.dart';
import 'package:readcon/document_storage.dart';
import 'package:readcon/main.dart';
import 'package:material_ui/material_ui.dart';

import 'card_library_test.dart' show host;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  DocumentStorage.useFactoryForTesting(newIdbFactoryMemory());

  testWidgets('deck search uses the last input and cancels pending work', (
    t,
  ) async {
    final deck = FlashcardDeck(
      name: 'Deck',
      cards: [
        BookFlashcard(front: 'Alice', back: 'One'),
        BookFlashcard(front: 'Bob', back: 'Two'),
      ],
    );
    await t.pumpWidget(
      host(FlashcardDeckPage(deck: deck, onSave: () async {})),
    );
    await t.pumpAndSettle();
    final field = find.byType(TextField).first;
    await t.enterText(field, 'Alice');
    await t.pump(const Duration(milliseconds: 75));
    await t.enterText(field, 'Bob');
    await t.pump(const Duration(milliseconds: 75));
    expect(find.text('Alice'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 60));
    expect(find.text('Alice'), findsNothing);
    await t.enterText(field, '');
    await t.pump();
    expect(find.text('Alice'), findsOneWidget);
    await t.enterText(field, 'Alice');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(milliseconds: 150));
    expect(t.takeException(), isNull);
  });

  test(
    'highlight range preserves overlapping styles and detects in-place edits',
    () {
      final marks = [
        for (var i = 0; i < 1000; i++)
          BookHighlight(start: i * 3, end: i * 3 + 2, quote: 'ab'),
        BookHighlight(start: 1, end: 2800, quote: 'long'),
      ];
      final index = ReaderHighlightIndex();
      expect(index.update(marks), isTrue);
      expect(index.update(marks), isFalse);
      for (var start = 0; start < 3000; start += 45) {
        final expected =
            marks.where((m) => m.start < start + 45 && m.end > start).toList()
              ..sort((a, b) => a.start.compareTo(b.start));
        expect(index.range(start, start + 45), expected);
      }
      marks.first.style = 'textStrike';
      expect(index.update(marks), isTrue);
      marks.first.color = 42;
      expect(index.update(marks), isTrue);
      marks[0] = BookHighlight(start: 5000, end: 5010, quote: 'new');
      expect(index.update(marks), isTrue);
      expect(index.range(0, 1), isEmpty);
    },
  );

  test('continuous pages preserve original callout stacking', () {
    final items = [
      for (final page in [5, 0, 3, 4, 1, 2])
        BookMarkup(page: page, kind: 'pin', points: []),
    ];
    final index = ReaderGraphicsIndex(items);
    expect(index.page(0), [items[1]]);
    expect(index.window(3), [items[0], items[2], items[3], items[5]]);
    expect(index.window(0), [items[1], items[4], items[5]]);
  });

  test(
    'deck results reuse sorting and refresh HTML, cloze, tags and due order',
    () {
      final now = DateTime.utc(2026);
      final a = BookFlashcard(
        front: '<b>Beta</b>',
        back: '{{c1::Resposta}}',
        tags: ['Azul'],
      );
      final b = BookFlashcard(
        front: 'Alpha',
        back: '',
        dueAt: now.add(const Duration(seconds: 1)),
      );
      final cards = [a, b];
      final cache = DeckListCache();
      final ordered = cache.visible(cards, '', 2, now);
      expect(ordered, [b, a]);
      expect(cache.visible(cards, '', 2, now), same(ordered));
      for (final query in [' beta ', 'RESPOSTA', 'azul']) {
        expect(cache.visible(cards, query, 2, now), [a]);
      }
      a.tags[0] = 'verde';
      expect(cache.visible(cards, 'azul', 2, now), isEmpty);
      a.front = 'A';
      a.back = 'new';
      expect(cache.visible(cards, 'resposta', 2, now), isEmpty);
      expect(cache.visible(cards, '', 2, now), [a, b]);
      expect(cache.visible(cards, '', 1, now), [a, b]);
      expect(cache.visible(cards, '', 1, now.add(const Duration(seconds: 2))), [
        b,
        a,
      ]);
      cards[0] = BookFlashcard(front: 'Other', back: '');
      expect(cache.visible(cards, '', 2, now), [b, cards.first]);
    },
  );

  for (final audio in [true, false]) {
    test(
      'cached backup, missing remote and same-size overwrite (audio=$audio)',
      () async {
        final id = DocumentStorage.createId();
        final bytes = Uint8List.fromList([1, 2, 3, 4]);
        await DocumentStorage.writeBytes(id, bytes);
        final remote = <String, Uint8List>{};
        var uploads = 0;
        Future<void> save(
          String hash,
          Future<Uint8List> Function() read,
        ) async {
          if (remote.containsKey(hash)) return;
          uploads++;
          final body = await read();
          expect(sha256.convert(body).toString(), hash);
          remote[hash] = body;
        }

        Future<Object> backup() => backupStoredFile(id, save, audio: audio);
        final first = await backup();
        expect(await backup(), first);
        expect(uploads, 1);
        remote.clear();
        expect(await backup(), first);
        expect(uploads, 2);
        bytes[0] = 7;
        await DocumentStorage.writeBytes(id, bytes);
        expect(await backup(), isNot(equals(first)));
        expect(uploads, 3);
        expect(await backupDocument(id, null), base64Encode(bytes));
        await DocumentStorage.delete(id);
        await expectLater(backup(), throwsStateError);
      },
    );
  }

  test('concurrent replacement cannot publish stale metadata', () async {
    final id = DocumentStorage.createId();
    await DocumentStorage.writeBytes(id, Uint8List.fromList([1]));
    await expectLater(
      backupStoredFile(id, (hash, read) async {
        await DocumentStorage.writeBytes(id, Uint8List.fromList([2]));
      }),
      throwsStateError,
    );
    expect(await DocumentStorage.readAll(id), [2]);
  });

  test('inline audio digest follows data changes', () {
    final note = BookAudioNote(
      id: 'a',
      page: 0,
      data: base64Encode([1]),
      durationMs: 1,
    );
    final first = note.inlineAudioHash();
    note.data = base64Encode([2]);
    expect(note.inlineAudioHash(), isNot(first));
    expect(note.inlineAudioHash(), sha256.convert([2]).toString());
  });
}
