import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readcon/main.dart';

import 'card_voice_stub.dart'
    if (dart.library.js_interop) 'card_voice_browser.dart';

const voices = [
  (name: 'Ana', locale: 'pt-BR', primary: true),
  (name: 'Eve', locale: 'en-US', primary: false),
  (name: 'Alex', locale: 'en-US', primary: false),
];

Widget host(Widget child) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('pt'),
  home: child,
);

void main() {
  browserSpeechTests();
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('flutter_tts');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];
  setUp(() {
    calls.clear();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return 1;
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test(
    'TTS and named fields survive backup without reading markup or media',
    () {
      final note = CardNote(
        [
          FieldDraft('Termo', 'text', '<b>Oi</b>'),
          FieldDraft(
            'Som',
            'tts',
            '<p>Boa<br>tarde &amp; olá</p><script>bad</script>[sound:foo.mp3]',
          ),
        ],
        '{{Termo}}',
        '{{Som}}',
        true,
      );
      final deck = FlashcardDeck(
        name: 'D',
        cards: note.generate([]),
        settings: {
          'speechLocale': 'en-US',
          'speechVoice': 'Alex',
          'speechRate': 85,
        },
      );
      final copy = FlashcardDeck.fromJson(
        jsonDecode(jsonEncode(deck.toJson())),
      );
      final options = CardSpeechOptions(copy.settings);
      expect(options.choose(voices), voices.last);
      expect(options.rate, 85);
      expect(speechSources(copy).keys, contains('field:Som'));
      for (final c in copy.cards) {
        expect(options.text(c), 'Boa tarde & olá');
        expect(CardSpeechOptions({'speechField': 'field:Termo'}).text(c), 'Oi');
        expect(CardSpeechOptions({'speechField': 'off'}).text(c), '');
      }
    },
  );
  test(
    'old decks stay silent and choose a local voice only for readable fields',
    () {
      final card = BookFlashcard(
        front: '{{c1::sol}}',
        back: '',
        type: 'cloze',
        fields: {
          '@type:X': 'choice',
          'X': 'yes|no',
          '@type:Y': 'audio',
          'Y': 'foo.wav',
        },
      );
      expect(CardSpeechOptions({}).text(card), '');
      expect(
        CardSpeechOptions({}).choose(voices.reversed.toList()),
        voices.first,
      );
      expect(
        CardSpeechOptions({'speechVoice': 'missing'}).choose(voices),
        isNull,
      );
      expect(
        CardSpeechOptions({'speechLocale': 'de-DE'}).choose(voices),
        isNull,
      );
      expect(CardSpeechOptions({'speechField': 'back'}).text(card), 'sol');
      expect(CardSpeechOptions({'speechField': 'field:X'}).text(card), 'yes');
      expect(CardSpeechOptions({'speechField': 'field:Y'}).text(card), '');
      expect(CardSpeechOptions({'speechRate': 999}).rate, 150);
    },
  );
  test('cancel during voice setup prevents stale playback', () async {
    final started = Completer<void>();
    final finish = Completer<void>();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'setLanguage') {
        started.complete();
        await finish.future;
      }
      return 1;
    });
    final speech = CardSpeech(
      () => fail('speech canceled'),
      voices: () => voices,
    );
    final play = speech.play(CardSpeechOptions({}), 'cancel');
    await started.future;
    await speech.stop();
    finish.complete();
    await play;
    expect(calls.map((c) => c.method), ['setLanguage', 'stop']);
  });
  testWidgets(
    'each reveal uses the current deck, stops on pause and on grade',
    (tester) async {
      final a = FlashcardDeck(
        name: 'A',
        cards: [BookFlashcard(front: 'Q', back: 'A')],
        settings: {'speechField': 'back'},
      );
      final b = FlashcardDeck(
        name: 'B',
        cards: [BookFlashcard(front: '<b>hello</b>', back: 'B')],
        settings: {
          'speechField': 'front',
          'speechLocale': 'en-US',
          'speechVoice': 'Alex',
          'speechRate': 80,
        },
      );
      final run = StudyRun([
        for (final deck in [a, b]) StudyTarget(deck, deck.cards.single.id),
      ]);
      await tester.pumpWidget(
        host(
          StudyPage(
            deck: a,
            onSave: () async {},
            run: run,
            voices: () => voices,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(calls, isEmpty);
      await tester.tap(find.text('Mostrar resposta'));
      await tester.pumpAndSettle();
      expect(calls.last.method, 'speak');
      expect(calls.last.arguments, 'A');
      await tester.tap(find.byIcon(Icons.pause));
      await tester.pumpAndSettle();
      expect(calls.last.method, 'stop');
      await tester.tap(find.text('Retomar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ouvir novamente'));
      await tester.pumpAndSettle();
      expect(calls.last.arguments, 'A');
      await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
      await tester.pumpAndSettle();
      expect(calls.last.method, 'stop');
      calls.clear();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(calls.map((c) => c.method), [
        'setLanguage',
        'setVoice',
        'setSpeechRate',
        'speak',
      ]);
      expect(calls.map((c) => c.arguments), [
        'en-US',
        {'name': 'Alex', 'locale': 'en-US'},
        0.8,
        'hello',
      ]);
      await tester.pumpWidget(const SizedBox());
      expect(calls.last.method, 'stop');
    },
  );
  testWidgets('no installed voice leaves the answer and grading available', (
    tester,
  ) async {
    final deck = FlashcardDeck(
      name: 'D',
      cards: [BookFlashcard(front: 'q', back: 'b')],
      settings: {'speechField': 'front'},
    );
    await tester.pumpWidget(
      host(StudyPage(deck: deck, onSave: () async {}, voices: () => [])),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mostrar resposta'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.textContaining('Não foi possível falar'), findsOneWidget);
    expect(calls, isEmpty);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
    await tester.pumpAndSettle();
    expect(deck.cards.single.reviewCount, 1);
  });
  testWidgets(
    'deck settings save the selected field without changing the original draft',
    (tester) async {
      final deck = FlashcardDeck(
        name: 'A',
        cards: [
          BookFlashcard(
            front: 'A',
            back: 'B',
            fields: {'@type:Termo': 'text', 'Termo': 'yes'},
          ),
        ],
      );
      Map<String, Object?>? result;
      await tester.pumpWidget(
        host(
          Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await studySettings(context, deck);
                },
                child: const Text('Opções'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Opções'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Leitura ao revelar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Campos do tipo TTS').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Campo · Termo').last);
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(lookupAppLocalizations(const Locale('pt')).saveButton),
      );
      await tester.pumpAndSettle();
      expect(result?['speechField'], 'field:Termo');
      expect(deck.settings, isEmpty);
    },
  );
}
