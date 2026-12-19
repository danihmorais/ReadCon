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
  var key = GlobalKey<FormState>();
  final s = AppLocalizations.of(context)!;
  var custom = deck.option('limit') > 0;
  final backgrounds = {
    0: s.appTheme,
    0xfffff1cb: s.paperBackground,
    0xfff1e7d1: s.sepiaBackground,
    0xffd8f3dc: s.mintBackground,
    0xffdbeafe: s.blueBackground,
    0xff17191d: s.nightBackground,
  };
  Widget field(
    String name,
    String label,
    int fallback, {
    int min = 0,
    int? max,
  }) => TextFormField(
    initialValue: (draft[name] ?? fallback).toString(),
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    decoration: InputDecoration(labelText: label),
    validator: (v) {
      final n = int.tryParse(v ?? '');
      return n == null || n < min || max != null && n > max
          ? s.invalidSetting
          : null;
    },
    onChanged: (v) => draft[name] = int.tryParse(v),
  );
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
                ExpansionTile(
                  maintainState: true,
                  tilePadding: EdgeInsets.zero,
                  title: Text(s.queueLabel),
                  subtitle: Text(custom ? s.sessionLimit : s.defaultQueue),
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(s.sessionLimit),
                      value: custom,
                      onChanged: (v) => update(() {
                        custom = v;
                        draft['limit'] = v ? 20 : 0;
                      }),
                    ),
                    if (custom) field('limit', s.sessionLimit, 20, min: 1),
                    field('goal', s.goalSetting, 0),
                    TextFormField(
                      initialValue: draft['tags']?.toString() ?? '',
                      decoration: InputDecoration(labelText: s.commaTags),
                      onChanged: (v) => draft['tags'] = v,
                    ),
                    for (final e in {
                      'repeat': s.repeatErrors,
                      'timer': s.timerLabel,
                    }.entries)
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(e.value),
                        value: draft[e.key] == true,
                        onChanged: (v) => update(() => draft[e.key] = v),
                      ),
                  ],
                ),
                ExpansionTile(
                  maintainState: true,
                  tilePadding: EdgeInsets.zero,
                  title: Text(s.buttonsLabel),
                  subtitle: Text(studyKeys(draft).skip(1).join(' · ')),
                  children: [
                    TextButton.icon(
                      onPressed: () async {
                        await _configureKeys(context, draft);
                        if (context.mounted) update(() {});
                      },
                      icon: const Icon(Icons.keyboard),
                      label: Text(s.keyboardOptions),
                    ),
                    for (final item in {
                      'intervals': s.showIntervals,
                      'reverse': s.reverseRatings,
                      'largeButtons': s.largeRatings,
                    }.entries)
                      SwitchListTile(
                        title: Text(item.value),
                        value: item.key == 'intervals'
                            ? draft[item.key] != false
                            : draft[item.key] == true,
                        onChanged: (v) => update(() => draft[item.key] = v),
                      ),
                  ],
                ),
                ExpansionTile(
                  maintainState: true,
                  tilePadding: EdgeInsets.zero,
                  title: Text(s.scheduleLabel),
                  subtitle: Text(
                    draft['algorithm'] == 'fsrs' ? 'FSRS' : 'SM-2',
                  ),
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: draft['algorithm'] == 'fsrs'
                          ? 'fsrs'
                          : 'sm2',
                      decoration: InputDecoration(labelText: s.scheduleLabel),
                      items: const [
                        DropdownMenuItem(value: 'sm2', child: Text('SM-2')),
                        DropdownMenuItem(value: 'fsrs', child: Text('FSRS')),
                      ],
                      onChanged: (v) => update(() => draft['algorithm'] = v),
                    ),
                    if (draft['algorithm'] == 'fsrs') ...[
                      Text(
                        '${s.retentionLabel} · ${draft['retention'] ?? 90}%',
                      ),
                      Slider(
                        min: 70,
                        max: 99,
                        divisions: 29,
                        value: ((draft['retention'] as num?) ?? 90)
                            .clamp(70, 99)
                            .toDouble(),
                        onChanged: (v) =>
                            update(() => draft['retention'] = v.round()),
                      ),
                    ],
                  ],
                ),
                ExpansionTile(
                  maintainState: true,
                  tilePadding: EdgeInsets.zero,
                  title: Text(s.appearanceSettings),
                  subtitle: Text(
                    backgrounds[draft['background']] ?? s.appTheme,
                  ),
                  children: [
                    field('size', s.fontSetting, 24, min: 12, max: 60),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final e in backgrounds.entries)
                          ChoiceChip(
                            avatar: CircleAvatar(
                              backgroundColor: e.key == 0
                                  ? Theme.of(context).colorScheme.surface
                                  : Color(e.key),
                            ),
                            label: Text(e.value),
                            selected: (draft['background'] ?? 0) == e.key,
                            onSelected: (_) =>
                                update(() => draft['background'] = e.key),
                          ),
                      ],
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () => update(() {
                    for (final k in [
                      'algorithm',
                      'retention',
                      'size',
                      'background',
                      'limit',
                      'tags',
                      'timer',
                      'repeat',
                      'goal',
                      'reverse',
                      'intervals',
                      'largeButtons',
                      'shortcuts',
                      'speechField',
                      'speechLocale',
                      'speechVoice',
                      'speechRate',
                    ]) {
                      draft.remove(k);
                    }
                    custom = false;
                    key = GlobalKey<FormState>();
                  }),
                  child: Text(s.resetOptions),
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
              } else {
                ScaffoldMessenger.of(ctx)
                    .showSnackBar(SnackBar(content: Text(s.invalidSetting)));
              }
            },
            child: Text(AppLocalizations.of(ctx)!.saveButton),
          ),
        ],
      ),
    ),
  );
}
