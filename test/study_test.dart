import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:readcon/preferences_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart';

void main() {
  test('compact local review states round-trip without changing export', () {
    final card = BookFlashcard(front: 'a', back: 'b');
    final deck = FlashcardDeck(name: 'Test', cards: [card]);
    for (final rating in FlashcardRating.values) {
      card.scheduleReview(rating, DateTime.now());
    }
    final portable = jsonEncode(deck.toJson());
    final local = encodeLocalDeck(deck);
    expect(local.length, lessThan(portable.length));
    expect(FlashcardDeck.fromJson(jsonDecode(local)).toJson(), jsonDecode(portable));
    expect(jsonEncode(deck.toJson()), portable);
  });

  test('v1 and unversioned backups migrate once without changing payloads', () {
    for (final version in [null, 1]) {
      final source = {
        'schema': 2,
        'schemaVersion': ?version,
        'books': [
          {'storageId': 'book'},
        ],
        'flashcardDecks': [
          {
            'name': 'Português',
            'cards': [
              {'front': 'a', 'back': 'b'},
            ],
          },
        ],
        'preferences': {'theme': 'dark'},
      };
      final migrated = StudySchema.migrate(source);
      expect(migrated, {
        ...source,
        'schemaVersion': 2,
        'unreadableDeckEntries': [],
      });
      expect(StudySchema.migrate(migrated), migrated);
      expect(
        FlashcardDeck.fromJson(migrated['flashcardDecks'].single)
            .cards
            .single
            .back,
        'b',
      );
    }
  });

  test('unsupported versions fail before restoring', () {
    for (final value in [0, 3, '2', null]) {
      expect(
        () => StudySchema.migrate({'schemaVersion': value}),
        throwsFormatException,
      );
    }
  });
  test('legacy cards preserve their defaults and accept typed fields', () {
    final card = BookFlashcard.fromJson({'front': 'A', 'back': 'B'});
    expect([
      card.fields,
      card.templateId,
      card.fsrsState,
      card.updatedAt,
    ], everyElement(isNull));
    card.fields = {'example': 'C'};
    card.templateId = 'example';
    card.fsrsState = {'stability': 2.5};
    card.updatedAt = DateTime(2026);
    expect(BookFlashcard.fromJson(card.toJson()).toJson(), card.toJson());
  });
  test('legacy decks start at root and settings survive a round trip', () {
    final deck = FlashcardDeck.fromJson({'name': 'A'});
    expect(deck.parentId, isNull);
    expect(deck.settings, isEmpty);
    expect(deck.type, 'basic');
    deck.parentId = 'folder';
    deck.settings['limit'] = 7;
    deck.type = 'language';
    expect(FlashcardDeck.fromJson(deck.toJson()).toJson(), deck.toJson());
  });
  test(
    'repository preserves unreadable entries and rolls back failed inserts',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await PreferencesStore.getInstance();
      await prefs.setStringList('flashcard_decks', ['bad', '{"name":"A"}']);
      final repo = FlashcardRepository();
      repo.decks.addAll(repo.load(prefs, repo.unreadable));
      expect(repo.decks.single.name, 'A');
      final card = BookFlashcard(front: 'a', back: 'b');
      await expectLater(
        repo.add('missing', card, () async => throw StateError('fail')),
        throwsStateError,
      );
      expect(repo.decks.single.cards, isEmpty);
      await repo.add(repo.decks.single.id, card, () => repo.save(prefs));
      expect(prefs.getInt('schemaVersion'), 2);
      expect(prefs.getStringList('flashcard_decks')!.last, 'bad');
      expect(repo.load(prefs, []).single.cards.single.id, card.id);
    },
  );
  test(
    'reviews retain timing and independent snapshots beyond 200 answers',
    () {
      final card = BookFlashcard(front: 'x', back: 'y');
      final now = DateTime(2026);
      for (var i = 0; i < 201; i++) {
        card.scheduleReview(
          FlashcardRating.again,
          now.add(Duration(minutes: i)),
          duration: const Duration(milliseconds: 710),
        );
      }
      final history = BookFlashcard.fromJson(card.toJson()).reviews;
      expect(history.length, 201);
      expect(history.first.cardId, card.id);
      expect(history.first.durationMs, 710);
      expect(history.first.before!['reviewCount'], 0);
      expect(history.first.after!['reviewCount'], 1);
      expect(history.first.after, history[1].before);
      expect(history.last.after!['reviewCount'], 201);
      expect(
        ReviewLog.fromJson({'rating': 'hard', 'reviewedAt': 0}).durationMs,
        isNull,
      );
    },
  );
}
