part of 'main.dart';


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
        ? _appStrings(context).uiDownloadRequested
        : saved == null
        ? _appStrings(context).uiExportCancelled
        : _appStrings(context).uiFileExported;
  } catch (e) {
    if (!context.mounted) return;
    result = "${_appStrings(context).uiExportFailed} · ${errorText(e)}";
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

// Older editor indexes included the page title before the first block.
String _notebookBody(String title, String text, Map<String, dynamic>? rich) {
  if (rich == null || rich['bodyIndex'] == true) return text;
  if (text == title) return '';
  return text.startsWith('$title\n') ? text.substring(title.length + 1) : text;
}

class _NoteNode {
  _NoteNode(this.name, {String? id}) : id = id ?? DocumentStorage.createId();
  String id;
  static final _deferredMarker = Object();
  bool deferred = false;
  List<String> pendingHistory = [];
  bool favorite = false;
  String sheetSize = 'auto';

  _NoteNode newPage(String title) => _NoteNode(title)..sheetSize = sheetSize;

  Map<String, dynamic>? rich;
  String indexText = '';
  String? book;
  final links = <String>{};
  final versions = <Map<String, dynamic>>[];
  String get content =>
      rich == null ? blocks.map((b) => b.text).join('\n') : _notebookBody(name, indexText, rich);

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
        throw FormatException(appMessages.missingEditorData);
      }
      if (rich['files'] is Map) return state;
      final files = <String, dynamic>{};
      for (final id in rich['files'] as List) {
        final file = m['assets']?[id];
        if (file is! Map || file['data'] is! String) {
          throw FormatException(appMessages.missingAttachment);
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
      ..deferred = identical(m['deferred'], _deferredMarker)
      ..favorite = m['favorite'] ?? false
      ..versions.addAll(
        List<Map<String, dynamic>>.from(m['versions'] ?? []).map((v) {
          final value = unpack(v);
          if (value['time'] is! int) {
            throw FormatException(appMessages.missingVersionDate);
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
  final Widget Function(Widget body, HomeTabMenu? menu)? frame;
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
  // BlockSuite file objects are immutable and shared between snapshots.
  final _encodedFiles = Expando<String>();
  final _versionIds = Map<Map<String, dynamic>, String>.identity();

  static Future<Map<String, dynamic>?> expanded(
    PreferencesStore store, {
    Map<String, List<String>>? loadedVersions,
    Future<Map<String, dynamic>> Function(String, String)? savePage,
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
          final refs = List<String>.from(child['versionRefs'] ?? const []);
          loadedVersions?[id] = refs;
          if (loadedVersions != null && child['summary'] is Map) continue;
          keys.add('$pagePrefix$id');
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
      throw StateError(appMessages.notebookReadConflict);
    }
    Future<void> visit(Map<String, dynamic> node) async {
      final children = node['children'];
      if (children is! List) return;
      for (var i = 0; i < children.length; i++) {
        final child = children[i];
        if (child is! Map<String, dynamic>) continue;
        if (child['pageRef'] is String) {
          if (loadedVersions != null && child['summary'] is Map) {
            children[i] = <String,dynamic>{
              ...child['summary'] as Map<String,dynamic>,
              'id':child['pageRef'], 'children':[], 'blocks':[], 'deferred':_NoteNode._deferredMarker,
            };
            continue;
          }
          final value = store.getString('$pagePrefix${child['pageRef']}');
          if (savePage != null) {
            if (value == null) throw FormatException(appMessages.missingNotebookVersion);
            children[i] = {
              'pageBlock': await savePage('page:${child['pageRef']}', value),
              if (child['versionRefs'] != null) 'versionBlocks': [
                for (final ref in child['versionRefs'] as List)
                  await savePage('version:$ref', store.getString('$versionPrefix$ref') ??
                      (throw FormatException(appMessages.missingNotebookVersion))),
              ],
            };
            continue;
          }
          if (value != null) {
            try {
              final body = jsonDecode(value) as Map<String, dynamic>;
              if (child['versionRefs'] != null) {
                body['versions'] = [
                  for (final ref in child['versionRefs'] as List)
                    jsonDecode(store.getString('$versionPrefix$ref') ??
                        (throw FormatException(appMessages.missingNotebookVersion))),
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
          await visit(child);
        }
      }
    }

    await visit(data);
    return data;
  }

  String? original;
  int invalid = 0;
  Timer? pending;
  Timer? _saveDeadline;
  final dirty = <_NoteNode>{};
  final known = <_NoteNode>{};
  void scheduleSave() {
    dirty.add(page);
    if (!_disposing && !saving) setState(() => saving = true);
    pending?.cancel();
    pending = Timer(const Duration(milliseconds: 800), flush);
    _saveDeadline ??= Timer(const Duration(seconds: 4), flush);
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
  bool _recording = false;
  bool _importing = false;
  bool get editorBusy => _recording || _importing;
  int _importSession = 0;

  Future<void> setImportBusy(bool busy) async {
    final session = ++_importSession;
    if (busy) {
      setState(() => _importing = true);
      return;
    }
    flush();
    await writes.checkpoint();
    if (mounted && session == _importSession) {
      setState(() => _importing = false);
    }
  }

  int _audioSession = 0;

  Future<void> setAudioBusy(bool busy) async {
    final session = ++_audioSession;
    if (busy) {
      setState(() => _recording = true);
      return;
    }
    flush();
    await writes.checkpoint();
    if (mounted && session == _audioSession) {
      setState(() => _recording = false);
    }
  }

  bool canLeaveEditor() {
    if (!editorBusy) return true;
    message(
      _importing ? _appStrings(context).uiSavingLocally : _appStrings(context).saveAudioBeforeLeaving,
    );
    return false;
  }

  DateTime? lastVersion;
  bool get richMode => kIsWeb;

  String query = '';
  final scroll = ScrollController();
  _NoteNode get page => path.last;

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
      if (invalid != 0) {
        original = jsonEncode(await expanded(store));
      } else {
        original = null;
      }
      for (final p in walk([root])) {
        if (p.length == 4 && p.last.deferred) {
          p.last.pendingHistory = refs[p.last.id] ?? [];
          known.add(p.last);
        } else if (p.length == 4 &&
            store.getString('$pagePrefix${p.last.id}') != null) {
          final versions = p.last.versions;
          final ids = refs[p.last.id] ?? const <String>[];
          for (var i = 0; i < ids.length; i++) {
            _versionIds[versions[i]] = ids[i];
          }
          known.add(p.last);
        }
      }
      if (!mounted) return;
      path.add(root);
      if (data != null && invalid == 0 && data['path'] is List) {
        for (final index in data['path'] as List) {
          if (index is! int || index < 0 || index >= page.children.length) {
            break;
          }
          path.add(page.children[index]);
        }
      }
      if (path.length == 4) await _hydrate(page);
      if (mounted) setState(() => failed = false);
    } catch (error) {
      if (recovery != null) original ??= jsonEncode(recovery, toEncodable: (_) => null);
      path.clear();
      if (mounted) setState(() => failed = true);
    }
  }

  Future<void> _hydrate(_NoteNode node, {bool history = false}) async {
    if (!node.deferred && (!history || node.pendingHistory.isEmpty)) return;
    final store = await PreferencesStore.getInstance();
    final key = '$pagePrefix${node.id}';
    final refs = node.pendingHistory;
    await store.loadPages([key, if (history) for (final id in refs) '$versionPrefix$id']);
    final raw = jsonDecode(store.getString(key)!) as Map<String,dynamic>;
    if (raw['id'] != node.id) throw const FormatException();
    if (history) {
      raw['versions'] = [for (final id in refs) jsonDecode(store.getString('$versionPrefix$id')!)];
    }
    final full = _NoteNode.read(raw);
    if (node.deferred) {
      node.restore(full.snapshot());
      node.unreadable.addAll(full.unreadable);
      node.deferred = false;
    }
    if (history && node.pendingHistory.isNotEmpty) {
      for (final (i,version) in full.versions.indexed) {
        node.versions.add(version);
        _versionIds[version] = refs[i];
      }
      if (node.versions.length > 10) node.versions.length = 10;
      node.pendingHistory = [];
    }
  }

  Future<void> _expandBranch(
    _NoteNode root, {
    bool history = false,
    int? searchRequest,
  }) async {
    for (final node in [root, for (final p in walk([root])) p.last]) {
      if (searchRequest != null && (!mounted || searchRequest != _searchRequest)) {
        return;
      }
      if (node.deferred || history && node.pendingHistory.isNotEmpty) {
        await _hydrate(node, history: history);
      }
    }
  }

  Future<void> _searchPages(String value) async {
    final next = foldReaderSearch(value.trim());
    final request = ++_searchRequest;
    try {
      if (next.isNotEmpty) await _expandBranch(page, searchRequest: request);
      if (mounted && request == _searchRequest) setState(() => query = next);
    } catch (_) {
      if (mounted && request == _searchRequest) setState(() => failed = true);
    }
  }

  int _searchRequest = 0;
  int _navigation = 0;

  Future<void> save({bool rebuild = true, bool mark = true}) {
    pending?.cancel();
    pending = null;
    _saveDeadline?.cancel();
    _saveDeadline = null;
    final version = ++revision;
    final persist = widget.persist;
    if (mark) dirty.add(page);
    if (rebuild) setState(() => saving = true);
    return writes
        .run(() async {
          if (version != revision) return;
          for (final node in dirty.toList()) {
            if (node.deferred || node.pendingHistory.isNotEmpty) {
              await _hydrate(node, history: true);
              if (version != revision) return;
            }
          }
          final batch = <String, String?>{};
          final pages = <_NoteNode>{};
          final nextVersions = Map<Map<String, dynamic>, String>.identity();
          final ids = <String>{};
          Map<String, dynamic> encode(_NoteNode node, int depth) {
            if (depth == 3) {
              if (!ids.add(node.id)) {
                throw FormatException(appMessages.duplicatePageId);
              }
              pages.add(node);
              final refs = <String>[...node.pendingHistory];
              final changed = !known.contains(node) || dirty.contains(node) ||
                  node.versions.any((v) => !_versionIds.containsKey(v));
              if (changed && (node.deferred || node.pendingHistory.isNotEmpty)) {
                throw StateError(appMessages.reopenToEdit);
              }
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
                final key = '$pagePrefix${node.id}';
                final assets = body.remove('assets') as Map<String, dynamic>?;
                if (assets != null) {
                  body['assetRefs'] = assets.keys.toList();
                  for (final file in assets.entries) {
                    final value = file.value as Map;
                    batch[notebookAssetKey(key, file.key)] =
                        _encodedFiles[value] ??= jsonEncode(value);
                  }
                }
                batch[key] = jsonEncode(body);
              }
              return {
                'pageRef': node.id,
                'summary': {'name': node.name, 'favorite': node.favorite, 'links': node.links.toList()},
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

  void navigate(List<_NoteNode> next) async {
    final request = ++_navigation;
    _searchRequest++;
    if (next.last.deferred) {
      try {
        await _hydrate(next.last);
      } catch (_) {
        if (mounted && request == _navigation) setState(() => failed = true);
        return;
      }
      if (!mounted || request != _navigation) return;
    }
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
    final saved = save(mark:false);
    if (leaving) {
      unawaited(
        saved.then((_) async {
          if (!failed) await widget.onExitPage?.call();
        }),
      );
    }
  }

  List<String> get labels => [
    _appStrings(context).uiNotebooks,
    _appStrings(context).uiNotebook,
    _appStrings(context).uiSection,
    _appStrings(context).uiPage,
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
          decoration: InputDecoration(labelText: _appStrings(context).uiName),
          onChanged: (s) => value = s,
          onFieldSubmitted: (s) {
            if (s.trim().isNotEmpty) Navigator.pop(ctx, s.trim());
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_appStrings(context).cancel),
          ),
          FilledButton(
            onPressed: () {
              if (value.trim().isNotEmpty) Navigator.pop(ctx, value.trim());
            },
            child: Text(_appStrings(context).saveButton),
          ),
        ],
      ),
    );
    if (result == null || !mounted) return;
    if (node != null) {
      if (node.rich != null && node.rich?['bodyIndex'] != true) {
        node.indexText = node.content;
        node.rich = {...node.rich!, 'bodyIndex': true};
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
          _appStrings(context).uiDeletePrompt(removed.name),
        ),
        content: Text(
          _appStrings(context).notebookDeleteWarning,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_appStrings(context).cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(_appStrings(context).deleteButton),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (!menuOpen && editorFrame != null) enableNotebook(editorFrame!, true);
    final index = parent.children.indexOf(removed);
    if (ok != true || index < 0) return;
    try {
      await _expandBranch(removed, history:true);
    } catch (_) {
      if (mounted) setState(() => failed = true);
      return;
    }
    if (!mounted || !parent.children.remove(removed)) return;
    if (target == null) {
      navigate(path.sublist(0, path.length - 1));
    } else {
      save();
    }
    ScaffoldMessenger.of(context).showTimedNotice(
      SnackBar(
        content: Text(_appStrings(context).uiItemDeleted),
        action: SnackBarAction(
          label: _appStrings(context).undo,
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
    final root = path.length == 1;
    final content = Column(
      children: [
        Padding(
          padding: _searchPadding,
          child: TextField(
            key: ObjectKey(page),
            decoration: InputDecoration(
              isDense: true,
              prefixIcon: const Icon(Icons.search),
              hintText: _appStrings(context).uiSearchNamesAndContent,
              border: const OutlineInputBorder(),
            ),
            onChanged: _searchPages,
          ),
        ),
        Expanded(
          child: ListView.builder(
            key: ValueKey(page),
            padding: EdgeInsets.only(top: 8, bottom: root ? 88 : 0),
            itemCount: results.length + (root ? 0 : 1),
            itemBuilder: (context, i) {
              if (!root && i == 0) {
                return ListTile(
                  leading: const Icon(Icons.add_circle_outline),
                  title: Text(
                    path.length == 2
                        ? _appStrings(context).uiNewSection
                        : _appStrings(context).uiNewPage,
                  ),
                  onTap: () => nameDialog(),
                );
              }
              final next = results[root ? i : i - 1];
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
                        2 => _appStrings(context).uiDeleteNotebook,
                        3 => _appStrings(context).uiDeleteSection,
                        _ => _appStrings(context).uiDeletePage,
                      },
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => remove(next),
                    ),
                    IconButton(
                      tooltip: next.last.favorite
                          ? _appStrings(context).removeFromFavorites
                          : _appStrings(context).addToFavorites,
                      color: next.last.favorite ? _favoriteColor(context) : null,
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
    if (!root) return content;
    return Scaffold(
      body: content,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => nameDialog(),
        icon: const Icon(Icons.add),
        label: Text(_appStrings(context).uiNewNotebook),
      ),
    );
  }

  String kindName(_BlockKind kind) => switch (kind) {
    _BlockKind.heading => _appStrings(context).uiHeading,
    _BlockKind.task => _appStrings(context).uiTask,
    _BlockKind.text => _appStrings(context).fieldText,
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
                  content: Text(_appStrings(context).uiBlockDeleted),
                  action: SnackBarAction(
                    label: _appStrings(context).undo,
                    onPressed: () {
                      if (!mounted) return;
                      p.blocks.insert(math.min(i, p.blocks.length), b);
                      dirty.add(p);
                      save(mark: false);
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
              PopupMenuItem(value: -1, child: Text(_appStrings(context).uiMoveUp)),
            if (i < page.blocks.length - 1)
              PopupMenuItem(value: 1, child: Text(_appStrings(context).uiMoveDown)),
            PopupMenuItem(
              value: 0,
              child: Text(_appStrings(context).uiDeleteBlock),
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
    return frame(body, path.isEmpty || editorBusy ? null : tabMenu());
  }

  Widget content() {
    final rawExport = TextButton(
      onPressed: () =>
          _saveDocument(context, 'ReadCon-original.json', original ?? ''),
      child: Text(_appStrings(context).uiExportRawData),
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
                      _appStrings(context).uiOpenFailedRetry,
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
            tooltip: _appStrings(context).uiSaveFailedRetry,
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
            semanticLabel: _appStrings(context).uiSavingLocally,
          ),
        ...widget.cloudActions,
        if (widget.frame == null) ...[
          ..._infoActions(context),
          actionsMenu(),
        ],
      ],
    );
    return PopScope(
      canPop: !editorBusy,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && editorBusy) canLeaveEditor();
      },
      child: SafeArea(
        child: Column(
          children: [
            if (invalid > 0)
              Wrap(
                children: [
                  Text(
                    _appStrings(context).uiUnreadableItemsPreserved(invalid),
                  ),
                  rawExport,
                ],
              ),
            if (path.length == 1 && widget.frame != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(children: [
                  Expanded(child: _pageHeading(context, labels.first)),
                  AbsorbPointer(absorbing: editorBusy, child: tools),
                ]),
              )
            else
            AbsorbPointer(
              absorbing: editorBusy,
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
                absorbing: editorBusy,
                child: Align(alignment: Alignment.centerRight, child: tools),
              ),
            if (path.length == 4) const Divider(height: 1),
            if (path.length == 4)
              AbsorbPointer(absorbing: editorBusy, child: references()),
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
