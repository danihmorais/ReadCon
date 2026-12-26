part of 'main.dart';

Map<String, String> localizedKinds(AppLocalizations s) => {
  'basic': s.kindBasic,
  'language': s.kindLanguage,
  'code': s.kindCode,
  'custom': s.kindCustom,
};
Map<String, String> localizedStyles(AppLocalizations s) => {
  'auto': s.styleAuto,
  'center': s.styleCenter,
  'left': s.styleLeft,
  'code': s.styleCode,
  'large': s.styleLarge,
};

extension DeckLayout on FlashcardDeck {
  String layout(bool back) {
    final choice = settings[back ? 'backStyle' : 'frontStyle'];
    if (choice is String &&
        const {'center', 'left', 'code', 'large'}.contains(choice) &&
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
