import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart';

void main() {
  test('v1 and unversioned backups migrate once without changing payloads', () {
    for (final version in [null, 1]) {
      final source = {
        'schema': 2,
        if (version != null) 'schemaVersion': version,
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
}
