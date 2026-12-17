part of 'main.dart';

class FlashcardRepository {
  final decks = <FlashcardDeck>[];
  final unreadable = <String>[];

  List<FlashcardDeck> load(PreferencesStore prefs, List<String> invalid) {
    final study = StudySchema.migrate({
      'schemaVersion': prefs.getInt('schemaVersion') ?? 1,
      'flashcardDecks': prefs.getStringList('flashcard_decks'),
    });

    return decode(study['flashcardDecks'] as List?, unreadableEntries: invalid);
  }

  List<Map<String, dynamic>> exportDecks() =>
      decks.map((deck) => deck.toJson()).toList();

  Future<void> save(PreferencesStore prefs) async {
    await prefs.setStringList('flashcard_decks', [
      ...decks.map((deck) => jsonEncode(deck.toJson())),
      ...unreadable,
    ]);
    await prefs.setInt('schemaVersion', StudySchema.version);
  }

  Future<void> add(
    String deckId,
    BookFlashcard card,
    Future<void> Function() persist,
  ) async {
    final deck = decks.firstWhere(
      (candidate) => candidate.id == deckId,
      orElse: () => decks.first,
    );
    deck.cards.add(card);
    try {
      await persist();
    } catch (_) {
      deck.cards.remove(card);
      rethrow;
    }
  }

  List<FlashcardDeck> decode(
    List<dynamic>? values, {
    List<String>? unreadableEntries,
  }) {
    final decks = <FlashcardDeck>[];
    for (final value in values ?? const []) {
      try {
        final decoded = value is String ? jsonDecode(value) : value;
        if (decoded is! Map) {
          throw const FormatException('Invalid flashcard deck record.');
        }
        decks.add(FlashcardDeck.fromJson(Map<String, dynamic>.from(decoded)));
      } catch (error) {
        unreadableEntries?.add(value is String ? value : jsonEncode(value));
        debugPrint('Skipping an invalid flashcard deck: $error');
      }
    }
    if (decks.isEmpty) decks.add(FlashcardDeck(name: 'Default'));
    return decks;
  }
}
