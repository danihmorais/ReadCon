import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts_web.dart';
import 'package:readcon/main.dart';

@JS('Object.defineProperty')
external void _define(JSObject target, String key, JSObject descriptor);

@JS('Object.getOwnPropertyDescriptor')
external JSObject? _descriptor(JSObject target, String key);

void browserSpeechTests() {
  test('web plugin sends only installed voice to speech synthesis', () async {
    void replace(String key, JSAny value) {
      final old = _descriptor(globalContext, key);
      _define(
        globalContext,
        key,
        {'value': value, 'configurable': true}.jsify() as JSObject,
      );
      addTearDown(() {
        if (old == null) {
          globalContext.delete(key.toJS);
        } else {
          _define(globalContext, key, old);
        }
      });
    }

    JSObject? spoken;
    final voices =
        [
              {
                'name': 'Cloud',
                'lang': 'pt-BR',
                'localService': false,
                'default': true,
              },
              {
                'name': 'Ana',
                'lang': 'pt-BR',
                'localService': true,
                'default': false,
              },
            ].jsify()
            as JSArray;
    final synth = JSObject();
    synth['getVoices'] = (() => voices).toJS;
    synth['speak'] = ((JSObject utterance) {
      spoken = utterance;
    }).toJS;
    replace('speechSynthesis', synth);
    replace('SpeechSynthesisUtterance', globalContext['Object']!);
    final plugin = FlutterTtsPlugin();
    const channel = MethodChannel('flutter_tts');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, plugin.handleMethodCall);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final speech = CardSpeech(() => fail('Local speech unavailable'));
    await speech.play(CardSpeechOptions({'speechRate': 85}), 'Olá');
    expect(spoken?['text']?.dartify(), 'Olá');
    expect(spoken?['rate']?.dartify(), 0.85);
    expect(spoken?['lang']?.dartify(), 'pt-BR');
    expect((spoken!['voice'] as JSObject)['name']?.dartify(), 'Ana');
    await speech.dispose();
    expect((spoken!['voice'] as JSObject)['name']?.dartify(), 'Cloud');
  });
}
