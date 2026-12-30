part of 'main.dart';

const _favoriteFilter = 6;
Color _favoriteColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? const Color(0xffffc107)
        : const Color(0xff855700);

class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton(this.favorite, this.toggle);
  final bool favorite;
  final VoidCallback? toggle;

  @override
  Widget build(BuildContext context) {
    final s = _appStrings(context);
    return IconButton(
      tooltip: favorite ? s.removeFromFavorites : s.addToFavorites,
      icon: Icon(favorite ? Icons.star : Icons.star_border),
      color: favorite ? _favoriteColor(context) : null,
      onPressed: toggle,
    );
  }
}

Future<void> _toggleCardFavorite(
  BuildContext context,
  BookFlashcard card,
  FlashcardDeck deck,
  Future<void> Function() save,
  Future<void> Function(FlashcardDeck, int)? saveCard,
) async {
  final previous = card.updatedAt;
  final favorite = card.favorite;
  card.favorite = !favorite;
  card.updatedAt = DateTime.now();
  try {
    final index = deck.cards.indexOf(card);
    if (saveCard != null && index >= 0) {
      await saveCard(deck, index);
    } else {
      await save();
    }
  } catch (error) {
    card.favorite = favorite;
    card.updatedAt = previous;
    if (context.mounted) {
      ScaffoldMessenger.of(context).showTimedNotice(
        SnackBar(content: Text(_appStrings(context).flashcardSaveError(errorText(error)))),
      );
    }
  }
}

/// 0 = novo, 1–4 = última resposta, 5 = já estudado sem histórico.
int ratingBucket(BookFlashcard card) {
  if (card.isNew) return 0;
  final last = card.reviews.lastOrNull?.rating;
  return last == null ? 5 : last.index + 1;
}

/// Inclui cartões ainda não vencidos; suspensos ficam de fora.
List<String> ratingQueue(FlashcardDeck deck, Set<int> buckets) => [
  for (final card in deck.cards)
    if (!card.suspended &&
        (buckets.contains(ratingBucket(card)) ||
            (card.favorite && buckets.contains(_favoriteFilter))))
      card.id,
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
    case _favoriteFilter:
      return _favoriteColor(context);
    default:
      throw RangeError.range(bucket, 0, _favoriteFilter, 'bucket');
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
  const _RatingFilter(this.ratings, this.favorites, this.selected, this.toggle, this.study);
  final List<int> ratings, favorites;
  final Set<int> selected;
  final void Function(int) toggle;

  /// Nulo quando o escopo não pode ser estudado.
  final VoidCallback? study;

  @override
  Widget build(BuildContext context) {
    final s = _appStrings(context);
    final total = ratings.fold(0, (a, b) => a + b);
    final counts = [...ratings, favorites.fold(0, (a, b) => a + b)];
    final labels = [
      s.freshLabel,
      s.again,
      s.hard,
      s.good,
      s.easy,
      s.noHistory,
      s.notebookStatsFavorites,
    ];
    // Favorites overlap the grade buckets. Each selected card counts once.
    var count = 0;
    for (var i = 0; i < ratings.length; i++) {
      if (selected.contains(i)) {
        count += ratings[i];
      } else if (selected.contains(_favoriteFilter)) {
        count += favorites[i];
      }
    }
    return ExpansionTile(
      key: const PageStorageKey('rating-filter'),
      tilePadding: EdgeInsets.zero,
      shape: const Border(),
      title: Text(s.studyByRating),
      // Proporção e quantidades visíveis mesmo com o painel fechado.
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RatingBar(ratings),
          const SizedBox(height: 4),
          Wrap(
            spacing: 12,
            children: [
              for (var i = 0; i < counts.length; i++)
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
        for (var i = 0; i < counts.length; i++)
          if (i != 5 || counts[i] > 0)
            CheckboxListTile(
              key: ValueKey('rating-$i'),
              contentPadding: EdgeInsets.zero,
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: i == _favoriteFilter ? _favoriteColor(context) : null,
              checkColor: i == _favoriteFilter ? _inkFor(_favoriteColor(context)) : null,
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
