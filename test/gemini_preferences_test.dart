import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart';

void main() {
  test('Gemini stays hidden for existing libraries', () {
    final prefs = AppPreferences.fromJson({});
    expect(prefs.showGemini, isTrue);
    expect(prefs.geminiVisible, isFalse);
    expect(prefs.toJson(), isNot(contains('geminiAccount')));
  });

  test('Synced preferences cannot reopen Gemini while it is unavailable', () {
    final prefs = AppPreferences.fromJson({
      'showGemini': true,
      'geminiAccount': '123',
    });
    expect(prefs.geminiVisible, isFalse);
    expect(prefs.toJson()['showGemini'], isTrue);
    expect(prefs.toJson()['geminiAccount'], '123');
  });

  test('Visibility and Google subject survive sync and can be cleared', () {
    final prefs = const AppPreferences()
        .copyWith(showGemini: false, geminiAccount: '123')
        .copyWith(pureBlack: true);
    final restored = AppPreferences.fromJson(prefs.toJson());
    expect(restored.showGemini, isFalse);
    expect(restored.geminiAccount, '123');
    expect(
      restored.copyWith(geminiAccount: '').toJson(),
      isNot(contains('geminiAccount')),
    );
    expect(AppPreferences.fromJson({'geminiAccount': {}}).geminiAccount, '');
  });
}
