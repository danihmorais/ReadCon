part of 'main.dart';

const deckKinds = {
  'basic': 'Padrão',
  'language': 'Idioma',
  'code': 'Código',
  'custom': 'Personalizado',
};
const sideStyles = {
  'auto': 'Usar tipo do baralho',
  'center': 'Centralizado',
  'left': 'À esquerda',
  'code': 'Monoespaçado',
  'large': 'Destaque',
};

extension DeckLayout on FlashcardDeck {
  String layout(bool back) {
    final choice = settings[back ? 'backStyle' : 'frontStyle'];
    if (choice is String &&
        sideStyles.containsKey(choice) &&
        choice != 'auto') {
      return choice;
    }
    return switch (type) {
      'code' => 'code',
      'language' => back ? 'left' : 'large',
      'custom' => 'left',
      _ => 'center',
    };
  }
}
