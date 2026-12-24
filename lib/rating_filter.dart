part of 'main.dart';

/// 0 = novo, 1–4 = última resposta, 5 = já estudado sem histórico.
int ratingBucket(BookFlashcard card) {
  if (card.isNew) return 0;
  final last = card.reviews.lastOrNull?.rating;
  return last == null ? 5 : last.index + 1;
}

/// Inclui cartões ainda não vencidos; suspensos ficam de fora.
List<String> ratingQueue(FlashcardDeck deck, Set<int> buckets) => [
  for (final card in deck.cards)
    if (!card.suspended && buckets.contains(ratingBucket(card))) card.id,
];

/// Cartões das notas escolhidas em todos os baralhos do escopo.
List<StudyTarget> ratingTargets(
  Iterable<FlashcardDeck> decks,
  Set<int> buckets,
) => [
  for (final deck in decks)
    if (!deck.folder && !deck.archived)
      for (final id in ratingQueue(deck, buckets)) StudyTarget(deck, id),
];

Color _ratingColor(BuildContext context, int bucket) {
  final scheme = Theme.of(context).colorScheme;
  final grades = _gradeColors(context);
  switch (bucket) {
    case 0:
      return scheme.primary;
    case 1:
      return grades[FlashcardRating.again.index];
    case 2:
      return grades[FlashcardRating.hard.index];
    case 3:
      return grades[FlashcardRating.good.index];
    case 4:
      return grades[FlashcardRating.easy.index];
    case 5:
      return scheme.outline;
    default:
      throw RangeError.range(bucket, 0, 5, 'bucket');
  }
}

/// Uma única barra dividida na proporção de cada nota.
class _RatingBar extends StatelessWidget {
  const _RatingBar(this.counts);
  final List<int> counts;

  @override
  Widget build(BuildContext context) {
    final total = counts.fold(0, (sum, count) => sum + count);
    final mastered = counts[3] + counts[4];
    final percent = total == 0 ? 0 : (mastered * 100 / total).round();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 8,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < counts.length; i++)
                    if (counts[i] > 0)
                      Expanded(
                        flex: counts[i],
                        child: ColoredBox(color: _ratingColor(context, i)),
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _appStrings(context).masteredPercent(percent),
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}

class _RatingFilter extends StatelessWidget {
  const _RatingFilter(this.counts, this.selected, this.toggle, this.study);
  final List<int> counts;
  final Set<int> selected;
  final void Function(int) toggle;

  /// Nulo quando o escopo não pode ser estudado.
  final VoidCallback? study;

  @override
  Widget build(BuildContext context) {
    final s = _appStrings(context);
    final total = counts.fold(0, (a, b) => a + b);
    final labels = [
      s.freshLabel,
      s.again,
      s.hard,
      s.good,
      s.easy,
      s.noHistory,
    ];
    final count = selected.fold(0, (n, i) => n + counts[i]);
    return ExpansionTile(
      key: const PageStorageKey('rating-filter'),
      tilePadding: EdgeInsets.zero,
      shape: const Border(),
      title: Text(s.studyByRating),
      // Proporção e quantidades visíveis mesmo com o painel fechado.
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RatingBar(counts),
          const SizedBox(height: 4),
          Wrap(
            spacing: 12,
            children: [
              for (var i = 0; i < 6; i++)
                if (counts[i] > 0)
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '● ',
                          style: TextStyle(color: _ratingColor(context, i)),
                        ),
                        TextSpan(text: '${labels[i]} ${counts[i]}'),
                      ],
                    ),
                  ),
            ],
          ),
        ],
      ),
      children: [
        for (var i = 0; i < 6; i++)
          if (i < 5 || counts[i] > 0)
            CheckboxListTile(
              key: ValueKey('rating-$i'),
              contentPadding: EdgeInsets.zero,
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              value: selected.contains(i),
              onChanged: counts[i] == 0 && !selected.contains(i)
                  ? null
                  : (_) => toggle(i),
              title: Row(
                children: [
                  Expanded(child: Text(labels[i])),
                  Text(
                    '${counts[i]} · '
                    '${total == 0 ? 0 : (100 * counts[i] / total).round()}%',
                  ),
                ],
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: LinearProgressIndicator(
                  value: total == 0 ? 0 : counts[i] / total,
                  color: _ratingColor(context, i),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
        FilledButton.tonalIcon(
          onPressed: count == 0 ? null : study,
          icon: const Icon(Icons.filter_alt_outlined),
          label: Text('${s.studyAction} ($count)'),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}
