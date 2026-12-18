part of 'main.dart';

extension StudyOptions on FlashcardDeck {
  int option(String key, [int fallback = 0]) =>
      int.tryParse(settings[key]?.toString() ?? '') ?? fallback;
  int studiedCards(DateTime now) => cards
      .where(
        (c) => c.reviews.any((r) => studyDay(r.reviewedAt) == studyDay(now)),
      )
      .length;
  int todayReviews(DateTime now) => cards
      .expand((c) => c.reviews)
      .where((r) => DateUtils.isSameDay(now, r.reviewedAt.toLocal()))
      .length;
  List<String> session(DateTime now) {
    if (archived || folder) return [];
    final tags = (settings['tags'] ?? '')
        .toString()
        .split(',')
        .map((s) => s.trim().toLowerCase())
        .where((s) => s.isNotEmpty)
        .toSet();
    final eligible = cards.where(
      (c) =>
          c.isDue(now) &&
          (tags.isEmpty || c.tags.any((t) => tags.contains(t.toLowerCase()))),
    );
    final limit = option('limit');
    final queue = [
      ...eligible.where((c) => !c.isNew),
      ...eligible.where((c) => c.isNew).take(limit > 0 ? limit : 20),
    ];
    return queue
        .take(limit > 0 ? limit : queue.length)
        .map((c) => c.id)
        .toList();
  }
}

Future<Map<String, Object?>?> studySettings(
  BuildContext context,
  FlashcardDeck deck,
) {
  final draft = Map<String, Object?>.of(deck.settings);
  final key = GlobalKey<FormState>();
  return showDialog<Map<String, Object?>>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (context, update) => AlertDialog(
        title: Text(deck.name),
        content: SingleChildScrollView(
          child: Form(
            key: key,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _SpeechOptions(deck, draft),
                TextButton.icon(
                  onPressed: () => _configureKeys(context, draft),
                  icon: const Icon(Icons.keyboard),
                  label: const Text("Atalhos de teclado"),
                ),
                for (final item in {
                  'intervals': 'Prever intervalos',
                  'reverse': 'Inverter ordem das notas',
                  'largeButtons': 'Botões grandes',
                }.entries)
                  SwitchListTile(
                    title: Text(item.value),
                    value: draft[item.key] == true,
                    onChanged: (v) => update(() => draft[item.key] = v),
                  ),
                DropdownButtonFormField<String>(
                  initialValue: deck.usesFsrs ? 'fsrs' : 'sm2',
                  decoration: const InputDecoration(labelText: 'Agendamento'),
                  items: const [
                    DropdownMenuItem(value: 'sm2', child: Text('SM-2')),
                    DropdownMenuItem(value: 'fsrs', child: Text('FSRS')),
                  ],
                  onChanged: (v) => update(() => draft['algorithm'] = v),
                ),
                if (draft['algorithm'] == 'fsrs') ...[
                  Text(
                    'Retenção desejada: ${draft['retention'] ?? deck.targetRetention}%',
                  ),
                  Slider(
                    min: 70,
                    max: 99,
                    divisions: 29,
                    value:
                        ((draft['retention'] as num?) ?? deck.targetRetention)
                            .clamp(70, 99)
                            .toDouble(),
                    onChanged: (v) =>
                        update(() => draft['retention'] = v.round()),
                  ),
                ],
                for (final entry in {
                  'limit': 'Cartões por sessão (0 = padrão)',
                  'goal': 'Meta diária (0 = desativada)',
                  'size': 'Fonte (12–60)',
                  'tags': 'Tags separadas por vírgulas',
                }.entries)
                  TextFormField(
                    initialValue:
                        (draft[entry.key] ??
                                (entry.key == 'tags'
                                    ? ''
                                    : entry.key == 'size'
                                    ? 24
                                    : 0))
                            .toString(),
                    decoration: InputDecoration(labelText: entry.value),
                    validator: (s) {
                      if (entry.key == 'tags') return null;
                      final n = int.tryParse(s ?? '');
                      return n == null ||
                              n < 0 ||
                              (entry.key == 'size' && (n < 12 || n > 60))
                          ? 'Valor inválido'
                          : null;
                    },
                    onSaved: (s) => draft[entry.key] = entry.key == 'tags'
                        ? s
                        : int.parse(s!),
                  ),
                for (final entry in {
                  'repeat': 'Repetir erradas',
                  'timer': 'Cronômetro',
                }.entries)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(entry.value),
                    value: draft[entry.key] == true,
                    onChanged: (v) => update(() => draft[entry.key] = v),
                  ),
                DropdownButtonFormField<int>(
                  initialValue: deck.option('background'),
                  decoration: const InputDecoration(labelText: 'Fundo'),
                  items: [
                    for (final entry in {
                      0: 'Tema',
                      0xfffff1cb: 'Papel',
                      0xffd8f3dc: 'Menta',
                      0xffdbeafe: 'Azul',
                    }.entries)
                      DropdownMenuItem(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                  ],
                  onChanged: (v) => draft['background'] = v,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppLocalizations.of(ctx)!.cancel),
          ),
          FilledButton(
            onPressed: () {
              if (key.currentState!.validate()) {
                key.currentState!.save();
                Navigator.pop(ctx, draft);
              }
            },
            child: Text(AppLocalizations.of(ctx)!.saveButton),
          ),
        ],
      ),
    ),
  );
}
