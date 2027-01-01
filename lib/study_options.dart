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
  int remainingNew(DateTime now) {
    final limit = option('limit');
    final today = studyDay(now);
    var remaining = limit > 0 ? limit : 20;
    for (final card in cards) {
      final first = card.reviews.firstOrNull;
      if (first == null || studyDay(first.reviewedAt) != today) continue;
      final before = first.before;
      if (before == null
          ? card.reviewCount == card.reviews.length
          : before['reviewCount'] == 0 && before['dueAt'] == null) {
        if (--remaining == 0) break;
      }
    }
    return remaining;
  }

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
    final due = eligible.where((c) => !c.isNew).toList()
      ..sort((a, b) => (a.dueAt ?? now).compareTo(b.dueAt ?? now));
    final queue = due.followedBy(
      eligible.where((c) => c.isNew).take(remainingNew(now)),
    );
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
  String? invalid;
  final invalidFields = <String>{};
  var key = GlobalKey<FormState>();
  final s = AppLocalizations.of(context)!;
  var custom = deck.option('limit') > 0;
  final backgrounds = <int, String>{
    if ([0xfffff1cb, 0xffd8f3dc, 0xffdbeafe].contains(draft['background']))
      deck.option('background'): s.originalColor,

    0: s.appTheme,
    ReaderBackground.paper.color.toARGB32(): s.paperBackground,
    ReaderBackground.sepia.color.toARGB32(): s.sepiaBackground,
    ReaderBackground.mint.color.toARGB32(): s.mintBackground,
    ReaderBackground.blue.color.toARGB32(): s.blueBackground,
    ReaderBackground.night.color.toARGB32(): s.nightBackground,
  };
  Widget field(
    String name,
    String label,
    int fallback, {
    int min = 0,
    int? max,
  }) => TextFormField(
    autovalidateMode: AutovalidateMode.onUserInteraction,
    initialValue: (draft[name] ?? fallback).toString(),
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    decoration: InputDecoration(labelText: label),
    validator: (v) {
      final n = int.tryParse(v ?? '');
      if (n == null || n < min || max != null && n > max) {
        invalidFields.add(label);
        return s.invalidSetting;
      }
      invalidFields.remove(label);
      return null;
    },
    onChanged: (v) => draft[name] = int.tryParse(v),
  );
  return showDialog<Map<String, Object?>>(
    barrierDismissible: false,
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (context, update) => AlertDialog(
        insetPadding: EdgeInsets.symmetric(
          horizontal: MediaQuery.sizeOf(ctx).width < 600 ? 8 : 40,
          vertical: 12,
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(deck._displayName(context)),
            if (invalid != null)
              Text(
                '${s.invalidSetting} · $invalid',
                style: TextStyle(
                  fontSize: 14,
                  color: Theme.of(ctx).colorScheme.error,
                ),
              ),
          ],
        ),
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
                    draft['algorithm'] == 'fsrs' ? s.fsrsLabel : s.sm2Label,
                  ),
                  children: [
                    _AppSelect<String>(
                      initialValue: draft['algorithm'] == 'fsrs'
                          ? 'fsrs'
                          : 'sm2',
                      decoration: InputDecoration(labelText: s.scheduleLabel),
                      items: [
                        DropdownMenuItem(value: 'sm2', child: Text(s.sm2Label)),
                        DropdownMenuItem(value: 'fsrs', child: Text(s.fsrsLabel)),
                      ],
                      onChanged: (v) => update(() => draft['algorithm'] = v),
                    ),
                    if (draft['algorithm'] != 'fsrs')
                      field('maxIntervalDays', s.maxIntervalDays, 365, min: 1, max: 36500),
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
                      'maxIntervalDays',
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
                    invalid = null;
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
              invalidFields.clear();
              if (key.currentState!.validate()) {
                key.currentState!.save();
                Navigator.pop(ctx, draft);
              } else {
                update(
                  () => invalid = invalidFields.firstOrNull ?? s.studySetup,
                );
              }
            },
            child: Text(AppLocalizations.of(ctx)!.saveButton),
          ),
        ],
      ),
    ),
  );
}
