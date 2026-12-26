part of 'main.dart';

int deckBytes(FlashcardDeck deck) =>
    utf8.encode(jsonEncode(deck.toJson())).length;

// Local rows only. Keep the portable backup and export JSON unchanged.
const _reviewFields = [
  'dueAt', 'intervalDays', 'easeFactor', 'reviewCount', 'lapses',
  'lastReviewedAt', 'fsrsState',
];

Map<String, Object?>? _expandReview(Object? value) {
  if (value is! List) return value as Map<String, Object?>?;
  if (value.length != 6 && value.length != 7) {
    throw FormatException(appMessages.badReviewState);
  }
  return {for (var i = 0; i < value.length; i++) _reviewFields[i]: value[i]};
}

String encodeLocalDeck(FlashcardDeck deck, {bool omitMedia = false}) {
  if (!omitMedia) {
    final row = deck.deferredRow;
    if (row != null) return row;
  }
  final data = deck.toJson();
  for (final card in data['cards']) {
    if (omitMedia) card.remove('media');
    for (final review in card['reviews']) {
      for (final key in ['before', 'after']) {
        final state = review[key];
        if (state is Map && (state.length == 6 || state.length == 7) &&
            _reviewFields.take(state.length).every(state.containsKey)) {
          review[key] = [for (final k in _reviewFields.take(state.length)) state[k]];
        }
      }
    }
  }
  return jsonEncode(data);
}
