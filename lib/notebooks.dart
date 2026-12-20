part of 'main.dart';

String _noteText(BuildContext context, String pt, String en) =>
    Localizations.localeOf(context).languageCode == 'pt' ? pt : en;

enum _BlockKind { text, heading, task }

class _NoteBlock {
  _NoteBlock(this.kind, this.position);
  _BlockKind kind;
  Offset position;
  String text = '';
  bool checked = false;

  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    'x': position.dx,
    'y': position.dy,
    'text': text,
    'checked': checked,
  };

  factory _NoteBlock.read(Map<String, dynamic> m) =>
      _NoteBlock(
          _BlockKind.values.byName(m['kind']),
          Offset((m['x'] as num).toDouble(), (m['y'] as num).toDouble()),
        )
        ..text = m['text']
        ..checked = m['checked'];
}

class _NoteNode {
  _NoteNode(this.name, {String? id}) : id = id ?? DocumentStorage.createId();
  String id;
  bool favorite = false;
  Map<String, dynamic>? rich;
  String indexText = '';
  String? book;
  final links = <String>{};
  final versions = <Map<String, dynamic>>[];
  String get content =>
      rich == null ? blocks.map((b) => b.text).join('\n') : indexText;

  Map<String, dynamic> snapshot() => {
    'time': DateTime.now().millisecondsSinceEpoch,
    'name': name,
    'rich': rich,
    'text': indexText,
    'board': board,
    'blocks': blocks.map((b) => b.toJson()).toList(),
    'ink': ink.map((s) => s.toJson()).toList(),
    'links': links.toList(),
    'book': book,
  };
  void checkpoint() {
    versions.insert(0, snapshot());
    if (versions.length > 10) versions.removeLast();
  }

  void restore(Map<String, dynamic> data) {
    name = data['name'];
    rich = data['rich'];
    indexText = data['text'] ?? '';
    board = data['board'];
    book = data['book'];
    links
      ..clear()
      ..addAll(List<String>.from(data['links'] ?? []));
    blocks
      ..clear()
      ..addAll((data['blocks'] as List).map((v) => _NoteBlock.read(v)));
    ink
      ..clear()
      ..addAll((data['ink'] as List).map((v) => InkStroke.fromJson(v)));
  }

  String name;
  final children = <_NoteNode>[];
  final blocks = <_NoteBlock>[];
  final ink = <InkStroke>[];
  bool board = false;

  Map<String, dynamic> toJson() {
    // BlockSuite addresses blobs by content. Store identical files once
    // across all revisions of this page, including any deleted attachments.
    final assets = <String, dynamic>{};
    Map<String, dynamic> pack(Map<String, dynamic> state) {
      final document = state['rich'] as Map<String, dynamic>?;
      if (document == null) return state;
      final files = Map<String, dynamic>.from(document['files'] as Map);
      assets.addAll(files);
      return {
        ...state,
        'rich': {...document, 'files': files.keys.toList()},
      };
    }

    return {
      ...pack(snapshot()..remove('time')),
      'id': id,
      'favorite': favorite,
      'children': children,
      'versions': versions.map(pack).toList(),
      if (assets.isNotEmpty) 'assets': assets,
    };
  }

  factory _NoteNode.read(Map<String, dynamic> m) {
    Map<String, dynamic> unpack(Map<String, dynamic> state) {
      final rich = state['rich'] as Map<String, dynamic>?;
      if (rich == null) return state;
      if (rich['data'] is! String) {
        throw const FormatException('Missing editor data');
      }
      if (rich['files'] is Map) return state;
      final files = <String, dynamic>{};
      for (final id in rich['files'] as List) {
        final file = m['assets']?[id];
        if (file is! Map || file['data'] is! String) {
          throw const FormatException('Missing attachment');
        }
        files[id] = file;
      }
      return {
        ...state,
        'rich': {...rich, 'files': files},
      };
    }

    return _NoteNode(m['name'], id: m['id'])
      ..restore(unpack(m))
      ..favorite = m['favorite'] ?? false
      ..versions.addAll(
        List<Map<String, dynamic>>.from(m['versions'] ?? []).map(unpack),
      )
      ..children.addAll((m['children'] as List).map((v) => _NoteNode.read(v)));
  }
}

class NotebooksPage extends StatefulWidget {
  const NotebooksPage({
    super.key,
    this.preferences = const AppPreferences(),
    this.observe = observePenHover,
    this.books = const [],
    this.decks = const [],
    this.onBook,
    this.onCard,
    this.persist,
    this.writes,
  });
  final List<Book> books;
  final List<FlashcardDeck> decks;
  final void Function(Book)? onBook;
  final Future<void> Function(String, BookFlashcard)? onCard;
  final Future<void> Function(String)? persist;
  final SerialTasks? writes;
  final AppPreferences preferences;
  final VoidCallback Function(PenHoverButton) observe;
  @override
  State<NotebooksPage> createState() => _NotebooksPageState();
}

class _NotebooksPageState extends State<NotebooksPage> {
  static const storageKey = 'readcon_notebooks_v1';
  late final writes = widget.writes ?? SerialTasks();
  final path = <_NoteNode>[];
  bool failed = false;
  bool saving = false;
  int revision = 0;
  int editorGeneration = 0;
  Object? editorFrame;
  bool editorFailed = false;
  DateTime? lastVersion;
  bool get richMode => kIsWeb;

  String query = '';
  final scroll = ScrollController();
  final transform = TransformationController();
  _NoteNode get page => path.last;
  String t(String pt, String en) => _noteText(context, pt, en);

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    scroll.dispose();
    transform.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      await writes.checkpoint();
      final store = await PreferencesStore.getInstance();
      final raw = store.getString(storageKey);
      if (!mounted) return;
      final data = raw == null ? null : jsonDecode(raw);
      final root = data == null ? _NoteNode('') : _NoteNode.read(data);
      path.add(root);
      if (raw != null) {
        for (final index in data['path'] as List) {
          path.add(page.children[index]);
        }
      }
      setState(() => failed = false);
    } catch (error) {
      path.clear();
      if (mounted) setState(() => failed = true);
    }
  }

  void save() {
    final version = ++revision;
    final persist = widget.persist;
    setState(() => saving = true);
    writes
        .run(() async {
          final store = await PreferencesStore.getInstance();
          // Skip superseded writes before encoding large drawings.
          if (revision != version) return;
          final data = jsonEncode({
            ...path.first.toJson(),
            'path': [
              for (int i = 1; i < path.length; i++)
                path[i - 1].children.indexOf(path[i]),
            ],
          });
          if (persist == null) {
            await store.setString(storageKey, data);
          } else {
            await persist(data);
          }
        })
        .then(
          (_) => finish(version, false),
          onError: (Object error) => finish(version, true),
        );
  }

  void finish(int version, bool error) {
    if (!mounted || revision != version) return;
    setState(() {
      saving = false;
      failed = error;
    });
  }

  void navigate(List<_NoteNode> next) {
    FocusScope.of(context).unfocus();
    transform.value = Matrix4.identity();
    path
      ..clear()
      ..addAll(next);
    query = '';
    editorGeneration++;
    editorFrame = null;
    editorFailed = false;
    lastVersion = null;
    save();
  }

  List<String> get labels => [
    t('Cadernos', 'Notebooks'),
    t('Caderno', 'Notebook'),
    t('Seção', 'Section'),
    t('Página', 'Page'),
  ];

  Future<void> nameDialog({_NoteNode? node, List<String>? template}) async {
    final level = path.length - (node == null ? 0 : 1);
    var value = node?.name ?? '';
    final result = await showDialog<String>(
      barrierDismissible: false,
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(labels[level]),
        content: TextFormField(
          autofocus: true,
          initialValue: value,
          maxLength: 100,
          decoration: InputDecoration(labelText: t('Nome', 'Name')),
          onChanged: (s) => value = s,
          onFieldSubmitted: (s) {
            if (s.trim().isNotEmpty) Navigator.pop(ctx, s.trim());
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t('Cancelar', 'Cancel')),
          ),
          FilledButton(
            onPressed: () {
              if (value.trim().isNotEmpty) Navigator.pop(ctx, value.trim());
            },
            child: Text(t('Salvar', 'Save')),
          ),
        ],
      ),
    );
    if (result == null || !mounted) return;
    if (node != null) {
      node.name = result;
      editorGeneration++;
      editorFrame = null;
      save();
      return;
    }
    final child = _NoteNode(result);
    if (level == 3) {
      for (final heading in template ?? ['']) {
        if (heading.isNotEmpty) {
          child.blocks.add(
            _NoteBlock(
              _BlockKind.heading,
              Offset(24, 24 + child.blocks.length * 152.0),
            )..text = heading,
          );
        }
        child.blocks.add(
          _NoteBlock(
            _BlockKind.text,
            Offset(24, 24 + child.blocks.length * 152.0),
          ),
        );
      }
    }
    page.children.add(child);
    navigate([...path, child]);
  }

  Future<void> remove() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('Excluir “${page.name}”?', 'Delete “${page.name}”?')),
        content: Text(
          t(
            'Todo o conteúdo será excluído deste dispositivo.',
            'All contents will be deleted from this device.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t('Cancelar', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t('Excluir', 'Delete')),
          ),
        ],
      ),
    );
    if (!mounted || ok != true) return;
    final removed = path.removeLast();
    page.children.remove(removed);
    navigate([...path]);
  }

  Iterable<List<_NoteNode>> matches(List<_NoteNode> prefix) sync* {
    for (final node in prefix.last.children) {
      final next = [...prefix, node];
      if (node.name.toLowerCase().contains(query) ||
          node.content.toLowerCase().contains(query)) {
        yield next;
      }
      if (query.isNotEmpty) yield* matches(next);
    }
  }

  Widget browser() {
    final results = matches([...path])
        .where((p) => query.isNotEmpty || p.length == path.length + 1)
        .toList();
    final pinned = results.where((p) => p.last.favorite).toList();
    results.removeWhere((p) => p.last.favorite);
    results.insertAll(0, pinned);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            key: ObjectKey(page),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: t(
                'Buscar por nome ou conteúdo',
                'Search names and content',
              ),
              border: const OutlineInputBorder(),
            ),
            onChanged: (s) => setState(() => query = s.trim().toLowerCase()),
          ),
        ),
        Expanded(
          child: ListView.builder(
            key: ValueKey(page),
            itemCount: results.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) {
                return ListTile(
                  leading: const Icon(Icons.add_circle_outline),
                  title: Text(
                    [
                      '',
                      t('Novo caderno', 'New notebook'),
                      t('Nova seção', 'New section'),
                      t('Nova página', 'New page'),
                    ][path.length],
                  ),
                  onTap: () => nameDialog(),
                );
              }
              final next = results[i - 1];
              return ListTile(
                leading: Icon(
                  [
                    Icons.home,
                    Icons.auto_stories_outlined,
                    Icons.folder_outlined,
                    Icons.description_outlined,
                  ][next.length - 1],
                ),
                title: Text(next.last.name),
                selected: next.last.favorite,
                subtitle: next.length > path.length + 1
                    ? Text(
                        next
                            .skip(path.length)
                            .take(next.length - path.length - 1)
                            .map((n) => n.name)
                            .join(' › '),
                      )
                    : null,
                trailing: IconButton(
                  tooltip: t('Favorito', 'Favorite'),
                  icon: Icon(
                    next.last.favorite ? Icons.star : Icons.star_border,
                  ),
                  onPressed: () {
                    next.last.favorite = !next.last.favorite;
                    save();
                  },
                ),
                onTap: () => navigate(next),
              );
            },
          ),
        ),
      ],
    );
  }

  String kindName(_BlockKind kind) => switch (kind) {
    _BlockKind.heading => t('Título', 'Heading'),
    _BlockKind.task => t('Tarefa', 'Task'),
    _BlockKind.text => t('Texto', 'Text'),
  };

  void add(_BlockKind kind) {
    final index = page.blocks.length;
    final start = page.board
        ? transform.toScene(const Offset(24, 24))
        : const Offset(24, 24);
    const extent = _NotebookBoardState.extent;
    var position = Offset(
      start.dx.clamp(0.0, extent - 264),
      start.dy.clamp(0.0, extent - 220),
    );
    for (var attempt = 0; attempt < index; attempt++) {
      if (!page.blocks.any(
        (b) =>
            (b.position.dx - position.dx).abs() < 264 &&
            (b.position.dy - position.dy).abs() < 128,
      )) {
        break;
      }
      position = position.dy + 152 <= extent - 220
          ? position + const Offset(0, 152)
          : Offset((position.dx + 284) % (extent - 264), 24);
    }
    page.blocks.add(_NoteBlock(kind, position));
    if (page.board) {
      transform.value = Matrix4.translationValues(
        24 - position.dx,
        24 - position.dy,
        0,
      );
    }
    save();
    if (!page.board) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scroll.hasClients) scroll.jumpTo(scroll.position.maxScrollExtent);
      });
    }
  }

  Widget block(_NoteBlock b) {
    final i = page.blocks.indexOf(b);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (b.kind == _BlockKind.task)
          Checkbox(
            value: b.checked,
            onChanged: (v) {
              b.checked = v!;
              save();
            },
          ),
        Expanded(
          child: TextFormField(
            key: ObjectKey(b),
            initialValue: b.text,
            maxLines: page.board ? 5 : null,
            minLines: 1,
            style: b.kind == _BlockKind.heading
                ? Theme.of(context).textTheme.titleLarge
                : TextStyle(
                    decoration: b.kind == _BlockKind.task && b.checked
                        ? TextDecoration.lineThrough
                        : null,
                  ),
            decoration: InputDecoration(
              hintText: kindName(b.kind),
              border: InputBorder.none,
            ),
            onChanged: (s) {
              b.text = s;
              save();
            },
          ),
        ),
        PopupMenuButton<int>(
          onSelected: (action) {
            if (action == 0) {
              final p = page;
              p.blocks.remove(b);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(t('Bloco excluído', 'Block deleted')),
                  action: SnackBarAction(
                    label: t('Desfazer', 'Undo'),
                    onPressed: () {
                      if (!mounted) return;
                      p.blocks.insert(math.min(i, p.blocks.length), b);
                      save();
                    },
                  ),
                ),
              );
            } else if (action.abs() == 1) {
              page.blocks
                ..removeAt(i)
                ..insert(i + action, b);
            } else {
              b.kind = _BlockKind.values[action - 2];
            }
            save();
          },
          itemBuilder: (_) => [
            for (final k in _BlockKind.values)
              PopupMenuItem(value: k.index + 2, child: Text(kindName(k))),
            if (i > 0)
              PopupMenuItem(value: -1, child: Text(t('Subir', 'Move up'))),
            if (i < page.blocks.length - 1)
              PopupMenuItem(value: 1, child: Text(t('Descer', 'Move down'))),
            PopupMenuItem(
              value: 0,
              child: Text(t('Excluir bloco', 'Delete block')),
            ),
          ],
        ),
      ],
    );
  }

  Widget editor() => Column(
    children: [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            TextButton.icon(
              icon: Icon(
                page.board ? Icons.article_outlined : Icons.dashboard_outlined,
              ),
              label: Text(
                page.board ? t('Página', 'Page') : t('Quadro', 'Canvas'),
              ),
              onPressed: () {
                FocusScope.of(context).unfocus();
                page.board = !page.board;
                save();
              },
            ),
            for (final kind in _BlockKind.values)
              IconButton(
                tooltip: kindName(kind),
                onPressed: () => add(kind),
                icon: Icon(
                  [Icons.notes, Icons.title, Icons.add_task][kind.index],
                ),
              ),
          ],
        ),
      ),
      Expanded(
        child: page.board
            ? _NotebookBoard(
                observe: widget.observe,
                shortcut: readerToolFromName(
                  widget.preferences.stylusButtonTool,
                ),
                page: page,
                block: block,
                transform: transform,
                save: save,
              )
            : ListView(
                controller: scroll,
                padding: const EdgeInsets.all(16),
                children: [
                  for (final b in page.blocks)
                    KeyedSubtree(key: ObjectKey(b), child: block(b)),
                  if (page.ink.isNotEmpty)
                    TextButton.icon(
                      icon: const Icon(Icons.draw_outlined),
                      label: Text(
                        t('Ver desenhos no quadro', 'Show drawings on canvas'),
                      ),
                      onPressed: () {
                        page.board = true;
                        save();
                      },
                    ),
                ],
              ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    if (path.isEmpty) {
      return Center(
        child: failed
            ? TextButton(
                onPressed: load,
                child: Text(
                  t('Falha ao abrir. Tentar novamente', 'Open failed. Retry'),
                ),
              )
            : const CircularProgressIndicator(),
      );
    }
    return SafeArea(
      child: Column(
        children: [
          ListTile(
            leading: path.length > 1
                ? BackButton(
                    onPressed: () => navigate(path.sublist(0, path.length - 1)),
                  )
                : const Icon(Icons.auto_stories),
            title: Text(
              path.length == 1 ? labels.first : page.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            subtitle: Text(
              path.length <= 2
                  ? t('Neste dispositivo', 'On this device')
                  : path
                        .skip(1)
                        .take(path.length - 2)
                        .map((n) => n.name)
                        .join(' › '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (failed)
                  IconButton(
                    tooltip: t(
                      'Falha ao salvar. Tentar novamente',
                      'Save failed. Retry',
                    ),
                    icon: Icon(
                      Icons.sync_problem,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    onPressed: save,
                  )
                else
                  Icon(
                    saving ? Icons.sync : Icons.check_circle_outline,
                    semanticLabel: t('Armazenamento local', 'Local storage'),
                    size: 18,
                  ),
                actionsMenu(),
              ],
            ),
          ),
          const Divider(height: 1),
          if (path.length == 4) references(),
          Expanded(
            child: path.length == 4
                ? (richMode ? webEditor() : editor())
                : browser(),
          ),
        ],
      ),
    );
  }
}
