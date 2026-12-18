part of 'main.dart';

List<BookFlashcard> gridCards(
  FlashcardDeck deck,
  String filter,
  int column,
  bool ascending,
) {
  final terms = filter.toLowerCase().split(RegExp(r'\s+'));
  final list = deck.cards.where((c) {
    final value = [
      c.front,
      c.back,
      ...c.tags,
      c.reviews.lastOrNull?.rating.name ?? '',
    ].join(' ').toLowerCase();
    return terms.every(value.contains);
  }).toList();
  list.sort((a, b) {
    final order = switch (column) {
      0 => a.front.compareTo(b.front),
      1 => a.back.compareTo(b.back),
      2 => a.tags.join().compareTo(b.tags.join()),
      3 => (a.dueAt?.millisecondsSinceEpoch ?? 0).compareTo(
        b.dueAt?.millisecondsSinceEpoch ?? 0,
      ),
      _ => (a.reviews.lastOrNull?.rating.index ?? -1).compareTo(
        b.reviews.lastOrNull?.rating.index ?? -1,
      ),
    };
    return ascending ? order : -order;
  });
  return list;
}

BookFlashcard duplicateCard(BookFlashcard card) => BookFlashcard.fromJson({
  ...card.toJson(),
  if (card.templateId == 'fields-v1')
    'fields': {...card.fields!, '@group': _newFlashcardId()},
  'id': null,
  'createdAt': null,
  'updatedAt': null,
  'reviews': [],
  'reviewCount': 0,
  'lapses': 0,
  'intervalDays': 0,
  'dueAt': null,
  'lastReviewedAt': null,
  'easeFactor': 2.5,
  'fsrsState': null,
});

class _Grid extends StatefulWidget {
  const _Grid(this.deck, this.save);
  final FlashcardDeck deck;
  final Future<void> Function() save;
  @override
  State<_Grid> createState() => _GridState();
}

class _GridState extends State<_Grid> {
  final selected = <BookFlashcard>{};
  String query = '';
  int sort = 0;
  bool asc = true, busy = false;
  Future<void> apply(String action) async {
    String tags = '';
    if (action != 'copy') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('$action · ${selected.length}'),
          content: action == 'Excluir'
              ? const Text(
                  'Excluir os cartões selecionados e o histórico deles?',
                )
              : TextField(
                  onChanged: (s) => tags = s,
                  decoration: const InputDecoration(
                    labelText: 'Tags separadas por vírgulas',
                  ),
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Confirmar'),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    setState(() => busy = true);
    final cards = widget.deck.cards;
    final old = List.of(cards);
    final originals = {
      for (final c in selected) c: (List.of(c.tags), c.updatedAt),
    };
    try {
      if (action == 'copy') {
        cards.addAll(selected.map(duplicateCard));
      } else if (action == 'Excluir') {
        cards.removeWhere(selected.contains);
      } else {
        final edits = tags
            .split(',')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toSet();
        for (final c in selected) {
          final next = c.tags.toSet();
          if (action == 'Adicionar tags') {
            next.addAll(edits);
          } else {
            next.removeAll(edits);
          }
          c.tags
            ..clear()
            ..addAll(next);
          c.updatedAt = DateTime.now();
        }
      }
      await widget.save();
      selected.clear();
    } catch (e) {
      cards
        ..clear()
        ..addAll(old);
      originals.forEach((c, v) {
        c.tags
          ..clear()
          ..addAll(v.$1);
        c.updatedAt = v.$2;
      });
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = gridCards(widget.deck, query, sort, asc);
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Grade · ${selected.length}/${rows.length}'),
        ),
        body: AbsorbPointer(
          absorbing: busy,
          child: Column(
            children: [
              TextField(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Frente, verso, tags ou nota',
                ),
                onChanged: (v) => setState(() {
                  query = v;
                  selected.clear();
                }),
              ),
              Wrap(
                children: [
                  for (final action in [
                    'Adicionar tags',
                    'Remover tags',
                    'copy',
                    'Excluir',
                  ])
                    TextButton(
                      onPressed: selected.isEmpty ? null : () => apply(action),
                      child: Text(action == 'copy' ? 'Copiar' : action),
                    ),
                ],
              ),
              if (busy) const LinearProgressIndicator(),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: 940,
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Checkbox(
                              value:
                                  rows.isNotEmpty &&
                                  selected.length == rows.length,
                              onChanged: (v) => setState(() {
                                if (v == true) {
                                  selected.addAll(rows);
                                } else {
                                  selected.clear();
                                }
                              }),
                            ),
                            for (final (i, title) in [
                              'Frente',
                              'Verso',
                              'Tags',
                              'Vencimento',
                              'Nota',
                            ].indexed)
                              Expanded(
                                child: TextButton(
                                  onPressed: () => setState(() {
                                    asc = i != sort || !asc;
                                    sort = i;
                                  }),
                                  child: Text(
                                    '$title${sort == i ? (asc ? ' ↑' : ' ↓') : ''}',
                                  ),
                                ),
                              ),
                          ],
                        ),
                        Expanded(
                          child: ListView.builder(
                            itemCount: rows.length,
                            itemExtent: 60,
                            itemBuilder: (ctx, i) {
                              final c = rows[i];
                              void toggle() => setState(() {
                                if (!selected.add(c)) selected.remove(c);
                              });
                              return InkWell(
                                onTap: toggle,
                                child: Row(
                                  children: [
                                    Checkbox(
                                      value: selected.contains(c),
                                      onChanged: (_) => toggle(),
                                    ),
                                    for (final s in [
                                      c.front,
                                      c.back,
                                      c.tags.join(', '),
                                      c.dueAt
                                              ?.toLocal()
                                              .toString()
                                              .split('.')
                                              .first ??
                                          '—',
                                      c.reviews.lastOrNull?.rating.name ?? '—',
                                    ])
                                      Expanded(
                                        child: Text(
                                          s,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
