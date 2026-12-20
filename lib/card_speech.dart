part of 'main.dart';

typedef CardVoice = ({String name, String locale, bool primary});

class CardSpeechOptions {
  CardSpeechOptions(Map<String, Object?> settings)
    : source = settings['speechField']?.toString() ?? 'tts',
      locale = settings['speechLocale']?.toString() ?? '',
      voice = settings['speechVoice']?.toString() ?? '',
      rate = (int.tryParse(settings['speechRate']?.toString() ?? '') ?? 100)
          .clamp(50, 150);
  final String source, locale, voice;
  final int rate;

  CardVoice? choose(List<CardVoice> voices) {
    final matching = voices.where((v) => locale.isEmpty || locale == v.locale);
    if (voice.isNotEmpty) {
      return matching.where((v) => v.name == voice).firstOrNull;
    }
    return matching.where((v) => v.primary).firstOrNull ?? matching.firstOrNull;
  }

  String text(BookFlashcard card) {
    if (source == 'off') return '';
    final values = card.fields;
    String raw;
    if (source == 'front') {
      raw = card.displayFront(reveal: true);
    } else if (source == 'back') {
      raw = card.back.trim().isEmpty && card.isCloze
          ? card.displayFront(reveal: true)
          : card.back;
    } else if (values != null) {
      final fields = CardNote.read(values).fields;
      raw = [
        for (final f in fields)
          if ((source == 'tts'
                  ? f.kind == 'tts'
                  : source == 'field:${f.name}') &&
              !['audio', 'image'].contains(f.kind))
            f.interactive ? f.correct : f.value,
      ].join('. ');
    } else {
      return '';
    }
    return _visibleText(raw);
  }
}

String _visibleText(String raw) {
  if (raw.isEmpty) return '';
  final fragment = html.parseFragment(
    raw.replaceAll(RegExp(r'\[sound:[^\]]+\]', caseSensitive: false), ' '),
  );
  for (final node in fragment.querySelectorAll(
    'script, style, audio, video, template',
  )) {
    node.remove();
  }
  for (final node in fragment.querySelectorAll('br, p, div, li, tr')) {
    node.append(dom.Text(' '));
  }
  return fragment.nodes
      .map((n) => n.text ?? '')
      .join()
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

class CardSpeech {
  CardSpeech(this.unavailable, {this.voices = installedVoices});
  final VoidCallback unavailable;
  final List<CardVoice> Function() voices;
  FlutterTts? _engine;
  int _generation = 0;
  bool _active = false;

  Future<void> stop() async {
    _generation++;
    if (!_active) return;
    _active = false;
    try {
      await _engine?.stop();
    } catch (_) {
      return;
    }
  }

  Future<void> dispose() async {
    final engine = _engine;
    await stop();
    if (engine == null) return;
    final voice = defaultReaderVoice();
    if (voice == null) return;
    try {
      await engine.setLanguage(voice.locale);
      await engine.setVoice({'name': voice.name, 'locale': voice.locale});
    } catch (_) {
      return;
    }
  }

  Future<void> play(CardSpeechOptions options, String text) async {
    final stopping = stop();
    final generation = _generation;
    await stopping;
    if (generation != _generation || text.isEmpty) return;
    try {
      var available = voices();
      if (available.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 350));
        if (generation != _generation) return;
        available = voices();
      }
      final voice = options.choose(available);
      if (voice == null) {
        unavailable();
        return;
      }
      final engine = _engine ??= FlutterTts();
      _active = true;
      engine.setErrorHandler((message) {
        if (generation == _generation &&
            message != 'canceled' &&
            message != 'interrupted') {
          unavailable();
        }
      });
      await engine.setLanguage(voice.locale);
      if (generation != _generation) return;
      await engine.setVoice({'name': voice.name, 'locale': voice.locale});
      if (generation != _generation) return;
      await engine.setSpeechRate(options.rate / 100);
      if (generation != _generation) return;
      final result = await engine.speak(text);
      if (result is int && result != 1 && generation == _generation) {
        unavailable();
      }
    } catch (_) {
      if (generation == _generation) unavailable();
    }
  }
}

Map<String, String> speechSources(FlashcardDeck deck) {
  final template = deck.settings['noteTemplate'];
  final sources = {
    'off': 'Desativada',
    'tts': 'Campos do tipo TTS',
    'front': 'Frente',
    'back': 'Verso',
  };
  for (final data in [
    if (template is Map) template,
    for (final c in deck.cards)
      if (c.fields != null) c.fields!,
  ]) {
    for (final entry in data.entries) {
      final key = entry.key.toString();
      if (key.startsWith('@type:') &&
          !['image', 'audio'].contains(entry.value)) {
        final name = key.substring(6);
        sources['field:$name'] = 'Campo · $name';
      }
    }
  }
  return sources;
}

class _SpeechOptions extends StatefulWidget {
  const _SpeechOptions(this.deck, this.draft);
  final FlashcardDeck deck;
  final Map<String, Object?> draft;
  @override
  State<_SpeechOptions> createState() => _SpeechOptionsState();
}

class _SpeechOptionsState extends State<_SpeechOptions> {
  late final sources = speechSources(widget.deck);
  List<CardVoice> voices = installedVoices();
  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final config = CardSpeechOptions(draft);
    final languages = voices.map((v) => v.locale).toSet().toList()..sort();
    final names = voices
        .where((v) => v.locale == config.locale)
        .map((v) => v.name)
        .toSet();
    return ExpansionTile(
      leading: const Icon(Icons.record_voice_over),
      title: const Text('Leitura ao revelar'),
      subtitle: Text(sources[config.source] ?? 'Campo indisponível'),
      children: [
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: config.source,
          decoration: const InputDecoration(labelText: 'O que ler'),
          items: [
            for (final entry in sources.entries)
              DropdownMenuItem(
                value: entry.key,
                child: Text(entry.value, overflow: TextOverflow.ellipsis),
              ),
            if (!sources.containsKey(config.source))
              DropdownMenuItem(
                value: config.source,
                child: const Text('Campo indisponível'),
              ),
          ],
          onChanged: (v) => setState(() => draft['speechField'] = v),
        ),
        if (config.source != 'off') ...[
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: config.locale,
            decoration: const InputDecoration(labelText: 'Idioma'),
            items: [
              const DropdownMenuItem(
                value: '',
                child: Text('Automático (voz local)'),
              ),
              for (final locale in languages)
                DropdownMenuItem(value: locale, child: Text(locale)),
              if (config.locale.isNotEmpty &&
                  !languages.contains(config.locale))
                DropdownMenuItem(
                  value: config.locale,
                  child: Text('${config.locale} indisponível'),
                ),
            ],
            onChanged: (v) => setState(() {
              draft['speechLocale'] = v;
              draft.remove('speechVoice');
            }),
          ),
          if (config.locale.isNotEmpty)
            DropdownButtonFormField<String>(
              key: ValueKey(config.locale),
              isExpanded: true,
              initialValue: config.voice,
              decoration: const InputDecoration(labelText: 'Voz local'),
              items: [
                const DropdownMenuItem(value: '', child: Text('Automática')),
                for (final name in names)
                  DropdownMenuItem(
                    value: name,
                    child: Text(name, overflow: TextOverflow.ellipsis),
                  ),
                if (config.voice.isNotEmpty && !names.contains(config.voice))
                  DropdownMenuItem(
                    value: config.voice,
                    child: Text(
                      '${config.voice} indisponível',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (v) => setState(() => draft['speechVoice'] = v),
            ),
          Text('Velocidade · ${config.rate}%'),
          Slider(
            min: 50,
            max: 150,
            divisions: 20,
            value: config.rate.toDouble(),
            onChanged: (v) => setState(() => draft['speechRate'] = v.round()),
          ),
          if (config.choose(voices) == null)
            const Text(
              'Voz local indisponível. Instale uma voz no dispositivo ou escolha outro idioma.',
            ),
          TextButton.icon(
            onPressed: () => setState(() => voices = installedVoices()),
            icon: const Icon(Icons.refresh),
            label: const Text('Atualizar vozes'),
          ),
        ],
      ],
    );
  }
}
