part of 'main.dart';

class FlashcardRepository {
  final decks = <FlashcardDeck>[];
  final unreadable = <String>[];

  bool indexed = false;

  List<FlashcardDeck> load(PreferencesStore prefs, List<String> invalid) {
    final rows = prefs.deckIndex(onInvalid: invalid.add);
    indexed = rows != null;
    if (rows != null) {
      StudySchema.migrate({'schemaVersion': prefs.getInt('schemaVersion') ?? 1});
      final result = <FlashcardDeck>[];
      for (final row in rows) {
        try {
          final header = jsonDecode(row.$1) as Map<String, dynamic>;
          if (header['id'] is! String ||
              ['length', 'at', 'fresh', 'last', 'due'].any((k) => header[k] is! int) ||
              ['next', 'nextDue'].any((k) => header[k] != null && header[k] is! int) ||
              ['ratings', 'favoriteRatings', 'futureDue'].any((k) =>
                  (k == 'ratings' || header[k] != null) &&
                  (header[k] is! List || !(header[k] as List).every((v) => v is int) ||
                      (k != 'futureDue' && header[k].length > 6)))) {
            throw FormatException(appMessages.invalidDeckRecord);
          }
          result.add(FlashcardDeck.deferred(header, row.$2, onInvalid: invalid.add));
        } catch (_) {
          // A broken index alone should not hide a readable deck.
          final raw = row.$2();
          try {
            result.add(FlashcardDeck.fromJson(jsonDecode(raw)));
          } catch (_) {
            invalid.add(raw);
          }
        }
      }
      if (result.isEmpty) result.add(FlashcardDeck(name: 'Default'));
      return result;
    }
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
    Future<void> Function() persist, {
    Future<void> Function(FlashcardDeck)? persistDeck,
  }) async {
    final created = !decks.any((d) => d.inbox);
    final fallback = created
        ? FlashcardDeck(name: 'Inbox', id: 'readcon-inbox')
        : decks.firstWhere((d) => d.inbox);
    final deck = decks.firstWhere(
      (candidate) =>
          candidate.id == deckId && !candidate.folder && !candidate.archived,
      orElse: () => fallback,
    );
    if (created && deck == fallback) decks.insert(0, deck);
    deck.cards.add(card);
    try {
      await (persistDeck?.call(deck) ?? persist());
    } catch (_) {
      deck.cards.remove(card);
      if (created && deck == fallback) decks.remove(deck);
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
          throw FormatException(appMessages.invalidDeckRecord);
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
