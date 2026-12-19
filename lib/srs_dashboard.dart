part of 'main.dart';

DateTime studyDay(DateTime value) {
  final local = value.toLocal();
  return DateTime.utc(local.year, local.month, local.day);
}

String _dateLabel(DateTime day) =>
    '${day.day.toString().padLeft(2, '0')}/${day.month.toString().padLeft(2, '0')}';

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
  const _Bars(this.labels, this.values);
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
                SizedBox(width: 82, child: Text(labels[i])),
                Expanded(
                  child: LinearProgressIndicator(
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
                        : n.toStringAsFixed(1),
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
    final labels = dates.map(_dateLabel).toList();
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: const Text('Estatísticas')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          if (title != null)
            Text(title!, style: Theme.of(context).textTheme.titleLarge),
          Text(stats.summary),
          Text(
            strings.flashcardReviewsCount(
              decks
                  .expand((d) => d.cards)
                  .fold<int>(0, (total, card) => total + card.reviewCount),
            ),
          ),
          ListTile(
            title: const Text('Conquistas'),
            leading: const Icon(Icons.emoji_events_outlined),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => _AwardsPage(decks)),
            ),
          ),
          _Calendar(stats),
          const SizedBox(height: 16),
          Text('Últimos 7 dias', style: Theme.of(context).textTheme.titleLarge),
          const Text(
            'Retenção exclui a primeira apresentação identificada. A conclusão usa as metas atuais. Traço indica ausência de dados.',
          ),
          for (final metric in <String, List<num>>{
            'Revisões': [for (final r in rows) r.reviews],
            'Minutos': [for (final r in rows) r.minutes],
            'Retenção (%)': [for (final r in rows) r.retention ?? -1],
            'Meta concluída (%)': [
              for (final r in rows) stats.completion(r) ?? -1,
            ],
          }.entries)
            ExpansionTile(
              title: Text(metric.key),
              children: [_Bars(labels, metric.value)],
            ),
          ExpansionTile(
            title: const Text('Notas'),
            children: [
              _Bars(
                [strings.again, strings.hard, strings.good, strings.easy],
                [
                  for (var i = 0; i < 4; i++)
                    rows.fold<int>(0, (a, r) => a + r.grades[i]),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Próximos 30 dias',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const Text(
            'Vencimentos atuais. Hoje inclui atrasados. Cartões novos e suspensos ficam de fora.',
          ),
          const SizedBox(height: 14),
          _Bars([
            for (var i = 0; i < 30; i++)
              i == 0 ? 'Hoje' : _dateLabel(today.add(Duration(days: i))),
          ], load),
        ],
      ),
    );
  }
}

void showMemory(BuildContext context, FlashcardDeck deck, BookFlashcard card) {
  final now = DateTime.now();
  final state = memoryFor(card, now);
  final recall = deck.scheduler.getCardRetrievability(
    state,
    currentDateTime: now.toUtc(),
  );
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(deck.usesFsrs ? 'FSRS' : 'SM-2'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Vencimento: ${card.dueAt?.toLocal().toString().split('.').first ?? 'Novo'}',
          ),
          if (deck.usesFsrs && state.stability != null) ...[
            Text('Estabilidade: ${state.stability!.toStringAsFixed(2)} dias'),
            Text('Dificuldade: ${state.difficulty!.toStringAsFixed(2)} / 10'),
            Text(
              'Probabilidade de lembrar: ${(recall * 100).toStringAsFixed(1)}%',
            ),
            Text('Retenção alvo: ${deck.targetRetention}%'),
          ] else if (deck.usesFsrs)
            const Text('A primeira nota inicia as estimativas.'),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Fechar'),
        ),
      ],
    ),
  );
}
