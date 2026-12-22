part of 'main.dart';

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
            t(
              'Falha ao abrir o editor. Tentar novamente',
              'Editor failed. Retry',
            ),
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
            book?.name ?? t('Livro indisponível', 'Book unavailable'),
          ),
          onPressed: book == null ? null : () => widget.onBook?.call(book),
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
      message(t('Nenhum item disponível', 'No items available'));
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
    final deck = await choose(
      t('Escolher baralho', 'Choose deck'),
      widget.decks.where((d) => !d.folder && !d.archived).toList(),
      (d) => d.pathIn(widget.decks),
    );
    if (!mounted || deck == null) return;
    var front = page.name;
    var back = page.content;
    if (page.rich != null && page.rich?['bodyIndex'] != true && back.startsWith('$front\n')) {
      back = back.substring(front.length + 1).trim();
    }
    final ok = await showDialog<bool>(
      barrierDismissible: false,
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('Criar flashcard', 'Create flashcard')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: front,
                maxLines: 3,
                minLines: 1,
                decoration: InputDecoration(labelText: t('Frente', 'Front')),
                onChanged: (v) => front = v,
              ),
              TextFormField(
                initialValue: back,
                maxLines: 7,
                minLines: 2,
                decoration: InputDecoration(labelText: t('Verso', 'Back')),
                onChanged: (v) => back = v,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t('Cancelar', 'Cancel')),
          ),
          FilledButton(
            onPressed: () {
              if (front.trim().isNotEmpty && back.trim().isNotEmpty) {
                Navigator.pop(ctx, true);
              }
            },
            child: Text(t('Criar', 'Create')),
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
      final name = destination.pathIn(widget.decks);
      message(
        t(
          'Cartão criado em $name',
          'Card added to $name',
        ),
      );
    }
  }

  Future<void> exportNotes() async {
    final items = path.length == 1 ? path.first.children : [path[1]];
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
        t(
          'Falha ao salvar a importação. Tente novamente.',
          'Import could not be saved. Retry.',
        ),
      );
      return;
    }
    message(
      t('Cadernos importados como cópias', 'Notebooks imported as copies'),
    );
  }

  Widget actionsMenu() {
    final actions = <String, String>{
      if (path.length == 1)
        'import': t('Importar cadernos', 'Import notebooks'),
      if (path.length == 3)
        'template': t('Página com modelo', 'Page from template'),
      if (path.length == 3)
        'size': t('Tamanho das novas páginas', 'New page size'),
      if (path.length == 3 && widget.books.isNotEmpty)
        'highlights': t(
          'Página de destaques do livro',
          'Page from book highlights',
        ),
      if (path.length == 4) ...{
        'markdown': t('Exportar página em Markdown', 'Export page as Markdown'),
        'link': t('Vincular página', 'Link page'),
        'book': t('Vincular livro', 'Link book'),
        if (widget.onCard != null)
          'card': t('Criar flashcard', 'Create flashcard'),
        'snapshot': t('Salvar versão', 'Save version'),
        'history': t('Histórico de versões', 'Version history'),
        'move': t('Mover para seção', 'Move to section'),
        'copy': t('Duplicar página', 'Duplicate page'),
      },
      if (path.length > 1) 'rename': t('Renomear', 'Rename'),
      'export': path.length == 1
          ? t('Exportar cadernos', 'Export notebooks')
          : t('Exportar caderno', 'Export notebook'),
      if (path.length > 1) 'delete': t('Excluir', 'Delete'),
    };
    return PopupMenuButton<String>(
      onOpened: () {
        FocusManager.instance.primaryFocus?.unfocus();
        setMenuOpen(true);
      },
      onCanceled: () => setMenuOpen(false),
      itemBuilder: (_) => [
        for (final a in actions.entries) ...[
          if ({'delete', 'move', 'snapshot'}.contains(a.key))
            const PopupMenuDivider(),
          PopupMenuItem(
            value: a.key,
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
      ],
      onSelected: (key) async {
        final title = actions[key]!;
        try {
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
              final sizes = {
                'auto': t('Automático', 'Automatic'),
                'a4': 'A4 · 210 × 297 mm',
                'a5': 'A5 · 148 × 210 mm',
                'letter': t('Carta', 'Letter') + ' · 216 × 279 mm',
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
              final source = await choose(title, widget.books, (b) => b.name);
              if (source == null || !mounted) return;
              final child = page.newPage(source.name)..book = source.storageId;
              void line(String text, _BlockKind kind) {
                if (text.trim().isEmpty) return;
                child.blocks.add(
                  _NoteBlock(kind, Offset(24, 24 + child.blocks.length * 152.0))
                    ..text = text,
                );
              }
              line(source.note, _BlockKind.text);
              for (final mark in source.highlights) {
                line(mark.quote, _BlockKind.heading);
                line(mark.note, _BlockKind.text);
              }
              for (final text in notebookPdfHighlights(source.markups)) {
                line(text, _BlockKind.heading);
              }
              if (child.blocks.isEmpty) {
                message(
                  t(
                    'Este livro ainda não tem destaques ou notas.',
                    'No highlights or notes in this book yet.',
                  ),
                );
                return;
              }
              page.children.add(child);
              navigate([...path, child]);
            case 'template':
              final templates = {
                t('Método Cornell', 'Cornell notes'): [
                  t('Perguntas', 'Questions'),
                  t('Anotações', 'Notes'),
                  t('Resumo', 'Summary'),
                ],
                t('Leitura', 'Reading'): [
                  t('Referência', 'Source'),
                  t('Ideias principais', 'Key ideas'),
                  t('Citações', 'Quotes'),
                  t('Revisão', 'Review'),
                ],
                t('Reunião', 'Meeting'): [
                  t('Pauta', 'Agenda'),
                  t('Decisões', 'Decisions'),
                  t('Próximos passos', 'Next steps'),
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
                message(t('Versão salva', 'Version saved'));
              }
            case 'history':
              final selected = await choose(title, page.versions, (v) {
                final text = v['rich'] != null
                    ? v['text'] as String? ?? ''
                    : (v['blocks'] as List).map((b) => b['text']).join(' ');
                return "${DateTime.fromMillisecondsSinceEpoch(v['time']).toString().split('.').first} · ${v['name']}\n${text.characters.take(80)} · ${text.length} ${t('caracteres', 'characters')}";
              });
              if (selected == null || !mounted) return;
              final restore = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: Text(
                    t('Restaurar esta versão?', 'Restore this version?'),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: Text(t('Cancelar', 'Cancel')),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: Text(t('Restaurar', 'Restore')),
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
              final copy = _NoteNode.read(jsonDecode(jsonEncode(page)))
                ..id = DocumentStorage.createId()
                ..name = '${page.name} (2)';
              path[2].children.add(copy);
              navigate([...path.take(3), copy]);
          }
        } catch (error) {
          debugPrint('Notebook action failed: $error');
          if (mounted) {
            message(
              t(
                'Não foi possível concluir a ação',
                'Could not complete the action',
              ),
            );
          }
        } finally {
          if (mounted) setMenuOpen(false);
        }
      },
    );
  }
}

Iterable<String> notebookPdfHighlights(Iterable<BookMarkup> marks) sync* {
  final groups = <(int, String), List<String>>{};
  for (final mark in marks) {
    if (mark.kind != 'textHighlight' || mark.hidden || mark.text.trim().isEmpty) continue;
    (groups[(mark.page, mark.selectionId ?? mark.id)] ??= []).add(mark.text.trim());
  }
  final seen = <(int, String)>{};
  for (final entry in groups.entries) {
    final quote = entry.value.join(' ');
    if (quote.isNotEmpty && seen.add((entry.key.$1, quote))) yield quote;
  }
}
