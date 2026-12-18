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

List<FlashcardDeck> withInbox(List<FlashcardDeck> decks) => [
  decks.where((d) => d.inbox).firstOrNull ??
      FlashcardDeck(id: 'readcon-inbox', name: 'Inbox'),
  ...decks.where((d) => !d.inbox),
];

List<FlashcardDeck> importDeckPaths(
  List<FlashcardDeck> sources,
  List<FlashcardDeck> existing,
) {
  final added = <FlashcardDeck>[];
  for (final deck in sources) {
    final parts = deck.name
        .split('::')
        .map((n) => n.trim())
        .where((n) => n.isNotEmpty)
        .toList();
    String? parent;
    for (final name in parts.take(parts.isEmpty ? 0 : parts.length - 1)) {
      final found = [...existing, ...added]
          .where((d) => d.folder && d.parentId == parent && d.name == name)
          .firstOrNull;
      final folder =
          found ?? FlashcardDeck(name: name, type: 'folder', parentId: parent);
      if (found == null) added.add(folder);
      parent = folder.id;
    }
    final base = parts.lastOrNull ?? 'Deck';
    var name = base;
    var suffix = 2;
    while ([
      ...existing,
      ...added,
    ].any((d) => d.parentId == parent && d.name == name)) {
      name = '$base (${suffix++})';
    }
    deck
      ..name = name
      ..parentId = parent;
    added.add(deck);
  }
  return added;
}
