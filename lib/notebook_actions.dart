part of 'main.dart';

class _NotebookAction {
  const _NotebookAction(this.key);
  final String key;
}

extension _NotebookActions on _NotebooksPageState {
  Iterable<List<_NoteNode>> walk(List<_NoteNode> nodes) sync* {
    for (final child in nodes.last.children) {
      final next = [...nodes, child];
      yield next;
      yield* walk(next);
    }
  }

  String location(List<_NoteNode> nodes) =>
      nodes.skip(1).map((n) => n.name).join(' › ');
  void message(String value) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showTimedNotice(SnackBar(content: Text(value)));
    }
  }

  Widget webEditor() {
    final node = page;
    final current = ModalRoute.isCurrentOf(context) ?? true;
    if (editorFrame != null) enableNotebook(editorFrame!, current && !menuOpen);
    final generation = editorGeneration;
    final colors = Theme.of(context).colorScheme;
    String hex(Color c) =>
        '#${c.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
    if (editorFailed) {
      return Center(
        child: TextButton.icon(
          icon: const Icon(Icons.refresh),
          label: Text(
            _appStrings(context).uiEditorFailedRetry,
          ),
          onPressed: () {
            editorFailed = false;
            editorGeneration++;
            save();
          },
        ),
      );
    }
    return HtmlElementView.fromTagName(
      key: ValueKey((node.id, generation)),
      tagName: 'iframe',
      onElementCreated: (element) {
        if (!mounted || generation != editorGeneration) return;
        editorFrame = element;
        mountNotebook(
          element,
          jsonEncode({
            'id': node.id,
            'name': node.name,
            'blocks': node.blocks,
            'rich': node.rich,
            'sheetSize': node.sheetSize,
            'fileDelta': true,
            'lang': Localizations.localeOf(context).languageCode,
            'theme': colors.brightness.name,
            'surface': hex(colors.surface),
            'foreground': hex(colors.onSurface),
            'penColor': hex(Color(widget.preferences.readerMarkupColor)),
            'penWidth': widget.preferences.readerMarkupWidth,
            'accent': hex(colors.secondaryContainer),
            'on-accent': hex(colors.onSecondaryContainer),
            'eraser': {
              'eraser',
              'eraserSelect',
            }.contains(widget.preferences.stylusButtonTool),
          }),
          (raw) {
            if (!mounted || generation != editorGeneration || node != page) {
              return;
            }
            final data = jsonDecode(raw) as Map<String, dynamic>;
            if (data['importBusy'] is bool) {
              unawaited(setImportBusy(data['importBusy'] as bool));
              return;
            }
            if (data['audioBusy'] is bool) {
              unawaited(setAudioBusy(data['audioBusy'] as bool));
              return;
            }
            if (data['error'] == true) {
              editorFailed = true;
              save();
              return;
            }
            final now = DateTime.now();
            final rich = data['rich'] as Map<String, dynamic>;
            final removed = data['removedFiles'] as List?;
            final files = rich['files'] as Map;
            if (removed != null) {
              final merged = Map<String, dynamic>.from(node.rich?['files'] as Map? ?? {});
              for (final key in removed) {
                merged.remove(key);
              }
              rich['files'] = merged..addAll(Map<String, dynamic>.from(files));
            }
            final changed =
                (removed != null && (files.isNotEmpty || removed.isNotEmpty)) ||
                node.rich?['data'] != rich['data'] ||
                node.rich?['paper'] != rich['paper'];
            if (!changed) return;
            if (node.rich != null &&
                (lastVersion == null ||
                    now.difference(lastVersion!).inMinutes >= 5)) {
              node.checkpoint();
              lastVersion = now;
            }
            node.rich = rich;
            node.indexText = data['text'];
            final title = (data['title'] as String).trim();
            if (title.isNotEmpty) node.name = title;
            scheduleSave();
          },
        );
      },
    );
  }

  Widget references() {
    final entries = walk([path.first])
        .where((p) => p.length == 4 && p.last != page);
    final book = widget.books
        .where((b) => b.storageId == page.book)
        .firstOrNull;
    final chips = <Widget>[
      if (page.book != null)
        InputChip(
          avatar: const Icon(Icons.menu_book, size: 18),
          label: Text(
            book?.name ?? _appStrings(context).uiBookUnavailable,
          ),
          onPressed: book == null || widget.onBook == null ? null : () {
            flush();
            widget.onBook!(book);
          },
          onDeleted: () {
            page.book = null;
            save();
          },
        ),
      for (final target in entries)
        if (page.links.contains(target.last.id) ||
            target.last.links.contains(page.id))
          InputChip(
            avatar: Icon(
              page.links.contains(target.last.id)
                  ? Icons.arrow_forward
                  : Icons.reply,
              size: 18,
            ),
            label: Text(target.last.name),
            tooltip: location(target),
            onPressed: () => navigate(target),
            onDeleted: page.links.contains(target.last.id)
                ? () {
                    page.links.remove(target.last.id);
                    save();
                  }
                : null,
          ),
    ];
    if (chips.isEmpty) return const SizedBox.shrink();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final chip in chips)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: chip,
            ),
        ],
      ),
    );
  }

  Future<T?> choose<T>(
    String title,
    List<T> items,
    String Function(T) label,
  ) async {
    if (items.isEmpty) {
      message(_appStrings(context).uiNoItemsAvailable);
      return null;
    }
    return showDialog<T>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(title),
        children: [
          for (final item in items)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, item),
              child: Text(label(item)),
            ),
        ],
      ),
    );
  }

  Future<void> makeCard() async {
    final hierarchy = _DeckIndex(widget.decks);
    final deck = await choose(
      _appStrings(context).uiChooseDeck,
      widget.decks.where((d) => !d.folder && !d.archived).toList(),
      (d) => _trail(context, d, widget.decks, hierarchy),
    );
    if (!mounted || deck == null) return;
    var front = page.name;
    var back = page.content;
    final form = GlobalKey<FormState>();
    String? requiredSide(String? value) => value == null || value.trim().isEmpty
        ? _appStrings(context).fieldRequired
        : null;
    final ok = await showDialog<bool>(
      barrierDismissible: false,
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_appStrings(context).flashcardCreateButton),
        content: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: front,
                  validator: requiredSide,
                  maxLines: 3,
                  minLines: 1,
                  decoration: InputDecoration(labelText: _appStrings(context).cardSideA),
                  onChanged: (v) => front = v,
                ),
                TextFormField(
                  initialValue: back,
                  validator: requiredSide,
                  maxLines: 7,
                  minLines: 2,
                  decoration: InputDecoration(labelText: _appStrings(context).cardSideB),
                  onChanged: (v) => back = v,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_appStrings(context).cancel),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(ctx, true);
              }
            },
            child: Text(_appStrings(context).createButton),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    String escape(String s) =>
        const HtmlEscape().convert(s).replaceAll('\n', '<br>');
    final card = BookFlashcard(
        front: escape(front),
        back: escape(back),
        tags: [path[1].name.trim().replaceAll(RegExp(r'\s+'), '_')],
      );
    await widget.onCard!(deck.id, card);
    if (mounted) {
      final destination = widget.decks.where((d) => d.cards.contains(card)).firstOrNull ?? deck;
      final name = _trail(context, destination, widget.decks);
      message(
        _appStrings(context).uiCardAddedTo(name),
      );
    }
  }

  Future<void> exportNotes() async {
    final items = path.length == 1 ? path.first.children : [path[1]];
    for (final item in items) {
      await _expandBranch(item, history:true);
    }
    if (!mounted) return;
    final data = jsonEncode({
      'format': 'readcon-notebooks',
      'version': 1,
      'notebooks': items,
    });
    await _saveDocument(context, 'ReadCon-Cadernos.json', data);
  }

  Future<void> importNotes() async {
    final files = await FilePicker.pickFiles(type: FileType.any);
    if (files.isEmpty || !mounted) return;
    final raw = jsonDecode(utf8.decode(await files.first.readAsBytes()));
    if (!mounted) return;
    if (raw is! Map ||
        raw['format'] != 'readcon-notebooks' ||
        raw['version'] != 1) {
      throw const FormatException();
    }
    final incoming = (raw['notebooks'] as List)
        .map((n) => _NoteNode.read(n))
        .toList();
    if (incoming.isEmpty) throw const FormatException();
    final root = _NoteNode('')..children.addAll(incoming);
    final all = walk([root]).toList();
    final ids = <String, String>{};
    for (final entry in all) {
      final node = entry.last;
      if (entry.length > 4 || ids.containsKey(node.id)) {
        throw const FormatException();
      }
      ids[node.id] = DocumentStorage.createId();
    }
    for (final entry in all) {
      final n = entry.last;
      n.id = ids[n.id]!;
      final links = n.links.map((id) => ids[id] ?? id).toList();
      n.links
        ..clear()
        ..addAll(links);
      for (final version in n.versions) {
        version['links'] = [
          for (final id in version['links'] ?? []) ids[id] ?? id,
        ];
      }
    }
    page.children.addAll(incoming);
    final expected = revision + 1;
    await save();
    if (!mounted || revision != expected) return;
    if (failed) {
      message(
        _appStrings(context).uiImportCouldNotBeSavedRetry,
      );
      return;
    }
    message(
      _appStrings(context).uiNotebooksImportedAsCopies,
    );
  }

  Map<String, String> _menuActions() {
    final actions = <String, String>{
      if (path.length == 1)
        'import': _appStrings(context).uiImportNotebooks,
      if (path.length == 3)
        'template': _appStrings(context).uiPageFromTemplate,
      if (path.length == 3)
        'size': _appStrings(context).uiNewPageSize,
      if (path.length == 3 && widget.books.isNotEmpty)
        'highlights': _appStrings(context).uiPageFromBookHighlights,
      if (path.length == 4) ...{
        'markdown': _appStrings(context).uiExportPageAsMarkdown,
        'link': _appStrings(context).uiLinkPage,
        'book': _appStrings(context).uiLinkBook,
        if (widget.onCard != null)
          'card': _appStrings(context).flashcardCreateButton,
        'snapshot': _appStrings(context).uiSaveVersion,
        'history': _appStrings(context).uiVersionHistory,
        'move': _appStrings(context).uiMoveToSection,
        'copy': _appStrings(context).uiDuplicatePage,
      },
      if (path.length > 1) 'rename': _appStrings(context).uiRename,
      'export': path.length == 1
          ? _appStrings(context).uiExportNotebooks
          : _appStrings(context).uiExportNotebook,
      if (path.length > 1) 'delete': _appStrings(context).deleteButton,
    };
    return actions;
  }

  List<PopupMenuEntry<T>> _menuItems<T>(
    Map<String, String> actions,
    T Function(String key) value,
  ) => [
        for (final a in actions.entries) ...[
          if ({'delete', 'move', 'snapshot'}.contains(a.key))
            const PopupMenuDivider(),
          PopupMenuItem<T>(
            value: value(a.key),
            child: Row(
              children: [
                Icon(
                  switch (a.key) {
                    'size' => Icons.straighten,
                    'delete' => Icons.delete_outline,
                    'history' => Icons.history,
                    'snapshot' => Icons.save_outlined,
                    'copy' => Icons.copy,
                    'rename' => Icons.edit_outlined,
                    'move' => Icons.drive_file_move_outline,
                    'link' => Icons.link,
                    'book' => Icons.book_outlined,
                    'card' => Icons.style_outlined,
                    'export' || 'markdown' => Icons.download,
                    'import' => Icons.upload,
                    _ => Icons.note_add_outlined,
                  },
                  color: a.key == 'delete'
                      ? Theme.of(context).colorScheme.error
                      : null,
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    a.value,
                    style: a.key == 'delete'
                        ? TextStyle(color: Theme.of(context).colorScheme.error)
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ],
        ];

  void _openMenu() {
    FocusManager.instance.primaryFocus?.unfocus();
    setMenuOpen(true);
  }

  Future<void> _runAction(Map<String, String> actions, String key) async {
        final title = actions[key]!;
        try {
          if (key == 'copy' || key == 'history') {
            final target = page;
            await _hydrate(target, history:true);
            if (!mounted || page != target) return;
          }
          switch (key) {
            case 'import':
              await importNotes();
            case 'markdown':
              await _saveDocument(
                context,
                'ReadCon.md',
                '# ${page.name}\n\n${page.content}',
              );
            case 'export':
              await exportNotes();
            case 'rename':
              await nameDialog(node: page);
            case 'delete':
              await remove();
            case 'size':
              final section = page;
              final strings = _appStrings(context);
              final sizes = {
                'auto': strings.readerPageFlowAutomatic,
                'a4': strings.uiPaperA4,
                'a5': strings.uiPaperA5,
                'letter': strings.uiPaperLetter,
              };
              final size = await choose(
                title,
                sizes.keys.toList(),
                (id) => id == section.sheetSize ? '✓ ${sizes[id]}' : sizes[id]!,
              );
              if (!mounted || size == null || page != section) return;
              section.sheetSize = size;
              await save();
            case 'highlights':
              final destination = page;
              final source = await choose(title, widget.books, (b) => b.name);
              if (source == null || !mounted || page != destination) return;
              final lines = await notebookBookHighlights(source);
              if (!mounted || page != destination || !widget.books.contains(source)) return;
              final child = destination.newPage(source.name)..book = source.storageId;
              for (final (i, line) in lines.indexed) {
                child.blocks.add(
                  _NoteBlock(
                    line.heading ? _BlockKind.heading : _BlockKind.text,
                    Offset(24, 24 + i * 152.0),
                  )..text = line.text,
                );
              }
              if (child.blocks.isEmpty) {
                message(
                  _appStrings(context).uiNoHighlightsOrNotesInThisBook,
                );
                return;
              }
              page.children.add(child);
              navigate([...path, child]);
            case 'template':
              final templates = {
                _appStrings(context).uiCornellNotes: [
                  _appStrings(context).uiQuestions,
                  _appStrings(context).uiNotes,
                  _appStrings(context).uiSummary,
                ],
                _appStrings(context).uiReading: [
                  _appStrings(context).uiSource,
                  _appStrings(context).uiKeyIdeas,
                  _appStrings(context).uiQuotes,
                  _appStrings(context).uiReview,
                ],
                _appStrings(context).uiMeeting: [
                  _appStrings(context).uiAgenda,
                  _appStrings(context).uiDecisions,
                  _appStrings(context).uiNextSteps,
                ],
              };
              final picked = await choose(
                title,
                templates.keys.toList(),
                (s) => s,
              );
              if (picked != null && mounted) {
                await nameDialog(template: templates[picked]);
              }
            case 'link':
              final target = await choose(
                title,
                walk([path.first])
                    .where(
                      (p) =>
                          p.length == 4 &&
                          p.last != page &&
                          !page.links.contains(p.last.id),
                    )
                    .toList(),
                location,
              );
              if (target != null && mounted) {
                page.links.add(target.last.id);
                save();
              }
            case 'book':
              final book = await choose(title, widget.books, (b) => b.name);
              if (book != null && mounted) {
                page.book = book.storageId;
                save();
              }
            case 'card':
              await makeCard();
            case 'snapshot':
              page.checkpoint();
              final expected = revision + 1;
              await save();
              if (mounted && !failed && revision == expected) {
                message(_appStrings(context).uiVersionSaved);
              }
            case 'history':
              final selected = await choose(title, page.versions, (v) {
                final text = v['rich'] != null
                    ? _notebookBody(v['name'], v['text'] ?? '', v['rich'])
                    : (v['blocks'] as List).map((b) => b['text']).join(' ');
                final strings = _appStrings(context);
                final time = DateTime.fromMillisecondsSinceEpoch(v['time']);
                final stamp = DateFormat.yMd(strings.localeName).add_jms().format(time);
                final length = text.trim().characters.length;
                final count = MaterialLocalizations.of(context).formatDecimal(length);
                final unit = length == 1 ? strings.uiCharacter : strings.uiCharacters;
                return "$stamp · ${v['name']}\n${text.characters.take(80)} · $count $unit";
              });
              if (selected == null || !mounted) return;
              final restore = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: Text(
                    _appStrings(context).uiRestoreThisVersionPrompt,
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: Text(_appStrings(context).cancel),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: Text(_appStrings(context).restoreButton),
                    ),
                  ],
                ),
              );
              if (restore == true && mounted) {
                page.checkpoint();
                page.restore(selected);
                navigate([...path]);
              }
            case 'move':
              final target = await choose(
                title,
                walk([path.first])
                    .where((p) => p.length == 3 && p.last != path[2])
                    .toList(),
                location,
              );
              if (target != null && mounted) {
                final current = page;
                path[2].children.remove(current);
                target.last.children.add(current);
                navigate([...target, current]);
              }
            case 'copy':
              final names = path[2].children.map((child) => child.name).toSet();
              var suffix = 2;
              while (names.contains('${page.name} ($suffix)')) {
                suffix++;
              }
              final copy = _NoteNode.read(jsonDecode(jsonEncode(page)))
                ..id = DocumentStorage.createId()
                ..name = '${page.name} ($suffix)';
              path[2].children.add(copy);
              navigate([...path.take(3), copy]);
          }
        } catch (error) {
          debugPrint('Notebook action failed: $error');
          if (mounted) {
            message(
              _appStrings(context).uiCouldNotCompleteTheAction,
            );
          }
        } finally {
          if (mounted) setMenuOpen(false);
        }
  }

  Widget actionsMenu() {
    final actions = _menuActions();
    return PopupMenuButton<String>(
      onOpened: _openMenu,
      onCanceled: () => setMenuOpen(false),
      itemBuilder: (_) => _menuItems(actions, (key) => key),
      onSelected: (key) => _runAction(actions, key),
    );
  }

  HomeTabMenu tabMenu() {
    final actions = _menuActions();
    return HomeTabMenu(
      items: _menuItems<Object>(actions, _NotebookAction.new),
      onOpened: _openMenu,
      onClosed: () {
        if (mounted) setMenuOpen(false);
      },
      onSelected: (value) =>
          _runAction(actions, (value as _NotebookAction).key),
    );
  }
}

Iterable<String> notebookPdfHighlights(Iterable<BookMarkup> marks) sync* {
  final groups = <(int, String), List<String>>{};
  for (final mark in marks) {
    if (mark.kind != 'textHighlight' || mark.hidden || mark.text.trim().isEmpty) continue;
    final selection = mark.selectionId;
    final group = selection == null || selection.isEmpty ? mark.id : selection;
    (groups[(mark.page, group)] ??= []).add(mark.text.trim());
  }
  final seen = <(int, String)>{};
  for (final entry in groups.entries) {
    final quote = entry.value.join(' ');
    if (quote.isNotEmpty && seen.add((entry.key.$1, quote))) yield quote;
  }
}


Future<List<({String text, bool heading})>> notebookBookHighlights(
  Book source, {
  Future<String?> Function(String)? readLayer,
}) async {
  final pages = BookPages.of(source);
  if (pages.pending) {
    await pages.load(source, readLayer ?? (await PreferencesStore.getInstance()).readLayer);
  }
  return [
    if (source.note.trim().isNotEmpty) (text: source.note, heading: false),
    for (final mark in source.highlights) ...[
      if (mark.quote.trim().isNotEmpty) (text: mark.quote, heading: true),
      if (mark.note.trim().isNotEmpty) (text: mark.note, heading: false),
    ],
    for (final quote in notebookPdfHighlights(source.markups))
      (text: quote, heading: true),
    for (final mark in source.markups)
      if (!mark.hidden && const {'note', 'callout', 'pin'}.contains(mark.kind) &&
          mark.text.trim().isNotEmpty)
        (text: mark.text.trim(), heading: false),
  ];
}
