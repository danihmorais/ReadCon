import 'dart:js_interop';

import 'package:flutter_tts/interop_types.dart';

List<({String name, String locale, bool primary})> installedVoices() {
  try {
    final voices = synth.getVoices().toDart;
    final seen = <(String, String)>{};
    return [
      for (final voice in voices)
        if (seen.add((voice.name, voice.lang)) &&
            voice.isLocalService &&
            voice.name.isNotEmpty &&
            voice.lang.isNotEmpty)
          (name: voice.name, locale: voice.lang, primary: voice.isDefault),
    ];
  } catch (_) {
    return [];
  }
}

({String name, String locale})? defaultReaderVoice() {
  try {
    final voices = synth.getVoices().toDart;
    final voice =
        voices.where((v) => v.isDefault).firstOrNull ?? voices.firstOrNull;
    return voice == null ? null : (name: voice.name, locale: voice.lang);
  } catch (_) {
    return null;
  }
}
