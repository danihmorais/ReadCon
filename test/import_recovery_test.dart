import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart';
import 'package:readcon/preferences_store.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
  test('suspended and buried Anki relearning cards retain their due date', () {
    final creation = DateTime(2024, 1, 1);
    const seconds = 1705000000;
    for (final queue in [-1, -2, -3]) {
      expect(ankiDueDate(creation, seconds, queue, 3)?.millisecondsSinceEpoch,
          seconds * 1000);
      expect(ankiDueDate(creation, 2, queue, 3), DateTime(2024, 1, 3));
    }
    expect(ankiDueDate(creation, 2, 3, 3), DateTime(2024, 1, 3));
    expect(ankiDueDate(creation, seconds, 2, 2), isNull);
  });

  test('invalid index and review patch do not block healthy decks', () async {
    final db = await databaseFactoryMemory.openDatabase('recovery');
    addTearDown(db.close);
    final prefs = await PreferencesStore.fromDatabase(db);
    final deck = FlashcardDeck(name: 'A', cards: [
      BookFlashcard(front: 'Q', back: 'A'),
    ]);
    await prefs.writeBatch({
      'flashcard_decks': ['{', jsonEncode(deck.toJson())],
      'readcon_headers': ['{', deck.header()],
    });
    await prefs.setString('readcon_card:1:0', '{');
    final invalid = <String>[];
    final decks = FlashcardRepository().load(prefs, invalid);
    expect(decks.single.loaded, isFalse);
    expect(invalid, ['{']);
    expect(decks.single.cards.single.front, 'Q');
    expect(invalid, hasLength(2));
  });

  test('deferred decks retain readable cards and preserve damaged input', () {
    final source = FlashcardDeck(name: 'A', cards: [
      BookFlashcard(front: 'Q', back: 'A'),
    ]);
    final data = source.toJson();
    data['cards'] = [...data['cards'], 42];
    final raw = jsonEncode(data);
    final invalid = <String>[];
    final deck = FlashcardDeck.deferred(jsonDecode(source.header()), () => raw,
        onInvalid: invalid.add);
    expect(deck.loaded, isFalse);
    expect(deck.cards.single.front, 'Q');
    expect(deck.cards.single.back, 'A');
    expect(invalid, [raw]);
  });
}
