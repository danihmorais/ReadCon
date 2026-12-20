import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart';

void main() {
  test('Gemini starts visible and unlinked for existing libraries', () {
    final prefs = AppPreferences.fromJson({});
    expect(prefs.showGemini, isTrue);
    expect(prefs.toJson(), isNot(contains('geminiAccount')));
  });

  test('Visibility and Google subject survive sync and can be cleared', () {
    final prefs = const AppPreferences()
        .copyWith(showGemini: false, geminiAccount: '123')
        .copyWith(pureBlack: true);
    final restored = AppPreferences.fromJson(prefs.toJson());
    expect(restored.showGemini, isFalse);
    expect(restored.geminiAccount, '123');
    expect(restored.copyWith(geminiAccount: '').toJson(),
        isNot(contains('geminiAccount')));
    expect(AppPreferences.fromJson({'geminiAccount': {}}).geminiAccount, '');
  });
}
