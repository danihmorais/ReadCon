part of 'main.dart';

class FieldDraft {
  FieldDraft(this.name, this.kind, this.value);
  String name, kind, value;
  double? x, y;
  String caption = '';
  bool optional = false;

  void restoreMarker(String? rawX, String? rawY) {
    final dx = double.tryParse(rawX ?? '');
    final dy = double.tryParse(rawY ?? '');
    if (dx != null && dy != null && dx >= 0 && dx <= 1 && dy >= 0 && dy <= 1) {
      x = dx;
      y = dy;
    }
  }
}

class CardNote {
  CardNote(this.fields, this.question, this.answer, this.reverse);
  final List<FieldDraft> fields;
  String question, answer;
  bool reverse;
  factory CardNote.read(Map<String, String>? data, [AppLocalizations? language]) {
    if (data == null) {
      final strings = language ?? appMessages;
      return CardNote(
        [
          FieldDraft(strings.termName, 'text', ''),
          FieldDraft(strings.meaningName, 'text', ''),
          FieldDraft(strings.exampleName, 'text', '')..optional = true,
        ],
        '{{${strings.termName}}}',
        '{{${strings.meaningName}}}<br>{{${strings.exampleName}}}',
        false,
      );
    }
    return CardNote(
      [
        for (final k in data.keys.where((k) => k.startsWith('@type:')))
          FieldDraft(k.substring(6), data[k]!, data[k.substring(6)] ?? '')
            ..optional =
                data['@optional:${k.substring(6)}'] == 'true' ||
                (k == '@type:Exemplo' &&
                    data[k] == 'text' &&
                    data['@back'] == '{{Significado}}<br>{{Exemplo}}' &&
                    !data.containsKey('@optional:Exemplo'))
            ..restoreMarker(data['@x:${k.substring(6)}'], data['@y:${k.substring(6)}'])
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
    for (final f in fields.where((f) => f.kind == 'text'))
      '@optional:${f.name}': f.optional.toString(),
    if (values)
      for (final f in fields.where((f) => f.x != null)) ...{
        '@x:${f.name}': f.x.toString(),
        '@y:${f.name}': f.y.toString(),
        '@caption:${f.name}': f.caption,
      },
    if (values)
      for (final f in fields) f.name: f.value,
  };
  int _clozeNumber(FieldDraft field) =>
      fields.where((f) => f.kind == 'cloze').toList().indexOf(field) + 1;

  String expand(String text, [AppLocalizations? language]) =>
      text.replaceAllMapped(RegExp(r'\{\{([^{}]+)\}\}'), (m) {
        final field = fields.where((f) => f.name == m[1]).firstOrNull;
        if (field == null) {
          throw FormatException((language ?? appMessages).unknownField);
        }
        return switch (field.kind) {
          'image' => '<img src="${field.value}">',
          'audio' => '[sound:${field.value}]',
          'cloze' => '{{c${_clozeNumber(field)}::${field.value}}}',
          'blank' || 'choice' => '[...]',
          _ => field.value,
        };
      });
  List<BookFlashcard> generate(List<FlashcardMedia> media, {String? group, AppLocalizations? language}) {
    final strings = language ?? appMessages;
    final names = <String>{};
    for (final f in fields) {
      if (f.name.trim().isEmpty ||
          f.name.contains(RegExp(r'[@{}]')) ||
          !names.add(f.name) ||
          (f.value.trim().isEmpty &&
              !(f.optional &&
                  f.kind == 'text' &&
                  !question.contains('{{${f.name}}}')))) {
        throw FormatException(
          strings.missingField,
        );
      }
      if (['image', 'audio'].contains(f.kind) &&
          !media.any(
            (m) => m.name == f.value && m.mimeType.startsWith('${f.kind}/'),
          )) {
        throw FormatException(strings.missingMedia);
      }
    }
    final answers = <String>[];
    for (final f in fields) {
      if (f.interactive) {
        if (reverse) {
          throw FormatException(strings.exerciseReverse);
        }
        if (f.kind == 'choice' &&
            (f.choices.length < 2 ||
                f.choices.any((v) => v.isEmpty) ||
                f.choices.map((v) => v.toLowerCase()).toSet().length != f.choices.length)) {
          throw FormatException(strings.differentOptions);
        }
        answers.add(f.correct);
      }
      if (f.kind == 'image' && f.x != null && f.caption.trim().isEmpty) {
        throw FormatException(strings.markCaption);
      }
    }
    final front = expand(question, strings),
        back = [expand(answer, strings), ...answers]
            .join('<br>')
            .replaceAll(
              RegExp(
                r'^(?:\s*<br\s*/?>)+|(?:<br\s*/?>\s*)+$',
                caseSensitive: false,
              ),
              '',
            );
    if (front.trim().isEmpty || back.trim().isEmpty) {
      throw FormatException(strings.fillTemplates);
    }
    final id = group ?? _newFlashcardId();
    final cloze = fields.any((f) => f.kind == 'cloze');
    if (cloze && (reverse || _ankiClozeOrdinals(front).isEmpty)) {
      throw FormatException(
        strings.clozeFront,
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
        for (final ordinal in (cloze ? _ankiClozeOrdinals(front) : [0]))
          BookFlashcard(
            front: cloze ? _selectCloze(front, ordinal + 1, false) : reversed ? back : front,
            back: reversed ? front : back,
            fields: {
              ...encode(),
              '@side': reversed ? 'reverse' : ordinal == 0 ? 'normal' : 'cloze$ordinal',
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
  final s = _appStrings(context);
  final note = CardNote.read(
    card?.fields ?? (stored is Map ? Map<String, String>.from(stored) : null),
    s,
  );
  var model = false, submitted = false;
  final fieldTypes = {
    'text': s.fieldText,
    'tts': s.fieldTts,
    'image': s.fieldImage,
    'audio': s.fieldAudio,
    'cloze': 'Cloze',
    'blank': s.fieldBlank,
    'choice': s.fieldChoice,
  };
  final front = TextEditingController(text: note.question),
      back = TextEditingController(text: note.answer);
  final names = {for (final f in note.fields) f: f.name};
  bool validName(FieldDraft f) =>
      f.name.trim().isNotEmpty &&
      !f.name.contains(RegExp(r'[@{}]')) &&
      note.fields.where((e) => e.name == f.name).length == 1;
  Future<bool> discard(BuildContext ctx, FieldDraft f) async =>
      f.value.isEmpty ||
      await showDialog<bool>(
            barrierDismissible: false,
            context: ctx,
            builder: (d) => AlertDialog(
              title: Text(s.changeField),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(d),
                  child: Text(s.cancel),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(d, true),
                  child: Text(s.confirmAction),
                ),
              ],
            ),
          ) ==
          true;
  final media = List<FlashcardMedia>.of(card?.media ?? []);
  final originalNote = jsonEncode(note.encode());
  final originalMedia = jsonEncode(
    media.map((item) => item.toJson()).toList(),
  );
  Future<void> cancel(BuildContext dialogContext) async {
    final changed =
        jsonEncode(note.encode()) != originalNote ||
        jsonEncode(media.map((item) => item.toJson()).toList()) !=
            originalMedia;
    if (changed && !await _confirmEditorDiscard(dialogContext)) return;
    if (dialogContext.mounted) Navigator.pop(dialogContext);
  }
  final group = card?.fields?['@group'];
  final result = await _editorDialog<List<BookFlashcard>>(
    context: context,
    onBack: cancel,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, update) {
        List<BookFlashcard> preview = [];
        String? error;
        try {
          preview = note.generate(media, group: group, language: s);
        } on FormatException catch (e) {
          error = e.message;
        }
        return AlertDialog(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.fieldCard),
              TextButton.icon(
                icon: Icon(model ? Icons.edit_note : Icons.tune),
                label: Text(model ? s.fillCard : s.editModel),
                onPressed: () => update(() => model = !model),
              ),
            ],
          ),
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
                            if (model) ...[
                              Row(
                                children: [
                                  Expanded(
                                    child: TextFormField(
                                      initialValue: f.name,
                                      decoration: InputDecoration(
                                        labelText: s.fieldTitle,
                                        errorText: submitted && !validName(f)
                                            ? s.fieldNameError
                                            : null,
                                      ),
                                      onChanged: (v) => update(() {
                                        f.name = v;
                                        if (!validName(f)) return;
                                        final old = names[f];
                                        if (old != null && old.isNotEmpty) {
                                          for (final c in [front, back]) {
                                            c.text = c.text.replaceAll(
                                              '{{$old}}',
                                              '{{$v}}',
                                            );
                                          }
                                          note.question = front.text;
                                          note.answer = back.text;
                                        }
                                        names[f] = v;
                                      }),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: s.removeField,
                                    onPressed: note.fields.length < 2
                                        ? null
                                        : () async {
                                            if (await discard(ctx, f) &&
                                                ctx.mounted) {
                                              update(
                                                () => note.fields.remove(f),
                                              );
                                            }
                                          },
                                    icon: const Icon(
                                      Icons.remove_circle_outline,
                                    ),
                                  ),
                                ],
                              ),
                              _AppSelect<String>(
                                key: UniqueKey(),
                                initialValue: f.kind,
                                items: [
                                  for (final e in fieldTypes.entries)
                                    DropdownMenuItem(
                                      value: e.key,
                                      child: Text(e.value),
                                    ),
                                ],
                                onChanged: (v) async {
                                  if (v == null || v == f.kind) return;
                                  final reset =
                                      ['image', 'audio'].contains(f.kind) ||
                                      ['image', 'audio'].contains(v);
                                  if (reset && !await discard(ctx, f)) {
                                    if (ctx.mounted) update(() {});
                                    return;
                                  }
                                  if (ctx.mounted) {
                                    update(() {
                                      f.kind = v;
                                      f.optional = false;
                                      if (reset) {
                                        f.value = '';
                                        f.x = null;
                                        f.y = null;
                                        f.caption = '';
                                      }
                                    });
                                  }
                                },
                              ),
                              if (f.kind == 'text' &&
                                  !note.question.contains('{{${f.name}}}'))
                                CheckboxListTile(
                                  value: f.optional,
                                  title: Text(s.optionalField),
                                  onChanged: (v) =>
                                      update(() => f.optional = v!),
                                ),
                            ],
                            if (['image', 'audio'].contains(f.kind))
                              Text(f.name),
                            if (['image', 'audio'].contains(f.kind))
                              TextButton.icon(
                                icon: const Icon(Icons.attach_file),
                                label: Text(
                                  f.value.isEmpty ? s.chooseMedia : f.value,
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
                                    f.x = null;
                                    f.y = null;
                                    f.caption = '';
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
                                  helperMaxLines: 3,
                                  helperText: f.kind == 'tts'
                                      ? s.ttsHint
                                      : f.kind == 'choice'
                                      ? s.choiceHint
                                      : null,
                                  labelText:
                                      f.optional &&
                                          !note.question.contains(
                                            '{{${f.name}}}',
                                          )
                                      ? '${f.name} (${s.optionalField})'
                                      : f.name,
                                  errorText:
                                      submitted &&
                                          f.value.trim().isEmpty &&
                                          (!f.optional ||
                                              note.question.contains(
                                                '{{${f.name}}}',
                                              ))
                                      ? s.fieldRequired
                                      : null,
                                ),
                                onChanged: (v) => update(() => f.value = v),
                              ),
                            if (f.kind == 'image')
                              for (final m in media.where(
                                (m) => m.name == f.value,
                              ))
                                _MarkedImage(m, f, key: ValueKey(m.name), change: () => update(() {})),
                          ],
                        ),
                      ),
                    ),
                  if (model) ...[
                    TextButton.icon(
                      icon: const Icon(Icons.add),
                      label: Text(s.fieldTitle),
                      onPressed: () => update(
                        () => note.fields.add(FieldDraft('', 'text', '')),
                      ),
                    ),
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: Text(s.advancedTemplateEditor),
                      subtitle: Text(s.templateTokensHelp),
                      children: [
                        for (final c in [front, back]) ...[
                          TextField(
                            controller: c,
                            maxLines: null,
                            decoration: InputDecoration(
                              labelText: c == front
                                  ? s.frontTemplate
                                  : s.backTemplate,
                            ),
                            onChanged: (v) => update(() {
                              note.question = front.text;
                              note.answer = back.text;
                            }),
                          ),
                          Wrap(
                            spacing: 6,
                            children: [
                              for (final f in note.fields.where(validName))
                                ActionChip(
                                  label: Text(f.name),
                                  onPressed: () => update(() {
                                    insertMarkup(
                                      c,
                                      '{{${f.name}}}',
                                      '',
                                      placeholder: '',
                                    );
                                    note.question = front.text;
                                    note.answer = back.text;
                                  }),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ],
                  CheckboxListTile(
                    title: Text(s.alsoReverse),
                    subtitle: card == null ? null : Text(s.reverseLocked),
                    value: note.reverse,
                    onChanged: card != null
                        ? null
                        : (v) => update(() => note.reverse = v!),
                  ),
                  if (error == null) Text(s.previewLabel),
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
            if (submitted && error != null)
              Text(
                error,
                style: TextStyle(color: Theme.of(ctx).colorScheme.error),
              ),
            TextButton(
              onPressed: () => cancel(ctx),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: error != null
                  ? () => update(() {
                      submitted = true;
                      if (note.fields.any((f) => !validName(f)) ||
                          error == s.unknownField ||
                          error == s.fillTemplates) {
                        model = true;
                      }
                    })
                  : () => Navigator.pop(ctx, preview),
              child: Text(s.saveButton),
            ),
          ],
        );
      },
    ),
  );
  front.dispose();
  back.dispose();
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
      if (card == null || c.isCloze) deck.cards.add(c);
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
