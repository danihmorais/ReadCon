part of 'main.dart';

class FlashcardsPage extends StatefulWidget {
  const FlashcardsPage({
    super.key,
    required this.decks,
    required this.onSave,
    this.onReview,
    this.onDeckSave,
    this.folder,
    this.warnings = const [],
    this.savePreference,
    this.restoredOrder,
    this.frame,
  });
  final FlashcardDeck? folder;
  final List<Widget> warnings;
  final Future<void> Function(String, Object)? savePreference;
  final int? restoredOrder;
  final Widget Function(Widget body, HomeTabMenu? menu, VoidCallback? statistics)? frame;
  final List<FlashcardDeck> decks;
  final Future<void> Function() onSave;
  final Future<void> Function(FlashcardDeck, int)? onReview;
  final Future<void> Function(FlashcardDeck)? onDeckSave;

  @override
  State<FlashcardsPage> createState() => _FlashcardsPageState();
}

enum _CollectionAction { importPackage, exportPackage, restoreJson, saveJson }

/// Actions of the current tab, merged into the top bar's single overflow menu.
/// Values must not be Strings: those identify the general entries.
class HomeTabMenu {
  const HomeTabMenu({
    required this.items,
    required this.onSelected,
    this.onOpened,
    this.onClosed,
  });
  final List<PopupMenuEntry<Object>> items;
  final ValueChanged<Object> onSelected;
  final VoidCallback? onOpened, onClosed;
}

class _FlashcardsPageState extends State<FlashcardsPage> with _UndoOwner<FlashcardsPage> {
  bool showArchived = false;
  final _stats = Expando<DeckSummary>();
  final _searchText = Expando<({String front, String back, List<String> text})>();
  Timer? _searchTimer;
  int _searchRequest = 0;

  void _invalidateStats() {
    if (!mounted) return;
    for (final deck in widget.decks) {
      _stats[deck] = null;
    }
  }

  @override
  void didUpdateWidget(FlashcardsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.restoredOrder != null && widget.restoredOrder != oldWidget.restoredOrder) {
      order = widget.restoredOrder!;
      _changedOrder = true;
    }
    if (!identical(oldWidget.decks, widget.decks)) _invalidateStats();
  }

  Future<void> _persistReview(FlashcardDeck deck, int cardIndex) async {
    try {
      await (widget.onReview?.call(deck, cardIndex) ?? widget.onSave());
    } finally {
      _stats[deck] = null;
    }
  }

  Future<void> _persistDeck(FlashcardDeck deck) async {
    try {
      await (widget.onDeckSave?.call(deck) ?? widget.onSave());
    } finally {
      _stats[deck] = null;
    }
  }

  Future<void> _persist() async {
    _invalidateStats();
    try {
      await widget.onSave();
    } finally {
      _invalidateStats();
    }
  }

  String _searchInput = '';

  void _search(String value) {
    _searchInput = value;
    _searchTimer?.cancel();
    final request = ++_searchRequest;
    Future<void> apply() async {
      final needle = value.trim().toLowerCase();
      if (needle.isNotEmpty) {
        final hierarchy = _DeckIndex(widget.decks.toList());
        for (final deck in hierarchy.decks) {
          if (!mounted || request != _searchRequest) return;
          if (deck.loaded || deck.archived != showArchived ||
              !hierarchy.inFolder(deck, widget.folder) ||
              deck._displayName(context).toLowerCase().contains(needle) ||
              deck.name.toLowerCase().contains(needle) ||
              deck.description.toLowerCase().contains(needle)) {
            continue;
          }
          // Move deferred decoding out of build and yield between decks.
          if (deck.cards.isNotEmpty) await Future<void>.delayed(Duration.zero);
        }
      }
      if (mounted && request == _searchRequest) setState(() => query = value);
    }
    if (value.trim().isEmpty) {
      unawaited(apply());
    } else {
      _searchTimer = Timer(const Duration(milliseconds: 120), () {
        unawaited(apply().catchError((Object error) {
          if (mounted && request == _searchRequest) _showError(error);
        }));
      });
    }
  }

  bool _contains(BookFlashcard card, String value) {
    var entry = _searchText[card];
    if (entry == null || entry.front != card.front || entry.back != card.back) {
      entry = (
        front: card.front,
        back: card.back,
        text: [
          cardListText(card.front).toLowerCase(),
          cardListText(card.back).toLowerCase(),
        ],
      );
      _searchText[card] = entry;
    }
    return entry.text.any((text) => text.contains(value)) ||
        card.tags.any((tag) => tag.toLowerCase().contains(value));
  }

  final selected = <FlashcardDeck>{};
  int order = 0;
  bool _changedOrder = false;
  @override
  void initState() {
    super.initState();
    unawaited(_loadOrder());
  }

  Future<void> _loadOrder() async {
    try {
      final value = (await PreferencesStore.getInstance()).getInt(_deckOrderKey);
      if (mounted &&
          !_changedOrder &&
          value != null &&
          value >= 0 &&
          value <= 2) {
        setState(() => order = value);
      }
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  Future<void> _changeOrder(int value) async {
    setState(() {
      order = value;
      _changedOrder = true;
    });
    try {
      if (widget.savePreference case final save?) {
        await save(_deckOrderKey, value);
      } else {
        await (await PreferencesStore.getInstance()).setInt(_deckOrderKey, value);
      }
    } catch (e) {
      if (mounted) _showError(e);
    }
  }

  void refreshTree() => setState(selected.clear);
  void selectDeck(FlashcardDeck d) => setState(() {
    if (!selected.add(d)) selected.remove(d);
  });
  Future<void> _toggleSetting(List<FlashcardDeck> items, String key) async {
    final old = {for (final d in items) d: d.settings};
    for (final d in items) {
      d.settings = {...d.settings, key: d.settings[key] != true};
    }
    try {
      await (items.length == 1 ? _persistDeck(items.single) : _persist());
    } catch (e) {
      old.forEach((d, v) => d.settings = v);
      if (mounted) _showError(e);
    }
    if (mounted) refreshTree();
  }

  String query = '';

  final _ratings = <int>{};

  Future<void> _reviewRatings(List<FlashcardDeck> decks) async {
    final queue = ratingTargets(decks, _ratings);
    if (queue.isEmpty) return;
    final scope = widget.folder == null ? 'library' : 'folder.${widget.folder!.id}';
    await launchStudy(
      context,
      decks,
      queue,
      'rating.$scope.${(_ratings.toList()..sort()).join()}',
      _persist,
      onReview: _persistReview,
    );
    if (mounted) setState(_invalidateStats);
  }

  Future<void> _review(List<FlashcardDeck> decks) async {
    if (decks.isEmpty) return;
    await launchStudy(
      context,
      decks,
      scopeQueue(decks, DateTime.now()),
      widget.folder == null ? 'library' : 'folder.${widget.folder!.id}',
      _persist,
      onReview: _persistReview,
    );
    if (mounted) setState(_invalidateStats);
  }

  Future<void> _createDeck({bool folder = false, String? parentId}) async {
    final name = TextEditingController();
    final description = TextEditingController();
    Future<void> cancel(BuildContext dialogContext) async {
      if ((name.text.trim().isNotEmpty ||
              description.text.trim().isNotEmpty) &&
          !await _confirmEditorDiscard(dialogContext)) {
        return;
      }
      if (dialogContext.mounted) Navigator.pop(dialogContext, false);
    }
    try {
      final accepted = await _editorDialog<bool>(
        context: context,
        onBack: cancel,
        builder: (dialogContext) => AlertDialog(
          scrollable: true,
          title: Text(
            folder
                ? AppLocalizations.of(context)!.newFolder
                : AppLocalizations.of(context)!.createFlashcardDeck,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                onSubmitted: (v) {
                  if (v.trim().isNotEmpty) Navigator.pop(dialogContext, true);
                },
                autofocus: true,
                decoration: InputDecoration(
                  labelText: folder ? _appStrings(context).uiFolderName : AppLocalizations.of(context)!.deckName,
                ),
              ),
              TextField(
                controller: description,
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context)!.deckDescription,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => cancel(dialogContext),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            _RequiredTextButton(name, _appStrings(context).createButton),
          ],
        ),
      );
      if (!mounted || accepted != true || name.text.trim().isEmpty) return;
      final deck = FlashcardDeck(
        type: folder ? "folder" : "basic",
        parentId: parentId,
        name: _availableName(widget.decks, parentId, name.text.trim()),
        description: description.text.trim(),
      );
      widget.decks.add(deck);
      try {
        await _persist();
      } catch (_) {
        widget.decks.remove(deck);
        rethrow;
      }
      if (mounted) {
        setState(() {
          showArchived = false;
        });
      }
    } catch (error) {
      if (mounted) _showError(error);
    } finally {
      name.dispose();
      description.dispose();
    }
  }

  Future<void> _openDeck(FlashcardDeck deck) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        settings: RouteSettings(arguments: deck),
        builder: (_) => deck.folder
            ? FlashcardsPage(
                decks: widget.decks,
                onSave: _persist,
                onReview: _persistReview,
                onDeckSave: _persistDeck,
                warnings: widget.warnings,
                savePreference: widget.savePreference,
                frame: widget.frame,
                folder: deck,
              )
            : FlashcardDeckPage(
                deck: deck,
                decks: widget.decks,
                onSave: _persist,
                onReview: _persistReview,
                onDeckSave: _persistDeck,
              ),
      ),
    );
    if (!mounted) return;
    setState(_invalidateStats);
    if (deck.folder) {
      _changedOrder = false;
      await _loadOrder();
    }
  }

  Future<void> _editDeck(FlashcardDeck deck) async {
    final displayed = deck._displayName(context);
    final name = TextEditingController(text: displayed);
    final description = TextEditingController(text: deck.description);
    Future<void> cancel(BuildContext dialogContext) async {
      if ((name.text.trim() != displayed ||
              description.text.trim() != deck.description) &&
          !await _confirmEditorDiscard(dialogContext)) {
        return;
      }
      if (dialogContext.mounted) Navigator.pop(dialogContext, false);
    }
    try {
      final accepted = await _editorDialog<bool>(
        context: context,
        onBack: cancel,
        builder: (dialogContext) => AlertDialog(
          scrollable: true,
          title: Text(
            deck.folder
                ? AppLocalizations.of(context)!.renameFolder
                : AppLocalizations.of(context)!.editFlashcardDeck,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                onSubmitted: (v) {
                  if (v.trim().isNotEmpty) Navigator.pop(dialogContext, true);
                },
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context)!.deckName,
                ),
              ),
              TextField(
                controller: description,
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context)!.deckDescription,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => cancel(dialogContext),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            _RequiredTextButton(name, _appStrings(context).saveButton),
          ],
        ),
      );
      if (!mounted || accepted != true || name.text.trim().isEmpty) return;
      final oldName = deck.name;
      final oldDescription = deck.description;
      deck
        ..name = _availableName(
          widget.decks,
          deck.parentId,
          name.text.trim() == displayed ? oldName : name.text.trim(),
          deck,
        )
        ..description = description.text.trim();
      try {
        await _persistDeck(deck);
      } catch (_) {
        deck
          ..name = oldName
          ..description = oldDescription;
        rethrow;
      }
      if (mounted) setState(_invalidateStats);
    } catch (error) {
      if (mounted) _showError(error);
    } finally {
      name.dispose();
      description.dispose();
    }
  }

  Future<void> _deleteSelected() async {
    final hierarchy = _DeckIndex(widget.decks);
    final s = AppLocalizations.of(context)!;
    final items = {
      for (final (i, d) in widget.decks.indexed)
        if (selected.contains(d) && !d.inbox && !d.folder) d: i,
    };
    if (items.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.deleteButton),
        content: SingleChildScrollView(
          child: Text(
            [
              s.deleteBatch(items.length),
              for (final d in items.keys)
                '${_trail(context, d, widget.decks, hierarchy)} · ${s.deckCardCount(d.cards.length)}',
            ].join('\n'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.deleteButton),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    void remove() => widget.decks.removeWhere(items.containsKey);
    void restore() => items.forEach(
      (d, i) => widget.decks.insert(math.min(i, widget.decks.length), d),
    );
    remove();
    try {
      await _persist();
    } catch (e) {
      restore();
      if (mounted) _showError(e);
      return;
    }
    if (!mounted) return;
    refreshTree();
    _offerUndo(context, s.deleteBatchDone, () async {
      if (!mounted || items.keys.any(widget.decks.contains)) return;
      restore();
      try {
        await _persist();
      } catch (e) {
        remove();
        if (mounted) _showError(e);
      }
      if (mounted) refreshTree();
    });
  }

  Future<void> _deleteDeck(FlashcardDeck deck) async {
    final strings = AppLocalizations.of(context)!;
    final children = widget.decks.where((d) => d.parentId == deck.id).toList();
    final folders = children.where((d) => d.folder).length;
    final parent = deck.ancestors(widget.decks).lastOrNull;
    final path = parent == null
        ? strings.rootFolder
        : _trail(context, parent, widget.decks);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          deck.folder
              ? strings.deleteFolder
              : AppLocalizations.of(context)!.deleteFlashcardDeck,
        ),
        content: Text(
          deck.folder
              ? strings.folderImpact(children.length - folders, folders, path)
              : AppLocalizations.of(context)!.deleteFlashcardDeckConfirmation(
                  deck._displayName(context),
                  deck.cards.length,
                ) + strings.linkedSectionsWarning,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(AppLocalizations.of(context)!.deleteButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || !widget.decks.contains(deck)) return;
    final index = widget.decks.indexOf(deck);
    final names = {for (final child in children) child: child.name};
    void remove() {
      widget.decks.remove(deck);
      for (final d in children) {
        d.name = _availableName(widget.decks, deck.parentId, d.name, d);
        d.parentId = deck.parentId;
      }
    }

    void restore() {
      widget.decks.insert(math.min(index, widget.decks.length), deck);
      for (final d in children) {
        d.parentId = deck.id;
        d.name = names[d]!;
      }
    }

    remove();
    try {
      await _persist();
    } catch (e) {
      restore();
      if (mounted) _showError(e);
      return;
    }
    if (!mounted) return;
    refreshTree();
    _offerUndo(
      context,
      deck.folder ? strings.folderRemoved : strings.deckRemoved,
      () async {
        if (!mounted ||
            widget.decks.any((d) => d.id == deck.id) ||
            children.any(
              (d) => !widget.decks.contains(d) || d.parentId != deck.parentId,
            )) {
          return;
        }
        restore();
        try {
          await _persist();
        } catch (e) {
          remove();
          if (mounted) _showError(e);
        }
        if (mounted) refreshTree();
      },
    );
  }

  Future<void> _importDeckCollection() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (files.isEmpty) return;
    try {
      final decoded = jsonDecode(utf8.decode(await files.first.readAsBytes()));
      if (decoded is! Map ||
          decoded['format'] != 'readcon-flashcards' ||
          decoded['schema'] != 1 ||
          decoded['decks'] is! List) {
        throw FormatException(appMessages.invalidCardPackage);
      }
      final parsed = (decoded['decks'] as List)
          .map(
            (value) => FlashcardDeck.fromJson(Map<String, dynamic>.from(value)),
          )
          .toList();
      if (parsed.isEmpty) {
        throw FormatException(appMessages.noPackageDecks);
      }
      final ids = {for (final d in parsed) d.id: _newFlashcardId()};
      final imported = <FlashcardDeck>[];
      for (final source in parsed) {
        var name = source.name;
        var suffix = 2;
        while ([
          ...widget.decks,
          ...imported,
        ].any((d) => d.parentId == ids[source.parentId] && d.name == name)) {
          name = '${source.name} ($suffix)';
          suffix++;
        }
        imported.add(
          FlashcardDeck(
            id: ids[source.id],
            parentId: ids[source.parentId],
            type: source.type,
            settings: source.settings,
            name: name,
            description: source.description,
            frontTemplate: source.frontTemplate,
            backTemplate: source.backTemplate,
            cards: source.cards
                .map(
                  (card) =>
                      BookFlashcard.fromJson({...card.toJson(), 'id': null}),
                )
                .toList(),
          ),
        );
      }
      widget.decks.addAll(imported);
      try {
        await _persist();
      } catch (_) {
        for (final deck in imported) {
          widget.decks.remove(deck);
        }
        rethrow;
      }
      if (mounted) setState(_invalidateStats);
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  Future<void> _exportCollection(List<FlashcardDeck> decks) async {
    try {
      final payload = jsonEncode({
        'format': 'readcon-flashcards',
        'schema': 1,
        'decks': decks.map((deck) => deck.toJson()).toList(),
      });
      await FilePicker.saveFile(
        fileName: 'readcon-flashcards.json',
        mimeType: 'application/json',
        bytes: Uint8List.fromList(utf8.encode(payload)),
      );
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  Future<void> _importAnkiPackage() async {
    try {
      final Uint8List bytes;
      if (kIsWeb) {
        final selected = await pickAnkiBytes();
        if (selected == null || !mounted) return;
        bytes = selected;
      } else {
        final files = await FilePicker.pickFiles(type: FileType.any);
        if (files.isEmpty || !mounted) return;
        bytes = await files.first.readAsBytes();
      }
      if (!mounted) return;
      unawaited(showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => PopScope(
          canPop: false,
          child: AlertDialog(
            content: Row(
              children: [
                const SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 16),
                Expanded(child: Text(AppLocalizations.of(ctx)!.importingAnkiPackage)),
              ],
            ),
          ),
        ),
      ).then((_) {}));
      await Future<void>.delayed(Duration.zero);
      late final List<FlashcardDeck> imported;
      try {
        imported = await parseAnkiApkg(bytes);
      } finally {
        if (mounted && Navigator.of(context, rootNavigator: true).canPop()) {
          Navigator.of(context, rootNavigator: true).pop();
        }
      }
      if (imported.isEmpty) {
        throw FormatException(appMessages.noAnkiCards);
      }
      final result = await saveImportedDecks(imported, widget.decks, _persist);
      if (mounted) {
        setState(_invalidateStats);
        final cardDecks = result.decks.where((deck) => !deck.folder && deck.cards.isNotEmpty).toList();
        final count = result.count;
        final names = cardDecks.map((deck) => deck.name).take(4).join(', ');
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(
              '${AppLocalizations.of(context)!.importedFlashcards(count)}${names.isEmpty ? '' : ' · $names'}',
              maxLines: 3,
            ),
            action: cardDecks.isEmpty
                ? null
                : SnackBarAction(
                    label: AppLocalizations.of(context)!.openButton,
                    onPressed: () => unawaited(_openDeck(cardDecks.first)),
                  ),
          ),
        );
      }
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  Future<void> _exportAnkiPackage() async {
    final hierarchy = _DeckIndex(widget.decks);
    try {
      final invalid = {
        for (final deck in widget.decks)
          for (final card in deck.cards)
            if (card.isCloze && _ankiClozeOrdinals(card.front).isEmpty)
              card: '${_trail(context, deck, widget.decks, hierarchy)} · ${card.front.characters.take(80)}',
      };
      var decks = widget.decks;
      if (invalid.isNotEmpty) {
        final partial = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(_appStrings(ctx).invalidClozeCount(invalid.length)),
            content: SingleChildScrollView(child: Text(invalid.values.join('\n'))),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: Text(_appStrings(ctx).uiGoBackAndFix)),
              if (decks.any((deck) => deck.cards.any((c) => !invalid.containsKey(c))))
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(_appStrings(ctx).uiExportValidCardsOnly),
                ),
            ],
          ),
        );
        if (partial != true || !mounted) return;
        decks = [
          for (final deck in decks)
            FlashcardDeck(
              id: deck.id,
              parentId: deck.parentId,
              name: deck.name,
              type: deck.type,
              frontTemplate: deck.frontTemplate,
              backTemplate: deck.backTemplate,
              cards: deck.cards.where((card) => !invalid.containsKey(card)).toList(),
            ),
        ];
      }
      final bytes = await buildAnkiApkg(decks);
      await FilePicker.saveFile(
        fileName: 'readcon.apkg',
        mimeType: 'application/octet-stream',
        bytes: bytes,
      );
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  void _showError(Object error) {
    ScaffoldMessenger.of(context).showTimedNotice(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.flashcardSaveError(errorText(error))),
      ),
    );
  }

  bool _matches(FlashcardDeck deck) {
    final value = query.trim().toLowerCase();
    if (value.isEmpty) return true;
    return deck._displayName(context).toLowerCase().contains(value) ||
        deck.name.toLowerCase().contains(value) ||
        deck.description.toLowerCase().contains(value) ||
        deck.cards.any((card) => _contains(card, value));
  }

  EdgeDraggingAutoScroller? _scroller;
  void _stopDrag() {
    _scroller?.stopAutoScroll();
    _scroller = null;
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _stopDrag();
    super.dispose();
  }

  Widget _handle(FlashcardDeck d) {
    final colors = Theme.of(context).colorScheme;
    final icon = Stack(
      alignment: Alignment.center,
      children: [
        CircleAvatar(
          radius: 19,
          backgroundColor: d.folder
              ? colors.tertiaryContainer
              : colors.surfaceContainerHighest,
          child: Icon(
            d.folder ? Icons.folder : Icons.style_outlined,
            color: d.folder
                ? colors.onTertiaryContainer
                : colors.onSurfaceVariant,
          ),
        ),
        if (d.settings['pinned'] == true)
          Positioned(
            top: 0,
            right: 0,
            child: CircleAvatar(
              radius: 8,
              backgroundColor: colors.primary,
              child: Icon(Icons.push_pin, size: 12, color: colors.onPrimary),
            ),
          ),
        Positioned(
          bottom: 0,
          right: 0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Icon(
              Icons.drag_indicator,
              size: 16,
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
    if (d.inbox) return icon;
    final active = selected.contains(d);
    final items = active ? selected.toList() : [d];
    final s = AppLocalizations.of(context)!;
    final feedback = Material(
      elevation: 4,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Text(
          items.length == 1
              ? d._displayName(context)
              : s.selectedItems(items.length),
        ),
      ),
    );
    return Builder(
      builder: (ctx) => LongPressDraggable<List<FlashcardDeck>>(
        onDragStarted: () {
          _scroller = EdgeDraggingAutoScroller(
            Scrollable.of(ctx),
            velocityScalar: 10,
          );
        },
        onDragUpdate: (e) => _scroller?.startAutoScrollIfNecessary(
          Rect.fromCenter(center: e.globalPosition, width: 48, height: 84),
        ),
        onDragEnd: (_) => _stopDrag(),
        data: items,
        feedback: feedback,
        child: selected.isNotEmpty
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.drag_indicator, size: 18),
                  Checkbox(value: active, onChanged: (_) => selectDeck(d)),
                ],
              )
            : SizedBox.square(dimension: 40, child: icon),
      ),
    );
  }

  Widget _dropTarget(FlashcardDeck d, Widget child) {
    if (!d.folder) return child;
    return DragTarget<List<FlashcardDeck>>(
      onWillAcceptWithDetails: (details) =>
          details.data.every((item) => d.accepts(item, widget.decks)) &&
          details.data.any((item) => item.parentId != d.id),
      onAcceptWithDetails: (details) =>
          moveDecks(details.data, destination: d.id),
      builder: (ctx, candidates, rejected) => DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          color: candidates.isEmpty
              ? Colors.transparent
              : Theme.of(ctx).colorScheme.primaryContainer
                    .withValues(alpha: 0.35),
          border: Border.all(
            width: 2,
            color: rejected.isNotEmpty
                ? Theme.of(ctx).colorScheme.error
                : candidates.isEmpty
                ? Colors.transparent
                : Theme.of(ctx).colorScheme.primary,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: child,
      ),
    );
  }

  Widget _dropCrumb(String destination, Widget child) {
    return DragTarget<List<FlashcardDeck>>(
      onWillAcceptWithDetails: (details) {
        final parent = destination.isEmpty
            ? null
            : widget.decks
                .where((deck) => deck.id == destination && deck.folder)
                .firstOrNull;
        if (destination.isNotEmpty && parent == null) return false;
        return details.data.every(
              (item) => destination.isEmpty || parent!.accepts(item, widget.decks),
            ) &&
            details.data.any((item) => item.parentId != parent?.id);
      },
      onAcceptWithDetails: (details) {
        unawaited(moveDecks(details.data, destination: destination));
      },
      builder: (ctx, candidates, rejected) => DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          color: candidates.isEmpty
              ? Colors.transparent
              : Theme.of(ctx).colorScheme.primaryContainer.withValues(alpha: 0.4),
          border: Border.all(
            width: 2,
            color: rejected.isNotEmpty
                ? Theme.of(ctx).colorScheme.error
                : candidates.isEmpty
                    ? Colors.transparent
                    : Theme.of(ctx).colorScheme.primary,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final folder = widget.folder;
    final hierarchy = _DeckIndex(widget.decks);
    final scope = hierarchy.scope(folder);
    final today = DateTime.now();
    final searching = query.trim().isNotEmpty;
    final due = <FlashcardDeck, int>{},
        fresh = <FlashcardDeck, int>{},
        recent = <FlashcardDeck, int>{};
    final counts = <String, int>{};
    final ratings = <FlashcardDeck, List<int>>{};
    final scopeRatings = List.filled(6, 0);
    final scopeFavorites = List.filled(6, 0);
    for (final d in scope) {
      var summary = _stats[d];
      if (summary == null || !summary.valid(d, today)) {
        summary = DeckSummary(d, today);
        _stats[d] = summary;
      }
      final count = summary.due, newCount = summary.fresh;
      final last = summary.last;
      for (var i = 0; i < 6; i++) {
        scopeRatings[i] += summary.ratings[i];
        scopeFavorites[i] += summary.favoriteRatings[i];
      }
      for (final parent in [d, ...hierarchy.ancestorsOf(d)]) {
        final total = ratings.putIfAbsent(parent, () => List.filled(6, 0));
        for (var i = 0; i < 6; i++) {
          total[i] += summary.ratings[i];
        }
        if (parent.folder) {
          counts.update(parent.id, (n) => n + 1, ifAbsent: () => 1);
        }
        due[parent] = (due[parent] ?? 0) + count;
        fresh[parent] = (fresh[parent] ?? 0) + newCount;
        if (order == 2) recent[parent] = math.max(recent[parent] ?? 0, last);
      }
    }
    final scores = order == 1 ? due : recent;
    final sortNames = <FlashcardDeck, String>{};
    String sortName(FlashcardDeck deck) => sortNames.putIfAbsent(
      deck,
      () => foldReaderSearch(deck._displayName(context).trim()),
    );

    final visibleDecks =
        orderedDecks(widget.decks).where((d) {
          if (d.archived != showArchived) return false;
          if (searching || showArchived) {
            return hierarchy.inFolder(d, folder) && _matches(d);
          }
          return hierarchy.folders[d.parentId] == folder;
        }).toList()..sort((a, b) {
          if ((a.settings['pinned'] == true) !=
              (b.settings['pinned'] == true)) {
            return a.settings['pinned'] == true ? -1 : 1;
          }
          if (order == 0) {
            final byName = sortName(a).compareTo(sortName(b));
            return byName != 0 ? byName : a.name.compareTo(b.name);
          }
          final rank = (scores[b] ?? 0).compareTo(scores[a] ?? 0);
          if (rank != 0) return rank;
          return a.folder == b.folder
              ? a.name.toLowerCase().compareTo(b.name.toLowerCase())
              : a.folder
              ? -1
              : 1;
        });
    final compact = MediaQuery.sizeOf(context).width < 430;
    final decksOnly = selected.every((d) => !d.folder && !d.inbox);
    final frame = widget.frame;
    final showActions = selected.isEmpty && folder == null;
    void transfer(Object action) {
        switch (action as _CollectionAction) {
          case _CollectionAction.importPackage:
            unawaited(_importAnkiPackage());
          case _CollectionAction.exportPackage:
            unawaited(_exportAnkiPackage());
          case _CollectionAction.restoreJson:
            unawaited(_importDeckCollection());
          case _CollectionAction.saveJson:
            unawaited(_exportCollection(widget.decks));
        }
    }
    final transferItems = <PopupMenuEntry<Object>>[
        PopupMenuItem<Object>(enabled: false, child: Text(strings.ankiPackageLabel, style: Theme.of(context).textTheme.labelLarge)),
        PopupMenuItem<Object>(
          value: _CollectionAction.importPackage,
          child: Text(strings.importAnkiPackage),
        ),
        PopupMenuItem<Object>(
          value: _CollectionAction.exportPackage,
          child: Text(strings.exportAnkiPackage),
        ),
        const PopupMenuDivider(),
        PopupMenuItem<Object>(enabled: false, child: Text(strings.backupHint, style: Theme.of(context).textTheme.labelLarge)),
        PopupMenuItem<Object>(
          value: _CollectionAction.restoreJson,
          child: Text(strings.importFlashcards),
        ),
        PopupMenuItem<Object>(
          value: _CollectionAction.saveJson,
          child: Text(strings.exportFlashcards),
        ),
    ];
    final createFolder = IconButton(
      tooltip: folder == null ? strings.newFolder : strings.newSubfolder,
      icon: const Icon(Icons.create_new_folder_outlined),
      onPressed: () => _createDeck(folder: true, parentId: folder?.id),
    );
    final body = Scaffold(
      appBar: frame == null ? AppBar(
        centerTitle: false,
        titleSpacing: 16,
        titleTextStyle: _pageTitleStyle(context),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: _searchPadding,
            child: Row(
              children: [
                Expanded(
                  child: _SearchBox(
                    strings.searchFlashcards,
                    _search,
                    initial: _searchInput,
                  ),
                ),
                if (selected.isEmpty) createFolder,
                if (frame == null && compact && selected.isEmpty) ...widget.warnings,
              ],
            ),
          ),
        ),
        leading: selected.isEmpty ? null : CloseButton(onPressed: refreshTree),
        title: Text(
          selected.isEmpty
              ? strings.flashcardLibraryTitle
              : strings.selectedItems(selected.length),
        ),
        actions: [
          if (selected.isNotEmpty) ...[
            if (selected.any((deck) => deck.folder))
              Tooltip(
                message: strings.folderSelectionActionWarning,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: Icon(
                    Icons.info_outline,
                    semanticLabel: strings.folderSelectionActionWarning,
                  ),
                ),
              ),
            IconButton(
              tooltip: strings.selectEvery,
              icon: const Icon(Icons.select_all),
              onPressed: () => setState(
                () => selected.addAll(visibleDecks.where((d) => !d.inbox)),
              ),
            ),
            IconButton(
              tooltip: strings.move,
              onPressed: () => moveDecks(selected.toList()),
              icon: const Icon(Icons.drive_file_move_outline),
            ),
            IconButton(
              tooltip: !decksOnly
                  ? strings.onlyDecks
                  : showArchived
                  ? strings.restoreDeck
                  : strings.archiveDeck,
              onPressed: !decksOnly
                  ? null
                  : () => _toggleSetting(selected.toList(), 'archived'),
              icon: Icon(
                showArchived ? Icons.unarchive : Icons.archive_outlined,
              ),
            ),
            IconButton(
              tooltip: decksOnly ? strings.deleteButton : strings.onlyDecks,
              onPressed: decksOnly ? _deleteSelected : null,
              icon: Icon(
                Icons.delete_outline,
                color: decksOnly ? Theme.of(context).colorScheme.error : null,
              ),
            ),
          ] else if (!compact && frame == null)
            ...widget.warnings,
          if (selected.isEmpty)
            IconButton(
              icon: const Icon(Icons.insights_outlined),
              tooltip: strings.statistics,
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => StudyDashboard(scope, title: folder?.name),
                ),
              ),
            ),
          if (showActions) ...[
            IconButton(
              icon: const Icon(Icons.layers_outlined),
              tooltip: strings.studyHub,
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => _StudyLibrary(widget.decks, _persist, _persistReview),
                  ),
                );
                if (mounted) setState(_invalidateStats);
              },
            ),
            PopupMenuButton<Object>(
              tooltip: strings.transfer,
              onSelected: transfer,
              itemBuilder: (_) => transferItems,
            ),
          ],
          ..._infoActions(context, includeStatistics: false),
        ],
      ) : null,
      floatingActionButton: selected.isNotEmpty
          ? null
          : FloatingActionButton.extended(
              heroTag: null,
              onPressed: () {
                showModalBottomSheet<void>(
                  context: context,
                  showDragHandle: true,
                  builder: (ctx) => SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          leading: const Icon(Icons.style_outlined),
                          title: Text(strings.newDeck),
                          onTap: () {
                            Navigator.pop(ctx);
                            _createDeck(parentId: folder?.id);
                          },
                        ),
                        ListTile(
                          leading: const Icon(Icons.create_new_folder_outlined),
                          title: Text(folder == null ? strings.newFolder : strings.newSubfolder),
                          onTap: () {
                            Navigator.pop(ctx);
                            _createDeck(folder: true, parentId: folder?.id);
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: Text(strings.newDeck),
            ),
      body: ListView(
        padding: _pagePadding,
        children: [
          if (frame != null) ...[
            _pageHeading(
              context,
              folder == null
                  ? strings.flashcardLibraryTitle
                  : folder._displayName(context),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(child: _SearchBox(
                    strings.searchFlashcards, _search, initial: _searchInput,
                  )),
                  if (selected.isEmpty) createFolder,
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (folder != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                _dropCrumb(
                  '',
                  TextButton(
                    onPressed: () =>
                        Navigator.popUntil(context, (r) => r.isFirst),
                    child: Text(strings.rootFolder),
                  ),
                ),
                for (final ancestor in folder.ancestors(widget.decks)) ...[
                  const Icon(Icons.chevron_right, size: 16),
                  _dropCrumb(
                    ancestor.id,
                    TextButton(
                      onPressed: () {
                        final nav = Navigator.of(context);
                        nav.popUntil(
                          (r) => r.isFirst || r.settings.arguments == ancestor,
                        );
                        if (nav.canPop() == false) {
                          nav.push(
                            MaterialPageRoute(
                              settings: RouteSettings(arguments: ancestor),
                              builder: (_) => FlashcardsPage(
                                decks: widget.decks,
                                onSave: _persist,
                                onReview: _persistReview,
                                onDeckSave: _persistDeck,
                                warnings: widget.warnings,
                                savePreference: widget.savePreference,
                                frame: widget.frame,
                                folder: ancestor,
                              ),
                            ),
                          );
                        }
                      },
                      child: Text(ancestor.name),
                    ),
                  ),
                ],
                const Icon(Icons.chevron_right, size: 16),
                _dropCrumb(
                  folder.id,
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                    child: Text(folder.name),
                  ),
                ),
                  ],
                ),
              ),
            ),
          if (!showArchived && !searching) ...[
            Wrap(
              spacing: 12,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _StudyCountChip(
                  icon: Icons.schedule,
                  label: strings.dueCards,
                  count: scope.fold<int>(0, (n, d) => n + (due[d] ?? 0)),
                ),
                _StudyCountChip(
                  icon: Icons.fiber_new,
                  label: strings.newCards,
                  count: scope.fold<int>(0, (n, d) => n + (fresh[d] ?? 0)),
                ),
                FilledButton.icon(
                  onPressed: scope.isEmpty ? null : () => _review(scope),
                  icon: const Icon(Icons.play_arrow),
                  label: Text(
                    folder == null ? strings.reviewNow : strings.reviewFolder,
                  ),
                ),
              ],
            ),
            if (folder != null) Text(strings.includesChildren),
            if (scopeRatings.any((n) => n > 0))
              _RatingFilter(
                scopeRatings,
                scopeFavorites,
                _ratings,
                (i) => setState(() {
                  if (!_ratings.remove(i)) _ratings.add(i);
                }),
                () => _reviewRatings(scope),
              ),
          ],
          if (searching) Text(strings.searchResults(visibleDecks.length)),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              PopupMenuButton<int>(
                tooltip: strings.sortBy,
                initialValue: order,
                onSelected: _changeOrder,
                itemBuilder: (_) => [
                  for (final (i, t) in [
                    strings.sortAlphabetical,
                    strings.sortDue,
                    strings.sortRecent,
                  ].indexed)
                    PopupMenuItem(value: i, child: Text(t)),
                ],
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.sort),
                    const SizedBox(width: 4),
                    Text([strings.sortAlphabetical, strings.sortDue, strings.sortRecent][order]),
                    const Icon(Icons.arrow_drop_down),
                  ],
                ),
              ),
              FilterChip(
                label: Text(strings.archivedDecks),
                selected: showArchived,
                onSelected: (v) => setState(() {
                  selected.clear();
                  showArchived = v;
                }),
              ),
            ],
          ),
          if (!searching &&
              !showArchived &&
              folder == null &&
              widget.decks.every((d) => d.inbox && d.cardCount == 0))
            Column(
              children: [
                const Icon(Icons.style_outlined, size: 44),
                Text(strings.noFlashcardDecks),
              ],
            )
          else if (visibleDecks.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                widget.decks.isEmpty
                    ? strings.noFlashcardDecks
                    : strings.noMatchingFlashcards,
                textAlign: TextAlign.center,
              ),
            ),
          if (visibleDecks.isNotEmpty) const SizedBox(height: 12),
          for (final deck in visibleDecks)
            _dropTarget(
              deck,
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  contentPadding: const EdgeInsetsDirectional.only(
                    start: 16,
                    end: 8,
                  ),
                  titleAlignment: ListTileTitleAlignment.center,
                  selected: selected.contains(deck),
                  onLongPress: deck.inbox ? null : () => selectDeck(deck),
                  leading: _handle(deck),
                  title: Text(deck._displayName(context)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if ((searching || showArchived) &&
                          hierarchy.folders.containsKey(deck.parentId))
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Text(
                            hierarchy
                                .ancestorsOf(deck)
                                .map((d) => d._displayName(context))
                                .join(' › '),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(height: 1.45),
                          ),
                        ),
                      Text(
                        [
                          if (deck.inbox) strings.inboxHint,
                          if (deck.folder)
                            strings.deckCount(counts[deck.id] ?? 0)
                          else
                            strings.deckCardCount(deck.cardCount),
                        ].join('\n'),
                      ),
                      if (!showArchived &&
                          ((due[deck] ?? 0) > 0 || (fresh[deck] ?? 0) > 0))
                        Text(
                          strings.reviewQueueCounts(
                            due[deck] ?? 0,
                            fresh[deck] ?? 0,
                          ),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: (due[deck] ?? 0) > 0
                                ? Theme.of(context).colorScheme.tertiary
                                : Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      if (!showArchived &&
                          (ratings[deck]?.any((n) => n > 0) ?? false))
                        _RatingBar(ratings[deck]!),
                    ],
                  ),
                  trailing: selected.isNotEmpty
                      ? null
                      : SizedBox.square(
                          dimension: 48,
                          child: deck.inbox
                              ? const Center(child: Icon(Icons.inbox_outlined))
                              : PopupMenuButton<String>(
                                  icon: const Icon(Icons.more_vert),
                                  onSelected: (action) {
                                    if (action == 'select') {
                                      selectDeck(deck);
                                    } else if (action == 'archive') {
                                      _toggleSetting([deck], 'archived');
                                    } else if (action == 'move') {
                                      moveDecks([deck]);
                                    } else if (action == 'pin') {
                                      _toggleSetting([deck], 'pinned');
                                    } else if (action == 'folder') {
                                      _createDeck(folder: true, parentId: deck.id);
                                    } else if (action == 'new') {
                                      _createDeck(parentId: deck.id);
                                    } else if (action == 'edit') {
                                      unawaited(_editDeck(deck));
                                    } else if (action == 'delete') {
                                      unawaited(_deleteDeck(deck));
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    _action(
                                      'select',
                                      Icons.check_box_outlined,
                                      strings.selectItem,
                                    ),
                                    if (deck.folder) ...[
                                      _action(
                                        'folder',
                                        Icons.create_new_folder_outlined,
                                        strings.newSubfolder,
                                      ),
                                      _action('new', Icons.add, strings.newDeck),
                                      const PopupMenuDivider(),
                                    ],
                                    _action(
                                      'move',
                                      Icons.drive_file_move_outline,
                                      strings.move,
                                    ),
                                    _action(
                                      'pin',
                                      Icons.push_pin_outlined,
                                      deck.settings['pinned'] == true
                                          ? strings.unpinDeck
                                          : strings.pinDeck,
                                    ),
                                    _action(
                                      'edit',
                                      Icons.edit_outlined,
                                      deck.folder
                                          ? strings.renameFolder
                                          : strings.editFlashcardDeck,
                                    ),
                                    if (!deck.folder)
                                      _action(
                                        'archive',
                                        deck.archived
                                            ? Icons.unarchive
                                            : Icons.archive_outlined,
                                        deck.archived
                                            ? strings.restoreDeck
                                            : strings.archiveDeck,
                                      ),
                                    const PopupMenuDivider(),
                                    _action(
                                      'delete',
                                      Icons.delete_outline,
                                      deck.folder
                                          ? strings.deleteFolder
                                          : strings.deleteFlashcardDeck,
                                      Theme.of(context).colorScheme.error,
                                    ),
                                  ],
                                ),
                        ),
                  onTap: selected.isEmpty
                      ? () => _openDeck(deck)
                      : deck.inbox
                      ? null
                      : () => selectDeck(deck),
                ),
              ),
            ),
        ],
      ),
    );
    final tabMenu = showActions
        ? HomeTabMenu(items: transferItems, onSelected: transfer)
        : null;
    return frame == null ? body : frame(body, tabMenu, () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => StudyDashboard(
            scope,
            title: folder?._displayName(context),
          ),
        ),
      );
    });
  }
}

PopupMenuItem<String> _action(
  String value,
  IconData icon,
  String title, [
  Color? color,
]) => PopupMenuItem(
  value: value,
  child: Row(
    children: [
      Icon(icon, color: color),
      const SizedBox(width: 12),
      Expanded(
        child: Text(title, style: TextStyle(color: color)),
      ),
    ],
  ),
);

Future<bool> _confirmEditorDiscard(BuildContext context) async {
  final strings = AppLocalizations.of(context)!;
  return await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(strings.discardChangesTitle),
      content: Text(strings.discardChangesMessage),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(strings.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(ctx).colorScheme.error,
            foregroundColor: Theme.of(ctx).colorScheme.onError,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(strings.discardChanges),
        ),
      ],
    ),
  ) ?? false;
}

Future<T?> _editorDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  required Future<void> Function(BuildContext) onBack,
}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  var handlingBack = false;
  final route = DialogRoute<T>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || handlingBack) return;
        handlingBack = true;
        unawaited(
          onBack(dialogContext).whenComplete(() {
            handlingBack = false;
          }),
        );
      },
      child: builder(dialogContext),
    ),
    themes: InheritedTheme.capture(from: context, to: navigator.context),
    traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
  );
  final value = await navigator.push(route);
  await route.completed;
  return value;
}

class _RequiredTextButton extends StatelessWidget {
  const _RequiredTextButton(this.controller, this.label, {this.cloze = false});
  final bool cloze;
  final TextEditingController controller;
  final String label;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: controller,
    builder: (ctx, v, _) => FilledButton(
      onPressed:
          v.text.trim().isEmpty || (cloze && _ankiClozeOrdinals(v.text).isEmpty)
          ? null
          : () => Navigator.pop(ctx, true),
      child: Text(label),
    ),
  );
}

class _SearchBox extends StatefulWidget {
  const _SearchBox(
    this.hint,
    this.changed, {
    this.initial = '',
    this.autofocus = false,
  });
  final bool autofocus;
  final String initial;
  final String hint;
  final ValueChanged<String> changed;
  @override
  State<_SearchBox> createState() => _SearchBoxState();
}

class _SearchBoxState extends State<_SearchBox> {
  late final controller = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    autofocus: widget.autofocus,
    onChanged: (v) {
      setState(() {});
      widget.changed(v);
    },
    decoration: InputDecoration(
      isDense: true,
      prefixIcon: const Icon(Icons.search),
      hintText: widget.hint,
      border: const OutlineInputBorder(),
      suffixIcon: controller.text.isEmpty
          ? null
          : IconButton(
              tooltip: MaterialLocalizations.of(context).clearButtonTooltip,
              icon: const Icon(Icons.clear),
              onPressed: () {
                setState(controller.clear);
                widget.changed('');
              },
            ),
    ),
  );
}

class _StudyCountChip extends StatelessWidget {
  const _StudyCountChip({
    required this.icon,
    required this.label,
    required this.count,
  });
  final IconData icon;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(
        icon,
        size: 18,
        color: icon == Icons.schedule && count > 0
            ? Theme.of(context).colorScheme.tertiary
            : null,
      ),
      const SizedBox(width: 4),
      Flexible(child: Text('$label: $count')),
    ],
  );
}

class FlashcardDeckPage extends StatefulWidget {
  const FlashcardDeckPage({
    super.key,
    required this.deck,
    this.decks = const [],
    required this.onSave,
    this.onReview,
    this.onDeckSave,
  });
  final FlashcardDeck deck;
  final List<FlashcardDeck> decks;
  final Future<void> Function() onSave;
  final Future<void> Function(FlashcardDeck, int)? onReview;
  final Future<void> Function(FlashcardDeck)? onDeckSave;

  @override
  State<FlashcardDeckPage> createState() => _FlashcardDeckPageState();
}

class _DeckRow {
  _DeckRow(this.card)
      : front = card.front, back = card.back, tags = [...card.tags],
        due = card.dueAt;
  final BookFlashcard card;
  final String front, back;
  final List<String> tags;
  final DateTime? due;
  late final title = cardListText(front);
  late final answer = cardListText(back);
  late final key = title.toLowerCase();
  late final answerKey = answer.toLowerCase();
  late final tagKeys = tags.map((tag) => tag.toLowerCase()).toList();

  bool current() => front == card.front && back == card.back &&
      due == card.dueAt && listEquals(tags, card.tags);
  bool matches(String value) => value.isEmpty || key.contains(value) ||
      answerKey.contains(value) || tagKeys.any((tag) => tag.contains(value));
}

class DeckListCache {
  final _rows = <BookFlashcard, _DeckRow>{};
  List<BookFlashcard> _order = [];
  List<BookFlashcard> _result = [];
  (String, int)? _filter;
  DateTime? _sortedAt;
  DateTime? _nextDue;

  String title(BookFlashcard card) => _rows[card]?.title ?? cardListText(card.front);
  String answer(BookFlashcard card) => _rows[card]?.answer ?? cardListText(card.back);

  List<BookFlashcard> visible(List<BookFlashcard> cards, String query,
      int sort, DateTime now) {
    final value = query.trim().toLowerCase();
    final changed = !listEquals(cards, _order);
    var dirty = changed || _filter != (value, sort);
    if (changed) {
      _order = [...cards];
      final present = cards.toSet();
      _rows.removeWhere((card, _) => !present.contains(card));
    }
    for (final card in cards) {
      if (_rows[card]?.current() != true) {
        _rows[card] = _DeckRow(card);
        dirty = true;
      }
    }
    // Unscheduled cards sort as "now", including ties at a deadline.
    if (sort == 1 && _sortedAt != null &&
        (now.isBefore(_sortedAt!) ||
        (_nextDue != null && !now.isBefore(_nextDue!)))) {
      dirty = true;
    }
    if (!dirty) return _result;
    _filter = (value, sort);
    _sortedAt = now;
    _nextDue = null;
    _result = [
      for (final card in cards)
        if (_rows[card]!.matches(value)) card,
    ];
    if (sort == 1) {
      for (final card in _result) {
        final due = card.dueAt;
        if (due != null && !due.isBefore(now) &&
            (_nextDue == null || due.isBefore(_nextDue!))) {
          _nextDue = due;
        }
      }
    }
    _result.sort((a, b) => switch (sort) {
      1 => (a.dueAt ?? now).compareTo(b.dueAt ?? now),
      2 => _rows[a]!.key.compareTo(_rows[b]!.key),
      3 => a.createdAt.compareTo(b.createdAt),
      _ => b.createdAt.compareTo(a.createdAt),
    });
    return _result;
  }
}

class _FlashcardDeckPageState extends State<FlashcardDeckPage> with _UndoOwner<FlashcardDeckPage> {
  static String _lastCardType = 'basic';
  String query = '';
  final selectedCards = <BookFlashcard>{};

  void _toggleCardSelection(BookFlashcard card) => setState(() {
    if (!selectedCards.add(card)) selectedCards.remove(card);
  });

  Future<void> _deleteSelectedCards() async {
    final items = {
      for (final (index, card) in widget.deck.cards.indexed)
        if (selectedCards.contains(card)) card: index,
    };
    if (items.isEmpty) return;
    final strings = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${strings.deleteButton} · ${items.length}'),
        content: Text(strings.deleteSelection),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(strings.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(strings.deleteButton),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    widget.deck.cards.removeWhere(items.containsKey);
    try {
      await _saveCurrentDeck();
      if (!mounted) return;
      setState(selectedCards.clear);
      _undoCards(
        context,
        widget.deck,
        items,
        widget.onSave,
        () => setState(() {}),
      );
    } catch (error) {
      for (final entry in items.entries) {
        widget.deck.cards.insert(math.min(entry.value, widget.deck.cards.length), entry.key);
      }
      if (mounted) _showError(error);
    }
  }

  Future<void> _changeSelectedTags({required bool add}) async {
    final tags = TextEditingController();
    final strings = AppLocalizations.of(context)!;
    try {
      final accepted = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(add ? strings.addTags : strings.removeTags),
          content: TextField(
            controller: tags,
            autofocus: true,
            decoration: InputDecoration(labelText: strings.commaTags),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(strings.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(strings.confirmAction),
            ),
          ],
        ),
      );
      if (!mounted || accepted != true) return;
      final edits = tags.text
          .split(',')
          .map((value) => value.trim())
          .where((value) => value.isNotEmpty)
          .toSet();
      if (edits.isEmpty) return;
      final previous = {
        for (final card in selectedCards) card: (List<String>.of(card.tags), card.updatedAt),
      };
      for (final card in selectedCards) {
        final next = card.tags.toSet();
        if (add) {
          next.addAll(edits);
        } else {
          next.removeAll(edits);
        }
        card.tags
          ..clear()
          ..addAll(next);
        card.updatedAt = DateTime.now();
      }
      try {
        await _saveCurrentDeck();
        if (mounted) setState(selectedCards.clear);
      } catch (error) {
        previous.forEach((card, value) {
          card.tags
            ..clear()
            ..addAll(value.$1);
          card.updatedAt = value.$2;
        });
        if (mounted) _showError(error);
      }
    } finally {
      tags.dispose();
    }
  }

  Future<void> _moveSelectedCards() async {
    final moved = await _moveCards(
      context,
      widget.decks,
      widget.deck,
      selectedCards,
      widget.onSave,
      () {
        if (mounted) setState(selectedCards.clear);
      },
    );
    if (mounted && moved) setState(selectedCards.clear);
  }

  final _cardList = DeckListCache();
  final _savingFavorites = <BookFlashcard>{};

  Future<void> _favorite(BookFlashcard card) async {
    if (!_savingFavorites.add(card)) return;
    try {
      await _toggleCardFavorite(
        context, card, widget.deck, widget.onSave, widget.onReview,
      );
    } finally {
      _savingFavorites.remove(card);
      if (mounted) setState(() {});
    }
  }

  Timer? _queryTimer;

  void _changeQuery(String value) {
    _queryTimer?.cancel();
    void apply() {
      if (mounted && query != value) setState(() => query = value);
    }
    if (value.isEmpty) {
      apply();
    } else {
      _queryTimer = Timer(const Duration(milliseconds: 120), apply);
    }
  }

  @override
  void dispose() {
    _queryTimer?.cancel();
    super.dispose();
  }

  int get sort => widget.deck.cardOrder;

  Future<void> _changeOrder(int value) async {
    if (sort == value) return;
    final previous = sort;
    setState(() => widget.deck.settings = {...widget.deck.settings, 'cardOrder': value});
    try {
      await _saveCurrentDeck();
    } catch (error) {
      if (sort == value) widget.deck.settings['cardOrder'] = previous;
      if (mounted) {
        setState(() {});
        _showError(error);
      }
    }
  }

  Future<void> _options() async {
    final next = await studySettings(context, widget.deck);
    if (next == null || !mounted) return;
    final old = widget.deck.settings;
    final previous = [for (final c in widget.deck.cards) c.fsrsState];
    widget.deck.settings = next;
    widget.deck.migrateSchedules(DateTime.now());
    try {
      await _saveCurrentDeck();
    } catch (e) {
      widget.deck.settings = old;
      for (final (i, card) in widget.deck.cards.indexed) {
        card.fsrsState = previous[i];
      }
      if (mounted) _showError(e);
    }
    if (mounted) setState(() {});
  }

  Future<void> _study() async {
    final deck = widget.deck;
    await launchStudy(
      context,
      [deck],
      [for (final id in deck.session(DateTime.now())) StudyTarget(deck, id)],
      'deck.${deck.id}',
      widget.onSave,
      onReview: widget.onReview,
    );
    if (mounted) setState(() {});
  }

  final _ratings = <int>{};

  Future<void> _studyRatings() async {
    final deck = widget.deck;
    await launchStudy(
      context,
      [deck],
      [for (final id in ratingQueue(deck, _ratings)) StudyTarget(deck, id)],
      'rating.${deck.id}.${(_ratings.toList()..sort()).join()}',
      widget.onSave,
      onReview: widget.onReview,
    );
    if (mounted) setState(() {});
  }

  Future<void> _editDeckTemplates() async {
    final front = TextEditingController(text: widget.deck.frontTemplate);
    final back = TextEditingController(text: widget.deck.backTemplate);
    final strings = AppLocalizations.of(context)!;
    var kind = localizedKinds(strings).containsKey(widget.deck.type)
        ? widget.deck.type
        : 'custom';
    final originalKind = kind;
    final settings = Map.of(widget.deck.settings);
    final originalSettings = Map.of(settings);
    final originalFrontTemplate = widget.deck.frontTemplate;
    final originalBackTemplate = widget.deck.backTemplate;
    Future<void> cancel(BuildContext dialogContext) async {
      final changed = kind != originalKind ||
          settings.length != originalSettings.length ||
          settings.entries.any(
            (entry) => originalSettings[entry.key] != entry.value,
          ) ||
          front.text != originalFrontTemplate ||
          back.text != originalBackTemplate;
      if (changed && !await _confirmEditorDiscard(dialogContext)) return;
      if (dialogContext.mounted) Navigator.pop(dialogContext, false);
    }
    try {
      final accepted = await _editorDialog<bool>(
        context: context,
        onBack: cancel,
        builder: (dialogContext) => AlertDialog(
          title: Text(AppLocalizations.of(context)!.cardTemplates),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _AppSelect<String>(
                  initialValue: kind,
                  decoration: InputDecoration(labelText: strings.deckType),
                  items: [
                    for (final e in localizedKinds(strings).entries)
                      DropdownMenuItem(value: e.key, child: Text(e.value)),
                  ],
                  onChanged: (v) => kind = v!,
                ),
                for (final key in ['frontStyle', 'backStyle'])
                  _AppSelect<String>(
                    initialValue:
                        localizedStyles(strings).containsKey(settings[key])
                        ? settings[key] as String
                        : 'auto',
                    decoration: InputDecoration(
                      labelText: key == 'frontStyle'
                          ? strings.frontLayout
                          : strings.backLayout,
                    ),
                    items: [
                      for (final e in localizedStyles(strings).entries)
                        DropdownMenuItem(value: e.key, child: Text(e.value)),
                    ],
                    onChanged: (v) => settings[key] = v,
                  ),
                if (widget.deck.cards.isNotEmpty)
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: front,
                    builder: (context, frontValue, _) =>
                        ValueListenableBuilder<TextEditingValue>(
                          valueListenable: back,
                          builder: (context, backValue, _) => Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    strings.previewLabel,
                                    style: Theme.of(context).textTheme.labelMedium,
                                  ),
                                  Text(
                                    strings.questionLabel,
                                    style: Theme.of(context).textTheme.labelLarge,
                                  ),
                                  CardContent(
                                    studyCardText(
                                      frontValue.text,
                                      widget.deck.cards.first,
                                      revealed: false,
                                    ),
                                    widget.deck.cards.first.media,
                                  ),
                                  const Divider(),
                                  Text(
                                    strings.answerLabel,
                                    style: Theme.of(context).textTheme.labelLarge,
                                  ),
                                  CardContent(
                                    studyCardText(
                                      backValue.text,
                                      widget.deck.cards.first,
                                      revealed: true,
                                    ),
                                    widget.deck.cards.first.media,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                  ),
                const SizedBox(height: 8),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(strings.advancedTemplateEditor),
                  subtitle: Text(strings.templateTokensHelp),
                  children: [
                    TextField(
                      controller: front,
                      minLines: 2,
                      maxLines: 4,
                      decoration: InputDecoration(
                        labelText: strings.frontTemplate,
                      ),
                    ),
                    TextField(
                      controller: back,
                      minLines: 2,
                      maxLines: 4,
                      decoration: InputDecoration(
                        labelText: strings.backTemplate,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => cancel(dialogContext),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(AppLocalizations.of(context)!.saveButton),
            ),
          ],
        ),
      );
      if (accepted != true) return;
      final oldKind = widget.deck.type;
      final oldSettings = widget.deck.settings;
      widget.deck
        ..type = kind
        ..settings = settings;
      final oldFront = widget.deck.frontTemplate;
      final oldBack = widget.deck.backTemplate;
      widget.deck
        ..frontTemplate = front.text
        ..backTemplate = back.text;
      try {
        await _saveCurrentDeck();
      } catch (_) {
        widget.deck
          ..type = oldKind
          ..settings = oldSettings
          ..frontTemplate = oldFront
          ..backTemplate = oldBack;
        rethrow;
      }
      if (mounted) setState(() {});
    } catch (error) {
      if (mounted) _showError(error);
    } finally {
      front.dispose();
      back.dispose();
    }
  }

  Future<void> _saveCurrentDeck() =>
      widget.onDeckSave?.call(widget.deck) ?? widget.onSave();

  Future<void> _note([BookFlashcard? card]) async {
    try {
      await editNote(context, widget.deck, _saveCurrentDeck, card);
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) _showError(e);
    }
  }

  Future<void> _editCard({BookFlashcard? card}) async {
    if (card?.templateId == 'fields-v1') {
      await _note(card);
      return;
    }
    final front = TextEditingController(text: card?.front ?? '');
    final back = TextEditingController(text: card?.back ?? '');
    final tags = TextEditingController(text: card?.tags.join(', ') ?? '');
    final originalFront = card?.front ?? '';
    final originalBack = card?.back ?? '';
    final originalTags = card?.tags.join(', ') ?? '';
    final originalMedia = List<FlashcardMedia>.of(card?.media ?? const []);
    final media = List<FlashcardMedia>.of(originalMedia);
    var type = card?.type ?? _lastCardType;
    final originalType = type;
    var addAnother = false;
    Future<void> cancel(BuildContext dialogContext) async {
      final mediaChanged = media.length != originalMedia.length ||
          List.generate(media.length, (i) => i).any(
            (i) =>
                i >= originalMedia.length ||
                media[i].name != originalMedia[i].name ||
                media[i].mimeType != originalMedia[i].mimeType ||
                media[i].data != originalMedia[i].data ||
                media[i].side != originalMedia[i].side,
          );
      final changed = front.text != originalFront ||
          back.text != originalBack ||
          tags.text != originalTags ||
          type != originalType ||
          mediaChanged;
      if (changed && !await _confirmEditorDiscard(dialogContext)) return;
      if (dialogContext.mounted) Navigator.pop(dialogContext, false);
    }
    try {
      final accepted = await _editorDialog<bool>(
        context: context,
        onBack: cancel,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: Text(
              card == null
                  ? AppLocalizations.of(context)!.addFlashcard
                  : AppLocalizations.of(context)!.editFlashcard,
            ),
            content: SizedBox(
              width: 520,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _AppSelect<String>(
                      initialValue: type,
                      decoration: InputDecoration(
                        labelText: AppLocalizations.of(context)!.cardTypeLabel,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'basic',
                          child: Text(AppLocalizations.of(context)!.basicCard),
                        ),
                        DropdownMenuItem(
                          value: 'cloze',
                          child: Text(AppLocalizations.of(context)!.clozeCard),
                        ),
                      ],
                      onChanged: (value) =>
                          setDialogState(() => type = value ?? 'basic'),
                    ),
                    _CardEditor(
                      front,
                      AppLocalizations.of(context)!.questionLabel,
                      media,
                      'front',
                      () => setDialogState(() {}),
                      helper: type == 'cloze'
                          ? AppLocalizations.of(context)!.clozeSyntaxHelp
                          : null,
                    ),
                    _CardEditor(
                      back,
                      AppLocalizations.of(context)!.answerLabel,
                      media,
                      'back',
                      () => setDialogState(() {}),
                    ),
                    TextField(
                      controller: tags,
                      decoration: InputDecoration(
                        labelText: AppLocalizations.of(context)!.tagsLabel,
                        hintText: AppLocalizations.of(context)!.tagsHint,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 6,
                        children: [
                          for (final item in media)
                            InputChip(
                              label: Text(item.name),
                              onDeleted: () => setDialogState(() {
                                media.remove(item);
                                for (final c in [front, back]) {
                                  c.text = c.text
                                      .replaceAll(
                                        '<img src="${item.name}">',
                                        '',
                                      )
                                      .replaceAll('[sound:${item.name}]', '');
                                }
                              }),
                            ),
                          ActionChip(
                            avatar: const Icon(Icons.image_outlined, size: 18),
                            label: Text(
                              AppLocalizations.of(context)!.attachImage,
                            ),
                            onPressed: () async {
                              final files = await FilePicker.pickFiles(
                                type: FileType.image,
                              );
                              if (files.isEmpty) return;
                              final file = files.first;
                              final bytes = await file.readAsBytes();
                              final extension =
                                  file.extension?.toLowerCase() ?? 'jpg';
                              final mimeType = extension == 'png'
                                  ? 'image/png'
                                  : extension == 'webp'
                                  ? 'image/webp'
                                  : 'image/jpeg';
                              setDialogState(
                                () => media.add(
                                  FlashcardMedia(
                                    name: file.name,
                                    mimeType: mimeType,
                                    data: base64Encode(bytes),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => cancel(dialogContext),
                child: Text(AppLocalizations.of(context)!.cancel),
              ),
              if (card == null)
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: front,
                  builder: (context, value, _) => TextButton(
                    onPressed: value.text.trim().isEmpty ||
                            (type == 'cloze' && _ankiClozeOrdinals(value.text).isEmpty)
                        ? null
                        : () {
                            addAnother = true;
                            Navigator.pop(dialogContext, true);
                          },
                    child: Text('${_appStrings(context).saveButton} + ${_appStrings(context).newCard}'),
                  ),
                ),
              _RequiredTextButton(
                front,
                _appStrings(context).saveButton,
                cloze: type == 'cloze',
              ),
            ],
          ),
        ),
      );
      if (accepted != true || front.text.trim().isEmpty) return;
      _lastCardType = type;
      final next = BookFlashcard(
        id: card?.id,
        ankiGuid: card?.ankiGuid,
        ankiOrdinal: card?.ankiOrdinal ?? 0,
        fields: card?.fields,
        templateId: card?.templateId,
        fsrsState: card?.fsrsState,
        updatedAt: DateTime.now(),
        front: front.text.trim(),
        back: back.text.trim(),
        type: type,
        tags: tags.text
            .split(',')
            .map((tag) => tag.trim())
            .where((tag) => tag.isNotEmpty)
            .toSet()
            .toList(),
        media: media,
        dueAt: card?.dueAt,
        intervalDays: card?.intervalDays ?? 0,
        easeFactor: card?.easeFactor ?? 2.5,
        reviewCount: card?.reviewCount ?? 0,
        lapses: card?.lapses ?? 0,
        suspended: card?.suspended ?? false,
        favorite: card?.favorite ?? false,
        lastReviewedAt: card?.lastReviewedAt,
        reviews: card?.reviews,
        createdAt: card?.createdAt,
      );
      final oldIndex = card == null ? -1 : widget.deck.cards.indexOf(card);
      final replacements = splitClozeCards(next);
      final start = oldIndex < 0 ? widget.deck.cards.length : oldIndex;
      widget.deck.cards.replaceRange(start, start + (oldIndex < 0 ? 0 : 1), replacements);
      try {
        await _saveCurrentDeck();
      } catch (_) {
        widget.deck.cards.replaceRange(start, start + replacements.length, [
          if (oldIndex >= 0) card!,
        ]);
        rethrow;
      }
      if (mounted) setState(() {});
      if (addAnother && mounted) unawaited(_editCard());
    } catch (error) {
      if (mounted) _showError(error);
    } finally {
      front.dispose();
      back.dispose();
      tags.dispose();
    }
  }

  Future<void> _deleteCard(BookFlashcard card) async {
    final index = widget.deck.cards.indexOf(card);
    if (index < 0) return;
    widget.deck.cards.remove(card);
    try {
      await _saveCurrentDeck();
      if (mounted) {
        setState(() {});
        _undoCards(
          context,
          widget.deck,
          {card: index},
          widget.onSave,
          () => setState(() {}),
        );
      }
    } catch (error) {
      widget.deck.cards.insert(math.min(index, widget.deck.cards.length), card);
      if (mounted) {
        setState(() {});
        _showError(error);
      }
    }
  }

  Future<void> _toggleSuspended(BookFlashcard card) async {
    final original = card.suspended;
    final previousUpdate = card.updatedAt;
    card.updatedAt = DateTime.now();
    card.suspended = !original;
    try {
      await _saveCurrentDeck();
      if (mounted) setState(() {});
    } catch (error) {
      card.suspended = original;
      card.updatedAt = previousUpdate;
      if (mounted) {
        setState(() {});
        _showError(error);
      }
    }
  }

  void _showError(Object error) {
    ScaffoldMessenger.of(context).showTimedNotice(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.flashcardSaveError(errorText(error))),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final now = DateTime.now();
    final summary = DeckSummary(widget.deck, now);
    final visibleCards = _cardList.visible(widget.deck.cards, query, sort, now);
    final selectedVisible = visibleCards.where(selectedCards.contains).length;
    return Scaffold(
      appBar: AppBar(
        leading: selectedCards.isEmpty
            ? null
            : CloseButton(onPressed: () => setState(selectedCards.clear)),

        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: _SearchBox(
                    strings.searchFlashcards,
                    _changeQuery,
                  ),
                ),
                PopupMenuButton<int>(
                  tooltip: strings.sortBy,
                  initialValue: sort,
                  icon: const Icon(Icons.sort),
                  onSelected: _changeOrder,
                  itemBuilder: (_) => [
                    for (final (i, title) in [
                      strings.newestFirst,
                      strings.dueDate,
                      strings.cardSideA,
                      strings.sortCreated,
                    ].indexed)
                      PopupMenuItem(value: i, child: Text(title)),
                  ],
                ),
              ],
            ),
          ),
        ),
        title: Text(
          selectedCards.isEmpty
              ? widget.deck._displayName(context)
              : strings.selectedItems(selectedCards.length),
        ),
        actions: selectedCards.isNotEmpty
            ? [
                IconButton(
                  tooltip: strings.selectEvery,
                  icon: const Icon(Icons.select_all),
                  onPressed: () => setState(() => selectedCards.addAll(visibleCards)),
                ),
                IconButton(
                  tooltip: strings.move,
                  icon: const Icon(Icons.drive_file_move_outline),
                  onPressed: _moveSelectedCards,
                ),
                PopupMenuButton<String>(
                  tooltip: MaterialLocalizations.of(context).moreButtonTooltip,
                  onSelected: (value) {
                    if (value == 'add') _changeSelectedTags(add: true);
                    if (value == 'remove') _changeSelectedTags(add: false);
                  },
                  itemBuilder: (_) => [
                    _action('add', Icons.label_outline, strings.addTags),
                    _action('remove', Icons.label_off_outlined, strings.removeTags),
                  ],
                ),
                IconButton(
                  tooltip: strings.deleteButton,
                  icon: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
                  onPressed: _deleteSelectedCards,
                ),
              ]
            : [
          IconButton(
            icon: const Icon(Icons.insights, size: 20),
            tooltip: strings.statistics,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => StudyDashboard([
                  widget.deck,
                ], title: widget.deck._displayName(context)),
              ),
            ),
          ),
          ..._infoActions(
            context,
            includeStatistics: false,
            includeEditorInfo: false,
          ),
        ],
      ),
      floatingActionButton: selectedCards.isNotEmpty
          ? null
          : FloatingActionButton.extended(
        heroTag: null,
        onPressed: () async {
          final fields = await showModalBottomSheet<bool>(
            context: context,
            showDragHandle: true,
            builder: (ctx) => SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(Icons.style_outlined),
                    title: Text(strings.simpleCard),
                    onTap: () => Navigator.pop(ctx, false),
                  ),
                  ListTile(
                    leading: const Icon(Icons.dynamic_form),
                    title: Text(strings.fieldCard),
                    onTap: () => Navigator.pop(ctx, true),
                  ),
                ],
              ),
            ),
          );
          if (!mounted || fields == null) return;
          if (fields) {
            await _note();
          } else {
            await _editCard();
          }
        },
        label: Text(strings.newCard),
        icon: const Icon(Icons.add),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        itemCount: visibleCards.length + 1,
        itemBuilder: (_, index) {
          if (index == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  strings.reviewQueueCounts(
                    widget.deck.dueCount(now),
                    widget.deck.newCount,
                  ),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed:
                      widget.deck.archived || widget.deck.cards.isEmpty
                      ? null
                      : _study,
                  icon: const Icon(Icons.play_arrow),
                  label: Text(strings.startReview),
                ),
                if (widget.deck.cards.isNotEmpty)
                  _RatingFilter(
                    summary.ratings,
                    summary.favoriteRatings,
                    _ratings,
                    (i) => setState(() {
                      if (!_ratings.remove(i)) _ratings.add(i);
                    }),
                    widget.deck.archived ? null : _studyRatings,
                  ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: strings.cardTemplates,
                      icon: const Icon(Icons.dashboard_customize_outlined),
                      onPressed: () => _editDeckTemplates(),
                    ),
                    IconButton(
                      tooltip: strings.cardGrid,
                      icon: const Icon(Icons.table_rows_outlined),
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => _Grid(
                              widget.deck,
                              widget.onSave,
                              widget.decks,
                              widget.onReview,
                              (card) => _editCard(card: card),
                            ),
                          ),
                        );
                        if (mounted) setState(() {});
                      },
                    ),
                    IconButton(
                      tooltip: strings.studySetup,
                      icon: const Icon(Icons.tune),
                      onPressed: () => _options(),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (selectedCards.isNotEmpty && selectedCards.length > selectedVisible)
                  Text(strings.selectedHidden(selectedCards.length - selectedVisible)),
                if (query.isNotEmpty)
                  Text(strings.searchResults(visibleCards.length)),
                if (visibleCards.isEmpty)
                  Text(
                    query.isEmpty
                        ? strings.noFlashcardsInDeck
                        : strings.noMatchingFlashcards,
                  ),
              ],
            );
          }
          final card = visibleCards[index - 1];
          return Opacity(
            opacity: card.suspended ? 0.65 : 1,
            child: ListTile(
              selected: selectedCards.contains(card),
              contentPadding: EdgeInsets.zero,
              leading: selectedCards.isNotEmpty
                  ? Checkbox(
                      value: selectedCards.contains(card),
                      onChanged: (_) => _toggleCardSelection(card),
                    )
                  : Icon(
                card.suspended
                    ? Icons.pause_circle_outline
                    : card.isNew
                    ? Icons.fiber_new
                    : card.isDue(now)
                    ? Icons.schedule
                    : Icons.check_circle_outline,
                color: card.suspended
                    ? null
                    : card.isNew
                    ? Theme.of(context).colorScheme.primary
                    : card.isDue(now)
                    ? Theme.of(context).colorScheme.tertiary
                    : null,
              ),
              title: Text(
                _cardList.title(card),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (card.back.isNotEmpty)
                    Text(
                      _cardList.answer(card),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  if (card.tags.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        card.tags.map(_displayCardTag).join('  ·  '),
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(height: 1.45),
                      ),
                    ),
                  if (card.dueAt != null || card.reviewCount > 0 || card.suspended)
                    Text(
                      [
                        if (card.dueAt != null)
                          MaterialLocalizations.of(context)
                              .formatShortDate(card.dueAt!.toLocal()),
                        if (card.reviewCount > 0)
                          strings.cardReviewCount(card.reviewCount),
                        if (card.suspended) strings.suspendedCard,
                      ].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
              onTap: () {
                if (selectedCards.isNotEmpty) {
                  _toggleCardSelection(card);
                } else {
                  unawaited(_editCard(card: card));
                }
              },
              onLongPress: () => _toggleCardSelection(card),
              trailing: selectedCards.isNotEmpty
                  ? null
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _FavoriteButton(card.favorite, () => _favorite(card)),
                        PopupMenuButton<String>(
                          onSelected: (action) {
                            if (action == 'move') {
                              _moveCards(
                                context,
                                widget.decks,
                                widget.deck,
                                [card],
                                widget.onSave,
                                () {
                                  if (mounted) setState(() {});
                                },
                              );
                            } else if (action == 'suspend') {
                              unawaited(_toggleSuspended(card));
                            } else if (action == 'delete') {
                              unawaited(_deleteCard(card));
                            }
                          },
                          itemBuilder: (_) => [
                            if (widget.decks.any(
                              (d) => d != widget.deck && !d.folder && !d.archived,
                            ))
                              _action(
                                'move',
                                Icons.drive_file_move_outline,
                                strings.move,
                              ),
                            _action(
                              'suspend',
                              card.suspended
                                  ? Icons.play_circle_outline
                                  : Icons.pause_circle_outline,
                              card.suspended
                                  ? strings.unsuspendCard
                                  : strings.suspendCard,
                            ),
                            _action(
                              'delete',
                              Icons.delete_outline,
                              strings.deleteFlashcard,
                              Theme.of(context).colorScheme.error,
                            ),
                          ],
                        ),
                      ],
                    ),
            ),
          );
        },
      ),
    );
  }
}

// Only open quotes at the start of a field. Literal quotes in unquoted
// questions (including HTML attributes) must not swallow the next record.
Future<bool> _confirmRows(BuildContext context, List<int> rejected) async {
  if (rejected.isEmpty) return true;
  return await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(_appStrings(ctx).uiInvalidRows(rejected.length)),
      content: Text(_appStrings(ctx).importValidRowsPrompt(rejected.take(20).join(", "))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(_appStrings(ctx).cancel)),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(_appStrings(ctx).uiImportValidCards)),
      ],
    ),
  ) ?? false;
}

Iterable<List<String>> _ankiRows(String input, String delimiter, {void Function(int)? onRow}) sync* {
  var line = 1, firstLine = 1;
  var row = <String>[];
  final field = StringBuffer();
  var quoted = false;
  var start = true;
  for (var i = 0; i < input.length; i++) {
    final ch = input[i];
    if (ch == '\n') line++;
    if (start && row.isEmpty && ch == '#') {
      firstLine = ++line;
      final end = input.indexOf('\n', i);
      if (end < 0) return;
      i = end;
      continue;
    }
    if (ch == '"' && (quoted || start)) {
      if (quoted && i + 1 < input.length && input[i + 1] == '"') {
        field.write('"');
        i++;
      } else {
        quoted = !quoted;
      }
      start = false;
    } else if (!quoted && (ch == delimiter || ch == '\n')) {
      row.add(field.toString());
      field.clear();
      start = true;
      if (ch == '\n') {
        if (row.length > 1 || row.first.trim().isNotEmpty) {
          onRow?.call(firstLine);
          yield row;
        }
        firstLine = line;
        row = <String>[];
      }
    } else {
      field.write(ch);
      start = false;
    }
  }
  if (quoted) throw FormatException(appMessages.unclosedQuote);
  if (row.isNotEmpty || field.toString().trim().isNotEmpty) {
    onRow?.call(firstLine);
    yield [...row, field.toString()];
  }
}

String _guessAnkiSeparator(String input) {
  var best = '\t';
  var score = -1;
  // Break equal scores by the first field boundary, not punctuation
  // appearing later in an answer. Keep TSV priority for plain text.
  final first = const LineSplitter().convert(input).firstWhere(
    (line) => line.isNotEmpty && !line.startsWith('#'),
    orElse: () => '',
  );
  final boundary = RegExp(r'^(?:"(?:[^"]|"")*"|[^,;]*?)([,;])').firstMatch(first);
  final semicolon = boundary?[1] == ';';
  final candidates = semicolon ? ['\t', ';', ','] : ['\t', ',', ';'];
  for (final separator in candidates) {
    final widths = <int, int>{};
    try {
      for (final row in _ankiRows(input, separator).take(32)) {
        if (row.length > 1) {
          widths[row.length] = (widths[row.length] ?? 0) + 1;
        }
      }
    } on FormatException {
      continue;
    }
    for (final count in widths.values) {
      if (count > score) {
        score = count;
        best = separator;
      }
    }
  }
  return best;
}

List<BookFlashcard> parseAnkiText(String input, {List<int>? rejected}) {
  final normalized = input.replaceFirst('\uFEFF', '').replaceAll(RegExp(r'\r\n?'), '\n');
  final lines = const LineSplitter().convert(normalized)
      .takeWhile((line) => line.startsWith('#') || line.trim().isEmpty);
  final cards = <BookFlashcard>[];
  final separatorName = lines
      .where((line) => line.startsWith('#separator:'))
      .map((line) => line.substring('#separator:'.length).trim().toLowerCase())
      .firstOrNull;
  final separator = switch (separatorName) {
    'tab' => '\t',
    'comma' => ',',
    'semicolon' => ';',
    'colon' => ':',
    'pipe' => '|',
    'space' => ' ',
    _ => _guessAnkiSeparator(normalized),
  };
  final tagsDirective = lines
      .where((line) => line.startsWith('#tags'))
      .map((line) => RegExp(r'column:(\d+)').firstMatch(line))
      .whereType<RegExpMatch>()
      .firstOrNull;
  final tagColumn = tagsDirective == null
      ? 2
      : math.max(0, int.parse(tagsDirective.group(1)!) - 1).toInt();

  var line = 1;
  for (final fields in _ankiRows(normalized, separator, onRow: (n) => line = n)) {
    if (fields.length < 2 || fields.first.trim().isEmpty) {
      rejected?.add(line);
      continue;
    }
    final front = fields[0].trim();
    final back = fields[1].trim();
    final tagField = tagColumn < fields.length && tagColumn >= 2
        ? fields[tagColumn]
        : fields.length > 2
        ? fields.last
        : '';
    cards.add(
      BookFlashcard(
        front: front.replaceAll(
          RegExp(r'<br\s*/?>', caseSensitive: false),
          '\n',
        ),
        back: back.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n'),
        type: RegExp(r'\{\{c\d+::').hasMatch(front) ? 'cloze' : 'basic',
        tags: tagField
            .split(RegExp(r'\s+'))
            .map(_decodeAnkiTag)
            .map((tag) => tag.trim())
            .where((tag) => tag.isNotEmpty)
            .toSet()
            .toList(),
      ),
    );
  }
  return cards;
}

Future<List<FlashcardDeck>> openedDecks(String name, Uint8List bytes, {List<int>? rejected}) async {
  final ext = name.split('.').last.toLowerCase();
  final decks = switch (ext) {
    'csv' => [
      FlashcardDeck(
        name: name.substring(0, name.length - 4),
        cards: parseAnkiText(utf8.decode(bytes), rejected: rejected),
      ),
    ],
    'apkg' => await parseAnkiApkg(bytes),
    _ => throw FormatException(appMessages.chooseCardFormat),
  };
  if (decks.isEmpty || (ext == 'csv' && decks.first.cards.isEmpty)) {
    throw FormatException(appMessages.noCardsFound);
  }
  return decks;
}

String exportAnkiText(FlashcardDeck deck, {bool csv = false}) {
  final separator = csv ? ',' : '\t';
  String quote(String value) {
    final normalized = value
        .replaceAll('\r\n', '<br>')
        .replaceAll('\n', '<br>');
    if (!csv && !normalized.startsWith('#') && !normalized.contains(RegExp('[\\t"]'))) return normalized;
    return '"${normalized.replaceAll('"', '""')}"';
  }

  return [
    csv ? '#separator:Comma' : '#separator:Tab',
    '#html:true',
    '#tags column:3',
    for (final card in deck.cards)
      [
        _ankiFieldHtml(card.front),
        _ankiFieldHtml(card.back),
        card.tags.map(_encodeAnkiTag).join(' '),
      ].map(quote).join(separator),
  ].join('\n');
}


/// Compute all counters together. Expire at the first upcoming review,
/// including when the system clock moves backwards.
class DeckSummary {
  DeckSummary(FlashcardDeck deck, this.at)
      : length = deck.cardCount, archived = deck.archived,
        revision = deck._statsRevision {
    final saved = deck._summary;
    final millis = at.millisecondsSinceEpoch;
    final schedule = saved?['futureDue'];
    if (saved != null && saved['at'] <= millis &&
        deck._savedMetadata == jsonEncode(deck._metadata()) &&
        (schedule is List || saved['next'] == null || saved['next'] > millis)) {
      last = saved['last'];
      fresh = saved['fresh'];
      due = saved['due'];
      next = _dateFromJson(saved['next']);
      if (schedule is List) {
        // Sorted exact milliseconds: no rounding of short learning steps.
        var lo = 0, hi = schedule.length;
        while (lo < hi) {
          final mid = (lo + hi) ~/ 2;
          if ((schedule[mid] as int) <= millis) {
            lo = mid + 1;
          } else {
            hi = mid;
          }
        }
        due += lo;
        futureDue.addAll(schedule.skip(lo).cast<int>());
        next = futureDue.isEmpty ? null : DateTime.fromMillisecondsSinceEpoch(futureDue.first);
      }
      ratings.setAll(0, List<int>.from(saved['ratings']));
      if (saved['favoriteRatings'] is List) {
        favoriteRatings.setAll(0, List<int>.from(saved['favoriteRatings']));
      }
      return;
    }
    for (final card in deck.cards) {
      last = math.max(last, card.lastReviewedAt?.millisecondsSinceEpoch ?? 0);
      if (archived || card.suspended) continue;
      ratings[ratingBucket(card)]++;
      if (card.favorite) favoriteRatings[ratingBucket(card)]++;
      if (card.isNew) {
        fresh++;
      } else if (card.isDue(at)) {
        due++;
      } else {
        final date = card.availableAt!;
        futureDue.add(date.millisecondsSinceEpoch);
        if (next == null || date.isBefore(next!)) next = date;
      }
    }
    futureDue.sort();
  }

  final DateTime at;
  final int length;
  final int revision;
  final futureDue = <int>[];
  final bool archived;
  DateTime? next;
  int last = 0, fresh = 0, due = 0;
  final ratings = List.filled(6, 0);
  final favoriteRatings = List.filled(6, 0);

  bool valid(FlashcardDeck deck, DateTime now) =>
      deck._statsRevision == revision &&
      deck.archived == archived && deck.cardCount == length &&
      !now.isBefore(at) && (next == null || now.isBefore(next!));
}
