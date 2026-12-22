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
  String sheetSize = 'auto';

  _NoteNode newPage(String title) => _NoteNode(title)..sheetSize = sheetSize;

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
    if (sheetSize != 'auto') 'sheetSize': sheetSize,
    'rich': rich,
    'text': indexText,
    'board': false,
    'blocks': blocks.map((b) => b.toJson()).toList(),
    'ink': archivedInk,
    'links': links.toList(),
    'book': book,
  };
  void checkpoint() {
    versions.insert(0, snapshot());
    if (versions.length > 10) versions.removeLast();
  }

  void restore(Map<String, dynamic> data) {
    name = data['name'];
    sheetSize = switch (data['sheetSize']) {
      'a4' => 'a4',
      'a5' => 'a5',
      'letter' => 'letter',
      _ => 'auto',
    };
    rich = data['rich'];
    indexText = data['text'] ?? '';
    book = data['book'];
    links
      ..clear()
      ..addAll(List<String>.from(data['links'] ?? []));
    blocks
      ..clear()
      ..addAll((data['blocks'] as List).map((v) => _NoteBlock.read(v)));
    archivedInk = data['ink'] as List? ?? const [];
  }

  String name;
  final children = <_NoteNode>[];
  final unreadable = <dynamic>[];
  final blocks = <_NoteBlock>[];
  List<dynamic> archivedInk = const [];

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
    this.books = const [],
    this.decks = const [],
    this.onBook,
    this.onCard,
    this.persist,
    this.writes,
    this.cloudActions = const [],
    this.frame,
    this.onExitPage,
  });
  final List<Book> books;
  final List<FlashcardDeck> decks;
  final void Function(Book)? onBook;
  final Future<void> Function(String, BookFlashcard)? onCard;
  final Future<void> Function(Map<String, String?>)? persist;
  final SerialTasks? writes;
  final List<Widget> cloudActions;
  final Widget Function(Widget body, Widget? menu)? frame;
  final Future<void> Function()? onExitPage;
  final AppPreferences preferences;
  @override
  State<NotebooksPage> createState() => _NotebooksPageState();
}

class _NotebooksPageState extends State<NotebooksPage>
    with WidgetsBindingObserver {
  static const storageKey = 'readcon_notebooks_v1';
  static const pagePrefix = 'readcon_notebook_page_';
  static const versionPrefix = 'readcon_notebook_version_';
  // Only persisted, immutable snapshots get a local key. Exports and sync
  // always use expanded documents and never trust IDs supplied by imports.
  final _versionIds = Map<Map<String, dynamic>, String>.identity();

  static Future<Map<String, dynamic>?> expanded(
    PreferencesStore store, {
    Map<String, List<String>>? loadedVersions,
  }) async {
    final raw = store.getString(storageKey);
    if (raw == null) return null;
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final keys = <String>{};
    void collect(Map<String, dynamic> node) {
      final children = node['children'];
      if (children is! List) return;
      for (final child in children.whereType<Map<String, dynamic>>()) {
        final id = child['pageRef'];
        if (id is String) {
          keys.add('$pagePrefix$id');
          final refs = List<String>.from(child['versionRefs'] ?? const []);
          loadedVersions?[id] = refs;
          for (final ref in refs) {
            keys.add('$versionPrefix$ref');
          }
        } else {
          collect(child);
        }
      }
    }

    collect(data);
    await store.loadPages(keys.toList());
    if (raw != store.getString(storageKey)) {
      throw StateError('Cadernos alterados durante a leitura.');
    }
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
              final body = jsonDecode(value) as Map<String, dynamic>;
              if (child['versionRefs'] != null) {
                body['versions'] = [
                  for (final ref in child['versionRefs'] as List)
                    jsonDecode(store.getString('$versionPrefix$ref') ??
                        (throw const FormatException('Missing notebook version'))),
                ];
              }
              children[i] = body;
            } catch (_) {
              // Never migrate a partial history over the original records.
              if (child['versionRefs'] != null) rethrow;
              children[i] = {'invalidPage': value};
            }
          }
        } else {
          visit(child);
        }
      }
    }

    visit(data);
    return data;
  }

  String? original;
  int invalid = 0;
  Timer? pending;
  final dirty = <_NoteNode>{};
  final known = <_NoteNode>{};
  void scheduleSave() {
    dirty.add(page);
    if (!_disposing && !saving) setState(() => saving = true);
    pending?.cancel();
    pending = Timer(const Duration(milliseconds: 800), flush);
  }

  bool _disposing = false;
  void _flushEditor() {
    if (editorFrame != null) flushNotebook(editorFrame!);
  }

  void flush() {
    _flushEditor();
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
    if (open) _flushEditor();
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
    _disposing = true;
    WidgetsBinding.instance.removeObserver(this);
    flush();
    if (path.length == 4 && !failed) unawaited(widget.onExitPage?.call());
    scroll.dispose();
    super.dispose();
  }

  Future<void> load() async {
    Map<String, dynamic>? recovery;
    try {
      await writes.checkpoint();
      final store = await PreferencesStore.getInstance();
      original = store.getString(storageKey);
      final refs = <String, List<String>>{};
      final data = await expanded(store, loadedVersions: refs);
      recovery = data;
      invalid = 0;
      if (!mounted) return;
      final root = data == null
          ? _NoteNode('')
          : _NoteNode.read(data, onInvalid: () => invalid++);
      if (invalid != 0) original = jsonEncode(data);
      if (invalid == 0) {
        original = null;
        for (final p in walk([root])) {
          if (p.length == 4 &&
              store.getString('$pagePrefix${p.last.id}') != null) {
            final versions = p.last.versions;
            final ids = refs[p.last.id] ?? const <String>[];
            for (var i = 0; i < ids.length; i++) {
              _versionIds[versions[i]] = ids[i];
            }
            known.add(p.last);
          }
        }
      }
      path.add(root);
      if (data != null && invalid == 0 && data['path'] is List) {
        for (final index in data['path'] as List) {
          if (index is! int || index < 0 || index >= page.children.length) {
            break;
          }
          path.add(page.children[index]);
        }
      }
      setState(() => failed = false);
    } catch (error) {
      if (recovery != null) original = jsonEncode(recovery);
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
          final nextVersions = Map<Map<String, dynamic>, String>.identity();
          final ids = <String>{};
          Map<String, dynamic> encode(_NoteNode node, int depth) {
            if (depth == 3) {
              if (!ids.add(node.id)) {
                throw const FormatException('Duplicate page ID');
              }
              pages.add(node);
              final refs = <String>[];
              final changed = !known.contains(node) || dirty.contains(node) ||
                  node.versions.any((v) => !_versionIds.containsKey(v));
              final body = changed ? node.toJson() : null;
              final snapshots = body?.remove('versions') as List?;
              for (var i = 0; i < node.versions.length; i++) {
                final version = node.versions[i];
                final old = _versionIds[version];
                final id = old ?? DocumentStorage.createId();
                if (old == null) {
                  batch['$versionPrefix$id'] = jsonEncode(snapshots![i]);
                }
                nextVersions[version] = id;
                refs.add(id);
              }
              if (body != null) {
                batch['$pagePrefix${node.id}'] = jsonEncode(body);
              }
              return {
                'pageRef': node.id,
                if (refs.isNotEmpty) 'versionRefs': refs,
              };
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
          for (final old in _versionIds.entries) {
            if (!nextVersions.containsKey(old.key)) {
              batch['$versionPrefix${old.value}'] = null;
            }
          }
          final changed = Set.of(dirty);
          dirty.clear();
          try {
            if (persist != null) {
              await persist(batch);
            } else {
              await (await PreferencesStore.getInstance()).writeNotebook(batch);
            }
            _versionIds
              ..clear()
              ..addAll(nextVersions);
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
    _flushEditor();
    final leaving = path.length == 4 && page != next.last;
    FocusScope.of(context).unfocus();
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
    final child = level == 3 ? page.newPage(result) : _NoteNode(result);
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
          padding: _searchPadding,
          child: TextField(
            key: ObjectKey(page),
            decoration: InputDecoration(
              isDense: true,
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
            padding: const EdgeInsets.only(top: 8),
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
    page.blocks.add(_NoteBlock(kind, const Offset(24, 24)));
    save();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) scroll.jumpTo(scroll.position.maxScrollExtent);
    });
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
            maxLines: null,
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
        child: ListView(
          controller: scroll,
          padding: const EdgeInsets.all(16),
          children: [
            for (final b in page.blocks)
              KeyedSubtree(key: ObjectKey(b), child: block(b)),
          ],
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final frame = widget.frame;
    final body = content();
    if (frame == null) return body;
    return frame(
      body,
      ExcludeFocus(
        excluding: path.isEmpty || audioBusy,
        child: AbsorbPointer(
          absorbing: path.isEmpty || audioBusy,
          child: actionsMenu(),
        ),
      ),
    );
  }

  Widget content() {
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
    final compact = widget.frame == null && MediaQuery.sizeOf(context).width < 460;
    final tools = Row(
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
            semanticLabel: t('Salvando no aparelho', 'Saving locally'),
          ),
        ...widget.cloudActions,
        if (widget.frame == null) ...[
          ..._infoActions(context),
          actionsMenu(),
        ],
      ],
    );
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
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                leading: path.length > 1
                    ? BackButton(
                        onPressed: () =>
                            navigate(path.sublist(0, path.length - 1)),
                      )
                    : null,
                title: Text(
                  path.length == 1 ? labels.first : page.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _pageTitleStyle(context),
                ),
                subtitle: path.length <= 2
                    ? null
                    : Text(
                        path.skip(1).take(path.length - 2)
                            .map((n) => n.name).join(' › '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                trailing: compact ? null : tools,
              ),
            ),
            if (compact)
              AbsorbPointer(
                absorbing: audioBusy,
                child: Align(alignment: Alignment.centerRight, child: tools),
              ),
            if (path.length == 4) const Divider(height: 1),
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
