part of 'main.dart';

const fieldTypes = {
  'text': 'Texto',
  'tts': 'Leitura em voz alta (TTS)',
  'image': 'Imagem',
  'audio': 'Áudio',
  'cloze': 'Cloze',
  'blank': 'Lacuna',
  'choice': 'Múltipla escolha',
};

class FieldDraft {
  FieldDraft(this.name, this.kind, this.value);
  String name, kind, value;
  double? x, y;
  String caption = '';
}

class CardNote {
  CardNote(this.fields, this.question, this.answer, this.reverse);
  final List<FieldDraft> fields;
  String question, answer;
  bool reverse;
  factory CardNote.read(Map<String, String>? data) {
    if (data == null) {
      return CardNote(
        [
          FieldDraft('Termo', 'text', ''),
          FieldDraft('Significado', 'text', ''),
          FieldDraft('Exemplo', 'text', ''),
        ],
        '{{Termo}}',
        '{{Significado}}<br>{{Exemplo}}',
        false,
      );
    }
    return CardNote(
      [
        for (final k in data.keys.where((k) => k.startsWith('@type:')))
          FieldDraft(k.substring(6), data[k]!, data[k.substring(6)] ?? '')
            ..x = double.tryParse(data['@x:${k.substring(6)}'] ?? '')
            ..y = double.tryParse(data['@y:${k.substring(6)}'] ?? '')
            ..caption = data['@caption:${k.substring(6)}'] ?? '',
      ],
      data['@front'] ?? '',
      data['@back'] ?? '',
      data['@reverse'] == 'true',
    );
  }
  Map<String, String> encode({bool values = true}) => {
    '@front': question,
    '@back': answer,
    '@reverse': reverse.toString(),
    for (final f in fields) '@type:${f.name}': f.kind,
    if (values)
      for (final f in fields.where((f) => f.x != null)) ...{
        '@x:${f.name}': f.x.toString(),
        '@y:${f.name}': f.y.toString(),
        '@caption:${f.name}': f.caption,
      },
    if (values)
      for (final f in fields) f.name: f.value,
  };
  String expand(String text) =>
      text.replaceAllMapped(RegExp(r'\{\{([^{}]+)\}\}'), (m) {
        final field = fields.where((f) => f.name == m[1]).firstOrNull;
        if (field == null) {
          throw const FormatException('Campo desconhecido no modelo');
        }
        return switch (field.kind) {
          'image' => '<img src="${field.value}">',
          'audio' => '[sound:${field.value}]',
          'cloze' => '{{c1::${field.value}}}',
          'blank' || 'choice' => '[...]',
          _ => field.value,
        };
      });
  List<BookFlashcard> generate(List<FlashcardMedia> media, {String? group}) {
    final names = <String>{};
    for (final f in fields) {
      if (f.name.trim().isEmpty ||
          f.name.contains(RegExp(r'[@{}]')) ||
          !names.add(f.name) ||
          f.value.trim().isEmpty) {
        throw const FormatException(
          'Preencha todos os campos com nomes únicos',
        );
      }
      if (['image', 'audio'].contains(f.kind) &&
          !media.any(
            (m) => m.name == f.value && m.mimeType.startsWith('${f.kind}/'),
          )) {
        throw const FormatException('Escolha a mídia do campo');
      }
    }
    final answers = <String>[];
    for (final f in fields) {
      if (f.interactive) {
        if (reverse) {
          throw const FormatException('Desative o inverso para exercícios');
        }
        if (f.kind == 'choice' &&
            (f.choices.length < 2 ||
                f.choices.any((v) => v.isEmpty) ||
                f.choices.toSet().length != f.choices.length)) {
          throw const FormatException('Separe opções diferentes por |');
        }
        answers.add(f.correct);
      }
      if (f.kind == 'image' && f.x != null && f.caption.trim().isEmpty) {
        throw const FormatException('Escreva a legenda da marcação');
      }
    }
    final front = expand(question),
        back = [expand(answer), ...answers].join('<br>');
    if (front.trim().isEmpty || back.trim().isEmpty) {
      throw const FormatException('Preencha os dois modelos');
    }
    final id = group ?? _newFlashcardId();
    final cloze = fields.any((f) => f.kind == 'cloze');
    if (cloze && (reverse || !front.contains('{{c1::'))) {
      throw const FormatException(
        'Coloque o cloze na frente e desative o inverso',
      );
    }
    final attachments = media
        .where(
          (m) => fields.any(
            (f) => ['image', 'audio'].contains(f.kind) && f.value == m.name,
          ),
        )
        .toList();
    return [
      for (final reversed in [false, if (reverse) true])
        BookFlashcard(
          front: reversed ? back : front,
          back: reversed ? front : back,
          fields: {
            ...encode(),
            '@side': reversed ? 'reverse' : 'normal',
            '@group': id,
          },
          media: [
            for (final m in attachments)
              FlashcardMedia(
                name: m.name,
                data: m.data,
                mimeType: m.mimeType,
                side: front.contains(m.name) && back.contains(m.name)
                    ? 'both'
                    : (reversed ? back : front).contains(m.name)
                    ? 'front'
                    : 'back',
              ),
          ],
          templateId: 'fields-v1',
          type: cloze ? 'cloze' : 'basic',
        ),
    ];
  }
}

Future<void> editNote(
  BuildContext context,
  FlashcardDeck deck,
  Future<void> Function() save,
  BookFlashcard? card,
) async {
  final stored = deck.settings['noteTemplate'];
  final note = CardNote.read(
    card?.fields ?? (stored is Map ? Map<String, String>.from(stored) : null),
  );
  final media = List<FlashcardMedia>.of(card?.media ?? []);
  final group = card?.fields?['@group'];
  final result = await showDialog<List<BookFlashcard>>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, update) {
        List<BookFlashcard> preview = [];
        String? error;
        try {
          preview = note.generate(media, group: group);
        } on FormatException catch (e) {
          error = e.message;
        }
        return AlertDialog(
          title: const Text('Campos e modelo'),
          content: SizedBox(
            width: 540,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final f in note.fields)
                    Card(
                      key: ObjectKey(f),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    initialValue: f.name,
                                    decoration: const InputDecoration(
                                      labelText: 'Campo',
                                    ),
                                    onChanged: (v) => update(() => f.name = v),
                                  ),
                                ),
                                IconButton(
                                  onPressed: note.fields.length < 2
                                      ? null
                                      : () =>
                                            update(() => note.fields.remove(f)),
                                  icon: const Icon(Icons.remove_circle_outline),
                                ),
                              ],
                            ),
                            DropdownButtonFormField<String>(
                              initialValue: f.kind,
                              items: [
                                for (final e in fieldTypes.entries)
                                  DropdownMenuItem(
                                    value: e.key,
                                    child: Text(e.value),
                                  ),
                              ],
                              onChanged: (v) => update(() {
                                f.kind = v!;
                                f.value = '';
                              }),
                            ),
                            if (['image', 'audio'].contains(f.kind))
                              TextButton.icon(
                                icon: const Icon(Icons.attach_file),
                                label: Text(
                                  f.value.isEmpty
                                      ? 'Escolher arquivo'
                                      : f.value,
                                ),
                                onPressed: () async {
                                  final picked = await FilePicker.pickFiles(
                                    type: f.kind == 'image'
                                        ? FileType.image
                                        : FileType.audio,
                                  );
                                  if (picked.isEmpty) return;
                                  final file = picked.first;
                                  final data = await file.readAsBytes();
                                  if (!ctx.mounted) return;
                                  final ext =
                                      file.extension?.toLowerCase() ??
                                      (f.kind == 'audio' ? 'mp3' : 'jpg');
                                  update(() {
                                    f.value = '${_newFlashcardId()}.$ext';
                                    media.add(
                                      FlashcardMedia(
                                        name: f.value,
                                        mimeType: _mediaMimeType(f.value),
                                        data: base64Encode(data),
                                      ),
                                    );
                                  });
                                },
                              )
                            else
                              TextFormField(
                                key: ValueKey(f.kind),
                                initialValue: f.value,
                                maxLines: null,
                                decoration: InputDecoration(
                                  helperText: f.kind == 'tts'
                                      ? 'Lido ao revelar a resposta. Ajuste a voz em Configurar estudo.'
                                      : null,
                                  labelText: f.kind == 'choice'
                                      ? 'Correta | alternativa | alternativa'
                                      : 'Valor',
                                ),
                                onChanged: (v) => update(() => f.value = v),
                              ),
                            if (f.kind == 'image')
                              for (final m in media.where(
                                (m) => m.name == f.value,
                              ))
                                _MarkedImage(m, f, change: () => update(() {})),
                          ],
                        ),
                      ),
                    ),
                  TextButton.icon(
                    icon: const Icon(Icons.add),
                    label: const Text('Campo'),
                    onPressed: () => update(
                      () => note.fields.add(FieldDraft('', 'text', '')),
                    ),
                  ),
                  const Text('Use {{Nome do campo}} em cada modelo.'),
                  TextFormField(
                    initialValue: note.question,
                    maxLines: null,
                    decoration: const InputDecoration(
                      labelText: 'Modelo da frente',
                    ),
                    onChanged: (v) => update(() => note.question = v),
                  ),
                  TextFormField(
                    initialValue: note.answer,
                    maxLines: null,
                    decoration: const InputDecoration(
                      labelText: 'Modelo do verso',
                    ),
                    onChanged: (v) => update(() => note.answer = v),
                  ),
                  CheckboxListTile(
                    title: const Text('Gerar também o inverso'),
                    value: note.reverse,
                    onChanged: card != null
                        ? null
                        : (v) => update(() => note.reverse = v!),
                  ),
                  if (error != null)
                    Text(error)
                  else
                    for (final c in preview)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: CardContent('${c.front}<hr>${c.back}', media),
                        ),
                      ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: error != null
                  ? null
                  : () => Navigator.pop(ctx, preview),
              child: const Text('Salvar'),
            ),
          ],
        );
      },
    ),
  );
  if (result == null) return;
  final old = List.of(deck.cards);
  final settings = Map.of(deck.settings);
  deck.settings['noteTemplate'] = note.encode(values: false);
  for (final c in result) {
    final i = group == null
        ? -1
        : deck.cards.indexWhere(
            (item) =>
                item.fields?['@group'] == group &&
                item.fields?['@side'] == c.fields?['@side'],
          );
    if (i < 0) {
      if (card == null) deck.cards.add(c);
    } else {
      deck.cards[i] = BookFlashcard.fromJson({
        ...deck.cards[i].toJson(),
        'front': c.front,
        'back': c.back,
        'type': c.type,
        'fields': c.fields,
        'media': c.toJson()['media'],
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      });
    }
  }
  try {
    await save();
  } catch (_) {
    deck.cards
      ..clear()
      ..addAll(old);
    deck.settings = settings;
    rethrow;
  }
}
