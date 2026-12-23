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

class _RatingFilter extends StatelessWidget {
  const _RatingFilter(this.deck, this.selected, this.toggle, this.study);
  final FlashcardDeck deck;
  final Set<int> selected;
  final void Function(int) toggle;
  final VoidCallback study;

  @override
  Widget build(BuildContext context) {
    final s = _appStrings(context);
    final counts = List.filled(6, 0);
    for (final card in deck.cards) {
      if (!card.suspended) counts[ratingBucket(card)]++;
    }
    final total = counts.fold(0, (a, b) => a + b);
    final scheme = Theme.of(context).colorScheme;
    final labels = [
      s.freshLabel,
      s.again,
      s.hard,
      s.good,
      s.easy,
      s.noHistory,
    ];
    final colors = [scheme.primary, ..._gradeColors(context), scheme.outline];
    final count = ratingQueue(deck, selected).length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(s.studyByRating, style: Theme.of(context).textTheme.titleLarge),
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
                  color: colors[i],
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
        FilledButton.tonalIcon(
          onPressed: deck.archived || count == 0 ? null : study,
          icon: const Icon(Icons.filter_alt_outlined),
          label: Text('${s.studyAction} ($count)'),
        ),
      ],
    );
  }
}
