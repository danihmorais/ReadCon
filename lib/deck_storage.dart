part of 'main.dart';

int deckBytes(FlashcardDeck deck) =>
    utf8.encode(jsonEncode(deck.toJson())).length;
