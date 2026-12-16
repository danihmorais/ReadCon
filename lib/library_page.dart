// ignore_for_file: curly_braces_in_flow_control_structures

part of 'main.dart';

class ReadConApp extends StatefulWidget {
  const ReadConApp({super.key});
  @override
  State<ReadConApp> createState() => _ReadConAppState();
}

class _ReadConAppState extends State<ReadConApp> {
  AppPreferences preferences = const AppPreferences();
  bool appearanceLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadAppearancePreferences();
  }

  Future<void> _loadAppearancePreferences() async {
    var loaded = const AppPreferences();
    try {
      final stored = await PreferencesStore.getInstance();
      final json = stored.getString('readcon_appearance_preferences');
      if (json != null) {
        final decoded = jsonDecode(json);
        if (decoded is! Map) {
          throw const FormatException('Preferências visuais inválidas.');
        }
        loaded = AppPreferences.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (error) {
      debugPrint('Failed to load appearance preferences: $error');
    }
    if (mounted) {
      setState(() {
        preferences = loaded;
        appearanceLoaded = true;
      });
    }
  }

  Future<void> _saveAppearancePreferences(AppPreferences value) async {
    final stored = await PreferencesStore.getInstance();
    await stored.setString(
      'readcon_appearance_preferences',
      jsonEncode(value.toJson()),
    );
    if (mounted) setState(() => preferences = value);
  }

  ThemeData _theme(Brightness brightness) => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: Color(preferences.accentColor),
      brightness: brightness,
    ),
    useMaterial3: true,
    scaffoldBackgroundColor: brightness == Brightness.dark
        ? const Color(0xff111827)
        : const Color(0xfff5f8fc),
  );

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'ReadCon',
    locale: preferences.languageCode == 'system'
        ? null
        : Locale(preferences.languageCode),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    themeMode: preferences.themeMode,
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    home: appearanceLoaded
        ? LibraryPage(
            preferences: preferences,
            onPreferencesChanged: _saveAppearancePreferences,
          )
        : const Scaffold(body: Center(child: CircularProgressIndicator())),
  );
}

class LibraryPage extends StatefulWidget {
  const LibraryPage({
    super.key,
    required this.preferences,
    required this.onPreferencesChanged,
  });
  final AppPreferences preferences;
  final Future<void> Function(AppPreferences) onPreferencesChanged;
  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  final List<Book> books = [];
  final List<String> catalogs = [];
  final Set<String> readingDays = {};
  final GoogleSignIn googleSignIn = GoogleSignIn.instance;
  String? initializedGoogleClientId;
  GoogleSignInAccount? cachedGoogleAccount;
  bool loading = true;
  bool syncingGoogleDrive = false;
  bool checkingUpdates = false;
  Timer? googleDriveDebounce;
  int tab = 0;
  int dailyGoal = 20;
  int minutes = 0;
  String searchQuery = '';
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    googleDriveDebounce?.cancel();
    super.dispose();
  }

  Future<void> _updatePreferences(AppPreferences value) async {
    await widget.onPreferencesChanged(value);
    final prefs = await PreferencesStore.getInstance();
    final revision = (prefs.getInt('readcon_local_revision') ?? 0) + 1;
    await prefs.setInt('readcon_local_revision', revision);
    _scheduleGoogleDriveSync(prefs);
  }

  Future<void> _openAppearanceSettings() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AppearanceSettingsSheet(
        preferences: widget.preferences,
        onChanged: _updatePreferences,
      ),
    );
  }

  Future<void> _load() async {
    PreferencesStore? p;
    final loadedBooks = <Book>[];
    final loadedCatalogs = <String>[];
    final loadedReadingDays = <String>{};
    var loadedMinutes = 0;
    var loadedGoal = 20;
    try {
      p = await PreferencesStore.getInstance();
      final list = p.getStringList('books') ?? [];
      for (final item in list) {
        try {
          loadedBooks.add(
            Book.fromJson(jsonDecode(item) as Map<String, dynamic>),
          );
        } catch (_) {}
      }
      loadedCatalogs.addAll(p.getStringList('catalogs') ?? []);
      loadedReadingDays.addAll(p.getStringList('readingDays') ?? []);
      loadedMinutes = p.getInt('minutes') ?? 0;
      loadedGoal = p.getInt('goal') ?? 20;
    } catch (e) {
      debugPrint('Failed to load library preferences: $e');
    }
    if (!mounted) return;
    setState(() {
      books.addAll(loadedBooks);
      catalogs.addAll(loadedCatalogs);
      readingDays.addAll(loadedReadingDays);
      minutes = loadedMinutes;
      dailyGoal = loadedGoal;
      loading = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (isAndroidPlatform) {
        _checkForUpdates(automatic: true);
      }
      if (p?.getBool('readcon_google_drive_linked') ?? false) {
        if (!kIsWeb) _syncGoogleDrive(interactiveAuth: false);
      }
    });
  }

  Future<void> _checkForUpdates({bool automatic = false}) async {
    if (!isAndroidPlatform || checkingUpdates || !mounted) return;

    final prefs = await PreferencesStore.getInstance();
    final now = DateTime.now();
    final lastCheck = prefs.getInt('readcon_update_last_check_ms') ?? 0;
    if (automatic &&
        now.millisecondsSinceEpoch - lastCheck <
            const Duration(hours: 24).inMilliseconds) {
      return;
    }

    setState(() => checkingUpdates = true);
    final client = http.Client();
    try {
      final installed = await PackageInfo.fromPlatform();
      final uri = Uri.https(
        'api.github.com',
        '/repos/danihmorais/ReadCon/releases/latest',
      );
      final response = await client
          .get(uri, headers: {'Accept': 'application/vnd.github+json'})
          .timeout(const Duration(seconds: 12));

      if (response.statusCode == 404) {
        await prefs.setInt(
          'readcon_update_last_check_ms',
          now.millisecondsSinceEpoch,
        );
        if (!automatic && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Ainda não há versões publicadas na página de Releases do ReadCon no GitHub.',
              ),
            ),
          );
        }
        return;
      }
      if (response.statusCode != 200) {
        throw Exception('O GitHub respondeu com HTTP ${response.statusCode}.');
      }
      if (response.bodyBytes.length > 1024 * 1024) {
        throw const FormatException(
          'A resposta do GitHub excedeu o tamanho esperado.',
        );
      }

      final release = jsonDecode(utf8.decode(response.bodyBytes));
      if (release is! Map<String, dynamic>) {
        throw const FormatException(
          'O GitHub retornou dados de versão inválidos.',
        );
      }

      await prefs.setInt(
        'readcon_update_last_check_ms',
        now.millisecondsSinceEpoch,
      );
      final latestVersion = (release['tag_name'] ?? '').toString().trim();
      if (latestVersion.isEmpty) {
        throw const FormatException('A Release não informa uma tag de versão.');
      }

      final comparison = compareSemanticVersions(
        installed.version,
        latestVersion,
      );
      if (comparison >= 0) {
        if (!automatic && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'O ReadCon está atualizado. Versão instalada: ${installed.version}.',
              ),
            ),
          );
        }
        return;
      }

      final alreadyNotified =
          prefs.getString('readcon_update_notified_tag') == latestVersion;
      if (automatic && alreadyNotified) return;
      await prefs.setString('readcon_update_notified_tag', latestVersion);
      if (!mounted) return;
      await _showAvailableUpdate(
        release: release,
        installedVersion: installed.version,
        latestVersion: latestVersion,
      );
    } catch (e) {
      if (!automatic && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Não foi possível verificar atualizações no GitHub: $e',
            ),
          ),
        );
      }
    } finally {
      client.close();
      if (mounted) setState(() => checkingUpdates = false);
    }
  }

  Uri? _validGitHubReleaseUrl(String? value) {
    if (value == null || value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != 'github.com' ||
        !uri.path.startsWith('/danihmorais/ReadCon/releases/')) {
      return null;
    }
    return uri;
  }

  Future<void> _openGitHubReleaseUrl(Uri uri) async {
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível abrir o link do GitHub.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Não foi possível abrir o link do GitHub: $e'),
          ),
        );
      }
    }
  }

  Future<void> _showAvailableUpdate({
    required Map<String, dynamic> release,
    required String installedVersion,
    required String latestVersion,
  }) async {
    final releaseUrl =
        _validGitHubReleaseUrl(release['html_url']?.toString()) ??
        Uri.https('github.com', '/danihmorais/ReadCon/releases/latest');
    final assets = (release['assets'] as List? ?? const [])
        .whereType<Map>()
        .map((asset) => Map<String, dynamic>.from(asset))
        .where(
          (asset) =>
              (asset['name']?.toString() ?? '').toLowerCase().endsWith('.apk'),
        )
        .toList();
    final apkUrl = assets.length == 1
        ? _validGitHubReleaseUrl(
            assets.single['browser_download_url']?.toString(),
          )
        : null;
    final title = (release['name']?.toString().trim().isNotEmpty ?? false)
        ? release['name'].toString().trim()
        : latestVersion;
    final notes = (release['body'] ?? '').toString().trim();
    final publishedAt = DateTime.tryParse(
      (release['published_at'] ?? '').toString(),
    );
    final localPublishedAt = publishedAt?.toLocal();
    final publishedLabel = localPublishedAt == null
        ? ''
        : 'Publicada em ${localPublishedAt.year.toString().padLeft(4, '0')}-'
              '${localPublishedAt.month.toString().padLeft(2, '0')}-'
              '${localPublishedAt.day.toString().padLeft(2, '0')}';

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.system_update_alt),
            const SizedBox(width: 10),
            const Expanded(child: Text('Nova versão disponível')),
          ],
        ),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(
                  'Instalada: $installedVersion  ·  Disponível: $latestVersion',
                ),
                if (publishedLabel.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    publishedLabel,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  'Novidades',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                SelectableText(
                  notes.isEmpty
                      ? 'Consulte a página da versão no GitHub para ver os detalhes.'
                      : notes,
                ),
                const SizedBox(height: 12),
                Text(
                  apkUrl == null
                      ? 'O APK não está anexado como arquivo único. Abra a página da versão para consultar os arquivos disponíveis.'
                      : 'O download será aberto no navegador. Depois, confirme a instalação do APK no Android.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Depois'),
          ),
          TextButton.icon(
            onPressed: () {
              Navigator.pop(dialogContext);
              _openGitHubReleaseUrl(releaseUrl);
            },
            icon: const Icon(Icons.open_in_new),
            label: const Text('Ver Release'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(dialogContext);
              _openGitHubReleaseUrl(apkUrl ?? releaseUrl);
            },
            icon: Icon(
              apkUrl == null ? Icons.download_outlined : Icons.download,
            ),
            label: Text(apkUrl == null ? 'Abrir download' : 'Baixar APK'),
          ),
        ],
      ),
    );
  }

  Future<void> _save({bool scheduleSync = true}) async {
    final p = await PreferencesStore.getInstance();
    await p.setStringList(
      'books',
      books.map((e) => jsonEncode(e.toJson())).toList(),
    );
    await p.setStringList('catalogs', catalogs);
    await p.setStringList('readingDays', readingDays.toList());
    await p.setInt('minutes', minutes);
    await p.setInt('goal', dailyGoal);
    final revision = (p.getInt('readcon_local_revision') ?? 0) + 1;
    await p.setInt('readcon_local_revision', revision);
    if (scheduleSync) _scheduleGoogleDriveSync(p);
  }

  Future<void> _import() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: [
        'txt',
        'md',
        'html',
        'htm',
        'epub',
        'pdf',
        'cbz',
        'mobi',
        'azw',
        'azw3',
        'fb2',
        'docx',
        'odt',
        'rtf',
      ],
    );
    for (final f in files) {
      final ext = (f.extension ?? '').toLowerCase();
      if (![
        'txt',
        'md',
        'html',
        'htm',
        'epub',
        'pdf',
        'cbz',
        'mobi',
        'azw',
        'azw3',
        'fb2',
        'docx',
        'odt',
        'rtf',
      ].contains(ext))
        continue;
      final bytes = await f.readAsBytes();
      if (bytes.length > 8 * 1024 * 1024) {
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${f.name}: limite local de 8 MB')),
          );
        continue;
      }
      var outputExt = ext;
      var outputBytes = bytes;
      var outputName = f.name;
      if (['mobi', 'azw', 'azw3', 'fb2', 'docx', 'odt', 'rtf'].contains(ext)) {
        try {
          final parsed = await unseal.Unseal.read(bytes);
          final extracted = parsed.files.html
              .map((file) => file.plainText)
              .where((value) => value.trim().isNotEmpty)
              .join('\n\n');
          if (extracted.isEmpty)
            throw const FormatException(
              'O arquivo não contém texto que possa ser convertido.',
            );
          outputBytes = _makeEpub(
            f.name.replaceFirst(RegExp(r'\.[^.]+$'), ''),
            extracted,
          );
          outputExt = 'epub';
          outputName = f.name.replaceFirst(RegExp(r'\.[^.]+$'), '.epub');
        } catch (e) {
          if (mounted)
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Não foi possível converter ${f.name}: $e'),
              ),
            );
          continue;
        }
      }
      var text = '';
      if (['txt', 'md', 'html', 'htm'].contains(outputExt))
        text = utf8.decode(outputBytes, allowMalformed: true);
      if (outputExt == 'epub') {
        try {
          final zip = ZipDecoder().decodeBytes(outputBytes);
          final html = zip.files
              .where(
                (e) =>
                    e.isFile &&
                    (e.name.endsWith('.xhtml') || e.name.endsWith('.html')),
              )
              .toList();
          text = html
              .map(
                (e) =>
                    utf8.decode(e.content as List<int>, allowMalformed: true),
              )
              .join('\n');
        } catch (_) {}
      }
      if (['html', 'htm', 'epub'].contains(outputExt))
        text = text
            .replaceAll(
              RegExp(
                r'<(script|style)[^>]*>[\s\S]*?</\1>',
                caseSensitive: false,
              ),
              ' ',
            )
            .replaceAll(RegExp(r'<[^>]+>'), ' ')
            .replaceAll('&nbsp;', ' ')
            .replaceAll('&amp;', '&')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
      setState(
        () => books.add(
          Book(
            name: outputName,
            ext: outputExt,
            data: base64Encode(outputBytes),
          ),
        ),
      );
    }
    await _save();
  }

  Uint8List _makeEpub(String title, String text) {
    final escaped = text
        .split(RegExp(r'\n+'))
        .map(
          (line) =>
              '<p>${line.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;')}</p>',
        )
        .join();
    final archive = Archive();
    void add(String path, String value) {
      final bytes = utf8.encode(value);
      archive.addFile(ArchiveFile(path, bytes.length, bytes));
    }

    final mime = utf8.encode('application/epub+zip');
    archive.addFile(ArchiveFile.noCompress('mimetype', mime.length, mime));
    add(
      'META-INF/container.xml',
      '<?xml version="1.0"?><container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container"><rootfiles><rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/></rootfiles></container>',
    );
    add(
      'OEBPS/content.opf',
      '<?xml version="1.0" encoding="UTF-8"?><package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="bookid"><metadata xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:identifier id="bookid">readcon-${DateTime.now().millisecondsSinceEpoch}</dc:identifier><dc:title>${title.replaceAll('&', '&amp;').replaceAll('<', '&lt;')}</dc:title><dc:language>pt</dc:language></metadata><manifest><item id="chapter" href="chapter.xhtml" media-type="application/xhtml+xml"/></manifest><spine><itemref idref="chapter"/></spine></package>',
    );
    add(
      'OEBPS/chapter.xhtml',
      '<?xml version="1.0" encoding="UTF-8"?><html xmlns="http://www.w3.org/1999/xhtml"><head><title>$title</title><meta charset="utf-8"/></head><body><h1>$title</h1>$escaped</body></html>',
    );
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  void _open(Book b) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReaderPage(
          book: b,
          onSave: _save,
          preferences: widget.preferences,
          onPreferencesChanged: _updatePreferences,
          onMinute: () {
            setState(() {
              minutes++;
              readingDays.add(
                DateTime.now().toIso8601String().substring(0, 10),
              );
            });
            _save();
          },
        ),
      ),
    ).then((_) => setState(() {}));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(
              'assets/readcon_logo.webp',
              width: 38,
              height: 38,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 10),
          const Text(
            'ReadCon',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w700,
              letterSpacing: -1,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: _appStrings(context).searchAnnotations,
          onPressed: _searchAnnotations,
          icon: const Icon(Icons.manage_search),
        ),
        IconButton(
          tooltip: _appStrings(context).statistics,
          onPressed: _stats,
          icon: const Icon(Icons.insights_outlined),
        ),
        PopupMenuButton<String>(
          tooltip: _appStrings(context).backupSyncUpdates,
          onSelected: (v) {
            if (v == 'updates') {
              _checkForUpdates();
            } else if (v == 'backup') {
              _backup();
            } else if (v == 'restore') {
              _restore();
            } else if (v == 'remind') {
              _reminder();
            } else if (v == 'cancelReminder') {
              _cancelReminder();
            } else if (v == 'drive-sync') {
              _syncGoogleDrive();
            }
          },
          itemBuilder: (_) => [
            if (isAndroidPlatform)
              PopupMenuItem(
                value: 'updates',
                child: Row(
                  children: [
                    Icon(
                      checkingUpdates ? Icons.sync : Icons.system_update_alt,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      checkingUpdates
                          ? _appStrings(context).checkingUpdates
                          : _appStrings(context).checkUpdates,
                    ),
                  ],
                ),
              ),
            if (isAndroidPlatform) const PopupMenuDivider(),
            PopupMenuItem(
              value: 'backup',
              child: Text(_appStrings(context).exportCopy),
            ),
            PopupMenuItem(
              value: 'restore',
              child: Text(_appStrings(context).restoreCopy),
            ),
            PopupMenuDivider(),
            PopupMenuItem(
              value: 'drive-sync',
              child: Text(_appStrings(context).syncGoogleDrive),
            ),
            PopupMenuDivider(),
            if (!kIsWeb) PopupMenuItem(
              value: 'remind',
              child: Text(_appStrings(context).setDailyReminder),
            ),
            if (!kIsWeb) PopupMenuItem(
              value: 'cancelReminder',
              child: Text(_appStrings(context).disableDailyReminder),
            ),
          ],
        ),
        PopupMenuButton<ThemeMode>(
          tooltip: _appStrings(context).appTheme,
          icon: const Icon(Icons.brightness_6_outlined),
          onSelected: (mode) =>
              _updatePreferences(widget.preferences.copyWith(themeMode: mode)),
          itemBuilder: (menuContext) => [
            PopupMenuItem(
              value: ThemeMode.system,
              child: Text(_appStrings(menuContext).followSystem),
            ),
            PopupMenuItem(
              value: ThemeMode.light,
              child: Text(_appStrings(menuContext).lightTheme),
            ),
            PopupMenuItem(
              value: ThemeMode.dark,
              child: Text(_appStrings(menuContext).darkTheme),
            ),
          ],
        ),
        IconButton(
          tooltip: _appStrings(context).appearanceSettings,
          onPressed: _openAppearanceSettings,
          icon: const Icon(Icons.tune),
        ),
        IconButton(
          tooltip: _appStrings(context).dailyGoal,
          onPressed: _goal,
          icon: const Icon(Icons.track_changes),
        ),
      ],
    ),
    body: loading
        ? const Center(child: CircularProgressIndicator())
        : tab == 0
        ? _library()
        : _discover(),
    bottomNavigationBar: NavigationBar(
      selectedIndex: tab,
      onDestinationSelected: (i) => setState(() => tab = i),
      destinations: [
        NavigationDestination(
          icon: const Icon(Icons.menu_book_outlined),
          selectedIcon: const Icon(Icons.menu_book),
          label: _appStrings(context).library,
        ),
        NavigationDestination(
          icon: const Icon(Icons.explore_outlined),
          label: _appStrings(context).discover,
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _import,
      icon: const Icon(Icons.add),
      label: Text(_appStrings(context).import),
    ),
  );
  Widget _library() => ListView(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
    children: [
      Text(
        _appStrings(context).nextChapterStarts,
        style: Theme.of(context).textTheme.headlineSmall
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 6),
      Text(
        _appStrings(context).minutesAndGoal(minutes, dailyGoal),
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      const SizedBox(height: 12),
      LinearProgressIndicator(
        value: (minutes / dailyGoal).clamp(0, 1),
        minHeight: 5,
        borderRadius: BorderRadius.circular(8),
      ),
      const SizedBox(height: 28),
      TextField(
        onChanged: (v) => setState(() => searchQuery = v.toLowerCase()),
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          hintText: _appStrings(context).searchLibrary,
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Text(
            _appStrings(context).myLibrary,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const Spacer(),
          Text(_appStrings(context).bookCount(books.length)),
        ],
      ),
      const SizedBox(height: 14),
      if (books.isEmpty)
        _empty()
      else
        ...books
            .where((b) => b.name.toLowerCase().contains(searchQuery))
            .map(
              (b) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: Container(
                    width: 48,
                    height: 58,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      _icon(b.ext),
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  title: Text(
                    b.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _appStrings(context).readProgress(
                          b.ext.toUpperCase(),
                          (b.progress * 100).round(),
                        ),
                      ),
                      const SizedBox(height: 5),
                      LinearProgressIndicator(value: b.progress, minHeight: 3),
                    ],
                  ),
                  isThreeLine: true,
                  trailing: IconButton(
                    icon: const Icon(Icons.more_vert),
                    onPressed: () => _bookMenu(b),
                  ),
                  onTap: () => _open(b),
                ),
              ),
            ),
    ],
  );
  Widget _empty() => Container(
    padding: const EdgeInsets.all(28),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      children: [
        const Icon(Icons.auto_stories_outlined, size: 48),
        const SizedBox(height: 12),
        Text(
          _appStrings(context).emptyShelf,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(
          _appStrings(context).supportedFormats,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: _import,
          icon: const Icon(Icons.folder_open),
          label: Text(_appStrings(context).chooseFiles),
        ),
      ],
    ),
  );
  Widget _discover() => ListView(
    padding: const EdgeInsets.all(22),
    children: [
      Text(
        _appStrings(context).discover,
        style: Theme.of(context).textTheme.headlineMedium
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 16),
      const Card(
        child: ListTile(
          leading: Icon(Icons.language),
          title: Text('Leitor web'),
          subtitle: Text(
            'Salve artigos e capítulos como HTML para ler offline.',
          ),
        ),
      ),
      FilledButton.icon(
        onPressed: _addUrl,
        icon: const Icon(Icons.link),
        label: const Text('Salvar artigo por URL'),
      ),
      const SizedBox(height: 18),
      Text('Catálogos OPDS', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      FilledButton.tonalIcon(
        onPressed: _addCatalog,
        icon: const Icon(Icons.add),
        label: const Text('Adicionar catálogo'),
      ),
      ...catalogs.map(
        (url) => Card(
          child: ListTile(
            leading: const Icon(Icons.rss_feed),
            title: Text(url, maxLines: 1, overflow: TextOverflow.ellipsis),
            onTap: () => _openCatalog(url),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () {
                setState(() => catalogs.remove(url));
                _save();
              },
            ),
          ),
        ),
      ),
    ],
  );
  Future<void> _addUrl() async {
    final c = TextEditingController();
    await showDialog(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Salvar artigo'),
        content: TextField(
          controller: c,
          decoration: const InputDecoration(hintText: 'https://…'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    if (c.text.trim().isEmpty) return;
    try {
      final uri = Uri.parse(c.text.trim());
      if (!['https', 'http'].contains(uri.scheme) || uri.host.isEmpty)
        throw const FormatException('Informe uma URL HTTP ou HTTPS.');
      final response = await http
          .get(uri)
          .timeout(const Duration(seconds: 20));
      if (response.statusCode < 200 || response.statusCode >= 400) {
        throw Exception('O servidor respondeu ${response.statusCode}.');
      }
      final html = utf8.decode(response.bodyBytes);
      final title =
          RegExp(r'<title[^>]*>([\s\S]*?)</title>', caseSensitive: false)
              .firstMatch(html)
              ?.group(1)
              ?.replaceAll(RegExp(r'<[^>]+>'), ' ')
              .trim() ??
          uri.host;
      setState(
        () => books.add(
          Book(
            name: title.isEmpty ? uri.host : title,
            ext: 'html',
            data: base64Encode(utf8.encode(html)),
          ),
        ),
      );
      await _save();
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Artigo salvo para leitura offline.')),
        );
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível salvar o artigo: $e')),
        );
    }
  }

  Future<void> _addCatalog() async {
    final c = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Adicionar catálogo OPDS'),
        content: TextField(
          controller: c,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            hintText: 'https://exemplo.org/catalog.atom',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('Adicionar'),
          ),
        ],
      ),
    );
    final url = c.text.trim();
    if (url.isEmpty) return;
    if (!catalogs.contains(url)) {
      setState(() => catalogs.add(url));
      await _save();
    }
    await _openCatalog(url);
  }

  Future<void> _openCatalog(String raw) async {
    try {
      final uri = Uri.parse(raw);
      final response = await http
          .get(uri)
          .timeout(const Duration(seconds: 20));
      if (response.statusCode < 200 || response.statusCode >= 400) {
        throw Exception('Resposta ${response.statusCode}');
      }
      final xml = XmlDocument.parse(utf8.decode(response.bodyBytes));
      final entries = xml
          .findAllElements('entry')
          .map((entry) {
            final titles = entry.findElements('title');
            final title = titles.isEmpty
                ? 'Livro'
                : titles.first.innerText.trim();
            final links = entry.findElements('link').toList();
            final acquisitions = links
                .where(
                  (e) => (e.getAttribute('rel') ?? '').contains('acquisition'),
                )
                .toList();
            final link = acquisitions.isNotEmpty
                ? acquisitions.first.getAttribute('href')
                : links.isNotEmpty
                ? links.first.getAttribute('href')
                : null;
            return (title: title, href: link);
          })
          .where((e) => e.href != null)
          .toList();
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (d) => SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(d).height * .75,
            child: ListView(
              children: [
                ListTile(
                  title: Text(
                    'Livros · ${entries.length}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                ...entries.map(
                  (e) => ListTile(
                    title: Text(e.title),
                    trailing: const Icon(Icons.download_outlined),
                    onTap: () {
                      Navigator.pop(d);
                      _downloadCatalogBook(uri.resolve(e.href!), e.title);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Falha ao abrir o catálogo: $e')),
        );
    }
  }

  Future<void> _downloadCatalogBook(Uri uri, String title) async {
    try {
      final response = await http
          .get(uri)
          .timeout(const Duration(seconds: 30));
      if (response.statusCode < 200 || response.statusCode >= 400) {
        throw Exception('Resposta ${response.statusCode}');
      }
      if (response.bodyBytes.length > 8 * 1024 * 1024) {
        throw const FormatException('O livro excede o limite local de 8 MB.');
      }
      final bytes = response.bodyBytes;
      setState(
        () => books.add(
          Book(name: '$title.epub', ext: 'epub', data: base64Encode(bytes)),
        ),
      );
      await _save();
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível baixar o livro: $e')),
        );
    }
  }

  Map<String, dynamic> _backupPayload() => {
    'schema': 1,
    'books': books.map((book) => book.toJson()).toList(),
    'preferences': widget.preferences.toJson(),
    'minutes': minutes,
    'goal': dailyGoal,
    'readingDays': readingDays.toList(),
    'catalogs': catalogs,
  };
  Future<void> _backup() async {
    final payload = jsonEncode(_backupPayload());
    await FilePicker.saveFile(
      fileName: 'readcon-backup.json',
      mimeType: 'application/json',
      bytes: Uint8List.fromList(utf8.encode(payload)),
    );
  }

  Future<void> _restore() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (files.isEmpty) return;
    try {
      final data = jsonDecode(
        utf8.decode(await files.first.readAsBytes()),
      ) as Map<String, dynamic>;
      if (data['schema'] != 1 || data['books'] is! List)
        throw const FormatException('Arquivo de cópia incompatível.');
      final restored = (data['books'] as List)
          .map((v) => Book.fromJson(Map<String, dynamic>.from(v)))
          .toList();
      if (!mounted) return;
      final yes = await showDialog<bool>(
        context: context,
        builder: (d) => AlertDialog(
          title: const Text('Restaurar biblioteca?'),
          content: Text(
            'A cópia contém ${restored.length} livros, marcações e notas de áudio incluídas. Ela substituirá a biblioteca atual.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(d, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(d, true),
              child: const Text('Restaurar'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      if (yes == true) {
        setState(() {
          books
            ..clear()
            ..addAll(restored);
          minutes = data['minutes'] ?? 0;
          dailyGoal = data['goal'] ?? 20;
          readingDays
            ..clear()
            ..addAll((data['readingDays'] as List? ?? []).cast<String>());
          catalogs
            ..clear()
            ..addAll((data['catalogs'] as List? ?? []).cast<String>());
        });
        if (data['preferences'] is Map) {
          await widget.onPreferencesChanged(
            AppPreferences.fromJson(
              Map<String, dynamic>.from(data['preferences'] as Map),
            ),
          );
        }
        await _save();
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível restaurar: $e')),
        );
    }
  }

  void _goal() async {
    final c = TextEditingController(text: '$dailyGoal');
    await showDialog(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Meta diária de leitura'),
        content: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(suffixText: 'minutos'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              setState(() => dailyGoal = int.tryParse(c.text) ?? 20);
              _save();
              Navigator.pop(d);
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }

  void _stats() {
    var streak = 0;
    var day = DateTime.now();
    if (!readingDays.contains(day.toIso8601String().substring(0, 10)))
      day = day.subtract(const Duration(days: 1));
    while (readingDays.contains(day.toIso8601String().substring(0, 10))) {
      streak++;
      day = day.subtract(const Duration(days: 1));
    }
    final highlights = books.fold<int>(0, (n, b) => n + b.highlights.length);
    final cards = books.fold<int>(0, (n, b) => n + b.flashcards.length);
    showDialog<void>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Estatísticas de leitura'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tempo registrado: $minutes minutos'),
            Text('Sequência atual: $streak ${streak == 1 ? 'dia' : 'dias'}'),
            Text('Dias com leitura: ${readingDays.length}'),
            Text('Livros na biblioteca: ${books.length}'),
            Text('Marca-textos: $highlights'),
            Text('Flashcards: $cards'),
            const SizedBox(height: 10),
            const Text('O tempo é contado enquanto um livro está aberto.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }

  Future<void> _searchAnnotations() async {
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final query = controller.text.trim().toLowerCase();
          final results = <({Book book, String kind, String content})>[];
          if (query.isNotEmpty) {
            for (final book in books) {
              if (book.note.trim().isNotEmpty &&
                  book.note.toLowerCase().contains(query))
                results.add((
                  book: book,
                  kind: 'Nota do livro',
                  content: book.note,
                ));
              for (final highlight in book.highlights) {
                if (highlight.quote.toLowerCase().contains(query))
                  results.add((
                    book: book,
                    kind: 'Marca-texto',
                    content: highlight.quote,
                  ));
                if (highlight.note.trim().isNotEmpty &&
                    highlight.note.toLowerCase().contains(query))
                  results.add((
                    book: book,
                    kind: 'Nota da marcação',
                    content: highlight.note,
                  ));
              }
            }
          }
          return AlertDialog(
            title: const Text('Pesquisar marcações e notas'),
            content: SizedBox(
              width: 520,
              height: 460,
              child: Column(
                children: [
                  TextField(
                    controller: controller,
                    autofocus: true,
                    onChanged: (_) => setDialogState(() {}),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Palavra ou frase',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: query.isEmpty
                        ? const Center(
                            child: Text(
                              'Digite para pesquisar em todos os livros.',
                            ),
                          )
                        : results.isEmpty
                        ? const Center(
                            child: Text('Nenhuma marcação ou nota encontrada.'),
                          )
                        : ListView.separated(
                            itemCount: results.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (c, i) {
                              final result = results[i];
                              return ListTile(
                                title: Text(
                                  result.book.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      result.kind,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      result.content,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                                onTap: () {
                                  Navigator.pop(dialogContext);
                                  _open(result.book);
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Fechar'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _scheduleGoogleDriveSync(PreferencesStore prefs) {
    if (!(prefs.getBool('readcon_google_drive_linked') ?? false) ||
        syncingGoogleDrive)
      return;
    googleDriveDebounce?.cancel();
    googleDriveDebounce = Timer(
      const Duration(seconds: 6),
      () => _syncGoogleDrive(interactiveAuth: false),
    );
  }

  Future<String> _getGoogleDriveAccessToken(
    String clientId, {
    required bool interactiveAuth,
  }) async {
    if (initializedGoogleClientId != null &&
        initializedGoogleClientId != clientId) {
      throw StateError(
        'A configuração interna do Google Drive mudou. Reinicie o ReadCon.',
      );
    }
    if (kIsWeb && clientId.isEmpty) {
      throw StateError(
        'A sincronização Web requer GOOGLE_OAUTH_WEB_CLIENT_ID nas variáveis do repositório.',
      );
    }
    if (initializedGoogleClientId == null) {
      await googleSignIn.initialize(
        clientId: kIsWeb ? clientId : null,
        serverClientId: kIsWeb ? null : clientId,
      );
      initializedGoogleClientId = clientId;
    }
    if (!mounted) {
      throw StateError('A tela do ReadCon foi fechada durante a autenticação.');
    }

    var account = cachedGoogleAccount;
    if (account == null) {
      if (interactiveAuth) {
        account = kIsWeb
            ? await showGoogleSignInDialog(context)
            : await googleSignIn.authenticate();
        if (!mounted) {
          throw StateError('A tela do ReadCon foi fechada durante a autenticação.');
        }
      } else {
        final attempt = googleSignIn.attemptLightweightAuthentication();
        if (attempt != null) account = await attempt;
      }
      cachedGoogleAccount = account;
    }
    if (account == null) {
      throw Exception(
        'Toque em “Sincronizar Google Drive” e selecione sua conta Google.',
      );
    }

    const scopes = ['https://www.googleapis.com/auth/drive.appdata'];
    var authorization = await account.authorizationClient
        .authorizationForScopes(scopes);
    if (authorization == null) {
      if (!interactiveAuth) {
        throw Exception(
          'A autorização do Google Drive precisa ser renovada. Toque em “Sincronizar Google Drive”.',
        );
      }
      authorization = kIsWeb
          ? await _authorizeGoogleDriveOnWeb(account, scopes)
          : await account.authorizationClient.authorizeScopes(scopes);
      if (authorization == null) {
        throw Exception('A autorização do Google Drive foi cancelada.');
      }
    }
    return authorization.accessToken;
  }

  Future<GoogleSignInClientAuthorization?> _authorizeGoogleDriveOnWeb(
    GoogleSignInAccount account,
    List<String> scopes,
  ) async {
    return showDialog<GoogleSignInClientAuthorization>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Autorizar Google Drive'),
        content: const Text(
          'Permita que o ReadCon acesse somente a pasta privada de backups do aplicativo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              try {
                final authorization =
                    await account.authorizationClient.authorizeScopes(scopes);
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext, authorization);
                }
              } catch (error) {
                if (dialogContext.mounted) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(
                      content: Text('Não foi possível autorizar o Drive: $error'),
                    ),
                  );
                }
              }
            },
            child: const Text('Autorizar acesso'),
          ),
        ],
      ),
    );
  }

  Future<_DriveResponse> _googleDriveRequest(
    String method,
    Uri uri, {
    required String token,
    Uint8List? body,
    String contentType = 'application/json',
    Map<String, String> headers = const {},
  }) async {
    final client = http.Client();
    try {
      final request = http.Request(method, uri)
        ..headers['Authorization'] = 'Bearer $token'
        ..headers.addAll(headers);
      if (body != null) {
        request.headers['Content-Type'] = contentType;
        request.bodyBytes = body;
      }
      final streamed = await client.send(request);
      final response = await http.Response.fromStream(streamed);
      return _DriveResponse(
        response.statusCode,
        response.bodyBytes,
        response.headers['etag'],
        response.headers['location'],
      );
    } finally {
      client.close();
    }
  }

  Future<Map<String, dynamic>> _googleDriveJson(
    String method,
    Uri uri,
    String token, {
    Uint8List? body,
    String contentType = 'application/json',
    Map<String, String> headers = const {},
  }) async {
    final response = await _googleDriveRequest(
      method,
      uri,
      token: token,
      body: body,
      contentType: contentType,
      headers: headers,
    );
    final data = response.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(response.text) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        data['error'] is Map
            ? data['error']['message']?.toString() ?? response.text
            : response.text,
      );
    }
    return data;
  }

  Future<Map<String, dynamic>?> _findGoogleDriveBackup(String token) async {
    final uri = Uri.https('www.googleapis.com', '/drive/v3/files', {
      'q': "name = 'ReadCon-backup.json' and 'appDataFolder' in parents and trashed = false",
      'spaces': 'appDataFolder',
      'fields': 'files(id,name,modifiedTime,md5Checksum)',
      'pageSize': '1',
    });
    final data = await _googleDriveJson('GET', uri, token);
    final files = (data['files'] as List? ?? []).cast<Map<String, dynamic>>();
    return files.isEmpty ? null : files.first;
  }

  Future<Map<String, dynamic>> _uploadGoogleDriveBackup(
    String token,
    String payload, {
    String? fileId,
  }) async {
    final media = Uint8List.fromList(utf8.encode(payload));
    final metadata = jsonEncode({
      if (fileId == null) 'name': 'ReadCon-backup.json',
      if (fileId == null) 'mimeType': 'application/json',
      if (fileId == null) 'parents': ['appDataFolder'],
    });
    final path = fileId == null
        ? '/upload/drive/v3/files'
        : '/upload/drive/v3/files/$fileId';
    final initUri = Uri.https('www.googleapis.com', path, {
      'uploadType': 'resumable',
      'fields': 'id,name,modifiedTime,md5Checksum',
    });
    final init = await _googleDriveRequest(
      fileId == null ? 'POST' : 'PATCH',
      initUri,
      token: token,
      body: Uint8List.fromList(utf8.encode(metadata)),
      headers: {
        'X-Upload-Content-Type': 'application/json',
        'X-Upload-Content-Length': media.length.toString(),
      },
    );
    if (init.statusCode < 200 || init.statusCode >= 300)
      throw Exception(
        'Não foi possível iniciar o envio ao Google Drive: ${init.text}',
      );
    final uploadLocation = init.location;
    if (uploadLocation == null || uploadLocation.isEmpty)
      throw Exception(
        'O Google Drive não retornou o endereço da transferência.',
      );
    return _googleDriveJson(
      'PUT',
      Uri.parse(uploadLocation),
      token,
      body: media,
      contentType: 'application/json',
      headers: {'Content-Range': 'bytes 0-${media.length - 1}/${media.length}'},
    );
  }

  Future<String?> _chooseSyncDirection() => showDialog<String>(
    context: context,
    builder: (d) => AlertDialog(
      title: const Text('Duas versões foram alteradas'),
      content: const Text(
        'A biblioteca local e o arquivo do Google Drive mudaram desde a última sincronização. Qual versão deseja manter?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(d, 'cancel'),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(d, 'remote'),
          child: const Text('Usar Google Drive'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(d, 'local'),
          child: const Text('Usar biblioteca local'),
        ),
      ],
    ),
  );

  Future<void> _syncGoogleDrive({bool interactiveAuth = true}) async {
    if (syncingGoogleDrive) return;
    setState(() => syncingGoogleDrive = true);
    try {
      final prefs = await PreferencesStore.getInstance();
      if (!mounted) return;
      await prefs.remove('readcon_google_drive_client_id');
      if (!mounted) return;
      final token = isWindowsPlatform
          ? await DesktopGoogleDriveAuth().getAccessToken(
              clientId: googleDriveDesktopClientId,
              interactiveAuth: interactiveAuth,
            )
          : await _getGoogleDriveAccessToken(
              googleDriveWebClientId,
              interactiveAuth: interactiveAuth,
            );
      if (!mounted) return;
      await prefs.setBool('readcon_google_drive_linked', true);
      if (!mounted) return;
      final remoteData = await _findGoogleDriveBackup(token);
      if (!mounted) return;
      final remoteExists = remoteData != null;
      final remoteTag =
          remoteData?['md5Checksum']?.toString() ??
          remoteData?['modifiedTime']?.toString();
      final lastTag = prefs.getString('readcon_google_drive_checksum');
      final localRevision = prefs.getInt('readcon_local_revision') ?? 0;
      final lastRevision = prefs.getInt('readcon_google_drive_synced_revision');
      final localChanged = lastRevision == null
          ? books.isNotEmpty
          : localRevision != lastRevision;
      final remoteChanged =
          remoteExists && (lastTag == null || remoteTag != lastTag);
      var direction = '';
      if (remoteExists && localChanged && remoteChanged) {
        direction = await _chooseSyncDirection() ?? 'cancel';
        if (!mounted) return;
      } else if (remoteExists && remoteChanged) {
        direction = 'remote';
      } else if (localChanged || !remoteExists) {
        direction = 'local';
      } else {
        direction = 'none';
      }
      if (direction == 'cancel') return;
      if (direction == 'none') {
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Google Drive e biblioteca já estão sincronizados.',
              ),
            ),
          );
        return;
      }
      if (direction == 'remote') {
        final fileId = remoteData!['id']?.toString();
        if (fileId == null || fileId.isEmpty)
          throw const FormatException(
            'O arquivo de backup do Google Drive não possui um identificador válido.',
          );
        final fileUri = Uri.https(
          'www.googleapis.com',
          '/drive/v3/files/$fileId',
          {'alt': 'media'},
        );
        final response = await _googleDriveRequest(
          'GET',
          fileUri,
          token: token,
        );
        if (!mounted) return;
        if (response.statusCode < 200 || response.statusCode >= 300)
          throw Exception(
            'Falha ao baixar a cópia do Google Drive: ${response.text}',
          );
        final data = jsonDecode(response.text) as Map<String, dynamic>;
        if (data['schema'] != 1 || data['books'] is! List)
          throw const FormatException(
            'A cópia do Google Drive não é compatível com esta versão do ReadCon.',
          );
        final bookPayloads = (data['books'] as List)
            .map((value) => Map<String, dynamic>.from(value as Map))
            .toList();
        final restored = bookPayloads.map(Book.fromJson).toList();
        if (!mounted) return;
        restoreAudioNotesFromLegacyBackup(
          restoredBooks: restored,
          restoredBookPayloads: bookPayloads,
          localBooks: books,
        );
        setState(() {
          books
            ..clear()
            ..addAll(restored);
          minutes = (data['minutes'] as num?)?.toInt() ?? 0;
          dailyGoal = (data['goal'] as num?)?.toInt() ?? 20;
          readingDays
            ..clear()
            ..addAll((data['readingDays'] as List? ?? []).cast<String>());
          catalogs
            ..clear()
            ..addAll((data['catalogs'] as List? ?? []).cast<String>());
        });
        if (data['preferences'] is Map) {
          await widget.onPreferencesChanged(
            AppPreferences.fromJson(
              Map<String, dynamic>.from(data['preferences'] as Map),
            ),
          );
        }
        await _save(scheduleSync: false);
      } else {
        final payload = jsonEncode(_backupPayload());
        final uploaded = await _uploadGoogleDriveBackup(
          token,
          payload,
          fileId: remoteData?['id']?.toString(),
        );
        final tag =
            uploaded['md5Checksum']?.toString() ??
            uploaded['modifiedTime']?.toString();
        if (tag != null)
          await prefs.setString('readcon_google_drive_checksum', tag);
        await prefs.setInt(
          'readcon_google_drive_synced_revision',
          localRevision,
        );
      }
      if (direction == 'remote') {
        final tag =
            remoteData?['md5Checksum']?.toString() ??
            remoteData?['modifiedTime']?.toString();
        if (tag != null)
          await prefs.setString('readcon_google_drive_checksum', tag);
        await prefs.setInt(
          'readcon_google_drive_synced_revision',
          prefs.getInt('readcon_local_revision') ?? 0,
        );
      }
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              direction == 'remote'
                  ? 'Biblioteca baixada do Google Drive.'
                  : 'Biblioteca enviada ao Google Drive.',
            ),
          ),
        );
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Não foi possível sincronizar com o Google Drive: $e',
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => syncingGoogleDrive = false);
    }
  }

  Future<void> _reminder() async {
    if (kIsWeb) return;
    await _ensureNotificationsInitialized();
    if (!mounted) return;
    final now = TimeOfDay.now();
    final time = await showTimePicker(context: context, initialTime: now);
    if (time == null) return;
    try {
      final permitted = isAndroidPlatform
          ? await readingNotifications
                .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin
                >()
                ?.requestNotificationsPermission()
          : isIOSPlatform
          ? await readingNotifications
                .resolvePlatformSpecificImplementation<
                  IOSFlutterLocalNotificationsPlugin
                >()
                ?.requestPermissions(alert: true, badge: true, sound: true)
          : true;
      if (permitted == false) {
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Permita notificações do ReadCon nas configurações do dispositivo.',
              ),
            ),
          );
        return;
      }
      final current = tz.TZDateTime.now(tz.local);
      var next = tz.TZDateTime(
        tz.local,
        current.year,
        current.month,
        current.day,
        time.hour,
        time.minute,
      );
      if (!next.isAfter(current)) next = next.add(const Duration(days: 1));
      await readingNotifications.zonedSchedule(
        id: 4101,
        title: 'Hora de ler',
        body: 'Reserve alguns minutos para continuar sua leitura.',
        scheduledDate: next,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'readcon_reading',
            'Lembretes de leitura',
            channelDescription: 'Lembrete diário da sua meta de leitura',
            importance: Importance.defaultImportance,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexact,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      final p = await PreferencesStore.getInstance();
      await p.setString(
        'readcon_reminder',
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
      );
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Lembrete diário definido para ${time.format(context)}.',
            ),
          ),
        );
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível definir o lembrete: $e')),
        );
    }
  }

  Future<void> _cancelReminder() async {
    await _ensureNotificationsInitialized();
    await readingNotifications.cancel(id: 4101);
    final p = await PreferencesStore.getInstance();
    await p.remove('readcon_reminder');
    if (mounted)
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Lembrete desativado.')));
  }

  void _bookMenu(Book b) => showModalBottomSheet(
    context: context,
    builder: (c) => SafeArea(
      child: Wrap(
        children: [
          ListTile(
            leading: const Icon(Icons.edit_note),
            title: const Text('Anotações e destaques'),
            onTap: () {
              Navigator.pop(c);
              _note(b);
            },
          ),
          ListTile(
            leading: const Icon(Icons.style_outlined),
            title: Text('Estudar flashcards (${b.flashcards.length})'),
            onTap: () {
              Navigator.pop(c);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => StudyPage(book: b, onSave: _save),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: const Text('Remover da biblioteca'),
            onTap: () {
              setState(() => books.remove(b));
              _save();
              Navigator.pop(c);
            },
          ),
        ],
      ),
    ),
  );
  void _note(Book b) async {
    final c = TextEditingController(text: b.note);
    await showDialog(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Notas do livro'),
        content: TextField(
          controller: c,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: 'Guarde uma citação, destaque ou nota…',
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () {
              b.note = c.text;
              _save();
              Navigator.pop(d);
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }

  IconData _icon(String e) => e == 'pdf'
      ? Icons.picture_as_pdf
      : e == 'cbz'
      ? Icons.collections_bookmark
      : e == 'epub'
      ? Icons.auto_stories
      : Icons.description;
}
