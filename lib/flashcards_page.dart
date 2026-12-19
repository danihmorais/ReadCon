part of 'main.dart';

class FlashcardsPage extends StatefulWidget {
  const FlashcardsPage({
    super.key,
    required this.decks,
    required this.onSave,
    this.folder,
  });
  final FlashcardDeck? folder;
  final List<FlashcardDeck> decks;
  final Future<void> Function() onSave;

  @override
  State<FlashcardsPage> createState() => _FlashcardsPageState();
}

enum _CollectionAction { unfilteredAnki, restoreJson, saveJson }

class _FlashcardsPageState extends State<FlashcardsPage> {
  bool showArchived = false;

  void refreshTree() => setState(() {});
  String query = '';

  Future<void> _review(List<FlashcardDeck> decks) async {
    if (decks.isEmpty) return;
    await launchStudy(
      context,
      decks,
      scopeQueue(decks, DateTime.now()),
      widget.folder == null ? 'library' : 'folder.${widget.folder!.id}',
      widget.onSave,
    );
    if (mounted) setState(() {});
  }

  Future<void> _createDeck({bool folder = false, String? parentId}) async {
    final name = TextEditingController();
    final description = TextEditingController();
    try {
      final accepted = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            folder
                ? "Nova pasta"
                : AppLocalizations.of(context)!.createFlashcardDeck,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                autofocus: true,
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
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(AppLocalizations.of(context)!.createButton),
            ),
          ],
        ),
      );
      if (accepted != true || name.text.trim().isEmpty) return;
      final deck = FlashcardDeck(
        type: folder ? "folder" : "basic",
        parentId: parentId,
        name: name.text.trim(),
        description: description.text.trim(),
      );
      widget.decks.add(deck);
      try {
        await widget.onSave();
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
        builder: (_) => deck.folder
            ? FlashcardsPage(
                decks: widget.decks,
                onSave: widget.onSave,
                folder: deck,
              )
            : FlashcardDeckPage(deck: deck, onSave: widget.onSave),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _editDeck(FlashcardDeck deck) async {
    final name = TextEditingController(text: deck.name);
    final description = TextEditingController(text: deck.description);
    try {
      final accepted = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            deck.folder
                ? 'Renomear pasta'
                : AppLocalizations.of(context)!.editFlashcardDeck,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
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
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(AppLocalizations.of(context)!.saveButton),
            ),
          ],
        ),
      );
      if (accepted != true || name.text.trim().isEmpty) return;
      final oldName = deck.name;
      final oldDescription = deck.description;
      deck
        ..name = name.text.trim()
        ..description = description.text.trim();
      try {
        await widget.onSave();
      } catch (_) {
        deck
          ..name = oldName
          ..description = oldDescription;
        rethrow;
      }
      if (mounted) setState(() {});
    } catch (error) {
      if (mounted) _showError(error);
    } finally {
      name.dispose();
      description.dispose();
    }
  }

  Future<void> _archive(FlashcardDeck deck) async {
    final old = deck.archived;
    deck.settings['archived'] = !old;
    try {
      await widget.onSave();
    } catch (e) {
      deck.settings['archived'] = old;
      if (mounted) _showError(e);
    }
    if (mounted) setState(() {});
  }

  Future<void> _deleteDeck(FlashcardDeck deck) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          deck.folder
              ? 'Excluir pasta?'
              : AppLocalizations.of(context)!.deleteFlashcardDeck,
        ),
        content: Text(
          deck.folder
              ? 'Os baralhos e as subpastas serão movidos para o nível anterior.'
              : AppLocalizations.of(context)!.deleteFlashcardDeckConfirmation(
                  deck.name,
                  deck.cards.length,
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(AppLocalizations.of(context)!.deleteButton),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final index = widget.decks.indexOf(deck);
    final children = widget.decks.where((d) => d.parentId == deck.id).toList();
    for (final child in children) {
      child.parentId = deck.parentId;
    }
    widget.decks.remove(deck);
    try {
      await widget.onSave();
      if (mounted) setState(() {});
    } catch (error) {
      widget.decks.insert(index, deck);
      for (final child in children) {
        child.parentId = deck.id;
      }
      if (mounted) {
        setState(() {});
        _showError(error);
      }
    }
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
        throw const FormatException('Unsupported flashcard package.');
      }
      final parsed = (decoded['decks'] as List)
          .map(
            (value) => FlashcardDeck.fromJson(Map<String, dynamic>.from(value)),
          )
          .toList();
      if (parsed.isEmpty) {
        throw const FormatException('The package contains no decks.');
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
        await widget.onSave();
      } catch (_) {
        for (final deck in imported) {
          widget.decks.remove(deck);
        }
        rethrow;
      }
      if (mounted) setState(() {});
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

  Future<void> _importAnkiPackage({bool filtered = true}) async {
    try {
      final Uint8List bytes;
      if (kIsWeb) {
        final selected = await pickAnkiBytes(filtered);
        if (selected == null || !mounted) return;
        bytes = selected;
      } else {
        final files = await FilePicker.pickFiles(type: FileType.any);
        if (files.isEmpty || !mounted) return;
        bytes = await files.first.readAsBytes();
      }
      final imported = await parseAnkiApkg(bytes);
      if (imported.isEmpty) {
        throw const FormatException('The Anki package contains no cards.');
      }
      final added = importDeckPaths(imported, widget.decks);
      widget.decks.addAll(added);
      try {
        await widget.onSave();
      } catch (_) {
        for (final deck in added) {
          widget.decks.remove(deck);
        }
        rethrow;
      }
      if (mounted) {
        setState(() {});
        final count = added.fold(0, (total, deck) => total + deck.cards.length);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.importedFlashcards(count),
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  Future<void> _exportAnkiPackage() async {
    try {
      final bytes = await buildAnkiApkg(widget.decks);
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.flashcardSaveError(error)),
      ),
    );
  }

  bool _matches(FlashcardDeck deck) {
    final value = query.trim().toLowerCase();
    if (value.isEmpty) return true;
    return deck.name.toLowerCase().contains(value) ||
        deck.description.toLowerCase().contains(value) ||
        deck.cards.any(
          (card) =>
              card.front.toLowerCase().contains(value) ||
              card.back.toLowerCase().contains(value) ||
              card.tags.any((tag) => tag.toLowerCase().contains(value)),
        );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final folder = widget.folder;
    final scope = studyScope(widget.decks, folder);
    final today = DateTime.now();
    final searching = query.trim().isNotEmpty;
    final visibleDecks =
        orderedDecks(widget.decks).where((d) {
          if (d.archived != showArchived || !_matches(d)) return false;
          final parents = d.ancestors(widget.decks);
          if (searching || showArchived) {
            return folder == null || parents.contains(folder);
          }
          return parents.lastOrNull == folder;
        }).toList()..sort(
          (a, b) => a.folder == b.folder
              ? a.name.toLowerCase().compareTo(b.name.toLowerCase())
              : a.folder
              ? -1
              : 1,
        );
    final counts = <String, int>{};
    for (final deck in scope) {
      for (final parent in deck.ancestors(widget.decks)) {
        counts.update(parent.id, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(folder?.name ?? strings.flashcardLibraryTitle),
        actions: [
          if (folder == null)
            PopupMenuButton<_CollectionAction>(
              icon: const Icon(Icons.more_vert),
              onSelected: (action) {
                switch (action) {
                  case _CollectionAction.unfilteredAnki:
                    unawaited(_importAnkiPackage(filtered: false));
                  case _CollectionAction.restoreJson:
                    unawaited(_importDeckCollection());
                  case _CollectionAction.saveJson:
                    unawaited(_exportCollection(widget.decks));
                }
              },
              itemBuilder: (_) => [
                if (kIsWeb)
                  PopupMenuItem(
                    value: _CollectionAction.unfilteredAnki,
                    child: Text(strings.importAnkiAllFiles),
                  ),
                PopupMenuItem(
                  value: _CollectionAction.restoreJson,
                  child: Text('${strings.importFlashcards} (.json)'),
                ),
                PopupMenuItem(
                  value: _CollectionAction.saveJson,
                  child: Text('${strings.exportFlashcards} (.json)'),
                ),
              ],
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          if (folder != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                folder.pathIn(widget.decks).replaceAll('::', '  ›  '),
              ),
            )
          else
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _importAnkiPackage(),
                  icon: const Icon(Icons.file_download_outlined),
                  label: Text(strings.importAnkiPackage),
                ),
                OutlinedButton.icon(
                  onPressed: _exportAnkiPackage,
                  icon: const Icon(Icons.file_upload_outlined),
                  label: Text(strings.exportAnkiPackage),
                ),
              ],
            ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.flashcardStudyOverview,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _StudyCountChip(
                        icon: Icons.schedule,
                        label: strings.dueCards,
                        count: scope.fold<int>(
                          0,
                          (n, d) => n + d.dueCount(today),
                        ),
                      ),
                      _StudyCountChip(
                        icon: Icons.fiber_new,
                        label: strings.newCards,
                        count: scope.fold<int>(0, (n, d) => n + d.newCount),
                      ),
                      _StudyCountChip(
                        icon: Icons.style_outlined,
                        label: strings.totalCards,
                        count: scope.fold<int>(0, (n, d) => n + d.cards.length),
                      ),
                      _StudyCountChip(
                        icon: Icons.done_all,
                        label: strings.reviewsToday,
                        count: scope.fold<int>(
                          0,
                          (n, d) => n + d.todayReviews(today),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (folder != null)
                    const Text('Inclui os baralhos ativos das subpastas.'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      FilledButton.icon(
                        onPressed: scope.isEmpty ? null : () => _review(scope),
                        icon: const Icon(Icons.play_arrow),
                        label: Text(
                          folder == null ? 'Revisar agora' : 'Revisar pasta',
                        ),
                      ),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.insights),
                        label: const Text('Estatísticas'),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                StudyDashboard(scope, title: folder?.name),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (folder == null)
                    Wrap(
                      children: [
                        TextButton.icon(
                          icon: const Icon(Icons.layers_outlined),
                          label: const Text('Revisão combinada'),
                          onPressed: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    _StudyLibrary(widget.decks, widget.onSave),
                              ),
                            );
                            if (mounted) setState(() {});
                          },
                        ),
                        TextButton.icon(
                          icon: const Icon(Icons.storage),
                          label: const Text('Armazenamento'),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => _StoragePage(widget.decks),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            onChanged: (value) => setState(() => query = value),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: strings.searchFlashcards,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              OutlinedButton.icon(
                label: Text(folder == null ? 'Nova pasta' : 'Nova subpasta'),
                onPressed: () =>
                    _createDeck(folder: true, parentId: folder?.id),
                icon: const Icon(Icons.create_new_folder_outlined),
              ),
              FilledButton.tonalIcon(
                onPressed: () => _createDeck(parentId: folder?.id),
                icon: const Icon(Icons.add),
                label: Text(strings.createFlashcardDeck),
              ),
              FilterChip(
                label: const Text('Arquivados'),
                selected: showArchived,
                onSelected: (v) => setState(() => showArchived = v),
              ),
            ],
          ),
          if (visibleDecks.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                widget.decks.isEmpty
                    ? strings.noFlashcardDecks
                    : strings.noMatchingFlashcards,
                textAlign: TextAlign.center,
              ),
            ),
          for (final deck in visibleDecks)
            Card(
              child: ListTile(
                leading: Icon(
                  deck.folder ? Icons.folder : Icons.style_outlined,
                ),
                title: Text(deck.name),
                subtitle: Text(
                  [
                    if ((searching || showArchived) && deck.parentId != null)
                      deck
                          .ancestors(widget.decks)
                          .map((d) => d.name)
                          .join(' › '),
                    if (deck.folder)
                      strings.deckCount(counts[deck.id] ?? 0)
                    else
                      '${strings.deckCardCount(deck.cards.length)} · '
                          '${strings.reviewQueueCounts(deck.dueCount(today), deck.newCount)}',
                  ].join('\n'),
                ),
                trailing: deck.inbox
                    ? const Icon(Icons.inbox_outlined)
                    : PopupMenuButton<String>(
                        onSelected: (action) {
                          if (action == 'archive') {
                            _archive(deck);
                          } else if (action == 'move') {
                            moveDeck(deck);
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
                          if (!deck.folder)
                            PopupMenuItem(
                              value: 'archive',
                              child: Text(
                                deck.archived ? 'Restaurar' : 'Arquivar',
                              ),
                            ),
                          if (deck.folder)
                            const PopupMenuItem(
                              value: 'folder',
                              child: Text('Nova subpasta'),
                            ),
                          if (deck.folder)
                            PopupMenuItem(
                              value: 'new',
                              child: Text(strings.createFlashcardDeck),
                            ),
                          const PopupMenuItem(
                            value: 'move',
                            child: Text('Mover'),
                          ),
                          PopupMenuItem(
                            value: 'edit',
                            child: Text(
                              deck.folder
                                  ? "Renomear pasta"
                                  : strings.editFlashcardDeck,
                            ),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text(
                              deck.folder
                                  ? "Excluir pasta"
                                  : strings.deleteFlashcardDeck,
                            ),
                          ),
                        ],
                      ),
                onTap: () => _openDeck(deck),
              ),
            ),
        ],
      ),
    );
  }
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
  Widget build(BuildContext context) =>
      Chip(avatar: Icon(icon, size: 18), label: Text('$label: $count'));
}

class FlashcardDeckPage extends StatefulWidget {
  const FlashcardDeckPage({
    super.key,
    required this.deck,
    required this.onSave,
  });
  final FlashcardDeck deck;
  final Future<void> Function() onSave;

  @override
  State<FlashcardDeckPage> createState() => _FlashcardDeckPageState();
}

class _FlashcardDeckPageState extends State<FlashcardDeckPage> {
  String query = '';

  Future<void> _options() async {
    final next = await studySettings(context, widget.deck);
    if (next == null || !mounted) return;
    final old = widget.deck.settings;
    final previous = [for (final c in widget.deck.cards) c.fsrsState];
    widget.deck.settings = next;
    widget.deck.migrateSchedules(DateTime.now());
    try {
      await widget.onSave();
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
    );
    if (mounted) setState(() {});
  }

  Future<void> _editDeckTemplates() async {
    final front = TextEditingController(text: widget.deck.frontTemplate);
    final back = TextEditingController(text: widget.deck.backTemplate);
    var kind = deckKinds.containsKey(widget.deck.type)
        ? widget.deck.type
        : 'custom';
    final settings = Map.of(widget.deck.settings);
    try {
      final accepted = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(AppLocalizations.of(context)!.cardTemplates),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: kind,
                  decoration: const InputDecoration(
                    labelText: 'Tipo de baralho',
                  ),
                  items: [
                    for (final e in deckKinds.entries)
                      DropdownMenuItem(value: e.key, child: Text(e.value)),
                  ],
                  onChanged: (v) => kind = v!,
                ),
                for (final key in ['frontStyle', 'backStyle'])
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: sideStyles.containsKey(settings[key])
                        ? settings[key] as String
                        : 'auto',
                    decoration: InputDecoration(
                      labelText: key == 'frontStyle'
                          ? 'Layout da frente'
                          : 'Layout do verso',
                    ),
                    items: [
                      for (final e in sideStyles.entries)
                        DropdownMenuItem(value: e.key, child: Text(e.value)),
                    ],
                    onChanged: (v) => settings[key] = v,
                  ),
                Text(AppLocalizations.of(context)!.templateTokensHelp),
                TextField(
                  controller: front,
                  minLines: 2,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context)!.frontTemplate,
                  ),
                ),
                TextField(
                  controller: back,
                  minLines: 2,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context)!.backTemplate,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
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
        await widget.onSave();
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

  Future<void> _note([BookFlashcard? card]) async {
    try {
      await editNote(context, widget.deck, widget.onSave, card);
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
    final media = List<FlashcardMedia>.of(card?.media ?? const []);
    var type = card?.type ?? 'basic';
    try {
      final accepted = await showDialog<bool>(
        context: context,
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
                    DropdownButtonFormField<String>(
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
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(AppLocalizations.of(context)!.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(AppLocalizations.of(context)!.saveButton),
              ),
            ],
          ),
        ),
      );
      if (accepted != true || front.text.trim().isEmpty) return;
      final next = BookFlashcard(
        id: card?.id,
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
        lastReviewedAt: card?.lastReviewedAt,
        reviews: card?.reviews,
        createdAt: card?.createdAt,
      );
      final oldIndex = card == null ? -1 : widget.deck.cards.indexOf(card);
      if (oldIndex < 0) {
        widget.deck.cards.add(next);
      } else {
        widget.deck.cards[oldIndex] = next;
      }
      try {
        await widget.onSave();
      } catch (_) {
        if (oldIndex < 0) {
          widget.deck.cards.remove(next);
        } else {
          widget.deck.cards[oldIndex] = card!;
        }
        rethrow;
      }
      if (mounted) setState(() {});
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
    widget.deck.cards.remove(card);
    try {
      await widget.onSave();
      if (mounted) setState(() {});
    } catch (error) {
      widget.deck.cards.insert(index, card);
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
      await widget.onSave();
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

  Future<void> _importAnkiText() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['txt', 'tsv', 'csv'],
    );
    if (files.isEmpty) return;
    try {
      final content = utf8.decode(
        await files.first.readAsBytes(),
        allowMalformed: true,
      );
      final imported = parseAnkiText(content);
      if (imported.isEmpty) {
        throw const FormatException('No valid Anki text cards were found.');
      }
      widget.deck.cards.addAll(imported);
      try {
        await widget.onSave();
      } catch (_) {
        for (final card in imported) {
          widget.deck.cards.remove(card);
        }
        rethrow;
      }
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.importedFlashcards(imported.length),
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  Future<void> _share() async {
    final title = widget.deck.name
        .replaceAll(RegExp(r'[^a-zA-Z0-9À-ÿ _-]'), '_')
        .trim();
    final name = '${title.isEmpty ? "readcon" : title}.csv';
    final csv = exportAnkiText(widget.deck, csv: true);
    try {
      if (await shareCsv(name, csv) == 'download') {
        await FilePicker.saveFile(
          fileName: name,
          mimeType: 'text/csv',
          bytes: Uint8List.fromList(utf8.encode(csv)),
        );
      }
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  Future<void> _exportAnkiText() async {
    final output = exportAnkiText(widget.deck);
    await FilePicker.saveFile(
      fileName: '${widget.deck.name}.txt',
      mimeType: 'text/plain',
      bytes: Uint8List.fromList(utf8.encode(output)),
    );
  }

  void _showError(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.flashcardSaveError(error)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final visibleCards = widget.deck.cards.where((card) {
      final value = query.trim().toLowerCase();
      if (value.isEmpty) return true;
      return card.front.toLowerCase().contains(value) ||
          card.back.toLowerCase().contains(value) ||
          card.tags.any((tag) => tag.toLowerCase().contains(value));
    }).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.deck.name),
        actions: [
          IconButton(
            tooltip: 'Compartilhar CSV',
            onPressed: widget.deck.cards.isEmpty ? null : _share,
            icon: const Icon(Icons.share_outlined),
          ),
          IconButton(
            tooltip: strings.cardTemplates,
            onPressed: _editDeckTemplates,
            icon: const Icon(Icons.dashboard_customize_outlined),
          ),
          IconButton(
            tooltip: strings.importAnkiText,
            onPressed: _importAnkiText,
            icon: const Icon(Icons.file_download_outlined),
          ),
          IconButton(
            tooltip: strings.exportFlashcards,
            onPressed: _exportAnkiText,
            icon: const Icon(Icons.file_upload_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                Wrap(
                  children: [
                    OutlinedButton.icon(
                      label: const Text('Estatísticas'),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => StudyDashboard([
                            widget.deck,
                          ], title: widget.deck.name),
                        ),
                      ),
                      icon: const Icon(Icons.insights),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _note(),
                      icon: const Icon(Icons.dynamic_form),
                      label: const Text('Campos'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => _Grid(widget.deck, widget.onSave),
                          ),
                        );
                        if (mounted) setState(() {});
                      },
                      icon: const Icon(Icons.table_rows_outlined),
                      label: const Text('Grade'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _options,
                      icon: const Icon(Icons.tune),
                      label: const Text('Configurar estudo'),
                    ),
                  ],
                ),
                Text(
                  strings.reviewQueueCounts(
                    widget.deck.dueCount(DateTime.now()),
                    widget.deck.newCount,
                  ),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed:
                            widget.deck.archived || widget.deck.cards.isEmpty
                            ? null
                            : _study,
                        icon: const Icon(Icons.play_arrow),
                        label: Text(strings.startReview),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      tooltip: strings.addFlashcard,
                      onPressed: () => unawaited(_editCard()),
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  onChanged: (value) => setState(() => query = value),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: strings.searchFlashcards,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: visibleCards.isEmpty
                ? Center(child: Text(strings.noFlashcardsInDeck))
                : ListView.builder(
                    itemCount: visibleCards.length,
                    itemBuilder: (context, index) {
                      final card = visibleCards[index];
                      return ListTile(
                        leading: Icon(
                          card.isCloze
                              ? Icons.visibility_off_outlined
                              : Icons.style_outlined,
                        ),
                        title: Text(
                          card.front.replaceAllMapped(
                            RegExp(
                              r'\{\{c\d+::(.*?)(?:::[^}]*)?\}\}',
                              dotAll: true,
                            ),
                            (match) => '[${match.group(1) ?? ''}]',
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          [
                            if (card.tags.isNotEmpty) card.tags.join(', '),
                            if (card.reviewCount > 0)
                              strings.cardReviewCount(card.reviewCount),
                            if (card.suspended) strings.suspendedCard,
                          ].join(' · '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => unawaited(_editCard(card: card)),
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) {
                            if (action == 'suspend') {
                              unawaited(_toggleSuspended(card));
                            } else if (action == 'delete') {
                              unawaited(_deleteCard(card));
                            }
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'suspend',
                              child: Text(
                                card.suspended
                                    ? strings.unsuspendCard
                                    : strings.suspendCard,
                              ),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text(strings.deleteFlashcard),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

List<BookFlashcard> parseAnkiText(String input) {
  final lines = input.replaceFirst('\uFEFF', '').split(RegExp(r'\r?\n'));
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
    _ =>
      input.contains('\t')
          ? '\t'
          : input.contains(';')
          ? ';'
          : input.contains(',')
          ? ','
          : '\t',
  };
  final tagsDirective = lines
      .where((line) => line.startsWith('#tags'))
      .map((line) => RegExp(r'column:(\d+)').firstMatch(line))
      .whereType<RegExpMatch>()
      .firstOrNull;
  final tagColumn = tagsDirective == null
      ? 2
      : math.max(0, int.parse(tagsDirective.group(1)!) - 1).toInt();

  for (final line in lines) {
    if (line.trim().isEmpty || line.startsWith('#')) continue;
    final fields = _parseDelimitedLine(line, separator);
    if (fields.length < 2) continue;
    final front = fields[0].trim();
    final back = fields[1].trim();
    if (front.isEmpty) continue;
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
            .map((tag) => tag.trim())
            .where((tag) => tag.isNotEmpty)
            .toSet()
            .toList(),
      ),
    );
  }
  return cards;
}

List<String> _parseDelimitedLine(String line, String delimiter) {
  final fields = <String>[];
  final buffer = StringBuffer();
  var quoted = false;
  for (var index = 0; index < line.length; index++) {
    final character = line[index];
    if (character == '"') {
      if (quoted && index + 1 < line.length && line[index + 1] == '"') {
        buffer.write('"');
        index++;
      } else {
        quoted = !quoted;
      }
    } else if (!quoted && character == delimiter) {
      fields.add(buffer.toString());
      buffer.clear();
    } else {
      buffer.write(character);
    }
  }
  fields.add(buffer.toString());
  return fields;
}

Future<List<FlashcardDeck>> openedDecks(String name, Uint8List bytes) async {
  final ext = name.split('.').last.toLowerCase();
  final decks = switch (ext) {
    'csv' => [
      FlashcardDeck(
        name: name.substring(0, name.length - 4),
        cards: parseAnkiText(utf8.decode(bytes)),
      ),
    ],
    'apkg' => await parseAnkiApkg(bytes),
    _ => throw const FormatException('Escolha APKG ou CSV.'),
  };
  if (decks.isEmpty || (ext == 'csv' && decks.first.cards.isEmpty)) {
    throw const FormatException('Nenhum cartão encontrado.');
  }
  return decks;
}

String exportAnkiText(FlashcardDeck deck, {bool csv = false}) {
  final separator = csv ? ',' : '\t';
  String quote(String value) {
    final normalized = value
        .replaceAll('\r\n', '<br>')
        .replaceAll('\n', '<br>');
    if (!csv && !normalized.contains(RegExp('[\\t"]'))) return normalized;
    return '"${normalized.replaceAll('"', '""')}"';
  }

  return [
    csv ? '#separator:Comma' : '#separator:Tab',
    '#html:true',
    '#tags column:3',
    for (final card in deck.cards)
      [card.front, card.back, card.tags.join(' ')].map(quote).join(separator),
  ].join('\n');
}
