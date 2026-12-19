part of 'main.dart';

extension DeckTree on FlashcardDeck {
  bool get folder => type == 'folder';
  List<FlashcardDeck> ancestors(List<FlashcardDeck> decks) {
    final chain = <FlashcardDeck>[];
    final seen = {id};
    var parent = parentId;
    while (parent != null && seen.add(parent)) {
      final item = decks.where((d) => d.folder && d.id == parent).firstOrNull;
      if (item == null) break;
      chain.insert(0, item);
      parent = item.parentId;
    }
    return chain;
  }

  String pathIn(List<FlashcardDeck> decks) =>
      [...ancestors(decks), this].map((d) => d.name).join('::');
  bool accepts(FlashcardDeck child, List<FlashcardDeck> decks) =>
      folder && this != child && !ancestors(decks).contains(child);
}

List<FlashcardDeck> orderedDecks(List<FlashcardDeck> decks) {
  final result = <FlashcardDeck>[];
  final seen = <String>{};
  void visit(FlashcardDeck deck) {
    if (!seen.add(deck.id)) return;
    result.add(deck);
    if (deck.folder) {
      for (final child in decks.where((d) => d.parentId == deck.id)) {
        visit(child);
      }
    }
  }

  for (final d in decks.where((d) => d.ancestors(decks).isEmpty)) {
    visit(d);
  }
  for (final d in decks) {
    visit(d);
  }
  return result;
}

extension _FolderActions on _FlashcardsPageState {
  Future<void> moveDeck(FlashcardDeck deck) async {
    final target = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Mover para'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, ''),
            child: const Text('Raiz'),
          ),
          for (final d in orderedDecks(widget.decks))
            if (d.accepts(deck, widget.decks))
              SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, d.id),
                child: Text(d.pathIn(widget.decks)),
              ),
        ],
      ),
    );
    if (target == null || !mounted) return;
    final old = deck.parentId;
    deck.parentId = target.isEmpty ? null : target;
    try {
      await widget.onSave();
    } catch (e) {
      deck.parentId = old;
      if (mounted) _showError(e);
    }
    if (mounted) refreshTree();
  }
}

List<FlashcardDeck> withInbox(List<FlashcardDeck> decks) {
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

List<FlashcardDeck> studyScope(
  List<FlashcardDeck> decks,
  FlashcardDeck? folder,
) => decks
    .where(
      (d) =>
          !d.folder &&
          !d.archived &&
          (folder == null || d.ancestors(decks).contains(folder)),
    )
    .toList();

List<StudyTarget> scopeQueue(List<FlashcardDeck> decks, DateTime now) {
  final due = <StudyTarget>[], fresh = <StudyTarget>[];
  for (final deck in decks) {
    final ids = deck.session(now).toSet();
    for (final card in deck.cards) {
      if (ids.contains(card.id)) {
        (card.isNew ? fresh : due).add(StudyTarget(deck, card.id));
      }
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
      ..name = unique(parent, branch ? 'Geral' : parts.lastOrNull ?? 'Deck')
      ..parentId = parent;
    added.add(deck);
  }
  return added;
}
