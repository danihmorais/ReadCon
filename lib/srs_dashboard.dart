part of 'main.dart';

DateTime studyDay(DateTime value) {
  final local = value.toLocal();
  return DateTime.utc(local.year, local.month, local.day);
}

String _dateLabel(BuildContext context, DateTime day) =>
    DateFormat.Md(_appStrings(context).localeName).format(day);

NumberFormat _decimal(BuildContext context, [int digits = 1]) =>
    NumberFormat.decimalPatternDigits(
      locale: _appStrings(context).localeName,
      decimalDigits: digits,
    );

List<int> forecast(Iterable<FlashcardDeck> decks, DateTime now) {
  final today = studyDay(now);
  final counts = List.filled(30, 0);
  for (final deck in decks.where((d) => !d.folder && !d.archived)) {
    for (final c in deck.cards) {
      if (c.suspended || c.isNew) continue;
      final offset = studyDay(c.dueAt ?? now).difference(today).inDays;
      if (offset < 30) counts[math.max(0, offset)]++;
    }
  }
  return counts;
}

class _Bars extends StatelessWidget {
  const _Bars(this.labels, this.values, {this.grades = false});
  final bool grades;
  final List<String> labels;
  final List<num> values;
  @override
  Widget build(BuildContext context) {
    final peak = values.fold<num>(1, math.max);
    return Column(
      children: [
        for (final (i, n) in values.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                if (grades)
                  Icon(
                    _gradeIcons[i],
                    size: 18,
                    color: _gradeColors(context)[i],
                  ),
                SizedBox(width: 82, child: Text(labels[i])),
                Expanded(
                  child: LinearProgressIndicator(
                    color: grades ? _gradeColors(context)[i] : null,
                    value: math.max(0, n) / peak,
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                SizedBox(
                  width: 55,
                  child: Text(
                    n < 0
                        ? '—'
                        : n is int
                        ? '$n'
                        : _decimal(context).format(n),
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class StudyDashboard extends StatelessWidget {
  const StudyDashboard(this.decks, {super.key, this.title});
  final String? title;
  final List<FlashcardDeck> decks;
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = studyDay(now);
    final load = forecast(decks, now);
    final stats = StudyStats(decks, now);
    final dates = [
      for (int i = 6; i >= 0; i--) today.subtract(Duration(days: i)),
    ];
    final rows = [for (final d in dates) stats.days[d] ?? StudyDayStats()];
    final labels = dates.map((date) => _dateLabel(context, date)).toList();
    final strings = AppLocalizations.of(context)!;
    final attempts = rows.fold<int>(0, (n, r) => n + r.attempts);
    final remembered = rows.fold<int>(0, (n, r) => n + r.remembered);
    final peak = load.fold<int>(1, math.max);
    final week = [
      (
        strings.reviewsMetric,
        rows.fold<int>(0, (n, r) => n + r.reviews).toString(),
      ),
      (
        strings.minutesMetric,
        _decimal(context).format(rows.fold<double>(0, (n, r) => n + r.minutes)),
      ),
      (
        strings.retentionMetric,
        attempts == 0 ? '—' : '${(100 * remembered / attempts).round()}%',
      ),
      (strings.streakMetric, stats.streak.toString()),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.statistics),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          if (title != null)
            Text(title!, style: Theme.of(context).textTheme.titleLarge),
          Text(strings.weekly, style: Theme.of(context).textTheme.titleMedium),
          LayoutBuilder(
            builder: (ctx, box) => Wrap(
              children: [
                for (final metric in week)
                  SizedBox(
                    width: box.maxWidth / (box.maxWidth >= 540 ? 4 : 2),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          children: [
                            Text(
                              metric.$2,
                              style: Theme.of(ctx).textTheme.headlineSmall,
                            ),
                            Text(metric.$1),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Text('${strings.todayLabel} · ${stats.progress}'),
          Text(
            strings.flashcardReviewsCount(
              decks
                  .expand((d) => d.cards)
                  .fold<int>(0, (total, card) => total + card.reviewCount),
            ),
          ),
          ListTile(
            title: Text(strings.awardsTitle),
            leading: const Icon(Icons.emoji_events_outlined),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => _AwardsPage(decks)),
            ),
          ),
          _Calendar(stats),
          const SizedBox(height: 16),
          Text(strings.weekly, style: Theme.of(context).textTheme.titleLarge),
          Text(strings.weeklyHelp),
          for (final metric in <String, List<num>>{
            strings.reviewsMetric: [for (final r in rows) r.reviews],
            strings.minutesMetric: [for (final r in rows) r.minutes],
            '${strings.retentionMetric} (%)': [
              for (final r in rows) r.retention ?? -1,
            ],
            '${strings.dailyGoal} (%)': [
              for (final r in rows) stats.completion(r) ?? -1,
            ],
          }.entries)
            ExpansionTile(
              title: Text(metric.key),
              children: [_Bars(labels, metric.value)],
            ),
          ExpansionTile(
            title: Text(strings.gradeLabel),
            children: [
              _Bars(
                [strings.again, strings.hard, strings.good, strings.easy],
                [
                  for (var i = 0; i < 4; i++)
                    rows.fold<int>(0, (a, r) => a + r.grades[i]),
                ],
                grades: true,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            strings.forecastTitle,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(strings.forecastHelp),
          SizedBox(
            height: 132,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, count) in load.indexed)
                  Expanded(
                    child: Tooltip(
                      triggerMode: TooltipTriggerMode.tap,
                      message:
                          '${_dateLabel(context, today.add(Duration(days: i)))} · $count',
                      child: Container(
                        alignment: Alignment.bottomCenter,
                        padding: const EdgeInsets.symmetric(horizontal: 1),
                        child: Container(
                          height: 2 + 116 * count / peak,
                          color: count == 0
                              ? Theme.of(context).colorScheme.outlineVariant
                              : Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(strings.todayLabel),
              for (final i in [7, 14, 21, 29])
                Text(_dateLabel(context, today.add(Duration(days: i)))),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> showMemory(BuildContext context, FlashcardDeck deck, BookFlashcard card) {
  final now = DateTime.now();
  final s = _appStrings(context);
  final state = memoryFor(card, now);
  final recall = deck.scheduler.getCardRetrievability(
    state,
    currentDateTime: now.toUtc(),
  );
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      scrollable: true,
      title: Text(deck.usesFsrs ? s.fsrsLabel : s.sm2Label),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (card.tags.isNotEmpty)
            Wrap(
              spacing: 4,
              children: [for (final tag in card.tags) Chip(label: Text(tag))],
            ),
          Text(
            '${s.dueDate} · ${card.dueAt == null ? s.freshLabel : MaterialLocalizations.of(ctx).formatMediumDate(card.dueAt!.toLocal())}',
          ),
          if (deck.usesFsrs && state.stability != null) ...[
            Text(
              '${s.stabilityLabel} · ${_decimal(context, 2).format(state.stability!)}',
            ),
            Text(
              '${s.difficultyLabel} · ${_decimal(context, 2).format(state.difficulty!)} / 10',
            ),
            Text('${s.recallLabel} · ${_decimal(context).format(recall * 100)}%'),
            Text('${s.retentionLabel} · ${deck.targetRetention}%'),
          ] else if (deck.usesFsrs)
            Text(s.firstRatingHint),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.close)),
      ],
    ),
  );
}
