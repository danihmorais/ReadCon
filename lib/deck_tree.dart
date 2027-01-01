part of 'main.dart';

final List<String> _recentDeckDestinations = [];

extension DeckTree on FlashcardDeck {
  bool get folder => type == 'folder';
  String _displayName(BuildContext context) {
    if (inbox && name == 'Inbox') {
      return _appStrings(context).uiInbox;
    }
    if (!folder && parentId == null && name == 'Default') {
      return _appStrings(context).defaultDeck;
    }
    return name;
  }

  List<FlashcardDeck> ancestors(List<FlashcardDeck> decks) =>
      parentId == null ? [] : _DeckIndex(decks).ancestorsOf(this);

  String pathIn(List<FlashcardDeck> decks) =>
      [...ancestors(decks), this].map((d) => d.name).join('::');
  bool accepts(FlashcardDeck child, List<FlashcardDeck> decks) =>
      folder && this != child && !ancestors(decks).contains(child);
}

List<FlashcardDeck> orderedDecks(List<FlashcardDeck> decks) {
  final result = <FlashcardDeck>[];
  final seen = <String>{};
  final folders = {
    for (final deck in decks)
      if (deck.folder) deck.id,
  };
  final children = <String, List<FlashcardDeck>>{};
  final roots = <FlashcardDeck>[];
  for (final deck in decks) {
    final parent = deck.parentId;
    if (parent == null || parent == deck.id || !folders.contains(parent)) {
      roots.add(deck);
    } else {
      (children[parent] ??= []).add(deck);
    }
  }
  // Iterative preorder also handles deeply nested imported collections.
  // Visit disconnected components last, retaining the original sibling order.
  final stack = <FlashcardDeck>[];
  for (final root in roots.followedBy(decks)) {
    if (seen.contains(root.id)) continue;
    stack.add(root);
    while (stack.isNotEmpty) {
      final deck = stack.removeLast();
      if (!seen.add(deck.id)) continue;
      result.add(deck);
      final nested = children[deck.id];
      if (deck.folder && nested != null) stack.addAll(nested.reversed);
    }
  }
  return result;
}

String _availableName(
  List<FlashcardDeck> decks,
  String? parent,
  String base, [
  FlashcardDeck? except,
]) {
  final names = {
    for (final d in decks)
      if (d != except && d.parentId == parent) d.name.toLowerCase(),
  };
  var name = base;
  for (var i = 2; names.contains(name.toLowerCase()); i++) {
    name = '$base ($i)';
  }
  return name;
}

String _displayCardTag(String tag) =>
    tag.replaceAll(RegExp(r'\s*(?:::|\x1f)\s*'), ' › ');

String _trail(
  BuildContext context,
  FlashcardDeck d,
  List<FlashcardDeck> decks, [
  _DeckIndex? index,
]) => [...(index ?? _DeckIndex(decks)).ancestorsOf(d), d].map((e) => e._displayName(context)).join(' › ');

Future<String?> _chooseDestination(
  BuildContext context,
  List<FlashcardDeck> decks, {
  List<FlashcardDeck> moving = const [],
  int? movingCount,
  FlashcardDeck? source,
  Future<void> Function(String?)? create,
}) {
  final s = AppLocalizations.of(context)!;
  final count = movingCount ?? moving.length;
  final initial = _DeckIndex(decks);
  final expanded = <String>{
    for (final item in moving)
      ...initial.ancestorsOf(item).map((ancestor) => ancestor.id),
    if (source != null)
      ...initial.ancestorsOf(source).map((ancestor) => ancestor.id),
  };
  String? destination;
  var query = '';
  return showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, update) {
        final index = _DeckIndex(decks);
        final parents = {for (final deck in decks) deck.parentId};
        final movingSet = moving.toSet();
        final path = destination == null
            ? ''
            : destination == ''
            ? s.rootFolder
            : decks
                      .where((d) => d.id == destination)
                      .map((d) => _trail(context, d, decks, index))
                      .firstOrNull ??
                  '';
        final candidates = orderedDecks(decks).where(
          (d) =>
              !d.archived &&
              (source != null
                  ? d.folder || d != source
                  : d.folder &&
                      !movingSet.contains(d) &&
                      !index.ancestorsOf(d).any(movingSet.contains)),
        );
        final recent = candidates
            .where(
              (deck) =>
                  !deck.folder &&
                  _recentDeckDestinations.contains(deck.id),
            )
            .toList();
        Widget row(FlashcardDeck? d) {
          final folder = d == null || d.folder;
          final current = source == null
              ? moving.every((item) => item.parentId == d?.id)
              : source == d;
          final open = expanded.contains(d?.id);
          final hasChildren =
              d != null && parents.contains(d.id);
          final id = d?.id ?? '';
          void toggle() => update(() {
            if (!expanded.add(id)) expanded.remove(id);
          });
          return ListTile(
            selected: destination == id || destination == null && current,
            selectedTileColor: Theme.of(ctx).colorScheme.secondaryContainer,
            contentPadding: EdgeInsets.only(
              left: 12 + math.min(10, d == null ? 0 : index.ancestorsOf(d).length) * 14.0,
              right: 8,
            ),
            leading: folder && d != null && hasChildren && query.isEmpty
                ? IconButton(
                    onPressed: toggle,
                    icon: Icon(open ? Icons.expand_more : Icons.chevron_right),
                    tooltip: d.name,
                  )
                : Icon(folder ? Icons.folder_outlined : Icons.style_outlined),
            title: Text(
              d == null
                  ? s.rootFolder
                  : query.isEmpty
                  ? d._displayName(context)
                  : _trail(context, d, decks, index),
            ),
            subtitle: current
                ? Row(
                    children: [
                      const Icon(Icons.check, size: 16),
                      Expanded(child: Text(s.currentLocation)),
                    ],
                  )
                : null,
            trailing: folder && create != null
                ? IconButton(
                    tooltip: s.newFolderHere,
                    icon: const Icon(Icons.create_new_folder_outlined),
                    onPressed: () async {
                      await create(id.isEmpty ? null : id);
                      if (ctx.mounted) update(() => expanded.add(id));
                    },
                  )
                : null,
            enabled: !current || folder,
            onTap: folder && source != null || current && folder && d != null
                ? toggle
                : current
                ? null
                : () {
                    FocusScope.of(ctx).unfocus();
                    update(() => destination = id);
                  },
          );
        }

        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: FractionallySizedBox(
            heightFactor: 0.9,
            child: Column(
              children: [
                ListTile(
                  title: Text(
                    count > 0
                        ? '${s.moveTo} · ${s.selectedItems(count)}'
                        : s.moveTo,
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  trailing: CloseButton(onPressed: () => Navigator.pop(ctx)),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _SearchBox(
                    source == null ? s.searchFolders : s.searchDecks,
                    (v) => update(() {
                      query = v.trim().toLowerCase();
                      destination = null;
                    }),
                    autofocus: MediaQuery.sizeOf(ctx).width >= 900,
                  ),
                ),
                Expanded(
                  child: ListView(
                    children: [
                      if (query.isEmpty && recent.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.recentDestinations,
                                style: Theme.of(ctx).textTheme.labelLarge,
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  for (final item in recent)
                                    ActionChip(
                                      label: Text(_trail(context, item, decks, index)),
                                      onPressed: () => update(() => destination = item.id),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      if (source == null) row(null),
                      for (final d in candidates)
                        if (query.isNotEmpty
                            ? _trail(
                                context,
                                d,
                                decks,
                                index,
                              ).toLowerCase().contains(query)
                            : index
                                  .ancestorsOf(d)
                                  .every((p) => expanded.contains(p.id)))
                          row(d),
                    ],
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Tooltip(
                            message: path,
                            child: Text(
                              path,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        FilledButton(
                          onPressed: destination == null
                              ? null
                              : () {
                                  _recentDeckDestinations.remove(destination);
                                  _recentDeckDestinations.insert(0, destination!);
                                  if (_recentDeckDestinations.length > 5) {
                                    _recentDeckDestinations.removeLast();
                                  }
                                  Navigator.pop(ctx, destination);
                                },
                          child: Text(s.moveHere),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

void _offerUndo(
  BuildContext context,
  String message,
  Future<void> Function() undo,
) {
  final messenger = ScaffoldMessenger.of(context)..removeCurrentSnackBar();
  final notice = messenger.showTimedNotice(
      SnackBar(
        content: Text(message),
        action: SnackBarAction(
          label: AppLocalizations.of(context)!.undo,
          onPressed: () => unawaited(undo()),
        ),
      ),
    );
  if (context is StatefulElement && context.state is _UndoOwner) {
    (context.state as _UndoOwner)._trackUndo(notice);
  }
}

extension _FolderActions on _FlashcardsPageState {
  Future<void> moveDecks(
    List<FlashcardDeck> items, {
    String? destination,
  }) async {
    final decks = widget.decks;
    final target =
        destination ??
        await _chooseDestination(
          context,
          decks,
          moving: items,
          create: (id) => _createDeck(folder: true, parentId: id),
        );
    if (target == null || !mounted) return;
    final parent = decks.where((d) => d.id == target).firstOrNull;
    if (target.isNotEmpty &&
        (parent == null || !items.every((d) => parent.accepts(d, decks)))) {
      return;
    }
    final old = {
      for (final d in items)
        if (d.parentId != parent?.id) d: (d.parentId, d.name),
    };
    if (old.isEmpty) return;
    void apply() {
      for (final d in old.keys) {
        d.name = _availableName(decks, parent?.id, d.name, d);
        d.parentId = parent?.id;
      }
    }

    void revert() {
      old.forEach((d, v) {
        d.parentId = v.$1;
        d.name = v.$2;
      });
    }

    apply();
    try {
      await widget.onSave();
    } catch (e) {
      revert();
      if (mounted) _showError(e);
      return;
    }
    if (!mounted) return;
    refreshTree();
    final s = AppLocalizations.of(context)!;
    final names = {for (final d in old.keys) d: d.name};
    _offerUndo(
      context,
      s.movedTo(parent == null ? s.rootFolder : _trail(context, parent, decks)),
      () async {
        if (!mounted ||
            names.keys.any(
              (d) =>
                  !decks.contains(d) ||
                  d.name != names[d] ||
                  d.parentId != parent?.id,
            )) {
          return;
        }
        revert();
        try {
          await widget.onSave();
        } catch (e) {
          apply();
          if (mounted) _showError(e);
        }
        if (mounted) refreshTree();
      },
    );
  }
}

Future<bool> _moveCards(
  BuildContext context,
  List<FlashcardDeck> decks,
  FlashcardDeck source,
  Iterable<BookFlashcard> cards,
  Future<void> Function() save,
  VoidCallback refresh,
) async {
  final s = AppLocalizations.of(context)!;
  final selected = cards.toSet();
  final groups = {
    for (final c in selected)
      if (c.templateId == 'fields-v1') c.fields?['@group'],
  }..remove(null);
  final linked = source.cards
      .where(
        (c) =>
            !selected.contains(c) &&
            c.templateId == 'fields-v1' &&
            groups.contains(c.fields?['@group']),
      )
      .toList();
  if (linked.isNotEmpty) {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.move),
        content: Text(s.moveLinked(selected.length + linked.length)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.move),
          ),
        ],
      ),
    );
    if (!context.mounted || ok != true) return false;
    selected.addAll(linked);
  }
  final id = await _chooseDestination(
    context,
    decks,
    source: source,
    movingCount: selected.length,
  );
  if (!context.mounted || id == null) return false;
  final dest = decks
      .where((d) => d.id == id && !d.folder && !d.archived && d != source)
      .firstOrNull;
  if (dest == null || !decks.contains(source)) return false;
  final positions = {
    for (final (i, c) in source.cards.indexed)
      if (selected.contains(c)) c: i,
  };
  final ids = dest.cards.map((c) => c.id).toSet();
  if (positions.keys.any((c) => !ids.add(c.id))) {
    ScaffoldMessenger.of(context)
        .showTimedNotice(SnackBar(content: Text(s.duplicateId)));
    return false;
  }
  void apply() {
    source.cards.removeWhere(positions.containsKey);
    dest.cards.addAll(positions.keys);
  }

  void revert() {
    dest.cards.removeWhere(positions.containsKey);
    positions.forEach(
      (c, i) => source.cards.insert(math.min(i, source.cards.length), c),
    );
  }

  Future<bool> commit(VoidCallback rollback) async {
    try {
      await save();
      return true;
    } catch (e) {
      rollback();
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showTimedNotice(SnackBar(content: Text(s.flashcardSaveError(errorText(e)))));
      }
      return false;
    }
  }

  apply();
  if (!await commit(revert) || !context.mounted) return false;
  refresh();
  _offerUndo(context, s.movedTo(_trail(context, dest, decks)), () async {
    if (!context.mounted ||
        !decks.contains(source) ||
        !decks.contains(dest) ||
        !positions.keys.every(dest.cards.contains)) {
      return;
    }
    revert();
    await commit(apply);
    if (context.mounted) refresh();
  });
  return true;
}

List<FlashcardDeck> withInbox(List<FlashcardDeck> input) {
  // A repeated ID used to hide the later deck, including a second Inbox.
  // Keep existing references pointing to the first occurrence.
  final ids = <String>{};
  final decks = <FlashcardDeck>[];
  for (final deck in input) {
    if (deck.id.isNotEmpty && ids.add(deck.id)) {
      decks.add(deck);
    } else {
      final copy = FlashcardDeck(
        name: deck.name,
        type: deck.type,
        settings: deck.settings,
        parentId: deck.parentId,
        description: deck.description,
        frontTemplate: deck.frontTemplate,
        backTemplate: deck.backTemplate,
        cards: deck.cards,
        createdAt: deck.createdAt,
      );
      ids.add(copy.id);
      decks.add(copy);
    }
  }
  // Break only cycles. Keep missing parent IDs for recoverable records.
  final folders = {
    for (final deck in decks)
      if (deck.folder) deck.id: deck,
  };
  final checked = <String>{};
  for (final deck in decks) {
    if (deck.inbox) deck.parentId = null;
    if (checked.contains(deck.id)) continue;
    final path = <String>{};
    var current = deck;
    while (path.add(current.id)) {
      final parent = folders[current.parentId];
      if (parent == null) break;
      if (path.contains(parent.id)) {
        current.parentId = null;
        break;
      }
      if (checked.contains(parent.id)) break;
      current = parent;
    }
    checked.addAll(path);
  }

  // Recover paths saved as a single name by older imports, keeping card IDs.
  final separator = RegExp(r'::|\x1f');
  final roots = decks.where((d) => !d.folder && !d.inbox && d.parentId == null);
  final prefixes = {
    for (final d in roots)
      if (d.name.contains(separator)) d.name.split(separator).first.trim(),
  };
  final flat = roots
      .where((d) => d.name.contains(separator) || prefixes.contains(d.name))
      .toSet();
  final kept = decks.where((d) => !d.inbox && !flat.contains(d)).toList();
  return [
    decks.where((d) => d.inbox).firstOrNull ??
        FlashcardDeck(id: 'readcon-inbox', name: 'Inbox'),
    ...kept,
    ...importDeckPaths(flat.toList(), kept),
  ];
}

// Rebuild once per view so drag, rename and undo never reuse stale parents.
class _DeckIndex {
  _DeckIndex(this.decks);
  final List<FlashcardDeck> decks;
  late final folders = {
    for (final d in decks)
      if (d.folder) d.id: d,
  };

  List<FlashcardDeck> ancestorsOf(FlashcardDeck deck) {
    final chain = <FlashcardDeck>[];
    final seen = {deck.id};
    var parent = deck.parentId;
    while (parent != null && seen.add(parent)) {
      final item = folders[parent];
      if (item == null) break;
      chain.add(item);
      parent = item.parentId;
    }
    return chain.reversed.toList();
  }

  bool inFolder(FlashcardDeck deck, FlashcardDeck? folder) =>
      folder == null || ancestorsOf(deck).contains(folder);

  List<FlashcardDeck> scope(FlashcardDeck? folder) => decks
      .where(
        (d) =>
            !d.folder &&
            !d.archived &&
            inFolder(d, folder),
      )
      .toList();
}

List<FlashcardDeck> studyScope(
  List<FlashcardDeck> decks,
  FlashcardDeck? folder,
) => _DeckIndex(decks).scope(folder);

List<StudyTarget> scopeQueue(List<FlashcardDeck> decks, DateTime now) {
  final due = <StudyTarget>[], fresh = <StudyTarget>[];
  for (final deck in decks) {
    final ids = deck.session(now);
    if (ids.isEmpty) continue;
    final newIds = {for (final card in deck.cards) if (card.isNew) card.id};
    for (final id in ids) {
      (newIds.contains(id) ? fresh : due).add(StudyTarget(deck, id));
    }
  }
  return [...due, ...fresh];
}

List<FlashcardDeck> importDeckPaths(
  List<FlashcardDeck> sources,
  List<FlashcardDeck> existing,
) {
  final added = <FlashcardDeck>[];
  final paths = {
    for (final deck in sources)
      deck: deck.name
          .split(RegExp(r'::|\x1f'))
          .map((n) => n.trim())
          .where((n) => n.isNotEmpty)
          .toList(),
  };
  // A parent in Anki can also hold cards. Keep those inside its folder.
  final branches = <String>{
    for (final entry in paths.entries)
      for (var i = 1; i < entry.value.length + (entry.key.folder ? 1 : 0); i++)
        entry.value.take(i).join('::'),
  };
  final folders = {
    for (final d in existing)
      if (d.folder) (d.parentId, d.name): d,
  };
  final names = {for (final d in existing) (d.parentId, d.name)};
  String unique(String? parent, String base) {
    var name = base;
    var suffix = 2;
    while (!names.add((parent, name))) {
      name = '$base (${suffix++})';
    }
    return name;
  }

  for (final deck in sources) {
    final parts = paths[deck]!;
    final branch = branches.contains(parts.join('::'));
    String? parent;
    for (final name in parts.take(
      branch ? parts.length : math.max(0, parts.length - 1),
    )) {
      final folder = folders.putIfAbsent((parent, name), () {
        final value = FlashcardDeck(
          name: unique(parent, name),
          type: 'folder',
          parentId: parent,
        );
        added.add(value);
        return value;
      });
      parent = folder.id;
    }
    if (deck.folder) continue;
    deck
      ..name = unique(parent, branch ? appMessages.generalDeckName : parts.lastOrNull ?? appMessages.untitledDeck)
      ..parentId = parent;
    added.add(deck);
  }
  return added;
}

Future<({List<FlashcardDeck> decks, int count})> saveImportedDecks(
  List<FlashcardDeck> sources,
  List<FlashcardDeck> existing,
  Future<void> Function() save,
) async {
  final count = sources.fold<int>(0, (total, d) => total + d.cards.length);
  final index = <(String, int), (FlashcardDeck, int)>{};
  if (sources.any((d) => d.cards.any((c) => c.ankiGuid != null))) {
    for (final deck in existing) {
      for (final (i, card) in deck.cards.indexed) {
        final guid = card.ankiGuid;
        if (guid != null && guid.isNotEmpty) {
          index.putIfAbsent((guid, card.ankiOrdinal), () => (deck, i));
        }
      }
    }
  }
  final previous = <FlashcardDeck, List<BookFlashcard>>{};
  final fresh = <FlashcardDeck>[];
  final added = <FlashcardDeck>[];
  try {
    for (final source in sources) {
      final targets = <FlashcardDeck>{};
      final unmatched = <BookFlashcard>[];
      for (final card in source.cards) {
        final guid = card.ankiGuid;
        final match = guid == null ? null : index[(guid, card.ankiOrdinal)];
        if (match == null) {
          unmatched.add(card);
          continue;
        }
        final (deck, i) = match;
        targets.add(deck);
        previous.putIfAbsent(deck, () => List.of(deck.cards));
        deck.cards[i] = BookFlashcard.fromJson({
          ...deck.cards[i].toJson(),
          'front': card.front,
          'back': card.back,
          'type': card.type,
          'tags': card.tags,
          'media': card.media.map((item) => item.toJson()).toList(),
          'updatedAt': DateTime.now().millisecondsSinceEpoch,
        });
      }
      if (targets.isEmpty) {
        if (source.cards.isNotEmpty || !existing.any((d) =>
            d.folder == source.folder && d.pathIn(existing) == source.name.replaceAll('\x1f', '::'))) {
          fresh.add(source);
        }
      } else if (targets.length == 1) {
        targets.single.cards.addAll(unmatched);
      } else if (unmatched.isNotEmpty) {
        source.cards
          ..clear()
          ..addAll(unmatched);
        fresh.add(source);
      }
    }
    added.addAll(importDeckPaths(fresh, existing));
    existing.addAll(added);
    await save();
    return (decks: [...previous.keys, ...added], count: count);
  } catch (_) {
    existing.removeWhere(added.contains);
    previous.forEach((deck, cards) {
      deck.cards
        ..clear()
        ..addAll(cards);
    });
    rethrow;
  }
}
