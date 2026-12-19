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
  const _Grid(this.deck, this.save, this.decks);
  final List<FlashcardDeck> decks;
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
    final s = AppLocalizations.of(context)!;
    if (action == 'move') {
      await _moveCards(
        context,
        widget.decks,
        widget.deck,
        selected,
        () async {
          if (mounted) setState(() => busy = true);
          try {
            await widget.save();
          } finally {
            if (mounted) setState(() => busy = false);
          }
        },
        () {
          if (mounted) setState(selected.clear);
        },
      );
      return;
    }
    String tags = '';
    if (action != 'copy') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            '${action == 'delete'
                ? s.deleteButton
                : action == 'add'
                ? s.addTags
                : s.removeTags} · ${selected.length}',
          ),
          content: action == 'delete'
              ? Text(s.deleteSelection)
              : TextField(
                  onChanged: (s) => tags = s,
                  decoration: InputDecoration(labelText: s.commaTags),
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(s.cancel),
            ),
            FilledButton(
              style: action == 'delete'
                  ? FilledButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.error,
                      foregroundColor: Theme.of(context).colorScheme.onError,
                    )
                  : null,
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(s.confirmAction),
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
      } else if (action == 'delete') {
        cards.removeWhere(selected.contains);
      } else {
        final edits = tags
            .split(',')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toSet();
        for (final c in selected) {
          final next = c.tags.toSet();
          if (action == 'add') {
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
    final s = AppLocalizations.of(context)!;
    final titles = [
      s.cardSideA,
      s.cardSideB,
      s.tagsLabel,
      s.dueDate,
      s.gradeLabel,
    ];
    final narrow = MediaQuery.sizeOf(context).width < 940;
    void changeSort(int i) => setState(() {
      asc = i != sort || !asc;
      sort = i;
    });
    void toggle(BookFlashcard c) => setState(() {
      if (!selected.add(c)) selected.remove(c);
    });
    final all = Checkbox(
      value: rows.isNotEmpty && selected.length == rows.length,
      onChanged: (v) => setState(() {
        if (v == true) {
          selected.addAll(rows);
        } else {
          selected.clear();
        }
      }),
    );
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            selected.isEmpty
                ? '${s.cardGrid} · ${rows.length}'
                : s.selectedItems(selected.length),
          ),
        ),
        body: AbsorbPointer(
          absorbing: busy,
          child: Column(
            children: [
              Row(
                children: [
                  if (narrow) all,
                  Expanded(
                    child: _SearchBox(
                      s.gridSearch,
                      (v) => setState(() {
                        query = v;
                        selected.clear();
                      }),
                    ),
                  ),
                  if (narrow)
                    PopupMenuButton<int>(
                      tooltip: s.sortBy,
                      initialValue: sort,
                      icon: Icon(
                        asc ? Icons.arrow_upward : Icons.arrow_downward,
                      ),
                      onSelected: changeSort,
                      itemBuilder: (_) => [
                        for (final (i, title) in titles.indexed)
                          PopupMenuItem(value: i, child: Text(title)),
                      ],
                    ),
                ],
              ),
              if (selected.isNotEmpty)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final (key, icon, label) in [
                        if (widget.decks.any(
                          (d) => d != widget.deck && !d.folder && !d.archived,
                        ))
                          ('move', Icons.drive_file_move_outline, s.move),
                        ('add', Icons.label_outline, s.addTags),
                        ('remove', Icons.label_off_outlined, s.removeTags),
                        ('copy', Icons.copy, s.copyCards),
                        ('delete', Icons.delete_outline, s.deleteButton),
                      ]) ...[
                        if (key == 'delete')
                          const SizedBox(height: 26, child: VerticalDivider()),
                        if (MediaQuery.sizeOf(context).width < 620 &&
                            key != 'move')
                          IconButton(
                            onPressed: () => apply(key),
                            tooltip: label,
                            icon: Icon(
                              icon,
                              color: key == 'delete'
                                  ? Theme.of(context).colorScheme.error
                                  : null,
                            ),
                          )
                        else
                          TextButton.icon(
                            style: key == 'delete'
                                ? TextButton.styleFrom(
                                    foregroundColor: Theme.of(context)
                                        .colorScheme
                                        .error,
                                  )
                                : null,
                            onPressed: () => apply(key),
                            icon: Icon(icon),
                            label: Text(label),
                          ),
                      ],
                    ],
                  ),
                ),
              if (busy) const LinearProgressIndicator(),
              if (!narrow)
                Row(
                  children: [
                    all,
                    for (final (i, title) in titles.indexed)
                      Expanded(
                        child: TextButton(
                          onPressed: () => changeSort(i),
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
                  itemBuilder: (ctx, i) {
                    final c = rows[i];
                    final due = c.dueAt == null
                        ? '—'
                        : MaterialLocalizations.of(ctx)
                              .formatShortDate(c.dueAt!.toLocal());
                    final grade = switch (c.reviews.lastOrNull?.rating) {
                      FlashcardRating.again => s.again,
                      FlashcardRating.hard => s.hard,
                      FlashcardRating.good => s.good,
                      FlashcardRating.easy => s.easy,
                      null => '—',
                    };
                    if (narrow) {
                      return CheckboxListTile(
                        controlAffinity: ListTileControlAffinity.leading,
                        value: selected.contains(c),
                        onChanged: (_) => toggle(c),
                        title: Text(
                          c.front,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.back,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              [...c.tags, due, grade].join(' · '),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      );
                    }
                    return InkWell(
                      onTap: () => toggle(c),
                      child: Row(
                        children: [
                          Checkbox(
                            value: selected.contains(c),
                            onChanged: (_) => toggle(c),
                          ),
                          for (final cell in [
                            c.front,
                            c.back,
                            c.tags.join(', '),
                            due,
                            grade,
                          ])
                            Expanded(
                              child: Text(
                                cell,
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
    );
  }
}
