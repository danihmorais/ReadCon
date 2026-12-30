part of 'main.dart';

String cardListText(String raw) {
  final text = raw.replaceAllMapped(
    RegExp(r'\{\{c\d+::(.*?)(?:::[^}]*)?\}\}', dotAll: true),
    (m) => m[1]!,
  );
  if (!text.contains(RegExp(r'<|&|\[sound:', caseSensitive: false))) {
    return text.trim();
  }
  return _visibleText(
    text
        .replaceAll(RegExp(r'<img\b[^>]*>', caseSensitive: false), ' 🖼 ')
        .replaceAll(RegExp(r'\[sound:[^\]]+\]', caseSensitive: false), ' 🎵 '),
  );
}

void _undoCards(
  BuildContext context,
  FlashcardDeck deck,
  Map<BookFlashcard, int> removed,
  Future<void> Function() save,
  VoidCallback refresh,
) {
  final s = _appStrings(context);
  final ids = removed.keys.map((c) => c.id).toSet();
  _offerUndo(context, '${s.cardsRemoved} · ${removed.length}', () async {
    if (!context.mounted || deck.cards.any((c) => ids.contains(c.id))) return;
    for (final entry in removed.entries) {
      deck.cards.insert(math.min(deck.cards.length, entry.value), entry.key);
    }
    refresh();
    try {
      await save();
    } catch (e) {
      deck.cards.removeWhere(removed.containsKey);
      if (context.mounted) {
        refresh();
        ScaffoldMessenger.of(context)
            .showTimedNotice(SnackBar(content: Text(s.flashcardSaveError(errorText(e)))));
      }
    }
  });
}

List<BookFlashcard> gridCards(
  FlashcardDeck deck,
  String filter,
  int column,
  bool ascending, {
  Map<String, String>? textCache,
}) {
  final cache = textCache ?? <String, String>{};
  String clean(String raw) => cache.putIfAbsent(raw, () => cardListText(raw));
  final terms = filter.toLowerCase().split(RegExp(r'\s+'));
  final list = deck.cards.where((c) {
    if (filter.trim().isEmpty) return true;
    final value = [
      clean(c.front),
      clean(c.back),
      ...c.tags,
      c.reviews.lastOrNull?.rating.name ?? '',
    ].join(' ').toLowerCase();
    return terms.every(value.contains);
  }).toList();
  list.sort((a, b) {
    final order = switch (column) {
      0 => clean(a.front).compareTo(clean(b.front)),
      1 => clean(a.back).compareTo(clean(b.back)),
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
  const _Grid(this.deck, this.save, this.decks, this.saveCard, this.edit);
  final Future<void> Function(FlashcardDeck, int)? saveCard;
  final Future<void> Function(BookFlashcard) edit;
  final List<FlashcardDeck> decks;
  final FlashcardDeck deck;
  final Future<void> Function() save;
  @override
  State<_Grid> createState() => _GridState();
}

class _GridState extends State<_Grid> with _UndoOwner<_Grid> {
  final _textCache = <String, String>{};
  String _clean(String raw) =>
      _textCache.putIfAbsent(raw, () => cardListText(raw));
  final selected = <BookFlashcard>{};
  String query = '';
  int get sort => widget.deck.gridColumn;
  bool get asc => widget.deck.gridAscending;
  bool busy = false;

  Future<void> changeSort(int column) async {
    final previous = (sort, asc);
    final ascending = column != sort || !asc;
    setState(() => widget.deck.settings = {
      ...widget.deck.settings,
      'gridColumn': column,
      'gridAscending': ascending,
    });
    try {
      await widget.save();
    } catch (error) {
      if ((sort, asc) == (column, ascending)) {
        widget.deck.settings['gridColumn'] = previous.$1;
        widget.deck.settings['gridAscending'] = previous.$2;
      }
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(content: Text(AppLocalizations.of(context)!.flashcardSaveError(errorText(error)))),
        );
      }
    }
  }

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
        barrierDismissible: false,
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
      if (mounted && action == 'delete') {
        _undoCards(
          context,
          widget.deck,
          {
            for (final (i, c) in old.indexed)
              if (selected.contains(c)) c: i,
          },
          widget.save,
          () => setState(() {}),
        );
      } else if (mounted && action == 'copy') {
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(
              '${s.cardsCopied} · ${selected.length} · ${widget.deck._displayName(context)}',
            ),
          ),
        );
      }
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
            .showTimedNotice(SnackBar(content: Text(errorText(e))));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      if (_textCache.length > widget.deck.cards.length * 2 + 32) {
        _textCache.clear();
      }
      final rows = gridCards(
        widget.deck,
        query,
        sort,
        asc,
        textCache: _textCache,
      );
      final selectedVisible = rows.where(selected.contains).length;
      final hiddenSelected = selected.length - selectedVisible;
      final s = AppLocalizations.of(context)!;
      final titles = [
        s.cardSideA,
        s.cardSideB,
        s.tagsLabel,
        s.dueDate,
        s.gradeLabel,
      ];
      final narrow = box.maxWidth < 940;
      void toggle(BookFlashcard c) => setState(() {
        if (!selected.add(c)) selected.remove(c);
      });
      final all = Checkbox(
        value: rows.isNotEmpty && selectedVisible == rows.length,
        onChanged: (v) => setState(() {
          if (v == true) {
            selected.addAll(rows);
          } else {
            selected.removeAll(rows);
          }
        }),
      );
      return PopScope(
        canPop: !busy,
        child: Scaffold(
          appBar: AppBar(
            leading: selected.isEmpty
                ? null
                : CloseButton(
                    onPressed: busy ? null : () => setState(selected.clear),
                  ),
            actions: selected.isEmpty
                ? _infoActions(context)
                : [
                    for (final (key, icon, label) in [
                      if (widget.decks.any(
                        (d) => d != widget.deck && !d.folder && !d.archived,
                      ))
                        ('move', Icons.drive_file_move_outline, s.move),
                      ('add', Icons.label_outline, s.addTags),
                      ('remove', Icons.label_off_outlined, s.removeTags),
                      ('copy', Icons.copy, s.copyCards),
                      ('delete', Icons.delete_outline, s.deleteButton),
                    ])
                      if (key == 'move' || key == 'delete' || !narrow)
                        IconButton(
                          tooltip: label,
                          icon: Icon(icon),
                          onPressed: busy ? null : () => apply(key),
                        ),
                    if (narrow)
                      PopupMenuButton<String>(
                        enabled: !busy,
                        tooltip: MaterialLocalizations.of(context)
                            .moreButtonTooltip,
                        onSelected: apply,
                        itemBuilder: (_) => [
                          _action('add', Icons.label_outline, s.addTags),
                          _action(
                            'remove',
                            Icons.label_off_outlined,
                            s.removeTags,
                          ),
                          _action('copy', Icons.copy, s.copyCards),
                        ],
                      ),
                    ..._infoActions(context),
                  ],
            title: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  selected.isEmpty
                      ? '${s.cardGrid} · ${rows.length}'
                      : s.selectedItems(selected.length),
                ),
                if (hiddenSelected > 0)
                  Text(
                    s.selectedHidden(hiddenSelected),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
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
                      Future<void> open() async {
                        if (selected.isNotEmpty) {
                          toggle(c);
                          return;
                        }
                        await widget.edit(c);
                        if (mounted) setState(() {});
                      }

                      final due = c.dueAt == null
                          ? ''
                          : MaterialLocalizations.of(ctx)
                                .formatShortDate(c.dueAt!.toLocal());
                      final rating = c.reviews.lastOrNull?.rating;
                      final grade = switch (rating) {
                        FlashcardRating.again => s.again,
                        FlashcardRating.hard => s.hard,
                        FlashcardRating.good => s.good,
                        FlashcardRating.easy => s.easy,
                        null => '',
                      };
                      final gradeColor = switch (rating) {
                        FlashcardRating.again => _gradeColors(context)[0],
                        FlashcardRating.hard => _gradeColors(context)[1],
                        FlashcardRating.good => _gradeColors(context)[2],
                        FlashcardRating.easy => _gradeColors(context)[3],
                        null => Theme.of(context).colorScheme.outline,
                      };

                      final star = _FavoriteButton(c.favorite, () async {
                        setState(() => busy = true);
                        try {
                          await _toggleCardFavorite(
                            context, c, widget.deck, widget.save, widget.saveCard,
                          );
                        } finally {
                          if (mounted) setState(() => busy = false);
                        }
                      });
                      if (narrow) {
                        return ListTile(
                          trailing: star,
                          onTap: open,
                          onLongPress: () => toggle(c),
                          leading: Checkbox(
                            value: selected.contains(c),
                            onChanged: (_) => toggle(c),
                          ),
                          title: Text(
                            _clean(c.front),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (_clean(c.back).trim().isNotEmpty)
                                Text(
                                  _clean(c.back),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              if (c.tags.isNotEmpty || due.isNotEmpty || grade.isNotEmpty)
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 2,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    for (final tag in c.tags)
                                      Chip(
                                        label: Text(_displayCardTag(tag)),
                                        visualDensity: VisualDensity.compact,
                                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        padding: EdgeInsets.zero,
                                      ),
                                    if (due.isNotEmpty)
                                      Text(
                                        due,
                                        style: Theme.of(ctx).textTheme.bodySmall,
                                      ),
                                    if (grade.isNotEmpty)
                                      Chip(
                                        label: Text(grade),
                                        backgroundColor: gradeColor.withValues(alpha: 0.16),
                                        side: BorderSide(color: gradeColor.withValues(alpha: 0.5)),
                                        visualDensity: VisualDensity.compact,
                                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        padding: EdgeInsets.zero,
                                      ),
                                  ],
                                ),
                            ],
                          ),
                        );
                      }
                      return InkWell(
                        onTap: open,
                        onLongPress: () => toggle(c),
                        child: Row(
                          children: [
                            Checkbox(
                              value: selected.contains(c),
                              onChanged: (_) => toggle(c),
                            ),
                            star,
                            for (final cell in [
                              _clean(c.front),
                              _clean(c.back),
                              c.tags.map(_displayCardTag).join(', '),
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
    },
  );
}
