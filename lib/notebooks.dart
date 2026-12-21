part of 'main.dart';

String _noteText(BuildContext context, String pt, String en) =>
    Localizations.localeOf(context).languageCode == 'pt' ? pt : en;

String foldReaderSearch(String value) => value
    .toLowerCase()
    .replaceAll(RegExp(r'[\u0300-\u036f]'), '')
    .replaceAll(RegExp('[áàâãä]'), 'a')
    .replaceAll(RegExp('[éèêë]'), 'e')
    .replaceAll(RegExp('[íìîï]'), 'i')
    .replaceAll(RegExp('[óòôõö]'), 'o')
    .replaceAll(RegExp('[úùûü]'), 'u')
    .replaceAll('ç', 'c')
    .replaceAll('ñ', 'n');

Future<void> _saveDocument(
  BuildContext context,
  String name,
  String data,
) async {
  String result;
  try {
    final saved = await FilePicker.saveFile(
      fileName: name,
      mimeType: name.endsWith('.ics')
          ? 'text/calendar'
          : name.endsWith('.md')
          ? 'text/markdown'
          : 'application/json',
      bytes: Uint8List.fromList(utf8.encode(data)),
    );
    if (!context.mounted) return;
    result = kIsWeb && saved == null
        ? _noteText(context, 'Download solicitado', 'Download requested')
        : saved == null
        ? _noteText(context, 'Exportação cancelada', 'Export cancelled')
        : _noteText(context, 'Arquivo exportado', 'File exported');
  } catch (e) {
    if (!context.mounted) return;
    result = "${_noteText(context, 'Falha ao exportar', 'Export failed')} · $e";
  }
  ScaffoldMessenger.of(context)
      .showTimedNotice(SnackBar(content: Text(result)));
}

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
    boardHistory.clear();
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
  final unreadable = <dynamic>[];
  final blocks = <_NoteBlock>[];
  final ink = <InkStroke>[];
  final boardHistory = <VoidCallback>[];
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
      if (unreadable.isNotEmpty) 'unreadable': unreadable,
      'versions': versions.map(pack).toList(),
      if (assets.isNotEmpty) 'assets': assets,
    };
  }

  factory _NoteNode.read(Map<String, dynamic> m, {VoidCallback? onInvalid}) {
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

    final node = _NoteNode(m['name'], id: m['id'])
      ..restore(unpack(m))
      ..favorite = m['favorite'] ?? false
      ..versions.addAll(
        List<Map<String, dynamic>>.from(m['versions'] ?? []).map((v) {
          final value = unpack(v);
          if (value['time'] is! int) {
            throw const FormatException('Missing version date');
          }
          _NoteNode('', id: 'version').restore(value);
          return value;
        }),
      );
    for (final value in m['unreadable'] as List? ?? const []) {
      node.unreadable.add(value);
      onInvalid?.call();
    }
    for (final value in m['children'] as List) {
      try {
        node.children.add(_NoteNode.read(value, onInvalid: onInvalid));
      } catch (_) {
        if (onInvalid == null) rethrow;
        node.unreadable.add(value);
        onInvalid();
      }
    }
    return node;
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
    this.cloudActions = const [],
    this.onExitPage,
  });
  final List<Book> books;
  final List<FlashcardDeck> decks;
  final void Function(Book)? onBook;
  final Future<void> Function(String, BookFlashcard)? onCard;
  final Future<void> Function(Map<String, String?>)? persist;
  final SerialTasks? writes;
  final List<Widget> cloudActions;
  final Future<void> Function()? onExitPage;
  final AppPreferences preferences;
  final VoidCallback Function(PenHoverButton) observe;
  @override
  State<NotebooksPage> createState() => _NotebooksPageState();
}

class _NotebooksPageState extends State<NotebooksPage>
    with WidgetsBindingObserver {
  static const storageKey = 'readcon_notebooks_v1';
  static const pagePrefix = 'readcon_notebook_page_';
  static String? expanded(PreferencesStore store) {
    final raw = store.getString(storageKey);
    if (raw == null) return null;
    final data = jsonDecode(raw);
    void visit(Map<String, dynamic> node) {
      final children = node['children'];
      if (children is! List) return;
      for (var i = 0; i < children.length; i++) {
        final child = children[i];
        if (child is! Map<String, dynamic>) continue;
        if (child['pageRef'] is String) {
          final value = store.getString('$pagePrefix${child['pageRef']}');
          if (value != null) {
            try {
              children[i] = jsonDecode(value);
            } catch (_) {
              children[i] = {'invalidPage': value};
            }
          }
        } else {
          visit(child);
        }
      }
    }

    visit(data);
    return jsonEncode(data);
  }

  String? original;
  int invalid = 0;
  Timer? pending;
  final dirty = <_NoteNode>{};
  final known = <_NoteNode>{};
  void scheduleSave() {
    dirty.add(page);
    if (!saving) setState(() => saving = true);
    pending?.cancel();
    pending = Timer(const Duration(milliseconds: 800), flush);
  }

  void flush() {
    if (pending != null) save(rebuild: false);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) flush();
  }

  late final writes = widget.writes ?? SerialTasks();
  final path = <_NoteNode>[];
  bool failed = false;
  bool saving = false;
  int revision = 0;
  int editorGeneration = 0;
  Object? editorFrame;
  bool menuOpen = false;

  void setMenuOpen(bool open) {
    menuOpen = open;
    if (editorFrame != null) {
      enableNotebook(
        editorFrame!,
        !open && (ModalRoute.of(context)?.isCurrent ?? true),
      );
    }
  }

  bool editorFailed = false;
  bool audioBusy = false;
  int _audioSession = 0;

  Future<void> setAudioBusy(bool busy) async {
    final session = ++_audioSession;
    if (busy) {
      setState(() => audioBusy = true);
      return;
    }
    flush();
    await writes.checkpoint();
    if (mounted && session == _audioSession) {
      setState(() => audioBusy = false);
    }
  }

  bool canLeaveEditor() {
    if (!audioBusy) return true;
    message(
      t(
        'Salve o áudio e aguarde a conclusão.',
        'Save the audio and wait for it to finish.',
      ),
    );
    return false;
  }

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
    WidgetsBinding.instance.addObserver(this);
    load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    flush();
    if (path.length == 4 && !failed) unawaited(widget.onExitPage?.call());
    scroll.dispose();
    transform.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      await writes.checkpoint();
      final store = await PreferencesStore.getInstance();
      original = store.getString(storageKey);
      final raw = expanded(store);
      original = raw;
      invalid = 0;
      if (!mounted) return;
      final data = raw == null ? null : jsonDecode(raw);
      final root = data == null
          ? _NoteNode('')
          : _NoteNode.read(data, onInvalid: () => invalid++);
      if (invalid == 0) {
        original = null;
        for (final p in walk([root])) {
          if (p.length == 4 &&
              store.getString('$pagePrefix${p.last.id}') != null) {
            known.add(p.last);
          }
        }
      }
      path.add(root);
      if (raw != null && invalid == 0 && data['path'] is List) {
        for (final index in data['path'] as List) {
          if (index is! int || index < 0 || index >= page.children.length) {
            break;
          }
          path.add(page.children[index]);
        }
      }
      setState(() => failed = false);
    } catch (error) {
      path.clear();
      if (mounted) setState(() => failed = true);
    }
  }

  Future<void> save({bool rebuild = true}) {
    pending?.cancel();
    pending = null;
    final version = ++revision;
    final persist = widget.persist;
    dirty.add(page);
    if (rebuild) setState(() => saving = true);
    return writes
        .run(() async {
          if (version != revision) return;
          final batch = <String, String?>{};
          final pages = <_NoteNode>{};
          final ids = <String>{};
          Map<String, dynamic> encode(_NoteNode node, int depth) {
            if (depth == 3) {
              if (!ids.add(node.id)) {
                throw const FormatException('Duplicate page ID');
              }
              pages.add(node);
              if (!known.contains(node) || dirty.contains(node)) {
                batch['$pagePrefix${node.id}'] = jsonEncode(node);
              }
              return {'pageRef': node.id};
            }
            return {
              ...node.toJson(),
              'children': [
                for (final child in node.children) encode(child, depth + 1),
              ],
            };
          }

          batch[storageKey] = jsonEncode({
            ...encode(path.first, 0),
            'revision': DocumentStorage.createId(),
            'path': [
              for (int i = 1; i < path.length; i++)
                path[i - 1].children.indexOf(path[i]),
            ],
          });
          for (final old in known.difference(pages)) {
            if (!ids.contains(old.id)) batch['$pagePrefix${old.id}'] = null;
          }
          final changed = Set.of(dirty);
          dirty.clear();
          try {
            if (persist != null) {
              await persist(batch);
            } else {
              await (await PreferencesStore.getInstance()).writeNotebook(batch);
            }
            known
              ..clear()
              ..addAll(pages);
          } catch (_) {
            dirty.addAll(changed);
            rethrow;
          }
        })
        .then(
          (_) => finish(version, false),
          onError: (Object e) => finish(version, true),
        );
  }

  void finish(int version, bool error) {
    if (!mounted || revision != version) return;
    setState(() {
      saving = pending != null;
      failed = error;
    });
  }

  void navigate(List<_NoteNode> next) {
    final leaving = path.length == 4 && page != next.last;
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
    final saved = save();
    if (leaving) {
      unawaited(
        saved.then((_) async {
          if (!failed) await widget.onExitPage?.call();
        }),
      );
    }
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
    if (node == null && (level == 2 || level == 3)) {
      var number = page.children.length + 1;
      final names = page.children.map((item) => item.name).toSet();
      do {
        value =
            '${labels[level]} ${(number++).toString().padLeft(level == 2 ? 2 : 1, '0')}';
      } while (names.contains(value));
    }
    final result = await showDialog<String>(
      barrierDismissible: false,
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(labels[level]),
        content: TextFormField(
          autofocus: value.isEmpty,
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
      if (node.rich?['bodyIndex'] != true &&
          node.indexText.startsWith('${node.name}\n')) {
        node.indexText = node.indexText.substring(node.name.length + 1);
      } else if (node.rich?['bodyIndex'] != true &&
          node.indexText == node.name) {
        node.indexText = '';
      }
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

  Future<void> remove([List<_NoteNode>? target]) async {
    if (!canLeaveEditor()) return;
    final selected = target ?? List.of(path);
    final removed = selected.last;
    final parent = selected[selected.length - 2];
    FocusManager.instance.primaryFocus?.unfocus();
    if (editorFrame != null) enableNotebook(editorFrame!, false);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          t('Excluir “${removed.name}”?', 'Delete “${removed.name}”?'),
        ),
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
    if (!mounted) return;
    if (!menuOpen && editorFrame != null) enableNotebook(editorFrame!, true);
    final index = parent.children.indexOf(removed);
    if (ok != true || index < 0) return;
    parent.children.removeAt(index);
    if (target == null) {
      navigate(path.sublist(0, path.length - 1));
    } else {
      save();
    }
    ScaffoldMessenger.of(context).showTimedNotice(
      SnackBar(
        content: Text(t('Item excluído', 'Item deleted')),
        action: SnackBarAction(
          label: t('Desfazer', 'Undo'),
          onPressed: () {
            if (!mounted || parent.children.contains(removed)) return;
            parent.children.insert(
              math.min(index, parent.children.length),
              removed,
            );
            save();
          },
        ),
      ),
    );
  }

  Iterable<List<_NoteNode>> matches(List<_NoteNode> prefix) sync* {
    for (final node in prefix.last.children) {
      final next = [...prefix, node];
      if (foldReaderSearch(node.name).contains(query) ||
          foldReaderSearch(node.content).contains(query)) {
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
            onChanged: (s) =>
                setState(() => query = foldReaderSearch(s.trim())),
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
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: switch (next.length) {
                        2 => t('Excluir caderno', 'Delete notebook'),
                        3 => t('Excluir seção', 'Delete section'),
                        _ => t('Excluir página', 'Delete page'),
                      },
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => remove(next),
                    ),
                    IconButton(
                      tooltip: t('Favorito', 'Favorite'),
                      icon: Icon(
                        next.last.favorite ? Icons.star : Icons.star_border,
                      ),
                      onPressed: () {
                        next.last.favorite = !next.last.favorite;
                        dirty.add(next.last);
                        save();
                      },
                    ),
                  ],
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
      final matrix = transform.value.clone();
      matrix.setTranslationRaw(
        24 - position.dx * matrix.entry(0, 0),
        24 - position.dy * matrix.entry(1, 1),
        0,
      );
      transform.value = matrix;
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
              scheduleSave();
            },
          ),
        ),
        PopupMenuButton<int>(
          onSelected: (action) {
            if (action == 0) {
              final p = page;
              p.blocks.remove(b);
              ScaffoldMessenger.of(context).showTimedNotice(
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
                preferences: widget.preferences,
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
    final rawExport = TextButton(
      onPressed: () =>
          _saveDocument(context, 'ReadCon-original.json', original ?? ''),
      child: Text(t('Exportar dados brutos', 'Export raw data')),
    );
    if (path.isEmpty) {
      return Center(
        child: failed
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (original != null) rawExport,
                  TextButton(
                    onPressed: load,
                    child: Text(
                      t(
                        'Falha ao abrir. Tentar novamente',
                        'Open failed. Retry',
                      ),
                    ),
                  ),
                ],
              )
            : const CircularProgressIndicator(),
      );
    }
    return PopScope(
      canPop: !audioBusy,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && audioBusy) canLeaveEditor();
      },
      child: SafeArea(
        child: Column(
          children: [
            if (invalid > 0)
              Wrap(
                children: [
                  Text(
                    t(
                      'Itens ilegíveis preservados: $invalid',
                      'Unreadable items preserved: $invalid',
                    ),
                  ),
                  rawExport,
                ],
              ),
            AbsorbPointer(
              absorbing: audioBusy,
              child: ListTile(
                leading: path.length > 1
                    ? BackButton(
                        onPressed: () =>
                            navigate(path.sublist(0, path.length - 1)),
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
                      ),
                    if (saving && !failed)
                      Icon(
                        Icons.sync,
                        size: 18,
                        semanticLabel: t(
                          'Salvando no aparelho',
                          'Saving locally',
                        ),
                      ),
                    ...widget.cloudActions,
                    actionsMenu(),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            if (path.length == 4)
              AbsorbPointer(absorbing: audioBusy, child: references()),
            Expanded(
              child: path.length == 4
                  ? (richMode ? webEditor() : editor())
                  : browser(),
            ),
          ],
        ),
      ),
    );
  }
}
