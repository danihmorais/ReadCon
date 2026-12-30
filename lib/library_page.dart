// ignore_for_file: curly_braces_in_flow_control_structures

part of 'main.dart';

final ValueNotifier<VoidCallback?> _appStatisticsAction = ValueNotifier(null);

double _barActionWidth(double width) =>
    width < 360 ? 32 : width < 390 ? 34 : width < 600 ? 36 : 40;

const _pagePadding = EdgeInsets.fromLTRB(16, 0, 16, 100);
const _searchPadding = EdgeInsets.symmetric(horizontal: 16, vertical: 4);

TextStyle? _pageTitleStyle(BuildContext context) =>
    Theme.of(context).textTheme.titleLarge?.copyWith(
      fontSize: 22,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.4,
    );

Widget _pageHeading(BuildContext context, String title) => ConstrainedBox(
  constraints: const BoxConstraints(minHeight: kToolbarHeight),
  child: Align(
    alignment: AlignmentDirectional.centerStart,
    child: Semantics(
      header: true,
      child: Text(title, style: _pageTitleStyle(context)),
    ),
  ),
);

TextStyle? _sectionStyle(BuildContext context) =>
    Theme.of(context).textTheme.titleMedium?.copyWith(
      fontSize: 18,
      fontWeight: FontWeight.w600,
    );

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
          throw FormatException(appMessages.invalidAppearance);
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
    final encoded = jsonEncode(value.toJson());
    if (stored.getString('readcon_appearance_preferences') != encoded) {
      await stored.setString('readcon_appearance_preferences', encoded);
    }
    if (mounted) setState(() => preferences = value);
  }

  final _themes = <Brightness, ThemeData>{};
  (int, bool)? _themeKey;

  ThemeData _theme(Brightness brightness) {
    final key = (preferences.accentColor, preferences.pureBlack);
    if (_themeKey != key) {
      _themes.clear();
      _themeKey = key;
    }
    return _themes.putIfAbsent(brightness, () => _buildTheme(brightness));
  }

  ThemeData _buildTheme(Brightness brightness) => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: Color(preferences.accentColor),
      brightness: brightness,
    ),
    useMaterial3: true,
    popupMenuTheme: const PopupMenuThemeData(
      shape: RoundedRectangleBorder(borderRadius: _menuRadius),
      elevation: 4,
    ),
    scaffoldBackgroundColor:
        preferences.pureBlack && brightness == Brightness.dark
        ? Colors.black
        : null,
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
    builder: (context, child) => AppSettingsScope(
      preferences: preferences,
      onChanged: _saveAppearancePreferences,
      onStatistics: () => _appStatisticsAction.value?.call(),
      child: child ?? const SizedBox.shrink(),
    ),
    home: appearanceLoaded
        ? LibraryPage(
            preferences: preferences,
            onPreferencesChanged: _saveAppearancePreferences,
          )
        : const Scaffold(body: Center(child: CircularProgressIndicator())),
  );
}

enum _BookOrder { imported, title, progress, lastOpened }

const _bookOrderKey = 'readcon_library_book_order';
const _readingModeKey = 'readerReadingMode';
const _rateKey = 'readerSpeechRate';
const _highlightKey = 'reader_highlight_color';
const _deckOrderKey = 'deckOrder';

_BookOrder? _parseBookOrder(Object? value) =>
    _BookOrder.values.where((order) => order.name == value).firstOrNull;

Map<String, Object> syncedDisplayPreferences(Object? data) {
  if (data is! Map) return {};
  final order = _parseBookOrder(data[_bookOrderKey]);
  final decks = data[_deckOrderKey];
  final color = data[_highlightKey];
  final speed = data[_rateKey];
  final rate = speed is String ? double.tryParse(speed) : null;
  return {
    if (data[_readingModeKey] case final bool enabled) _readingModeKey: enabled,
    if (order != null) _bookOrderKey: order.name,
    if (decks is int && decks >= 0 && decks <= 2) _deckOrderKey: decks,
    if (color is int && color >= 0xff000000 && color <= 0xffffffff)
      _highlightKey: color,
    if (rate != null && rate.isFinite && rate >= .25 && rate <= 1.5)
      _rateKey: rate.toString(),
  };
}

Map<String, Object> _displayPreferences(PreferencesStore prefs) {
  final values = <String, Object?>{};
  for (final key in [_bookOrderKey, _deckOrderKey, _highlightKey, _rateKey, _readingModeKey]) {
    try {
      if (key == _readingModeKey) {
        values[key] = prefs.getBool(key);
        continue;
      }
      values[key] = key == _highlightKey || key == _deckOrderKey
          ? prefs.getInt(key)
          : prefs.getString(key);
    } on TypeError {
      continue;
    }
  }
  values[_rateKey] ??= deviceValue(_rateKey);
  return syncedDisplayPreferences(values);
}

class BookOpeningHistory {
  static const key = 'readcon_book_opening_order';
  static const timesKey = 'readcon_book_opened_at';
  final _times = <String, int>{};
  Iterable<String> get _ids => _times.keys;

  void restore(Iterable<String> ids, [Object? times]) {
    _times.clear();
    for (final id in ids) {
      _times[id] = _times.length + 1;
    }
    _merge(times);
  }

  void _merge(Object? times) {
    if (times is! Map) return;
    final limit = DateTime.now().millisecondsSinceEpoch + 86400000;
    for (final entry in times.entries) {
      final id = entry.key;
      final time = entry.value;
      if (id is String && time is int && time > (_times[id] ?? 0) && time <= limit) {
        _times[id] = time;
      }
    }
    final sorted = _times.entries.toList()..sort((a, b) {
      final byTime = a.value.compareTo(b.value);
      return byTime != 0 ? byTime : a.key.compareTo(b.key);
    });
    _times
      ..clear()
      ..addEntries(sorted);
  }

  Map<String, int> exportTimes(Iterable<Book> library) {
    final available = library.map((b) => b.readingId).toSet();
    return Map.of(_times)..removeWhere((id, _) => !available.contains(id));
  }

  BookOpeningHistory merged(Object? remote, Iterable<Book> library) {
    final next = BookOpeningHistory()..restore([], _times);
    next._merge(remote);
    final available = library.map((b) => b.readingId).toSet();
    next._times.removeWhere((id, _) => !available.contains(id));
    return next;
  }

  Map<String, Object> get fields => {
    key: _ids.toList(),
    timesKey: jsonEncode(_times),
  };

  List<String> record(Book book, Iterable<Book> library) {
    final available = library.map((b) => b.readingId).toSet();
    _times.removeWhere((id, _) => !available.contains(id) || id == book.readingId);
    final now = DateTime.now().millisecondsSinceEpoch;
    final previous = _times.values.lastOrNull ?? 0;
    _times[book.readingId] = now > previous ? now : previous + 1;
    return _ids.toList();
  }

  void sort(List<Book> visible) {
    final ranks = {
      for (final (i, id) in _ids.indexed) id: i,
    };
    final original = {
      for (final (i, book) in visible.indexed) book: i,
    };
    visible.sort((a, b) {
      final order = (ranks[b.readingId] ?? -1).compareTo(ranks[a.readingId] ?? -1);
      return order != 0 ? order : original[a]!.compareTo(original[b]!);
    });
  }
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

enum _DriveStatus { idle, syncing, done, reconnect, failed }

class _DriveAuthorizationExpired implements Exception {}

class _LibraryPageState extends State<LibraryPage> with _UndoOwner<LibraryPage> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    useAppMessages(_appStrings(context));
    final language = Localizations.localeOf(context).languageCode;
    if (deviceValue('language') != language) saveDeviceValue('language', language);
  }

  final List<Book> books = [];
  var _openingHistory = BookOpeningHistory();
  final Set<String> _readingFolders = {};
  String _readingPath = '';
  bool _editingFolders = false;
  void _refreshFolders(VoidCallback change) => setState(change);
  int _lastBackup = 0, _backedUpCount = 0;
  List<String>? _backupKeys;
  final _digests = AnnotationDigests();
  late final _annotations = AnnotationCounter(_digests);
  List<String> get _annotationKeys => books.expand(_annotations._bookKeys).toList();
  int _newAnnotations = 0;
  int _countNewAnnotations([Book? changed]) =>
      _annotations.count(books, _backupKeys, _backedUpCount, changed);

  int get _audioBytes => books
      .expand((b) => b.audioNotes)
      .fold(
        0,
        (n, a) =>
            n + (a.byteLength > 0 ? a.byteLength : a.data.length * 3 ~/ 4),
      );
  Future<void> _recordBackup(List<String> keys) async {
    final count = keys.length;
    final p = await PreferencesStore.getInstance();
    final stamp = DateTime.now().millisecondsSinceEpoch;
    await p.writeBatch({
      'backupKeys': keys,
      'lastBackup': stamp,
      'backedUpCount': count,
    });
    _lastBackup = stamp;
    _backedUpCount = count;
    _backupKeys = keys;
    _newAnnotations = _countNewAnnotations();
    if (mounted) setState(() {});
  }

  List<FlashcardDeck>? _savedDeckOrder;
  final _study = FlashcardRepository();
  List<FlashcardDeck> get flashcardDecks => _study.decks;
  final List<String> catalogs = [];
  final Set<String> readingDays = {};
  bool loading = true;
  final _cloudSync = SerialTasks();
  final _localWrites = SerialTasks();
  GlobalKey<_NotebooksPageState> _notebookKey = GlobalKey();
  final _notebookWrites = SerialTasks();
  bool updateAvailable = false;
  bool _installHidden = false;
  final _driveSchedule = DriveSchedule();
  _DriveStatus _driveStatus = _DriveStatus.idle;
  final _cloudChanges = ValueNotifier<int>(0);
  String? _cloudDescription;
  Timer? _driveNotice;
  String? _drivePhase;
  int _transferred = 0;

  String get _driveProgress {
    final phase = _drivePhase ?? appMessages.driveConnecting;
    final provider = _oneStatus == _DriveStatus.syncing
        ? appMessages.oneDriveLabel
        : appMessages.googleDriveLabel;
    return _transferred == 0 ? '$provider · $phase' : '$provider · $phase · $_transferred';
  }

  void _phase(String phase) {
    if (!mounted) return;
    _drivePhase = phase;
    _transferred = 0;
    _refreshCloud(_driveProgress);
  }

  void _transferredBlock() {
    if (!mounted) return;
    _transferred++;
    _refreshCloud(_driveProgress);
  }

  Widget _syncAction(bool oneDrive) => ListenableBuilder(
    listenable: _cloudChanges,
    builder: (context, _) {
      final strings = _appStrings(context);
      final status = oneDrive ? _oneStatus : _driveStatus;
      if (status == _DriveStatus.syncing) return Text(_driveProgress);
      if (oneDrive ? _oneQueued : _driveQueued) return Text(strings.driveQueued);
      return Text(oneDrive ? strings.oneDriveSync : strings.syncGoogleDrive);
    },
  );

  void _syncNotice(String message) {
    if (mounted) _messages.showTimedNotice(SnackBar(content: Text(message)));
  }

  bool _driveTimedOut(Object error) =>
      error is TimeoutException || error.toString().toLowerCase().contains('timeout');

  Future<int> _driveCheckpoint() async {
    _phase(appMessages.driveSaving);
    _notebookKey.currentState?.flush();
    await _notebookWrites.checkpoint().timeout(const Duration(seconds: 30));
    return _localWrites.checkpoint().timeout(const Duration(seconds: 30));
  }

  void _refreshCloud([String? description]) {
    if (!mounted) return;
    _cloudDescription = description;
    _cloudChanges.value++;
  }

  bool _driveQueued = false;
  bool _driveFollowUp = false;
  final _oneSchedule = DriveSchedule();
  _DriveStatus _oneStatus = _DriveStatus.idle;
  bool _oneQueued = false;
  bool _oneFollowUp = false;
  Timer? pwaUpdatePollingTimer;
  Timer? dailyMinutesResetTimer;
  bool pwaUpdateCheckInProgress = false;
  int tab = 0;
  List<int> get _tabs => [0, 1, if (widget.preferences.geminiVisible) 4, 3];

  @override
  void didUpdateWidget(covariant LibraryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (tab == 4 && !widget.preferences.geminiVisible) {
      tab = 0;
      _saveWorkspace();
    }
  }

  int? _secondTab;
  bool _reversePanes = false;
  final _paneMessages = List.generate(
    2,
    (_) => GlobalKey<ScaffoldMessengerState>(),
  );
  ScaffoldMessengerState get _messages =>
      _paneMessages[_activePane].currentState ?? ScaffoldMessenger.of(context);
  final _paneKeys = List.generate(2, (_) => GlobalKey<NavigatorState>());
  int _primary = 0;
  int _activePane = 0;
  final _workspaceWrites = SerialTasks();
  String? _openBookId;

  void _updateWorkspace(VoidCallback change) {
    setState(change);
    _saveWorkspace();
  }

  bool? _usesWorkspace;
  bool _canSplit = false;
  bool get _split => _secondTab != null;
  bool get _paneBusy =>
      _paneKeys.any((key) => key.currentState?.canPop() == true);
  int dailyGoal = 20;
  int minutes = 0;
  final Map<String, int> readingMinutesByDay = {};
  List<String> get _unreadableDeckEntries => _study.unreadable;
  final _unreadableBookEntries = <String>[];
  bool _libraryLoadFailed = false;
  bool get _backupBlocked =>
      _libraryLoadFailed || _unreadableBookEntries.isNotEmpty;
  String Function(AppLocalizations)? _warningText;
  String? get _loadWarning => _warningText?.call(_appStrings(context));
  String searchQuery = '';

  int get _todayMinutes =>
      readingMinutesByDay[_readingDateKey(DateTime.now())] ?? 0;

  String _readingDateKey(DateTime date) =>
      date.toIso8601String().substring(0, 10);

  void _refreshStudyProgress() {
    if (!kIsWeb || !bulletinPushAvailable() || _libraryLoadFailed) return;
    final now = DateTime.now();
    final review = nextStudyReview(flashcardDecks, now);
    studyProgress(
      _todayMinutes >= dailyGoal ? _readingDateKey(DateTime.now()) : '',
      review,
    );
  }

  void _scheduleDailyMinutesReset() {
    dailyMinutesResetTimer?.cancel();
    final now = DateTime.now();
    final nextDay = DateTime(now.year, now.month, now.day + 1);
    dailyMinutesResetTimer = Timer(nextDay.difference(now), () {
      if (!mounted) return;
      setState(() {});
      _scheduleDailyMinutesReset();
    });
  }

  Map<String, int> _decodeReadingMinutesByDay(Object? value) {
    if (value is String) {
      if (value.isEmpty) return {};
      value = jsonDecode(value);
    }
    if (value is! Map) return {};
    final result = <String, int>{};
    for (final entry in value.entries) {
      final amount = entry.value;
      if (amount is num && amount >= 0) {
        result[entry.key.toString()] = amount.toInt();
      }
    }
    return result;
  }

  Map<String, Object> _nextRevision(PreferencesStore prefs, {bool reading = false}) => {
    'readcon_local_revision': (prefs.getInt('readcon_local_revision') ?? 0) + 1,
    if (!reading)
      'readcon_content_revision': (prefs.getInt('readcon_local_revision') ?? 0) + 1,
    'readcon_local_modified_at': DateTime.now().toUtc().toIso8601String(),
  };

  Future<void> _saveReadingTimeOnly() {
    return _localWrites
        .run(() async {
          if (_libraryLoadFailed) return;
          final prefs = await PreferencesStore.getInstance();
          if (prefs.getInt('minutes') == minutes &&
              prefs.getString('readingMinutesByDay') == jsonEncode(readingMinutesByDay)) return;
          await prefs.writeBatch({
            'minutes': minutes,
            'readingDays': readingDays.toList(),
            'readingMinutesByDay': jsonEncode(readingMinutesByDay),
            ..._nextRevision(prefs, reading: true),
          });
          _refreshCloud();
        })
        .catchError((Object error) {
          debugPrint('Failed to save reading time: $error');
        });
  }

  Future<void> _recordLocalChange([Map<String, Object?> fields = const {}]) async {
    if (_libraryLoadFailed) {
      // Preserve independent notebook edits even if the library failed to load.
      if (fields.containsKey(_NotebooksPageState.storageKey)) {
        await (await PreferencesStore.getInstance()).writeBatch(fields);
      }
      return;
    }
    final prefs = await PreferencesStore.getInstance();
    await prefs.writeBatch({...fields, ..._nextRevision(prefs)});
    _refreshCloud();
    if (_backupBlocked) return;
    _scheduleGoogleDriveSync(prefs);
    _scheduleOneDriveSync(prefs);
  }

  @override
  void initState() {
    super.initState();
    if (_exportOnly) {
      _load();
      return;
    }
    GestureBinding.instance.pointerRouter.addGlobalRoute(_trackInput);
    _appStatisticsAction.value = _stats;
    _load();
    _scheduleDailyMinutesReset();
    if (kIsWeb) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _announceBulletin(context);
        if (analyticsAvailable() && deviceValue('analyticsConsent').isEmpty) {
          unawaited(_showAnalyticsConsentPreferences(context));
        }
        unawaited(_refreshPwaUpdateAvailability());
      });
      pwaUpdatePollingTimer = Timer.periodic(
        const Duration(seconds: 15),
        (_) => unawaited(_pollPwaUpdateAvailability()),
      );
    }
  }

  @override
  void dispose() {
    if (!_exportOnly) {
      GestureBinding.instance.pointerRouter.removeGlobalRoute(_trackInput);
      _appStatisticsAction.value = null;
    }
    _driveSchedule.cancel();
    _driveNotice?.cancel();
    _cloudChanges.dispose();
    _oneSchedule.cancel();
    pwaUpdatePollingTimer?.cancel();
    dailyMinutesResetTimer?.cancel();
    super.dispose();
  }

  Future<void> _saveDisplayPreference(String key, Object value) =>
      _localWrites.run(() async {
        final fields = syncedDisplayPreferences({key: value});
        if (fields.isEmpty) throw ArgumentError(key);
        if (_libraryLoadFailed) {
          await (await PreferencesStore.getInstance()).writeBatch(fields);
          return;
        }
        await _recordLocalChange(fields);
        if (mounted && key == _deckOrderKey) {
          setState(() => _restoredDeckOrder = value as int);
        }
      });

  Future<void> _updatePreferences(AppPreferences value) =>
      _localWrites.run(() async {
        await widget.onPreferencesChanged(value);
        await _recordLocalChange();
      });

  Future<void> _openAppearanceSettings() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AppearanceSettingsSheet(
        preferences: widget.preferences,
        onChanged: _updatePreferences,
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openThemeSettings() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AppThemeSettingsSheet(
        preferences: widget.preferences,
        onChanged: _updatePreferences,
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    PreferencesStore? drivePrefs;
    final loadedBooks = <Book>[];
    var loadedFlashcardDecks = <FlashcardDeck>[];
    final loadedCatalogs = <String>[];
    final loadedFolders = <String>[];
    final loadedReadingDays = <String>{};
    final loadedMinutesByDay = <String, int>{};
    final unreadableBooks = <String>[];
    final unreadableDecks = _unreadableDeckEntries..clear();
    var loadedMinutes = 0;
    var loadedGoal = 20;
    var loadFailed = false;
    var hasUnreadableRecords = false;
    try {
      final prefs = await PreferencesStore.getInstance();
      drivePrefs = prefs;
      try {
        final savedOrder = prefs.getString(_bookOrderKey);
        _bookOrder = _parseBookOrder(savedOrder) ?? _BookOrder.imported;
      } on TypeError {
        _bookOrder = _BookOrder.imported;
      }
      final ids = prefs.getStringList(BookOpeningHistory.key) ?? <String>[];
      try {
        _openingHistory.restore(ids, jsonDecode(prefs.getString(BookOpeningHistory.timesKey) ?? '{}'));
      } on FormatException {
        _openingHistory.restore(ids);
      } on TypeError {
        _openingHistory.restore(ids);
      }
      _lastBackup = prefs.getInt('lastBackup') ?? 0;
      _backupKeys = prefs.getStringList('backupKeys');
      _backedUpCount = prefs.getInt('backedUpCount') ?? 0;
      _installHidden = prefs.getBool('install.reminder.hidden') ?? false;
      final savedBooks = prefs.getStringList('books') ?? [];
      final slice = Stopwatch()..start();
      final migrated = savedBooks.toList();
      final layers = <String, Object?>{};
      final commits = <void Function()>[];
      for (final (i, item) in savedBooks.indexed) {
        if (slice.elapsedMilliseconds >= 12) {
          await Future<void>.delayed(Duration.zero);
          if (!mounted) return;
          slice.reset();
        }
        try {
          final decoded = jsonDecode(item);
          if (decoded is! Map) {
            throw FormatException(appMessages.invalidBook);
          }
          final book = Book.fromJson(Map<String, dynamic>.from(decoded));
          final pages = BookPages.of(book);
          pages.attach(
            book, item, decoded['readconPages'] as Map<String,dynamic>?,
            readHashes: prefs.getStringList,
          );
          final position = prefs.getString('readcon_position:${book.storageId}');
          if (position != null && !book.restorePosition(position)) {
            debugPrint('Ignoring an invalid reading position.');
          }
          if (pages.needsHashRepair) await pages.load(book, prefs.readLayer);
          if (pages.needsHashRepair || (decoded['readconPages'] == null &&
              BookPages.fields.any((field) => decoded[field] is List && decoded[field].isNotEmpty == true))) {
            final changes = <String, Object?>{};
            final snapshot = BookPages.of(book).prepare(book, changes, _digests, dirty: true);
            migrated[i] = snapshot.row;
            layers.addAll(changes);
            commits.add(snapshot.commit);
          }
          loadedBooks.add(book);
        } catch (_) {
          unreadableBooks.add(item);
        }
      }
      if (!_exportOnly && commits.isNotEmpty) {
        try {
          await prefs.writeBatch({'books': migrated, ...layers, 'readcon_book_pages_version': 1});
          for (final commit in commits) {
            commit();
          }
        } catch (error) {
          debugPrint(error.toString());
        }
      }
      loadedFlashcardDecks = _study.load(prefs, unreadableDecks);
      hasUnreadableRecords =
          unreadableBooks.isNotEmpty || unreadableDecks.isNotEmpty;
      loadedFolders.addAll(prefs.getStringList('readingFolders') ?? []);
      loadedCatalogs.addAll(prefs.getStringList('catalogs') ?? []);
      loadedReadingDays.addAll(prefs.getStringList('readingDays') ?? []);
      loadedMinutes = prefs.getInt('minutes') ?? 0;
      final storedGoal = prefs.getInt('goal') ?? 20;
      loadedGoal = storedGoal > 0 ? storedGoal : 20;
      final dailyMinutes = prefs.getString('readingMinutesByDay');
      if (dailyMinutes != null && dailyMinutes.isNotEmpty) {
        try {
          loadedMinutesByDay.addAll(_decodeReadingMinutesByDay(dailyMinutes));
        } catch (error) {
          loadFailed = true;
          hasUnreadableRecords = true;
          debugPrint(
            'Could not load daily reading totals; writes are disabled: $error',
          );
        }
      }
    } catch (error) {
      loadFailed = true;
      debugPrint(
        'Failed to load library preferences; writes are disabled: $error',
      );
    }
    if (!mounted) return;
    setState(() {
      books.addAll(loadedBooks);
      _newAnnotations = _countNewAnnotations();
      _readingFolders.addAll(ReadingFolders.restore(loadedFolders, books));
      _unreadableBookEntries.addAll(unreadableBooks);
      flashcardDecks.addAll(withInbox(loadedFlashcardDecks));
      if (_study.indexed && listEquals(loadedFlashcardDecks, flashcardDecks)) {
        _savedDeckOrder = flashcardDecks.toList();
      }
      catalogs.addAll(loadedCatalogs);
      readingDays.addAll(loadedReadingDays);
      readingMinutesByDay.addAll(loadedMinutesByDay);
      _libraryLoadFailed = loadFailed;
      _warningText = loadFailed
          ? (s) => s.libraryLoadBlocked
          : unreadableBooks.isNotEmpty
          ? (s) => s.unreadableBooksWarning
          : hasUnreadableRecords
          ? (s) => s.unreadableRecordsWarning
          : null;
      minutes = loadedMinutes;
      dailyGoal = loadedGoal;
      loading = false;
      _cloudPrefs = drivePrefs;
      if (_canSplit && _loadWarning == null && drivePrefs != null) {
        _restoreWorkspace(drivePrefs);
      }
    });
    if (_exportOnly) return;
    if (!_backupBlocked && drivePrefs != null) {
      final returning = returningDrive();
      if (returning == 'google') {
        unawaited(_syncGoogleDrive());
      } else {
        _scheduleGoogleDriveSync(drivePrefs, startup: true);
      }
      if (returning == 'microsoft') {
        unawaited(_syncOneDrive());
      } else {
        _scheduleOneDriveSync(drivePrefs, startup: true);
      }
    }
    if (!loadFailed && kIsWeb) consumeFiles(_receiveDeck);
    _refreshStudyProgress();
    if (loadFailed || hasUnreadableRecords) {
      _messages.showTimedNotice(SnackBar(content: Text(_loadWarning!)));
    }
  }

  Future<void> _saveBook(Book book, {bool positionOnly = false}) => _localWrites.run(() async {
    final index = books.indexOf(book);
    if (_libraryLoadFailed || index < 0) {
      throw StateError(appMessages.bookWriteUnavailable);
    }
    final prefs = await PreferencesStore.getInstance();
    // Damaged rows may be interleaved with valid books until compaction.
    if (_unreadableBookEntries.isNotEmpty ||
        prefs.getStringList('books')?.length != books.length) {
      await _saveNow(scheduleSync: true, dirty: book);
      return;
    }
    if (positionOnly) {
      final key = 'readcon_position:${book.storageId}';
      final position = book.encodedPosition;
      if ((prefs.getString(key) ?? BookPages.of(book).savedPosition) == position) return;
      await prefs.writeBatch({
        key: position,
        ..._nextRevision(prefs, reading: true),
      });
    } else {
      for (final note in book.audioNotes.toList()) {
        await note.store();
      }
      final layers = <String,Object?>{};
      final snapshot = BookPages.of(book).prepare(book, layers, _digests, dirty: true);
      await prefs.writeBook(index, snapshot.row, {
        ...layers,
        if (prefs.getString('readcon_position:${book.storageId}') != null)
          'readcon_position:${book.storageId}': null,
        ..._nextRevision(prefs),
      });
      snapshot.commit();
      _newAnnotations = _countNewAnnotations(book);
    }
    _refreshCloud();
    if (!_backupBlocked) {
      _scheduleGoogleDriveSync(prefs, positionOnly: positionOnly);
      _scheduleOneDriveSync(prefs, positionOnly: positionOnly);
    }
  });

  Future<void> _saveDecks([FlashcardDeck? changed, int? cardIndex]) {
    // Notify a mounted FlashcardsPage about edits made from the reader or
    // another pane without invalidating all counters on unrelated rebuilds.
    for (final deck in changed == null ? flashcardDecks : [changed]) {
      deck.invalidateStats();
    }
    return _localWrites.run(() async {
      if (_libraryLoadFailed) throw StateError(appMessages.unavailableLibrary);
      final prefs = await PreferencesStore.getInstance();
      final index = changed == null ? -1 : flashcardDecks.indexOf(changed);

      // The inbox can be inserted on load, changing the original row order.
      final partial = index >= 0 && _unreadableDeckEntries.isEmpty &&
          _savedDeckOrder != null &&
          listEquals(_savedDeckOrder, flashcardDecks);
      final order = flashcardDecks.toList();
      if (partial && (!kIsWeb || cardIndex == null)) {
        await prefs.writeDeck(index, encodeLocalDeck(order[index]), order[index].header(), {
          'schemaVersion': StudySchema.version,
          ..._nextRevision(prefs),
        });
      } else {
        await prefs.writeBatch({
          if (kIsWeb && partial && cardIndex != null) ...{
            'readcon_card:$index:$cardIndex': jsonEncode({
              'deck': order[index].id,
              'card': order[index].cards[cardIndex].toJson()..remove('media'),
            }),
            'readcon_header:$index': order[index].header(),
          } else ...{
            if (kIsWeb) 'readcon_headers': order.map((d) => d.header()).toList(),
            'flashcard_decks': [
              for (var i = 0; i < order.length; i++)
                encodeLocalDeck(order[i]),
              ..._unreadableDeckEntries,
            ],
          },
          'schemaVersion': StudySchema.version,
          ..._nextRevision(prefs),
        });
      }
      _savedDeckOrder = order;
      _refreshCloud();
      _refreshStudyProgress();
      if (!_backupBlocked) {
        _scheduleGoogleDriveSync(prefs);
        _scheduleOneDriveSync(prefs);
      }
    });
  }

  Future<void> _save() => _localWrites.run(() => _saveNow(scheduleSync: true));

  Future<void> _saveNow({required bool scheduleSync, Book? imported, Book? dirty, Book? removed}) async {
    if (_libraryLoadFailed) {
      debugPrint('Library save skipped because loading was incomplete.');
      if (mounted) {
        _messages.showTimedNotice(
          SnackBar(
            content: Text(
              _appStrings(context).librarySaveBlocked,
            ),
          ),
        );
      }
      throw StateError(appMessages.libraryWriteUnavailable);
    }
    final p = await PreferencesStore.getInstance();
    final order = [...books, ?imported];
    final layers = <String,Object?>{
      if (removed != null) for (final key in BookPages.of(removed).keys(removed)) key: null,
    };
    for (final book in order) {
      if (book != dirty && BookPages.of(book).row != null) continue;
      for (final note in book.audioNotes.toList()) {
        await note.store();
      }
    }
    final snapshots = [
      for (final b in order) BookPages.of(b).prepare(b, layers, _digests, dirty: b == dirty),
    ];
    await p.writeBatch({
      ...layers,
      for (final b in [...order, ?removed])
        if (p.getString('readcon_position:${b.storageId}') != null)
          'readcon_position:${b.storageId}': null,
      'books': [
        for (final snapshot in snapshots) snapshot.row,
        ..._unreadableBookEntries,
      ],
      'schemaVersion': StudySchema.version,
      'readcon_document_storage_version': 2,
      'readingFolders': _readingFolders.toList(),
      'catalogs': catalogs.toList(),
      'readingDays': readingDays.toList(),
      'readingMinutesByDay': jsonEncode(readingMinutesByDay),
      'minutes': minutes,
      'goal': dailyGoal > 0 ? dailyGoal : 20,
      ..._nextRevision(p),
    });
    for (final snapshot in snapshots) { snapshot.commit(); }
    _newAnnotations = _countNewAnnotations();
    if (imported != null) return;
    _refreshCloud();
    if (scheduleSync && !_backupBlocked) {
      _scheduleGoogleDriveSync(p);
      _scheduleOneDriveSync(p);
    }
  }

  Future<void> _receiveDeck(String name, Uint8List bytes) async {
    if (!mounted || _libraryLoadFailed) return;
    try {
      final rejected = <int>[];
      final imported = await openedDecks(name, bytes, rejected: rejected);
      if (!mounted || !await _confirmRows(context, rejected)) return;
      if (!mounted) return;
      final result = await saveImportedDecks(imported, flashcardDecks, _saveDecks);
      if (!mounted) return;
      if (!_split && !_paneBusy) _selectTab(1);
      final count = result.count;
      _messages.showTimedNotice(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.importedFlashcards(count),
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        _messages.showTimedNotice(
          SnackBar(content: Text(_appStrings(context).uiErrorImporting(name, errorText(error)))),
        );
      }
    }
  }

  Future<void> _addFlashcard(String deckId, BookFlashcard card) async {
    await _study.add(deckId, card, _saveDecks, persistDeck: _saveDecks);
    if (mounted) setState(() {});
  }

  Future<void> _import() async {
    final destination = _readingPath;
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
    for (final file in files) {
      final ext = (file.extension ?? '').toLowerCase();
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
      ].contains(ext)) {
        continue;
      }

      try {
        final supportsLargeFiles = ['pdf', 'epub', 'cbz'].contains(ext);
        const maximumOtherFormatBytes = 8 * 1024 * 1024;
        if (!supportsLargeFiles &&
            (await file.length() ?? 0) > maximumOtherFormatBytes) {
          if (mounted) {
            _messages.showTimedNotice(
              SnackBar(
                content: Text(
                  AppLocalizations.of(context)!.fileSizeLimit(file.name),
                ),
              ),
            );
          }
          continue;
        }

        final storageId = DocumentStorage.createId();
        var outputExt = ext;
        var outputName = file.name;

        if (supportsLargeFiles) {
          await DocumentStorage.writeStream(storageId, file.readAsByteStream());
        } else {
          final bytes = await file.readAsBytes();
          if (bytes.length > maximumOtherFormatBytes) {
            if (mounted) {
              _messages.showTimedNotice(
                SnackBar(
                  content: Text(
                    AppLocalizations.of(context)!.fileSizeLimit(file.name),
                  ),
                ),
              );
            }
            continue;
          }
          final converted = await _convertBook(file.name, ext, bytes);
          outputExt = converted.$1;
          if (outputExt != ext) outputName = file.name.replaceFirst(RegExp(r'\.[^.]+$'), '.epub');
          await DocumentStorage.writeBytes(storageId, converted.$2);
        }

        await _commitImport(Book(
          name: outputName,
          ext: outputExt,
          storageId: storageId,
          folderPath: _readingFolders.contains(destination) ? destination : '',
        ));
      } catch (error) {
        if (mounted) {
          _messages.showTimedNotice(
            SnackBar(
              content: Text(_appStrings(context).uiCouldNotImport(file.name, errorText(error))),
            ),
          );
        }
      }
    }
  }

  static const _convertedFormats = {'mobi', 'azw', 'azw3', 'fb2', 'docx', 'odt', 'rtf'};

  Future<(String, Uint8List)> _convertBook(String name, String ext, Uint8List bytes) async {
    if (!_convertedFormats.contains(ext)) return (ext, bytes);
    final parsed = await unseal.Unseal.read(bytes);
    final extracted = parsed.files.html.map((entry) => entry.plainText)
        .where((value) => value.trim().isNotEmpty).join('\n\n');
    if (extracted.isEmpty) throw FormatException(appMessages.emptyExtract);
    return ('epub', _makeEpub(name.replaceFirst(RegExp(r'\.[^.]+$'), ''), extracted));
  }

  Future<void> _commitImport(Book book) async {
    try {
      await _localWrites.run(() async {
        if (!mounted) throw StateError(appMessages.closedLibrary);
        await _saveNow(scheduleSync: false, imported: book);
        books.add(book);
      });
    } catch (_) {
      await DocumentStorage.delete(book.storageId);
      rethrow;
    }
    if (!mounted) return;
    setState(() {});
    _refreshCloud();
    _refreshStudyProgress();
    final prefs = await PreferencesStore.getInstance();
    if (mounted && !_backupBlocked) {
      _scheduleGoogleDriveSync(prefs);
      _scheduleOneDriveSync(prefs);
    }
  }

  Uint8List _makeEpub(String title, String text) {
    final language = appMessages.localeName.replaceAll('_', '-');
    final safeTitle = const HtmlEscape().convert(title);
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
      '<?xml version="1.0" encoding="UTF-8"?><package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="bookid"><metadata xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:identifier id="bookid">readcon-${DateTime.now().millisecondsSinceEpoch}</dc:identifier><dc:title>$safeTitle</dc:title><dc:language>$language</dc:language></metadata><manifest><item id="chapter" href="chapter.xhtml" media-type="application/xhtml+xml"/></manifest><spine><itemref idref="chapter"/></spine></package>',
    );
    add(
      'OEBPS/chapter.xhtml',
      '<?xml version="1.0" encoding="UTF-8"?><html xmlns="http://www.w3.org/1999/xhtml" xml:lang="$language"><head><title>$safeTitle</title><meta charset="utf-8"/></head><body><h1>$safeTitle</h1>$escaped</body></html>',
    );
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  Future<void> _loadAllLayers() async {
    final prefs = await PreferencesStore.getInstance();
    for (final b in books.toList()) {
      if (BookPages.of(b).pending) await BookPages.of(b).load(b, prefs.readLayer);
    }
  }

  final _openingBooks = <Book>{};

  Future<void> _recordOpening(Book book) async {
    _openingHistory.record(book, books);
    final fields = _openingHistory.fields;
    try {
      await _localWrites.run(() async {
        final prefs = await PreferencesStore.getInstance();
        await prefs.writeBatch({
          ...fields,
          if (!_libraryLoadFailed) ..._nextRevision(prefs, reading: true),
        });
        if (!mounted || _libraryLoadFailed) return;
        _refreshCloud();
        if (!_backupBlocked) {
          _scheduleGoogleDriveSync(prefs, positionOnly: true);
          _scheduleOneDriveSync(prefs, positionOnly: true);
        }
      });
    } catch (error) {
      debugPrint('Could not save opening history: $error');
    }
  }

  Future<void> _open(Book b) async {
    if (BookPages.of(b).pending) {
      if (!_openingBooks.add(b)) return;
      try {
        await BookPages.of(b).load(b, (await PreferencesStore.getInstance()).readLayer);
      } catch (error) {
        if (mounted) _messages.showTimedNotice(SnackBar(content: Text(errorText(error))));
        return;
      } finally {
        _openingBooks.remove(b);
      }
      if (!mounted || !books.contains(b)) return;
    }
    var readingSessionChanged = false;
    final useSecondary = _secondTab == 0 || (tab != 0 && _secondTab == 3);
    final index = useSecondary ? 1 - _primary : _primary;
    final navigator = _paneKeys[index].currentState ?? Navigator.of(context);
    if (_split && navigator.canPop()) {
      _returnFirst();
      return;
    }
    _activePane = index;
    final rememberBook =
        _usesWorkspace == true && (tab == 0 || _secondTab == 0);
    if (rememberBook) {
      _openBookId = b.storageId;
      _saveWorkspace();
    }
    final route = MaterialPageRoute<void>(
      builder: (_) => ReaderPage(
        book: b,
        cloudActions: _cloudActions,
        savePreference: _saveDisplayPreference,
        onTheme: _openThemeSettings,
        onSave: () => _saveBook(b),
        onPosition: () => _saveBook(b, positionOnly: true),
        preferences: widget.preferences,
        onPreferencesChanged: _updatePreferences,
        flashcardDecks: flashcardDecks,
        onAddFlashcard: _addFlashcard,
        onMinute: () {
          readingSessionChanged = true;
          final day = _readingDateKey(DateTime.now());
          setState(() {
            minutes++;
            readingMinutesByDay.update(
              day,
              (value) => value + 1,
              ifAbsent: () => 1,
            );
            readingDays.add(day);
          });
          if (_todayMinutes == dailyGoal) _refreshStudyProgress();
          unawaited(_saveReadingTimeOnly());
        },
      ),
    );
    unawaited(_recordOpening(b));
    navigator.push(route).then((_) async {
      if (!mounted) return;
      if (rememberBook) {
        _openBookId = null;
        _saveWorkspace();
      }
      setState(() {});
      await route.completed;
      if (!mounted) return;
      if (readingSessionChanged) await _saveReadingTimeOnly();
      await _syncOnExit();
    });
  }

  final bool _exportOnly = browserBackupOnly;
  bool _exporting = false;

  Widget _browserBackup(BuildContext context) {
    final strings = _appStrings(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(strings.localBackupSection, style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 16),
                  Text(strings.gateTransfer),
                  const SizedBox(height: 20),
                  if (loading || _exporting)
                    const CircularProgressIndicator()
                  else if (_backupBlocked)
                    Text(strings.libraryExportBlocked)
                  else ...[
                    if (_loadWarning != null) Text(_loadWarning!),
                    FilledButton(
                      onPressed: () async {
                        setState(() => _exporting = true);
                        try {
                          await _backup();
                        } finally {
                          if (mounted) setState(() => _exporting = false);
                        }
                      },
                      child: Text(strings.exportCopy),
                    ),
                  ],
                  TextButton(
                    onPressed: _exporting ? null : returnToInstallation,
                    child: Text(strings.gateReturn),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_exportOnly) return _browserBackup(context);
    final size = MediaQuery.sizeOf(context);
    final platform = Theme.of(context).platform;
    final desktop =
        platform == TargetPlatform.windows ||
        platform == TargetPlatform.macOS ||
        platform == TargetPlatform.linux;
    _usesWorkspace ??=
        desktop ||
        (size.shortestSide >= 600 &&
            (platform == TargetPlatform.android ||
                platform == TargetPlatform.iOS ||
                hasTouchScreen));
    _canSplit =
        _usesWorkspace! &&
        (size.shortestSide >= 600 ||
            (desktop && size.width >= 664 && size.height >= 420));
    if (!_usesWorkspace!) return _home(context, tab);
    return _workspace(context);
  }

  Widget _cloudIcon() {
    final statuses = [_driveStatus, _oneStatus];
    if (statuses.contains(_DriveStatus.syncing)) {
      return const SizedBox.square(
        dimension: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }
    if (statuses.any(
      (s) => s == _DriveStatus.failed || s == _DriveStatus.reconnect,
    )) {
      return const Icon(Icons.cloud_off_outlined);
    }
    return Icon(
      _cloudCurrent ? Icons.cloud_done_outlined : Icons.cloud_outlined,
    );
  }

  bool get _cloudCurrent {
    final prefs = _cloudPrefs;
    if (prefs == null ||
        _backupBlocked ||
        _notebookKey.currentState?.saving == true ||
        _notebookKey.currentState?.failed == true)
      return false;
    final linked = [
      'readcon_google_drive',
      'readcon_onedrive_app',
    ].where((p) => prefs.getBool('${p}_linked') == true);
    final revision = prefs.getInt('readcon_local_revision') ?? 0;
    return linked.isNotEmpty &&
        linked.every((p) => prefs.getInt('${p}_synced_revision') == revision);
  }

  PreferencesStore? _cloudPrefs;

  Widget _cloudMenu(BuildContext context) => PopupMenuButton<String>(
    icon: ListenableBuilder(
      listenable: _cloudChanges,
      builder: (_, _) => Semantics(
        liveRegion: true,
        label: _cloudDescription,
        child: _cloudIcon(),
      ),
    ),
    tooltip: _appStrings(context).backupSyncUpdates,
    onSelected: (v) {
      if (v == 'install') {
        _showInstall();
      } else if (v == 'backup') {
        _backup();
      } else if (v == 'restore') {
        _restore();
      } else if (v == 'drive-interval') {
        _chooseDriveInterval();
      } else if (v == 'drive-sync') {
        _syncGoogleDrive();
      } else if (v == 'onedrive-interval') {
        _chooseDriveInterval(oneDrive: true);
      } else if (v == 'onedrive-sync') {
        _syncOneDrive();
      } else if (v == 'feedback') {
        _sendFeedback();
      }
    },
    itemBuilder: (_) {
      final strings = _appStrings(context);
      final pendingBackup = _newAnnotations >= 20;
      final lastBackup = DateTime.fromMillisecondsSinceEpoch(_lastBackup);
      final backupDate = MaterialLocalizations.of(context)
          .formatMediumDate(lastBackup);
      final backupTime = TimeOfDay.fromDateTime(lastBackup).format(context);
      final audio = _audioBytes > 0
          ? strings.audioStorageSize(_decimal(context, 2).format(_audioBytes / 1048576))
          : null;
      final backupDetails = [
        if (pendingBackup) strings.uiBackUpYourNewAnnotations,
        ?audio,
      ];
      return [
        PopupMenuItem(
          enabled: false,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                pendingBackup ? Icons.warning_amber : Icons.backup_outlined,
                size: 20,
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _lastBackup == 0
                          ? strings.uiNoBackupRecorded
                          : '${strings.uiLastBackup} · $backupDate · $backupTime',
                    ),
                    if (backupDetails.isNotEmpty)
                      Text(
                        backupDetails.join(' · '),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          enabled: false,
          child: Text(
            strings.localBackupSection,
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
        PopupMenuItem(
          value: 'backup',
          child: Text(strings.exportCopy),
        ),
        PopupMenuItem(
          value: 'restore',
          child: Text(strings.restoreCopy),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          enabled: false,
          height: 32,
          child: Semantics(header: true, child: Text(strings.googleDriveLabel, style: Theme.of(context).textTheme.labelLarge)),
        ),
        PopupMenuItem(
          value: 'drive-sync',
          child: _syncAction(false),
        ),
        PopupMenuItem(
          value: 'drive-interval',
          child: Text(strings.driveInterval),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          enabled: false,
          height: 32,
          child: Semantics(header: true, child: Text(strings.oneDriveLabel, style: Theme.of(context).textTheme.labelLarge)),
        ),
        PopupMenuItem(
          value: 'onedrive-sync',
          child: _syncAction(true),
        ),
        PopupMenuItem(
          value: 'onedrive-interval',
          child: Text(strings.oneDriveInterval),
        ),
        if (MediaQuery.sizeOf(context).width >= 600) ...[
          const PopupMenuDivider(),
          if (_canInstall)
            PopupMenuItem(
              value: 'install',
              child: Text(strings.pwaInstall),
            ),
          PopupMenuItem(
            value: 'feedback',
            child: Text(strings.sendFeedback),
          ),
        ],
      ];
    },
  );

  List<Widget> _cloudActions(BuildContext context) => [
    IconButton(
      tooltip: _appStrings(context).checkForUpdates,
      onPressed: _checkForUpdates,
      icon: Badge(
        isLabelVisible: updateAvailable,
        child: const Icon(Icons.system_update_alt),
      ),
    ),
    _cloudMenu(context),
  ];

  Future<void> _syncOnExit() async {
    await _notebookWrites.checkpoint();
    await _localWrites.checkpoint();
    if (!mounted || _backupBlocked || _notebookKey.currentState?.failed == true)
      return;
    final prefs = await PreferencesStore.getInstance();
    if (!mounted) return;
    if (_contacts.isNotEmpty || _reviewing) {
      _scheduleGoogleDriveSync(prefs);
      _scheduleOneDriveSync(prefs);
      return;
    }
    if (prefs.getBool('readcon_google_drive_linked') == true &&
        prefs.getInt(DriveSchedule.key) != 0 &&
        _driveStatus != _DriveStatus.reconnect) {
      await _syncGoogleDrive(interactiveAuth: false);
    }
    if (mounted &&
        prefs.getBool('readcon_onedrive_app_linked') == true &&
        prefs.getInt(DriveSchedule.oneDriveKey) != 0 &&
        _oneStatus != _DriveStatus.reconnect) {
      await _syncOneDrive(interactiveAuth: false);
    }
  }

  void _openStudyStatistics(BuildContext context, [VoidCallback? action]) {
    if (action != null) {
      action();
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StudyDashboard(studyScope(flashcardDecks, null)),
      ),
    );
  }

  Future<void> _openNotebookStatistics() async {
    _notebookKey.currentState?.flush();
    await _notebookWrites.checkpoint();
    await _localWrites.checkpoint();
    if (!mounted) return;
    NotebookStats stats;
    try {
      final prefs = await PreferencesStore.getInstance();
      stats = await loadNotebookStats(prefs);
    } catch (e) {
      debugPrint('Cadernos: $e');
      stats = const NotebookStats();
    }
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => NotebookStatsPage(stats)),
    );
  }

  Widget _moreMenu(
    BuildContext context,
    int tab, [
    VoidCallback? statistics,
    HomeTabMenu? tabMenu,
  ]) => PopupMenuButton<Object>(
    tooltip: MaterialLocalizations.of(context).moreButtonTooltip,
    onOpened: tabMenu?.onOpened,
    onCanceled: tabMenu?.onClosed,
    onSelected: (value) {
      if (value is! String) {
        tabMenu?.onSelected(value);
        return;
      }
      tabMenu?.onClosed?.call();
      switch (value) {
        case 'discover':
          _openDiscover();
        case 'search':
          _searchAnnotations();
        case 'notifications':
          unawaited(_enableNotifications(context));
        case 'stats':
          if (tab == 1) {
            _openStudyStatistics(context, statistics);
          } else if (tab == 3) {
            _openNotebookStatistics();
          } else {
            _stats();
          }
        case 'theme':
          _openThemeSettings();
        case 'device':
          showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            showDragHandle: true,
            builder: (_) => const _DeviceSettings(),
          );
        case 'appearance':
          _openAppearanceSettings();
        case 'goal':
          _goal();
        case 'install':
          _showInstall();
        case 'feedback':
          _sendFeedback();
        case 'split':
          _choosePane();
      }
    },
    itemBuilder: (menuContext) => [
      if (MediaQuery.sizeOf(context).width < 600)
        PopupMenuItem(
          value: 'theme',
          child: Text(_appStrings(menuContext).appTheme),
        ),
      if (tabMenu != null) ...[...tabMenu.items, const PopupMenuDivider()],
      if (tab == 0)
        PopupMenuItem(
          value: 'discover',
          child: Text(_appStrings(menuContext).discover),
        ),
      if (tab != 1 && tab != 3)
        PopupMenuItem(
          value: 'search',
          child: Text(_appStrings(menuContext).searchAnnotations),
        ),
      // Read synchronously each time the menu opens. Unknown stays hidden.
      if ((tab == 0 || tab == 1 || tab == 3) &&
          const {'default', 'denied'}.contains(notificationStatus()))
        PopupMenuItem(
          value: 'notifications',
          child: Text(_appStrings(menuContext).enableNotifications),
        ),
      if (tab != 1 && tab != 3 && (tab != 0 || MediaQuery.sizeOf(context).width < 600))
        PopupMenuItem(
          value: 'stats',
          child: Text(_appStrings(menuContext).readingStatisticsTitle),
        ),
      if (tab == 0)
        PopupMenuItem(
          value: 'appearance',
          child: Text(_appStrings(menuContext).appearanceSettings),
        ),
      if (tab == 0 && kIsWeb)
        PopupMenuItem(
          value: 'device',
          child: Text(_appStrings(menuContext).syncLocalVersion),
        ),
      if (tab != 1 && tab != 3)
        PopupMenuItem(
          value: 'goal',
          child: Text(_appStrings(menuContext).dailyGoal),
        ),
      if (_canInstall)
        PopupMenuItem(
          value: 'install',
          child: Text(_appStrings(menuContext).pwaInstall),
        ),
      PopupMenuItem(
        value: 'feedback',
        child: Text(_appStrings(menuContext).sendFeedback),
      ),
    ],
  );

  AppBar _homeBar(
    BuildContext context,
    int tab,
    HomeTabMenu? tabMenu, {
    VoidCallback? statistics,
  }) {
    final width = MediaQuery.sizeOf(context).width;
    final actionWidth = _barActionWidth(width);
    return AppBar(
      centerTitle: false,
      automaticallyImplyLeading: false,
      titleSpacing: 6,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (width >= 310)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/readcon_logo.webp',
                width: width < 360 ? 28 : width < 600 ? 32 : 38,
                height: width < 360 ? 28 : width < 600 ? 32 : 38,
                fit: BoxFit.cover,
              ),
            ),
          if (width >= 310) const SizedBox(width: 6),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'ReadCon',
                style: TextStyle(
                  fontSize: width < 600 ? 20 : 25,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1,
                ),
              ),
            ),
          ),
          SizedBox(width: actionWidth, child: _aboutButton(context)),
        ],
      ),
      actions: width < 600
          ? [
              for (final action in _cloudActions(context))
                SizedBox(width: actionWidth, child: action),
              if (_supportConfigured(context))
                SizedBox(width: actionWidth, child: _supportButton(context)),
              _bulletinButton(context),
              _moreMenu(context, tab, statistics, tabMenu),
            ]
          : [
              ..._cloudActions(context),
              if (_supportConfigured(context))
                SizedBox(width: actionWidth, child: _supportButton(context)),
              _bulletinButton(context),
              if (tab == 1)
                IconButton(
                  tooltip: _appStrings(context).statistics,
                  icon: const Icon(Icons.insights_outlined, size: 20),
                  onPressed: () => _openStudyStatistics(context, statistics),
                )
              else if (tab == 3)
                IconButton(
                  tooltip: _appStrings(context).notebookStatisticsTitle,
                  icon: const Icon(Icons.analytics_outlined, size: 20),
                  onPressed: _openNotebookStatistics,
                )
              else
                const AppStatisticsButton(),
              const AppThemeButton(),
              if (_canSplit &&
                  !desktopBars(context) &&
                  !_split &&
                  !loading &&
                  tab != 4)
                IconButton(
                  tooltip: _appStrings(context).uiSplitScreen,
                  icon: const Icon(Icons.vertical_split_outlined),
                  onPressed: _choosePane,
                ),
              _moreMenu(context, tab, statistics, tabMenu),
            ],
    );
  }

  Widget _home(BuildContext context, int tab) {
    if (!loading && tab == 1) {
      return FlashcardsPage(
        decks: flashcardDecks,
        onSave: _saveDecks,
        onDeckSave: _saveDecks,
        onReview: _saveDecks,
        warnings: _cloudActions(context),
        savePreference: _saveDisplayPreference,
        restoredOrder: _restoredDeckOrder,
        frame: (body, menu, statistics) =>
            _homeFrame(context, tab, body, menu, statistics: statistics),
      );
    }
    if (!loading && tab == 3) {
      return NotebooksPage(
        key: _notebookKey,
        frame: (body, menu) => _homeFrame(context, tab, body, menu),
        onExitPage: _syncOnExit,
        writes: _notebookWrites,
        preferences: widget.preferences,
        books: books,
        decks: flashcardDecks,
        onBook: _open,
        onCard: _addFlashcard,
        persist: (value) => _localWrites.run(() => _recordLocalChange(value)),
      );
    }
    return _homeFrame(context, tab, _selectedTab(context, tab), null);
  }

  Widget _homeFrame(
    BuildContext context,
    int tab,
    Widget body,
    HomeTabMenu? menu, {
    VoidCallback? statistics,
  }) => Builder(
    builder: (frameContext) => Scaffold(
      appBar: _homeBar(frameContext, tab, menu, statistics: statistics),
      body: Column(
        children: [
          if (_syncWarnings() case final warnings when warnings.isNotEmpty)
            Wrap(children: warnings),
          if (_loadingRequests > 0) const LinearProgressIndicator(),
          Expanded(
            child: Row(
              children: [
                if (!_split && desktopBars(frameContext)) ...[
                  _sidebar(statistics, frameContext),
                  const VerticalDivider(width: 1),
                ],
                Expanded(
                  key: ValueKey(tab),
                  child: ListTileTheme.merge(
                    titleTextStyle: Theme.of(frameContext).textTheme.titleMedium
                        ?.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
                    subtitleTextStyle: Theme.of(frameContext).textTheme.bodyMedium,
                    child: body,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _split || desktopBars(frameContext)
          ? null
          : NavigationBar(
              height: 64,
              labelBehavior: MediaQuery.sizeOf(frameContext).width < 380
                  ? NavigationDestinationLabelBehavior.onlyShowSelected
                  : NavigationDestinationLabelBehavior.alwaysShow,
              selectedIndex: _tabs.indexOf(tab),
              onDestinationSelected: (index) =>
                  _selectTab(_tabs[index], frameContext),
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.menu_book_outlined),
                  selectedIcon: const Icon(Icons.menu_book),
                  label: _appStrings(frameContext).library,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.style_outlined),
                  selectedIcon: const Icon(Icons.style),
                  label: _appStrings(frameContext).flashcardLibraryTitle,
                  tooltip: _appStrings(frameContext).flashcardLibraryTitle,
                ),
                if (widget.preferences.geminiVisible)
                  NavigationDestination(
                    icon: const Icon(Icons.auto_awesome_outlined),
                    selectedIcon: const Icon(Icons.auto_awesome),
                    label: _appStrings(frameContext).geminiLabel,
                  ),
                NavigationDestination(
                  icon: const Icon(Icons.auto_stories_outlined),
                  selectedIcon: const Icon(Icons.auto_stories),
                  label: _appStrings(frameContext).uiNotebooks,
                ),
              ],
            ),
      floatingActionButton: tab == 0
          ? FloatingActionButton.extended(
              onPressed: _import,
              icon: const Icon(Icons.upload_file),
              label: Text(_appStrings(frameContext).import),
            )
          : null,
    ),
  );

  List<Widget> _syncWarnings() => [
    if (_oneStatus == _DriveStatus.reconnect ||
        _oneStatus == _DriveStatus.failed)
      IconButton(
        tooltip: _oneStatus == _DriveStatus.reconnect
            ? _appStrings(context).oneDriveAuthorizationExpired
            : _appStrings(context).oneDriveSyncError,
        icon: Icon(
          _oneStatus == _DriveStatus.reconnect
              ? Icons.cloud_off_outlined
              : Icons.sync_problem,
          color: Theme.of(context).colorScheme.error,
        ),
        onPressed: () => _syncOneDrive(),
      ),
    if (_driveStatus == _DriveStatus.reconnect ||
        _driveStatus == _DriveStatus.failed)
      IconButton(
        tooltip: _driveStatus == _DriveStatus.reconnect
            ? _appStrings(context).driveAuthorizationExpired
            : _appStrings(context).drivePending,
        icon: Icon(
          _driveStatus == _DriveStatus.reconnect
              ? Icons.cloud_off_outlined
              : Icons.sync_problem,
          color: Theme.of(context).colorScheme.error,
        ),
        onPressed: () => _syncGoogleDrive(),
      ),
  ];
  void _selectTab(int index, [BuildContext? context]) {
    if (_notebookKey.currentState?.canLeaveEditor() == false) return;
    final navigator = context == null ? null : Navigator.maybeOf(context);
    if (navigator != null && navigator.canPop()) {
      // Folder and deck pages keep the home frame visible, so close the
      // routes pushed inside this navigator before switching the area.
      navigator.popUntil((route) => route.isFirst);
    }
    _updateWorkspace(() => tab = index);
  }

  Widget _selectedTab(BuildContext context, int tab) => loading
      ? Center(child: CircularProgressIndicator())
      : tab == 4 && widget.preferences.geminiVisible
      ? _gemini(context)
      : _library(context);

  Future<String> _studyMaterials() async {
    await _loadAllLayers();
    final materials = <Map<String, String>>[];
    void add(String name, Iterable<String> parts) {
      final text = parts.where((part) => part.trim().isNotEmpty).join('\n');
      if (text.isNotEmpty) materials.add({'name': name, 'text': text});
    }

    for (final book in books) {
      add(book.name, [
        book.note,
        for (final h in book.highlights) ...[h.quote, h.note],
        for (final m in book.markups)
          if (!m.hidden) m.text,
        for (final note in book.textAnnotations) note.text,
      ]);
    }
    await _notebookWrites.checkpoint();
    final prefs = await PreferencesStore.getInstance();
    try {
      final raw = await _NotebooksPageState.expanded(prefs);
      if (raw != null) {
        final root = _NoteNode.read(raw, onInvalid: () {});
        for (final notebook in root.children) {
          for (final section in notebook.children) {
            for (final page in section.children) {
              add('${notebook.name} › ${section.name} › ${page.name}', [
                page.content,
              ]);
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Cadernos: $e');
    }
    return jsonEncode(materials);
  }

  Widget _gemini(BuildContext context) {
    if (!kIsWeb) return Center(child: Text(_appStrings(context).geminiNotebookPwa));
    final account = widget.preferences.geminiAccount;
    final language = Localizations.localeOf(context).languageCode;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return HtmlElementView.fromTagName(
      key: ValueKey((account, language, dark)),
      tagName: 'iframe',
      onElementCreated: (frame) {
        mountGemini(
          frame,
          jsonEncode({'account': account, 'language': language, 'dark': dark}),
          (id) async {
            if (!mounted ||
                tab != 4 ||
                widget.preferences.geminiAccount != account)
              return false;
            try {
              await _updatePreferences(
                widget.preferences.copyWith(geminiAccount: id),
              );
              return true;
            } catch (_) {
              return false;
            }
          },
          _studyMaterials,
        );
      },
    );
  }

  Widget _sidebar(VoidCallback? statistics, BuildContext frameContext) {
    final strings = _appStrings(context);
    return SizedBox(
      width: 228,
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        children: [
          for (final (i, entry) in [
            (Icons.menu_book_outlined, strings.library),
            (Icons.style_outlined, strings.flashcardLibraryTitle),
            if (widget.preferences.geminiVisible)
              (Icons.auto_awesome_outlined, strings.geminiLabel),
            (
              Icons.auto_stories_outlined,
              _appStrings(context).uiNotebooks,
            ),
          ].indexed)
            ListTile(
              leading: Icon(entry.$1),
              title: Text(entry.$2),
              selected: tab == _tabs[i],
              selectedTileColor: Theme.of(context)
                  .colorScheme
                  .secondaryContainer,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              onTap: () => _selectTab(_tabs[i], frameContext),
            ),
          if (_canSplit && !loading && tab != 4)
            ListTile(
              leading: const Icon(Icons.vertical_split_outlined),
              title: Text(_appStrings(context).uiSplitScreen),
              onTap: _choosePane,
            ),
          const Divider(),
          if (_canInstall)
            ListTile(
              leading: const Icon(Icons.install_mobile_outlined),
              title: Text(strings.pwaInstall),
              onTap: _showInstall,
            ),
        ],
      ),
    );
  }

  Widget _updateAvailableCard() => ConstrainedBox(
    constraints: BoxConstraints(
      maxWidth: MediaQuery.sizeOf(context).width - 32,
    ),
    child: Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.system_update_alt),
            const SizedBox(width: 8),
            Flexible(child: Text(_appStrings(context).updateReady)),
            TextButton(
              onPressed: _activatePwaUpdate,
              child: Text(_appStrings(context).updateNow),
            ),
          ],
        ),
      ),
    ),
  );
  Future<void> _dismissInstall() async {
    setState(() => _installHidden = true);
    try {
      final prefs = await PreferencesStore.getInstance();
      await prefs.setBool('install.reminder.hidden', true);
    } catch (e) {
      debugPrint('$e');
    }
  }

  _BookOrder _bookOrder = _BookOrder.imported;
  int? _restoredDeckOrder;
  int _bookStatus = 0;

  Future<void> _selectBookOrder(_BookOrder order) async {
    setState(() => _bookOrder = order);
    try {
      await _saveDisplayPreference(_bookOrderKey, order.name);
    } catch (error) {
      if (mounted && _bookOrder == order) {
        _messages.showTimedNotice(
          SnackBar(content: Text(_appStrings(context).appearanceSaveError(errorText(error)))),
        );
      }
    }
  }

  final _savingFavorites = <Book>{};

  Future<void> _toggleBookFavorite(Book book) async {
    if (!_savingFavorites.add(book)) return;
    setState(() => book.favorite = !book.favorite);
    try {
      await _saveBook(book);
    } catch (error) {
      book.favorite = !book.favorite;
      if (mounted) {
        _messages.showTimedNotice(
          SnackBar(content: Text(_appStrings(context).saveBookFavoriteError(errorText(error)))),
        );
      }
    } finally {
      _savingFavorites.remove(book);
      if (mounted) setState(() {});
    }
  }
  String? _collection;

  Widget _library(BuildContext context) {
    final strings = _appStrings(context);
    final collections = books.map((b) => b.collection).toSet().toList()..sort();
    final current = collections.contains(_collection) ? _collection : null;
    final recursive =
        searchQuery.isNotEmpty || _bookStatus != 0 || current != null;
    final children =
        _readingFolders
            .where((path) => ReadingFolders.parent(path) == _readingPath)
            .toList()
          ..sort();
    final visible = books.where((b) {
      if (b.folderPath != _readingPath &&
          !(recursive && ReadingFolders.inside(b.folderPath, _readingPath))) {
        return false;
      }
      final status = b.progress >= 1
          ? 3
          : b.progress > 0
          ? 2
          : 1;
      return (_bookStatus == 0 || _bookStatus == status) &&
          (current == null || b.collection == current) &&
          (searchQuery.isEmpty || b.name.toLowerCase().contains(searchQuery));
    }).toList();
    switch (_bookOrder) {
      case _BookOrder.imported:
        break;
      case _BookOrder.title:
        visible.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      case _BookOrder.progress:
        visible.sort((a, b) => b.progress.compareTo(a.progress));
      case _BookOrder.lastOpened:
        _openingHistory.sort(visible);
    }
    final header = <Widget>[
      _pageHeading(context, strings.myLibrary),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: _SearchBox(
                strings.searchLibrary,
                (v) => setState(() => searchQuery = v.toLowerCase()),
                initial: searchQuery,
              ),
            ),
            PopupMenuButton<_BookOrder>(
              tooltip: strings.sortBy,
              initialValue: _bookOrder,
              onSelected: _selectBookOrder,
              itemBuilder: (_) => [
                for (final order in _BookOrder.values)
                  PopupMenuItem(
                    value: order,
                    child: Text(switch (order) {
                      _BookOrder.imported => strings.importOrder,
                      _BookOrder.title => strings.sortTitle,
                      _BookOrder.progress => strings.sortProgress,
                      _BookOrder.lastOpened => strings.sortLastOpened,
                    }),
                  ),
              ],
              child: const SizedBox.square(
                dimension: 48,
                child: Padding(
                  padding: EdgeInsetsDirectional.only(end: 4),
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Icon(Icons.sort, size: 24),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      if (updateAvailable) ...[
        _updateAvailableCard(),
        const SizedBox(height: 12),
      ],
      if (!_installHidden &&
          !updateAvailable &&
          _canInstall &&
          const {
            'chrome-ios',
            'ios',
            'prompt',
          }.contains(pwaInstallMode())) ...[
        Material(
          elevation: 3,
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(24),
          child: Wrap(
            alignment: WrapAlignment.center,
            children: [
              TextButton.icon(
                onPressed: _showInstall,
                icon: const Icon(Icons.install_mobile_outlined),
                label: Text(_appStrings(context).pwaInstall),
              ),
              IconButton(
                tooltip: _appStrings(context).close,
                onPressed: () => _dismissInstall(),
                icon: const Icon(Icons.close, size: 18),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
      if (_loadWarning != null)
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.errorContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: Theme.of(context).colorScheme.onErrorContainer,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _loadWarning!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
      if (books.isNotEmpty)
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final (i, title) in [
              strings.allBooks,
              strings.notStarted,
              strings.readingNow,
              strings.finishedBooks,
            ].indexed)
              ChoiceChip(
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                label: Text(title),
                selected: _bookStatus == i,
                onSelected: (v) => setState(() => _bookStatus = v ? i : 0),
              ),
            if (collections.any((name) => name.isNotEmpty))
              PopupMenuButton<int>(
                initialValue: current == null
                    ? -1
                    : collections.indexOf(current),
                onSelected: (i) => setState(
                  () => _collection = i < 0 ? null : collections[i],
                ),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: -1,
                    child: Text(strings.allCollections),
                  ),
                  for (final (i, name) in collections.indexed)
                    PopupMenuItem(
                      value: i,
                      child: Text(name.isEmpty ? strings.noCollection : name),
                    ),
                ],
                child: Chip(
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  avatar: const Icon(Icons.arrow_drop_down),
                  label: Text(
                    current == null
                        ? strings.allCollections
                        : current.isEmpty
                        ? strings.noCollection
                        : current,
                  ),
                ),
              ),
          ],
        ),
      const SizedBox(height: 6),
      Semantics(
        header: true,
        child: Text(strings.bookCount(visible.length), style: _sectionStyle(context)),
      ),
      const SizedBox(height: 8),
      Text(
        _appStrings(context).minutesAndGoal(_todayMinutes, dailyGoal),
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      const SizedBox(height: 12),
      LinearProgressIndicator(
        value: (_todayMinutes / dailyGoal).clamp(0.0, 1.0),
        minHeight: 5,
        borderRadius: BorderRadius.circular(8),
        semanticsLabel: _appStrings(context).minutesAndGoal(_todayMinutes, dailyGoal),
      ),
      const SizedBox(height: 12),
      _folderHeading(context),
      if (children.isEmpty) const SizedBox(height: 8),
      if (books.isEmpty && children.isEmpty)
        _empty()
      else if (visible.isEmpty && (children.isEmpty || recursive))
        Text(
          recursive
              ? strings.emptyBookSearch
              : _appStrings(context).uiEmptyFolder,
        ),
    ];
    final ordered = [
      for (final book in visible) if (book.favorite) book,
      for (final book in visible) if (!book.favorite) book,
    ];
    return libraryList(
      header: header,
      folderCount: children.length,
      folderBuilder: (ctx, i) => _folderTile(ctx, children[i]),
      bookCount: ordered.length,
      bookBuilder: (ctx, i) {
        final book = ordered[i];
        return libraryBookCard(ctx, book, _readingPath,
          toggle: _savingFavorites.contains(book) ? null : () => _toggleBookFavorite(book),
          menu: () => _bookMenu(book),
          open: () => _open(book),
        );
      },
    );
  }

  Widget _empty() => Container(
    padding: const EdgeInsets.all(28),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      children: [
        ExcludeSemantics(child: const Icon(Icons.auto_stories_outlined, size: 48)),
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
  int _loadingRequests = 0;
  Future<http.Response> _fetchArticleOrCatalog(Uri uri) async {
    setState(() => _loadingRequests++);
    try {
      return await http.get(uri).timeout(const Duration(seconds: 20));
    } finally {
      if (mounted) setState(() => _loadingRequests--);
    }
  }

  Future<void> _removeCatalog(String url) async {
    final index = catalogs.indexOf(url);
    if (index < 0) return;
    void restore() {
      if (!catalogs.contains(url))
        catalogs.insert(math.min(index, catalogs.length), url);
    }

    final s = _appStrings(context);
    setState(() => catalogs.remove(url));
    try {
      await _save();
    } catch (e) {
      restore();
      if (mounted) {
        setState(() {});
        _messages.showTimedNotice(
          SnackBar(content: Text(s.catalogSaveFailure)),
        );
      }
      return;
    }
    if (!mounted) return;
    _offerUndo(context, s.catalogRemoved, () async {
      if (!mounted || catalogs.contains(url)) return;
      setState(restore);
      try {
        await _save();
      } catch (e) {
        if (mounted) {
          setState(() => catalogs.remove(url));
          _messages.showTimedNotice(
            SnackBar(content: Text(s.catalogSaveFailure)),
          );
        }
      }
    });
  }

  Future<void> _openDiscover() async {
    final strings = AppLocalizations.of(context)!;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: StatefulBuilder(
          builder: (sheetContext, setSheetState) => ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              Text(
                strings.discover,
                style: _pageTitleStyle(sheetContext),
              ),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.language),
                  title: Text(strings.webReaderTitle),
                  subtitle: Text(strings.webReaderDescription),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _loadingRequests > 0
                    ? null
                    : () {
                        Navigator.pop(sheetContext);
                        _addUrl();
                      },
                icon: const Icon(Icons.link),
                label: Text(strings.saveArticleByUrl),
              ),
              const SizedBox(height: 18),
              Text(
                strings.opdsCatalogs,
                style: _sectionStyle(sheetContext),
              ),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  _addCatalog();
                },
                icon: const Icon(Icons.add),
                label: Text(strings.addCatalog),
              ),
              ...catalogs.map(
                (url) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.rss_feed),
                    title: Text(
                      url,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: _loadingRequests > 0
                        ? null
                        : () {
                            Navigator.pop(sheetContext);
                            _openCatalog(url);
                          },
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      tooltip: strings.deleteButton,
                      onPressed: () async {
                        await _removeCatalog(url);
                        if (sheetContext.mounted) setSheetState(() {});
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addUrl() async {
    final destination = _readingPath;
    final c = TextEditingController();
    Future<void> cancel(BuildContext dialogContext) async {
      if (c.text.trim().isNotEmpty &&
          !await _confirmEditorDiscard(dialogContext)) {
        return;
      }
      if (dialogContext.mounted) Navigator.pop(dialogContext, false);
    }
    final confirmed = await _editorDialog<bool>(
      context: context,
      onBack: cancel,
      builder: (d) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.saveArticleTitle),
        content: TextField(
          controller: c,
          decoration: InputDecoration(hintText: _appStrings(d).urlExample),
        ),
        actions: [
          TextButton(
            onPressed: () => cancel(d),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: Text(AppLocalizations.of(context)!.saveButton),
          ),
        ],
      ),
    );
    final articleUrl = c.text.trim();
    c.dispose();
    if (!mounted || confirmed != true || articleUrl.isEmpty) return;
    try {
      final uri = Uri.parse(articleUrl);
      if (!['https', 'http'].contains(uri.scheme) || uri.host.isEmpty)
        throw FormatException(AppLocalizations.of(context)!.invalidArticleUrl);
      final response = await _fetchArticleOrCatalog(uri);
      if (!mounted) return;
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          AppLocalizations.of(context)!.httpStatusError(response.statusCode),
        );
      }
      final source = decodeArticle(response.bodyBytes, response.headers['content-type']);
      if (source.trim().isEmpty) throw FormatException(appMessages.emptyDocument);
      final heading = html.parse(source).querySelector('title')?.text.trim();
      final title = heading == null || heading.isEmpty ? uri.host : heading;
      final storageId = DocumentStorage.createId();
      await DocumentStorage.writeBytes(
        storageId,
        Uint8List.fromList(utf8.encode(source)),
      );
      if (!mounted) {
        await DocumentStorage.delete(storageId);
        return;
      }
      await _commitImport(Book(
        name: title,
        ext: 'html',
        folderPath: _readingFolders.contains(destination) ? destination : '',
        storageId: storageId,
      ));
      if (mounted)
        _messages.showTimedNotice(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.articleSavedOffline),
          ),
        );
    } catch (e) {
      if (mounted)
        _messages.showTimedNotice(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.articleSaveError(errorText(e))),
          ),
        );
    }
  }

  Future<void> _addCatalog() async {
    final c = TextEditingController();
    Future<void> cancel(BuildContext dialogContext) async {
      if (c.text.trim().isNotEmpty &&
          !await _confirmEditorDiscard(dialogContext)) {
        return;
      }
      if (dialogContext.mounted) Navigator.pop(dialogContext, false);
    }
    final confirmed = await _editorDialog<bool>(
      context: context,
      onBack: cancel,
      builder: (d) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.addOpdsCatalogTitle),
        content: TextField(
          controller: c,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            hintText: _appStrings(d).opdsExample,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => cancel(d),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: Text(AppLocalizations.of(context)!.addButton),
          ),
        ],
      ),
    );
    final url = c.text.trim();
    c.dispose();
    if (!mounted || confirmed != true || url.isEmpty) return;
    await _openCatalog(url, remember: true);
  }

  Future<void> _openCatalog(String raw, {bool remember = false}) async {
    try {
      final uri = OpdsCatalogParser.catalogUri(raw);
      final response = await _fetchArticleOrCatalog(uri);
      if (!mounted) return;
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          AppLocalizations.of(context)!.httpStatusError(response.statusCode),
        );
      }
      final entries = OpdsCatalogParser.parse(
        baseUri: uri,
        bodyBytes: response.bodyBytes,
        contentType: response.headers['content-type'] ?? '',
        fallbackBookTitle: AppLocalizations.of(context)!.bookSingular,
        nextPageTitle: _appStrings(context).nextPage,
      );
      if (remember && !catalogs.contains(raw)) {
        setState(() => catalogs.add(raw));
        try {
          await _save();
        } catch (_) {
          catalogs.remove(raw);
          if (mounted) {
            setState(() {});
            _messages.showTimedNotice(
              SnackBar(content: Text(_appStrings(context).catalogSaveFailure)),
            );
          }
          return;
        }
        if (!mounted) return;
      }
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
                    AppLocalizations.of(context)!.booksCount(entries.length),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                ...entries.map(
                  (e) => ListTile(
                    title: Text(e.title),
                    trailing: Icon(
                      e.isCatalog
                          ? Icons.folder_open_outlined
                          : e.isExternal ? Icons.open_in_new : Icons.download_outlined,
                    ),
                    onTap: () {
                      Navigator.pop(d);
                      if (e.isCatalog) {
                        _openCatalog(e.uri.toString());
                      } else if (e.isExternal) {
                        _openCatalogExternal(e.uri);
                      } else {
                        _downloadCatalogBook(e.uri, e.title, e.type);
                      }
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
        _messages.showTimedNotice(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.catalogOpenError(errorText(e))),
          ),
        );
    }
  }

  Future<void> _openCatalogExternal(Uri uri) async {
    try {
      final opened = await openLibraryLink(uri);
      if (!opened && mounted) {
        _messages.showTimedNotice(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!
                  .catalogOpenError(_appStrings(context).uiUnableToOpenLink),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        _messages.showTimedNotice(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.catalogOpenError(errorText(e))),
          ),
        );
      }
    }
  }

  Future<void> _downloadCatalogBook(
    Uri uri,
    String title,
    String mediaType,
  ) async {
    final destination = _readingPath;
    final client = http.Client();
    setState(() => _loadingRequests++);
    try {
      var extension = OpdsCatalogParser.bookExtension(uri, mediaType);
      if (extension == null) throw FormatException(appMessages.unsupportedFormat);
      final request = http.Request('GET', uri);
      final response = await client
          .send(request)
          .timeout(const Duration(seconds: 30));
      if (!mounted) return;
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          AppLocalizations.of(context)!.httpStatusError(response.statusCode),
        );
      }

      const maximumOtherFormatBytes = 8 * 1024 * 1024;
      final supportsLargeFiles = ['pdf', 'epub', 'cbz'].contains(extension);
      if (!supportsLargeFiles &&
          response.contentLength != null &&
          response.contentLength! > maximumOtherFormatBytes) {
        throw FormatException(AppLocalizations.of(context)!.bookSizeLimit);
      }

      final content = OpdsCatalogParser.bookStream(
        response.stream, extension, response.headers['content-type'] ?? '',
      );
      final storageId = DocumentStorage.createId();
      if (_convertedFormats.contains(extension)) {
        final bytes = BytesBuilder(copy: false);
        await for (final chunk in content) {
          if (bytes.length + chunk.length > maximumOtherFormatBytes) {
            throw FormatException(appMessages.fileOver8Mb);
          }
          bytes.add(chunk);
        }
        final converted = await _convertBook('$title.$extension', extension, bytes.takeBytes());
        extension = converted.$1;
        await DocumentStorage.writeBytes(storageId, converted.$2);
      } else {
        await DocumentStorage.writeStream(
          storageId,
          content,
          maxBytes: supportsLargeFiles ? null : maximumOtherFormatBytes,
        );
      }
      await _commitImport(Book(
        name: '$title.$extension',
        ext: extension,
        storageId: storageId,
        folderPath: _readingFolders.contains(destination) ? destination : '',
      ));
    } catch (error) {
      if (mounted) {
        _messages.showTimedNotice(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.downloadBookError(errorText(error)),
            ),
          ),
        );
      }
    } finally {
      client.close();
      if (mounted) setState(() => _loadingRequests--);
    }
  }

  void _checkNotebookExport() {
    final state = _notebookKey.currentState;
    if (state != null && (state.failed || state.saving || state.pending != null ||
        state.dirty.isNotEmpty || state.editorBusy || state.editorFailed)) {
      throw StateError(appMessages.saveNotebooksFirst);
    }
  }

  final _cloudJson = CloudJsonCache();

  Future<Map<String, dynamic>> _backupPayload({
    Future<Map<String, dynamic>> Function(BookAudioNote)? audio,
    CloudWriter? saveBlock,
  }) async {
    _notebookKey.currentState?.flush();
    await _notebookWrites.checkpoint().timeout(const Duration(seconds: 30));
    final prefs = await PreferencesStore.getInstance();
    _checkNotebookExport();
    final notebookRevision = prefs.getString(_NotebooksPageState.storageKey);
    if (saveBlock == null) await _loadAllLayers();
    final jsonKeys = <String>{};
    Future<Map<String, dynamic>> saveJson(String key, String value) {
      jsonKeys.add(key);
      return _cloudJson.put(key, value, saveBlock!);
    }
    final notes = await _NotebooksPageState.expanded(prefs,
      savePage: saveBlock == null ? null : saveJson,
    );
    final decks = <Map<String, dynamic>>[];
    if (saveBlock != null) {
      final saved = _unreadableDeckEntries.isEmpty && listEquals(_savedDeckOrder, flashcardDecks)
          ? prefs.getStringList('flashcard_decks') : null;
      for (final (i, deck) in flashcardDecks.toList().indexed) {
        final row = saved != null && saved.length == flashcardDecks.length
            ? saved[i] : encodeLocalDeck(deck);
        decks.add(await saveJson('deck:${deck.id}', row));
      }
    }
    final bookPayloads = <Map<String, dynamic>>[];
    for (final book in books) {
      final state = BookPages.of(book);
      final index = state.index;
      final payload = book.toJson(includeAudioNotes: false, includeLayers: saveBlock == null || index == null);
      if (saveBlock != null && index != null) {
        final pages = Map<String, String>.from(index['pages'] as Map);
        payload['layerBlocks'] = {'pages': pages, 'order': index['order']};
        await uploadDrivePairs(pages.entries, (entry) => saveBlock(
          entry.value,
          () async => utf8.encode(await state.read(book, entry.key, prefs.readLayer)),
        ));
      }
      // Snapshot the output ID with the annotations. A dirty derivative
      // can be regenerated from the original after restoring this backup.
      final output = book.pdfOutputDirty ? null : book.pdfOutputStorageId;
      payload['pdfOutputStorageId'] = output;
      payload['audioNotes'] = [
        for (final note in book.audioNotes.toList())
          await (audio ?? _portableNote)(note),
      ];
      payload['documentBytes'] = saveBlock == null ? PortableFile(book.storageId) : await backupStoredFile(book.storageId, saveBlock);
      if (output != null) {
        payload['pdfOutputBytes'] = saveBlock == null ? PortableFile(output) : await backupStoredFile(output, saveBlock);
      }
      bookPayloads.add(payload);
    }
    _checkNotebookExport();
    if (prefs.getString(_NotebooksPageState.storageKey) != notebookRevision) {
      throw StateError(appMessages.notebookRetry);
    }
    final notebookBlock = saveBlock != null && notes != null
        ? await saveJson('notebooks', jsonEncode(notes)) : null;
    if (saveBlock != null) _cloudJson.retainKeys(jsonKeys);
    return {
      'schema': saveBlock == null ? 2 : 5,
      'schemaVersion': StudySchema.version,
      'books': bookPayloads,
      if (saveBlock == null) ...{
        'notebooks': ?notes,
        'flashcardDecks': _study.exportDecks(),
      } else ...{
        'notebookBlock': ?notebookBlock,
        'deckBlocks': decks,
      },
      'preferences': widget.preferences.toJson(),
      'displayPreferences': _displayPreferences(prefs),
      'bookOpenedAt': _openingHistory.exportTimes(books),
      'minutes': minutes,
      'goal': dailyGoal,
      'readingDays': readingDays.toList(),
      'readingMinutesByDay': readingMinutesByDay,
      'readingFolders': _readingFolders.toList(),
      'catalogs': catalogs,
      'unreadableDeckEntries': _unreadableDeckEntries,
    };
  }

  Map<String, dynamic>? _decodeNotebookBackup(Map<String, dynamic> data) {
    if (!data.containsKey('notebooks')) return null;
    final notes = Map<String, dynamic>.from(data['notebooks'] as Map);
    var current = _NoteNode.read(notes);
    for (final index in notes['path'] as List) {
      current = current.children[index as int];
    }
    return notes;
  }

  Map<String, Object?> _notebookBatch(
    PreferencesStore prefs,
    Map<String, dynamic>? data,
    List<Map<String, dynamic>> payloads,
    List<Book> restored,
  ) {
    if (data == null) return {};
    final ids = <String, String>{
      for (var i = 0; i < restored.length; i++)
        if (payloads[i]['storageId'] is String)
          payloads[i]['storageId'] as String: restored[i].storageId,
    };
    void remap(Map<String, dynamic> node) {
      final id = node['book'];
      if (ids.containsKey(id)) node['book'] = ids[id];
      for (final child in node['children'] ?? []) {
        remap(child);
      }
      for (final version in node['versions'] ?? []) {
        remap(version);
      }
    }

    remap(data);
    const root = _NotebooksPageState.storageKey;
    const prefix = _NotebooksPageState.pagePrefix;
    final batch = <String, Object?>{};
    final previous = prefs.getString(root);
    if (previous != null) {
      try {
        void collect(dynamic node) {
          if (node is! Map) return;
          final id = node['pageRef'];
          if (id is String) {
            batch['$prefix$id'] = null;
            for (final ref in node['versionRefs'] ?? const []) {
              batch['${_NotebooksPageState.versionPrefix}$ref'] = null;
            }
          }
          for (final child in node['children'] ?? []) {
            collect(child);
          }
        }

        collect(jsonDecode(previous));
      } on FormatException {
        // A valid backup can replace a damaged index.
      }
    }
    data['revision'] = DocumentStorage.createId();
    batch[root] = jsonEncode(data);
    return batch;
  }

  Future<List<Book>> _restoreBooksFromPayload(
    List<dynamic> payloads, LoadBlock? loadBlock,
  ) async {
    final restored = <Book>[];
    var repaired = 0;
    final documents = RestoreDocuments();
    if (loadBlock != null) {
      await documents.index([
        for (final book in books) book.storageId,
        for (final book in books) ?book.pdfOutputStorageId,
      ]);
    }
    try {
      for (final value in payloads) {
        final payload = Map<String, dynamic>.from(value as Map);
        final storageId = await documents.restore(payload.remove('documentBytes'), loadBlock);
        final encodedPdfOutput = payload.remove('pdfOutputBytes');
        final pdfOutputStorageId = encodedPdfOutput == null || encodedPdfOutput == ''
            ? null : await documents.restore(encodedPdfOutput, loadBlock);

        payload['readingId'] ??= payload['storageId'];
        payload['storageId'] = storageId;
        payload['pdfOutputStorageId'] = pdfOutputStorageId;
        for (final note in payload['audioNotes'] as List? ?? []) {
          if (note is! Map ||
              note['data'] is! String ||
              (note['data'] as String).isEmpty)
            throw FormatException(appMessages.missingAudio);
          note.remove('blobId');
        }
        for (final stroke in payload['inkStrokes'] as List? ?? []) {
          if (stroke['color'] == null || stroke['width'] == null) repaired++;
        }
        restored.add(Book.fromJson(payload));
      }
      if (repaired > 0 && mounted)
        _messages.showTimedNotice(
          SnackBar(
            content: Text(
              _appStrings(context).uiRepairedStrokes(repaired),
            ),
          ),
        );
      return restored;
    } catch (_) {
      for (final id in documents.created) {
        await DocumentStorage.delete(id);
      }
      rethrow;
    }
  }

  Future<void> _backup() async {
    if (_backupBlocked) {
      _messages.showTimedNotice(
        SnackBar(
          content: Text(
            _appStrings(context).libraryExportBlocked,
          ),
        ),
      );
      return;
    }
    final count = _annotationKeys;
    try {
      final payload = await portableBytes(await _backupPayload());
      if (!mounted) return;
      final saved = await FilePicker.saveFile(
        fileName: 'readcon-backup.json',
        mimeType: 'application/json',
        bytes: payload,
      );
      if (!_exportOnly && (kIsWeb || saved != null)) await _recordBackup(count);
    } catch (error) {
      if (mounted) {
        _messages.showTimedNotice(SnackBar(
          content: Text(_appStrings(context).exportFailureDetails(errorText(error))),
        ));
      }
    }
  }

  Future<void> _restore() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (files.isEmpty || !mounted) return;
      final data = StudySchema.migrate(
        jsonDecode(utf8.decode(await files.first.readAsBytes()))
            as Map<String, dynamic>,
      );
      if (!mounted) return;
      if (data['schema'] != 2 || data['books'] is! List) {
        throw FormatException(
          AppLocalizations.of(context)!.incompatibleBackupFile,
        );
      }

      final bookPayloads = (data['books'] as List)
          .map((value) => Map<String, dynamic>.from(value as Map))
          .toList();
      final yes = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(AppLocalizations.of(context)!.restoreLibraryTitle),
          content: Text(
            AppLocalizations.of(context)!
                .restoreLibraryDescription(bookPayloads.length),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(AppLocalizations.of(context)!.restoreButton),
            ),
          ],
        ),
      );
      if (!mounted || yes != true) return;

      _notebookKey.currentState?.flush();
      await _notebookWrites.checkpoint();
      _checkNotebookExport();
      final checkpoint = await _localWrites.checkpoint();
      await _applyCloudBackup(data, checkpoint, local: true);
    } catch (error) {
      if (mounted) {
        _messages.showTimedNotice(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.restoreError(errorText(error))),
          ),
        );
      }
    }
  }

  Future<void> _goal() async {
    var goal = '$dailyGoal';
    var invalid = false;
    await showDialog<void>(
      barrierDismissible: false,
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, setDialogState) => AlertDialog(
          title: Text(AppLocalizations.of(context)!.dailyReadingGoalTitle),
          content: TextFormField(
            initialValue: goal,
            keyboardType: TextInputType.number,
            onChanged: (value) {
              goal = value;
              if (invalid) setDialogState(() => invalid = false);
            },
            decoration: InputDecoration(
              suffixText: AppLocalizations.of(context)!.minutesSuffix,
              errorText: invalid
                  ? _appStrings(context).positiveIntegerRequired
                  : null,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(d),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            FilledButton(
              onPressed: () {
                final value = int.tryParse(goal.trim());
                if (value == null || value <= 0) {
                  setDialogState(() => invalid = true);
                  return;
                }
                setState(() => dailyGoal = value);
                unawaited(_localWrites.run(() => _recordLocalChange({'goal': dailyGoal})));
                Navigator.pop(d);
              },
              child: Text(AppLocalizations.of(context)!.saveButton),
            ),
          ],
        ),
      ),
    );
  }

  void _stats() {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ReadingStatsPage(
          books: books,
          minutes: minutes,
          dailyGoal: dailyGoal,
          days: readingDays,
          dailyMinutes: readingMinutesByDay,
          today: DateTime.now(),
        ),
      ),
    );
  }

  Future<void> _searchAnnotations() async {
    try {
      await _loadAllLayers();
    } catch (error) {
      if (mounted) _messages.showTimedNotice(SnackBar(content: Text(errorText(error))));
      return;
    }
    final notebookStore = await PreferencesStore.getInstance();
    final notebookData = await _NotebooksPageState.expanded(notebookStore);
    if (!mounted) return;
    final notebookRoot = notebookData == null
        ? null
        : _NoteNode.read(notebookData);
    final controller = TextEditingController();
    await showDialog<void>(
      barrierDismissible: false,
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final query = controller.text.trim().toLowerCase();
          final results = <({
            Book? book,
            List<_NoteNode>? notebookPath,
            int? deckIndex,
            String title,
            String kind,
            String content,
          })>[];
          if (query.isNotEmpty) {
            for (final book in books) {
              if (book.note.trim().isNotEmpty &&
                  book.note.toLowerCase().contains(query)) {
                results.add((
                  book: book,
                  notebookPath: null,
                  deckIndex: null,
                  title: book.name,
                  kind: AppLocalizations.of(context)!.bookNoteKind,
                  content: book.note,
                ));
              }
              for (final highlight in book.highlights) {
                if (highlight.quote.toLowerCase().contains(query)) {
                  results.add((
                    book: book,
                    notebookPath: null,
                    deckIndex: null,
                    title: book.name,
                    kind: AppLocalizations.of(context)!.highlighterNoteKind,
                    content: highlight.quote,
                  ));
                }
                if (highlight.note.trim().isNotEmpty &&
                    highlight.note.toLowerCase().contains(query)) {
                  results.add((
                    book: book,
                    notebookPath: null,
                    deckIndex: null,
                    title: book.name,
                    kind: AppLocalizations.of(context)!.markupNoteKind,
                    content: highlight.note,
                  ));
                }
              }
              for (final markup in book.markups) {
                final matchingContent = [
                  markup.text,
                  markup.author,
                  ...markup.replies.map((reply) => reply.contents),
                ].where((value) =>
                    value.trim().isNotEmpty && value.toLowerCase().contains(query))
                    .toList();
                if (matchingContent.isNotEmpty) {
                  results.add((
                    book: book,
                    notebookPath: null,
                    deckIndex: null,
                    title: book.name,
                    kind: AppLocalizations.of(context)!.markupNoteKind,
                    content: matchingContent.join(' · '),
                  ));
                }
              }
              for (final annotation in book.textAnnotations) {
                if (annotation.text.trim().isNotEmpty &&
                    annotation.text.toLowerCase().contains(query)) {
                  results.add((
                    book: book,
                    notebookPath: null,
                    deckIndex: null,
                    title: book.name,
                    kind: AppLocalizations.of(context)!.insertedTextKind,
                    content: annotation.text,
                  ));
                }
              }
            }

            for (var deckIndex = 0; deckIndex < flashcardDecks.length; deckIndex++) {
              final deck = flashcardDecks[deckIndex];
              if (deck.folder || deck.archived) continue;
              for (final card in deck.cards) {
                final matchingContent = [
                  card.front,
                  card.back,
                  ...card.tags,
                ].where((value) =>
                    value.trim().isNotEmpty && value.toLowerCase().contains(query))
                    .toList();
                if (matchingContent.isNotEmpty) {
                  results.add((
                    book: null,
                    notebookPath: null,
                    deckIndex: deckIndex,
                    title: deck.name,
                    kind: 'Flashcard',
                    content: matchingContent.join(' · '),
                  ));
                }
              }
            }

            final notebookState = _notebookKey.currentState;
            final root = notebookState != null && notebookState.path.isNotEmpty
                ? notebookState.path.first
                : notebookRoot;
            if (root != null) {
              void searchNotebook(List<_NoteNode> prefix) {
                for (final node in prefix.last.children) {
                  final next = [...prefix, node];
                  final matchingContent = [node.name, node.content]
                      .where((value) =>
                          value.trim().isNotEmpty &&
                          value.toLowerCase().contains(query))
                      .toList();
                  if (matchingContent.isNotEmpty) {
                    results.add((
                      book: null,
                      notebookPath: next,
                      deckIndex: null,
                      title: next.map((item) => item.name)
                          .where((name) => name.isNotEmpty)
                          .join(' / '),
                      kind: 'Caderno',
                      content: matchingContent.join(' · '),
                    ));
                  }
                  searchNotebook(next);
                }
              }
              searchNotebook([root]);
            }
          }
          return AlertDialog(
            title: Text(AppLocalizations.of(context)!.searchMarkupsTitle),
            content: SizedBox(
              width: 520,
              height: 460,
              child: Column(
                children: [
                  TextField(
                    controller: controller,
                    autofocus: true,
                    onChanged: (_) => setDialogState(() {}),
                    decoration: InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: AppLocalizations.of(context)!.wordOrPhrase,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: query.isEmpty
                        ? Center(
                            child: Text(
                              AppLocalizations.of(context)!.searchAllBooksHint,
                            ),
                          )
                        : results.isEmpty
                            ? Center(
                                child: Text(
                                  AppLocalizations.of(context)!.noMarkupResults,
                                ),
                              )
                            : ListView.separated(
                                itemCount: results.length,
                                separatorBuilder: (_, _) =>
                                    const Divider(height: 1),
                                itemBuilder: (c, i) {
                                  final result = results[i];
                                  return ListTile(
                                    title: Text(
                                      result.title,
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
                                      if (result.book != null) {
                                        _open(result.book!);
                                      } else if (result.notebookPath != null) {
                                        final state = _notebookKey.currentState;
                                        if (state != null) {
                                          tab = 3;
                                          state.navigate(result.notebookPath!);
                                          setState(() {});
                                        }
                                      } else if (result.deckIndex != null) {
                                        tab = 1;
                                        setState(() {});
                                      }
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
                child: Text(_appStrings(context).close),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _chooseDriveInterval({bool oneDrive = false}) async {
    final prefix = oneDrive ? 'readcon_onedrive_app' : 'readcon_google_drive';
    final schedule = oneDrive ? _oneSchedule : _driveSchedule;
    final intervalKey = oneDrive
        ? DriveSchedule.oneDriveKey
        : DriveSchedule.key;
    final prefs = await PreferencesStore.getInstance();
    if (!mounted) return;
    final strings = _appStrings(context);
    final current = DriveSchedule.seconds(prefs.getInt(intervalKey));
    final last = prefs.getInt('${prefix}_last_success');
    final selected = await showDialog<int>(
      context: context,
      builder: (dialog) => SimpleDialog(
        title: Text(
          oneDrive ? strings.oneDriveInterval : strings.driveInterval,
        ),
        children: [
          if (last != null)
            ListTile(
              title: Text(strings.lastSynced),
              subtitle: Text(
                '${MaterialLocalizations.of(dialog).formatShortDate(DateTime.fromMillisecondsSinceEpoch(last))} · ${TimeOfDay.fromDateTime(DateTime.fromMillisecondsSinceEpoch(last)).format(dialog)}',
              ),
            ),
          for (final seconds in DriveSchedule.options)
            ListTile(
              selected: current == seconds,
              leading: Icon(
                current == seconds
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
              ),
              title: Text(
                seconds == 0
                    ? strings.driveManualOnly
                    : seconds < 60
                    ? strings.shortSeconds(seconds)
                    : strings.shortMinutes(seconds ~/ 60),
              ),
              onTap: () => Navigator.pop(dialog, seconds),
            ),
          if (prefs.getBool('${prefix}_linked') == true)
            ListTile(
              leading: const Icon(Icons.link_off),
              title: Text(
                oneDrive ? strings.oneDriveDisconnect : strings.driveDisconnect,
              ),
              onTap: () => Navigator.pop(dialog, -1),
            ),
        ],
      ),
    );
    if (!mounted || selected == null || selected == current) return;
    if (selected == -1) {
      schedule.cancel();
      await _cloudSync.run(() async {
        try {
          if (oneDrive) {
            await disconnectOneDrive(microsoftOneDriveWebClientId.trim());
          } else {
            await disconnectGoogleDrive(googleDriveWebClientId.trim());
          }
          await prefs.setBool('${prefix}_linked', false);
          await prefs.remove('${prefix}_checksum');
          await prefs.remove('${prefix}_synced_revision');
          await prefs.remove('${prefix}_reading_base');
          await prefs.remove('${prefix}_last_success');
          schedule.cancel();
          _showDriveStatus(_DriveStatus.idle, oneDrive: oneDrive);
        } catch (error) {
          if (!mounted) return;
          _messages.showTimedNotice(
            SnackBar(
              content: Text(
                oneDrive
                    ? strings.oneDriveSyncError
                    : strings.driveSyncError(errorText(error)),
              ),
            ),
          );
        }
      });
      return;
    }
    await prefs.setInt(intervalKey, selected);
    if (!mounted) return;
    schedule.cancel();
    if (selected == 0 &&
        (oneDrive ? _oneStatus : _driveStatus) == _DriveStatus.reconnect) {
      _showDriveStatus(_DriveStatus.idle, oneDrive: oneDrive);
    }
    if (oneDrive) {
      _scheduleOneDriveSync(prefs);
    } else {
      _scheduleGoogleDriveSync(prefs);
    }
  }

  final _contacts = <int>{};
  final _idle = Stopwatch()..start();

  void _trackInput(PointerEvent event) {
    if (event is PointerDownEvent) _contacts.add(event.pointer);
    if (event is PointerUpEvent || event is PointerCancelEvent) {
      _contacts.remove(event.pointer);
      _idle.reset();
    }
  }

  bool _busy() => _contacts.isNotEmpty || _idle.elapsedMilliseconds < 1200 ||
      _reviewing;

  void _scheduleGoogleDriveSync(
    PreferencesStore prefs, {
    bool startup = false,
    bool positionOnly = false,
  }) {
    if (!mounted ||
        _backupBlocked ||
        _driveStatus == _DriveStatus.reconnect ||
        !(prefs.getBool('readcon_google_drive_linked') ?? false))
      return;
    _driveSchedule.schedule(
      prefs.getInt(DriveSchedule.key),
      () => unawaited(_syncGoogleDrive(interactiveAuth: false)),
      startup: startup,
      busy: _busy,
      positionOnly: positionOnly,
    );
  }

  void _showDriveStatus(
    _DriveStatus status, {
    String? label,
    bool oneDrive = false,
  }) {
    if (!mounted) return;
    setState(() {
      if (oneDrive) {
        _oneStatus = status;
      } else {
        _driveStatus = status;
      }
    });
    _driveNotice?.cancel();
    if (status == _DriveStatus.syncing) {
      _driveNotice = Timer(const Duration(seconds: 12), () => _syncNotice(_driveProgress));
    } else {
      _drivePhase = null;
      _transferred = 0;
    }
    final done = status == _DriveStatus.done;
    if (done) {
      final key = oneDrive
          ? 'readcon_onedrive_app_last_success'
          : 'readcon_google_drive_last_success';
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      unawaited(
        PreferencesStore.getInstance()
            .then((prefs) => prefs.setInt(key, timestamp))
            .catchError((Object e) {
              debugPrint('$e');
            }),
      );
    }
    _refreshCloud(
      label ??
          (status == _DriveStatus.syncing
              ? (oneDrive
                    ? _appStrings(context).oneDriveWorking
                    : _appStrings(context).driveWorking)
              : null),
    );
  }

  void _scheduleOneDriveSync(PreferencesStore prefs, {bool startup = false, bool positionOnly = false}) {
    if (!mounted ||
        _backupBlocked ||
        _oneStatus == _DriveStatus.reconnect ||
        prefs.getBool('readcon_onedrive_app_linked') != true)
      return;
    _oneSchedule.schedule(
      prefs.getInt(DriveSchedule.oneDriveKey),
      () => unawaited(_syncOneDrive(interactiveAuth: false)),
      startup: startup,
      busy: _busy,
      positionOnly: positionOnly,
    );
  }

  Future<String> _getOneDriveAccessToken({
    required bool interactiveAuth,
  }) async {
    final clientId = microsoftOneDriveWebClientId.trim();
    if (clientId.isEmpty) {
      throw StateError(AppLocalizations.of(context)!.oneDriveClientMissing);
    }
    return getOneDriveAccessToken(clientId, interactiveAuth: interactiveAuth);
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
      final streamed = await client
          .send(request)
          .timeout(const Duration(minutes: 2));
      final response = await http.Response.fromStream(streamed)
          .timeout(const Duration(minutes: 2));
      if (response.statusCode == 401) {
        forgetGoogleDriveToken(token);
        throw _DriveAuthorizationExpired();
      }
      return _DriveResponse(
        response.statusCode,
        response.bodyBytes,
        response.headers['etag'],
        response.headers['location'],
        response.headers['range'],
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

  Future<Map<String, dynamic>> _portableNote(BookAudioNote note) =>
      note.portable();

  Future<Map<String, dynamic>> _cloudNote(
    BookAudioNote note,
    String token,
    BackupInventory inventory, {
    String? folder,
  }) async {
    Future<void> save(String hash, Future<Uint8List> Function() read) =>
        _putBlob('ReadCon-audio-$hash.json', read, token, folder, inventory);
    final id = note.blobId;
    final String hash;
    if (id == null) {
      hash = note.inlineAudioHash();
      final data = note.data;
      await save(hash, () async => base64Decode(data));
    } else {
      hash = await backupStoredFile(id, save, audio: true) as String;
    }
    return note.toJson()
      ..remove('blobId')
      ..remove('data')
      ..['audioHash'] = hash;
  }

  Future<BackupInventory> _blobNames(String token, [String? folder, Map<String, String>? downloads]) async {
    final inventory = BackupInventory();
    final pages = <String>{};
    String? next;
    do {
      if (next != null && !pages.add(next)) throw FormatException(appMessages.invalidPagination);
      if (folder == null) {
        final data = await _googleDriveJson('GET', Uri.https('www.googleapis.com', '/drive/v3/files', {
          'spaces': 'appDataFolder',
          'q': "'appDataFolder' in parents and trashed = false",
          'fields': 'nextPageToken,files(id,name)',
          'pageSize': '1000',
          'pageToken': ?next,
        }), token);
        for (final file in data['files'] as List) {
          inventory.add(file as Map);
        }
        next = data['nextPageToken'] as String?;
      } else {
        final uri = next == null ? Uri.https('graph.microsoft.com',
          '/v1.0/me/drive/items/$folder/children', {r'$select': downloads == null ? 'id,name,file,eTag'
              : 'id,name,file,eTag,@microsoft.graph.downloadUrl', r'$top': '200'})
            : Uri.parse(next);
        if (uri.origin != 'https://graph.microsoft.com' || uri.userInfo.isNotEmpty) {
          throw FormatException(appMessages.invalidPagination);
        }
        final response = await _oneDriveRequest('GET', uri, token: token);
        if (response.statusCode != 200) throw Exception(response.text);
        final data = jsonDecode(response.text) as Map;
        for (final file in data['value'] as List) {
          if (file['file'] == null) continue;
          inventory.add(file as Map);
          final url = file['@microsoft.graph.downloadUrl'];
          if (url is String) downloads?[file['name'] as String] = url;
        }
        next = data['@odata.nextLink'] as String?;
      }
    } while (next != null && next.isNotEmpty);
    return inventory;
  }

  Future<void> _cleanupBackup(
    PreferencesStore prefs, BackupInventory inventory, String token,
    Map<String, dynamic> uploaded, bool interactive, {String? folder}
  ) async {
    try {
      final provider = folder == null ? 'Google Drive' : 'OneDrive';
      final key = 'readcon.orphans.$provider';
      final now = DateTime.now().millisecondsSinceEpoch;
      final old = jsonDecode(prefs.getString(key) ?? '{}') as Map<String, dynamic>;
      final pending = inventory.unused(old, now);
      if (pending.isNotEmpty || old.isNotEmpty) {
        await prefs.setString(key, jsonEncode(pending));
      }
      final field = folder == null ? 'md5Checksum' : 'eTag';
      if (!interactive || !mounted || uploaded[field] == null || uploaded['id'] == null) return;
      final expired = pending.keys.where((id) =>
          now - pending[id]! >= const Duration(days: 7).inMilliseconds &&
          (folder == null || inventory.tags.containsKey(id))).take(50).toList();
      if (expired.isEmpty) return;
      final count = expired.length;
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(_appStrings(ctx).uiFreeSpaceOnPrompt(provider)),
          content: Text(_appStrings(ctx).unusedBackupFilesWarning(count)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false),
              child: Text(_appStrings(ctx).cancel)),
            TextButton(onPressed: () => Navigator.pop(ctx, true),
              child: Text(_appStrings(ctx).deleteButton)),
          ],
        ),
      );
      if (confirm != true || !mounted) return;
      final fresh = await _blobNames(token, folder);
      if (fresh.manifests != 1 || fresh.ambiguous) return;
      for (final id in expired) {
        if (!mounted || fresh.files[id] != inventory.files[id]) continue;
        final latest = folder == null ? await _findGoogleDriveBackup(token)
            : await _findOneDriveBackup(token, folder);
        if (latest?['id'] != uploaded['id'] || latest?[field] != uploaded[field]) return;
        final response = folder == null
            ? await _googleDriveRequest('DELETE',
                Uri.https('www.googleapis.com', '/drive/v3/files/$id'), token: token)
            : await _oneDriveRequest('DELETE',
                Uri.https('graph.microsoft.com', '/v1.0/me/drive/items/$id'),
                token: token, headers: {'If-Match': inventory.tags[id]!});
        if (response.statusCode != 204) break;
        pending.remove(id);
      }
      await prefs.setString(key, jsonEncode(pending));
    } catch (error) {
      // Maintenance failure must not invalidate a committed backup.
      debugPrint('Cloud cleanup deferred: ${error.runtimeType}');
    }
  }

  Future<void> _putBlob(
    String name, Future<Uint8List> Function() read, String token, String? folder,
    BackupInventory inventory,
  ) async {
    inventory.used.add(name);
    if (inventory.names.add(name)) {
      final payload = jsonEncode({'data': base64Encode(await read())});
      if (folder == null) {
        await _uploadGoogleDriveBackup(token, payload, name: name);
      } else {
        await _uploadOneDriveBackup(
          token,
          payload,
          folderId: folder,
          name: name,
        );
      }
      _transferredBlock();
    }
  }

  // Keep the listing (including temporary URLs) local to one restore.
  LoadBlock _blobReader(String token, [String? folder]) {
    final downloads = <String, String>{};
    Future<void>? listing;
    Future<void> list() async {
      try {
        final inventory = await _blobNames(token, folder, downloads);
        if (folder == null) {
          for (final entry in inventory.files.entries) {
            downloads.putIfAbsent(entry.value, () => entry.key);
          }
        }
      } on _DriveAuthorizationExpired {
        rethrow;
      } on TimeoutException {
        rethrow;
      } catch (_) {
        // Providers may reject listing or the optional URL field.
        downloads.clear();
      }
    }

    return (name) async {
      await (listing ??= list());
      final cached = downloads[name];
      if (cached != null) {
        try {
          final payload = await _getBlob(name, token, folder, cached: cached);
          _transferredBlock();
          return payload;
        } on FormatException {
          // Refresh an expired link or a file replaced during the restore.
          downloads.remove(name);
        }
      }
      final payload = await _getBlob(name, token, folder);
      _transferredBlock();
      return payload;
    };
  }

  Future<String> _getBlob(String name, String token, String? folder, {String? cached}) async {
    if (folder == null) {
      final file = cached == null
          ? await _findGoogleDriveBackup(token, name: name)
          : {'id': cached};
      if (file == null)
        throw FormatException(appMessages.driveFileMissing);
      final response = await _googleDriveRequest(
        'GET',
        Uri.https('www.googleapis.com', '/drive/v3/files/${file['id']}', {
          'alt': 'media',
        }),
        token: token,
      );
      if (response.statusCode != 200)
        throw FormatException(
          appMessages.driveFileDownloadFailed,
        );
      return response.text;
    } else {
      final file = cached == null
          ? await _findOneDriveBackup(token, folder, name: name)
          : {'@microsoft.graph.downloadUrl': cached};
      final url = Uri.tryParse(
        file?['@microsoft.graph.downloadUrl']?.toString() ?? '',
      );
      if (url == null || url.scheme != 'https' || url.host.isEmpty)
        throw FormatException(appMessages.oneDriveFileMissing);
      final response = await http
          .get(url)
          .timeout(const Duration(minutes: 1));
      if (response.statusCode != 200)
        throw FormatException(appMessages.oneDriveFileDownloadFailed);
      return utf8.decode(response.bodyBytes);
    }
  }

  CloudWriter _blockWriter(String token, BackupInventory inventory, [String? folder]) =>
      (hash, read) => _putBlob('ReadCon-block-$hash.json', read, token, folder, inventory);

  Future<void> _resolveCloudAudio(
    Map<String, dynamic> data,
    LoadBlock read,
  ) async {
    if (data['schema'] == 5) {
      Future<String> block(String hash) => read('ReadCon-block-$hash.json');
      Future<Map<String, dynamic>> restore(Object? ref) => CloudJsonCache.restore(ref, block);
      data['flashcardDecks'] = [
        for (final ref in data.remove('deckBlocks') as List) await restore(ref),
      ];
      Future<void> expand(Map<String, dynamic> node) async {
        final children = node['children'] as List? ?? [];
        for (final (i, child) in children.indexed) {
          if (child is! Map<String, dynamic>) continue;
          if (!child.containsKey('pageBlock')) {
            await expand(child);
            continue;
          }
          final body = await restore(child['pageBlock']);
          if (child.containsKey('versionBlocks')) {
            body['versions'] = [
              for (final ref in child['versionBlocks'] as List) await restore(ref),
            ];
          }
          children[i] = body;
        }
      }
      if (data.containsKey('notebookBlock')) {
        final notes = await restore(data.remove('notebookBlock'));
        await expand(notes);
        data['notebooks'] = notes;
      }
      for (final book in data['books'] as List) {
        final layers = book.remove('layerBlocks');
        if (layers == null) continue;
        final pages = <String, dynamic>{};
        for (final entry in Map<String, String>.from(layers['pages'] as Map).entries) {
          if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(entry.value)) {
            throw FormatException(appMessages.invalidBlockId);
          }
          final value = verifiedAudioData(await block(entry.value), entry.value);
          pages[entry.key] = jsonDecode(utf8.decode(base64Decode(value)));
        }
        book.addAll(BookPages.combine(layers['order'], pages));
      }
      data['schema'] = 4;
    }
    if (data['schema'] != 3 && data['schema'] != 4) return;
    for (final book in data['books'] as List) {
      for (final note in book['audioNotes'] as List? ?? []) {
        final hash = note['audioHash'];
        if (hash is! String || !RegExp(r'^[a-f0-9]{64}$').hasMatch(hash))
          throw FormatException(appMessages.badAudioReference);
        final name = 'ReadCon-audio-$hash.json';
        final payload = await read(name);
        note['data'] = verifiedAudioData(payload, hash);
      }
    }
    data['schema'] = 2;
  }

  Future<Map<String, dynamic>?> _findGoogleDriveBackup(
    String token, {
    String name = 'ReadCon-backup.json',
  }) async {
    final uri = Uri.https('www.googleapis.com', '/drive/v3/files', {
      'q': "name = '$name' and 'appDataFolder' in parents and trashed = false",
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
    String name = 'ReadCon-backup.json',
    String? fileId,
  }) async {
    final strings = AppLocalizations.of(context)!;
    final media = utf8.encode(payload);
    final metadata = jsonEncode({
      if (fileId == null) 'name': name,
      if (fileId == null) 'mimeType': 'application/json',
      if (fileId == null) 'parents': ['appDataFolder'],
    });
    final path = fileId == null
        ? '/upload/drive/v3/files'
        : '/upload/drive/v3/files/$fileId';
    final multipart = googleDriveMultipart(metadata, media);
    if (multipart != null) {
      final result = await _googleDriveJson(
        fileId == null ? 'POST' : 'PATCH',
        Uri.https('www.googleapis.com', path, {
          'uploadType': 'multipart',
          'fields': 'id,name,modifiedTime,md5Checksum',
        }),
        token,
        body: multipart,
        contentType: 'multipart/related; boundary=$driveMultipartBoundary',
      );
      final id = result['id'];
      if (id is! String || id.isEmpty || (fileId != null && id != fileId)) {
        throw FormatException(appMessages.invalidUploadAck);
      }
      return result;
    }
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
      throw Exception(strings.driveUploadInitError(init.text));
    final uploadLocation = init.location;
    if (uploadLocation == null || uploadLocation.isEmpty)
      throw Exception(strings.driveTransferUrlMissing);
    final session = Uri.parse(uploadLocation);
    return uploadDriveChunks(media, DriveProvider.google, (chunk, range) async {
      final response = await _googleDriveRequest(
        'PUT',
        session,
        token: token,
        body: chunk,
        headers: {'Content-Range': range},
      );
      return (
        status: response.statusCode,
        body: response.text,
        range: response.range,
      );
    });
  }

  bool get _canInstall => kIsWeb && pwaInstallMode() != 'installed';

  Future<void> _showInstall() async {
    await showDialog<void>(
      context: context,
      builder: (_) => const _InstallDialog(),
    );
    if (mounted) setState(() => _installHidden = true);
  }

  Future<void> _checkForUpdates() async {
    await showDialog<void>(
      context: context,
      builder: (_) => PwaUpdateDialog(
        onReady: () {
          if (mounted && !updateAvailable)
            setState(() => updateAvailable = true);
        },
      ),
    );
  }

  Future<void> _refreshPwaUpdateAvailability() async {
    if (pwaUpdateCheckInProgress) return;
    pwaUpdateCheckInProgress = true;
    try {
      final result = await checkForPwaUpdate();
      if (mounted && result == 'available' && !updateAvailable) {
        setState(() => updateAvailable = true);
      }
    } catch (error) {
      debugPrint('ReadCon update check failed: $error');
    } finally {
      pwaUpdateCheckInProgress = false;
    }
  }

  Future<void> _pollPwaUpdateAvailability() async {
    if (updateAvailable) {
      pwaUpdatePollingTimer?.cancel();
      return;
    }
    if (pwaUpdateCheckInProgress) return;
    pwaUpdateCheckInProgress = true;
    try {
      if (await isPwaUpdateAvailable() && mounted) {
        setState(() => updateAvailable = true);
        pwaUpdatePollingTimer?.cancel();
      }
    } catch (error) {
      debugPrint('ReadCon update status check failed: $error');
    } finally {
      pwaUpdateCheckInProgress = false;
    }
  }

  Future<void> _activatePwaUpdate() async {
    try {
      final activated = await activatePwaUpdate();
      if (!activated && mounted) {
        _messages.showTimedNotice(
          SnackBar(content: Text(_appStrings(context).updateCheckFailed)),
        );
      }
    } catch (error) {
      debugPrint('ReadCon update activation failed: $error');
      if (mounted) {
        _messages.showTimedNotice(
          SnackBar(content: Text(_appStrings(context).updateCheckFailed)),
        );
      }
    }
  }

  Future<void> _sendFeedback() async {
    final descriptionController = TextEditingController();
    var category = 'bug';
    var sending = false;
    var formError = '';
    PlatformFile? attachment;
    List<int>? attachmentBytes;

    await showDialog<void>(
      barrierDismissible: false,
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(AppLocalizations.of(context)!.feedbackTitle),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _AppSelect<String>(
                    initialValue: category,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context)!.feedbackCategory,
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'bug',
                        child: Text(AppLocalizations.of(context)!.feedbackBug),
                      ),
                      DropdownMenuItem(
                        value: 'feature',
                        child: Text(
                          AppLocalizations.of(context)!.feedbackFeature,
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'other',
                        child: Text(
                          AppLocalizations.of(context)!.feedbackOther,
                        ),
                      ),
                    ],
                    onChanged: sending
                        ? null
                        : (value) {
                            if (value != null) {
                              setDialogState(() => category = value);
                            }
                          },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descriptionController,
                    enabled: !sending,
                    minLines: 4,
                    maxLines: 7,
                    maxLength: 4000,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context)!
                          .feedbackDescription,
                      hintText: AppLocalizations.of(context)!
                          .feedbackDescriptionHint,
                      alignLabelWithHint: true,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: sending
                        ? null
                        : () async {
                            final files = await FilePicker.pickFiles(
                              type: FileType.custom,
                              allowedExtensions: ['png', 'jpg', 'jpeg', 'webp'],
                            );
                            if (files.isEmpty ||
                                !dialogContext.mounted ||
                                !mounted)
                              return;
                            final file = files.first;
                            final extension = (file.extension ?? '')
                                .toLowerCase();
                            if (![
                              'png',
                              'jpg',
                              'jpeg',
                              'webp',
                            ].contains(extension)) {
                              setDialogState(() {
                                formError = AppLocalizations.of(context)!
                                    .feedbackScreenshotUnsupported;
                              });
                              return;
                            }
                            final imageBytes = await file.readAsBytes();
                            if (!mounted || !dialogContext.mounted) return;
                            if (imageBytes.length > 7 * 1024 * 1024) {
                              setDialogState(() {
                                formError = AppLocalizations.of(context)!
                                    .feedbackScreenshotTooLarge;
                              });
                              return;
                            }
                            setDialogState(() {
                              attachment = file;
                              attachmentBytes = imageBytes;
                              formError = '';
                            });
                          },
                    icon: const Icon(Icons.image_outlined),
                    label: Text(
                      AppLocalizations.of(context)!.feedbackAddScreenshot,
                    ),
                  ),
                  if (attachment != null)
                    Row(
                      children: [
                        const Icon(Icons.attach_file, size: 18),
                        Expanded(
                          child: Text(
                            attachment!.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          tooltip: AppLocalizations.of(context)!
                              .feedbackRemoveScreenshot,
                          onPressed: sending
                              ? null
                              : () => setDialogState(() {
                                  attachment = null;
                                  attachmentBytes = null;
                                }),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                  if (formError.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        formError,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    AppLocalizations.of(context)!.feedbackPrivacyNotice,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: sending ? null : () => Navigator.pop(dialogContext),
              child: Text(_appStrings(context).close),
            ),
            FilledButton.icon(
              onPressed: sending
                  ? null
                  : () async {
                      final description = descriptionController.text.trim();
                      if (description.length < 10) {
                        setDialogState(() {
                          formError = AppLocalizations.of(context)!
                              .feedbackDescriptionRequired;
                        });
                        return;
                      }
                      if (readConFeedbackEndpoint.trim().isEmpty) {
                        setDialogState(() {
                          formError = AppLocalizations.of(context)!
                              .feedbackUnavailable;
                        });
                        return;
                      }

                      setDialogState(() {
                        sending = true;
                        formError = '';
                      });
                      int? failureStatusCode;
                      try {
                        final request =
                            http.MultipartRequest(
                                'POST',
                                Uri.parse(readConFeedbackEndpoint.trim()),
                              )
                              ..fields['category'] = category
                              ..fields['description'] = description
                              ..fields['platform'] = kIsWeb
                                  ? 'Web/PWA (${defaultTargetPlatform.name})'
                                  : defaultTargetPlatform.name
                              ..fields['appVersion'] = readConVersionLabel(
                                _appStrings(context), Uri.base,
                              )
                              ..fields['website'] = '';

                        final selectedAttachment = attachment;
                        final selectedAttachmentBytes = attachmentBytes;
                        if (selectedAttachment != null &&
                            selectedAttachmentBytes != null) {
                          request.files.add(
                            http.MultipartFile.fromBytes(
                              'attachment',
                              selectedAttachmentBytes,
                              filename: selectedAttachment.name,
                            ),
                          );
                        }

                        final response = await request.send().timeout(
                          const Duration(seconds: 45),
                        );
                        final responseBody = await response.stream
                            .bytesToString();
                        if (response.statusCode < 200 ||
                            response.statusCode >= 300) {
                          failureStatusCode = response.statusCode;
                          debugPrint(
                            'Feedback endpoint returned ${response.statusCode}: $responseBody',
                          );
                          throw StateError(
                            'Feedback endpoint rejected the request.',
                          );
                        }

                        if (!mounted || !dialogContext.mounted) return;
                        Navigator.pop(dialogContext);
                        _messages.showTimedNotice(
                          SnackBar(
                            content: Text(
                              responseBody.trim().startsWith('{') &&
                                      jsonDecode(responseBody)['attachmentFailed'] == true
                                  ? _appStrings(context).feedbackAttachmentFailed
                                  : _appStrings(context).feedbackSent,
                            ),
                          ),
                        );
                      } catch (error) {
                        debugPrint(
                          'ReadCon feedback submission failed: $error',
                        );
                        if (!mounted || !dialogContext.mounted) return;
                        final statusCode = failureStatusCode;
                        setDialogState(() {
                          sending = false;
                          formError = statusCode == null
                              ? AppLocalizations.of(context)!.feedbackSendFailed
                              : AppLocalizations.of(context)!
                                    .feedbackSendFailedStatus(statusCode);
                        });
                      }
                    },
              icon: sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_outlined),
              label: Text(AppLocalizations.of(context)!.feedbackSend),
            ),
          ],
        ),
      ),
    );
    descriptionController.dispose();
  }

  bool get _restoreBlocked => _split || _paneBusy || tab == 3 ||
      !(ModalRoute.of(context)?.isCurrent ?? true);

  void _deferDownload(PreferencesStore prefs, bool oneDrive) {
    _showDriveStatus(_DriveStatus.idle, oneDrive: oneDrive);
    _syncNotice(_split ? appMessages.closeSplitSync : appMessages.libraryBusy);
    final schedule = oneDrive ? _oneSchedule : _driveSchedule;
    schedule.schedule(
      prefs.getInt(oneDrive ? DriveSchedule.oneDriveKey : DriveSchedule.key),
      () => unawaited(oneDrive ? _syncOneDrive(interactiveAuth: false)
          : _syncGoogleDrive(interactiveAuth: false)),
      busy: () => mounted && (_restoreBlocked || _busy()),
    );
  }

  Future<void> _applyCloudBackup(
    Map<String, dynamic> data,
    int checkpoint, {
    bool local = false,
    String? provider,
    String? remoteTag,
    ReadingDelta? delta,
    LoadBlock? loadBlock,
  }) async {
    final message =
        appMessages.libraryBusy;
    // A page may still be producing editor updates while a download is in flight.
    bool canApply() =>
        mounted &&
        !_split &&
        !_paneBusy &&
        (local || tab != 3) &&
        _localWrites.isCurrent(checkpoint) &&
        (ModalRoute.of(context)?.isCurrent ?? true);
    if (!canApply()) throw StateError(message);
    final bookPayloads = (data['books'] as List)
        .map((value) => Map<String, dynamic>.from(value as Map))
        .toList();
    final previousDocumentIds = <String>{
      for (final book in books) book.storageId,
      for (final b in books)
        for (final note in b.audioNotes)
          if (note.blobId?.startsWith('audio-doc-') == true) note.blobId!,
      for (final book in books)
        if (book.pdfOutputStorageId != null) book.pdfOutputStorageId!,
    };
    final restoredUnreadableDecks =
        (data['unreadableDeckEntries'] as List? ?? [])
            .map((value) => value.toString())
            .toList();
    final restoredDecks = _study.decode(
      data['flashcardDecks'] as List?,
      unreadableEntries: restoredUnreadableDecks,
    );
    final restoredDailyMinutes = _decodeReadingMinutesByDay(
      data['readingMinutesByDay'],
    );
    var restoredMinutes = (data['minutes'] as num?)?.toInt() ?? 0;
    final remoteGoal = (data['goal'] as num?)?.toInt() ?? 20;
    final days = List<String>.from(data['readingDays'] as List? ?? []);
    final folderNames = (data['readingFolders'] as List? ?? [])
        .whereType<String>();
    final restoredCatalogs = (data['catalogs'] as List? ?? [])
        .map((value) => value.toString())
        .toList();
    final display = syncedDisplayPreferences(data['displayPreferences']);
    final preferences = data['preferences'] is Map
        ? AppPreferences.fromJson(
            Map<String, dynamic>.from(data['preferences'] as Map),
          )
        : null;
    final incoming = withInbox(restoredDecks);
    final prefs = await PreferencesStore.getInstance();
    final notebookData = _decodeNotebookBackup(data) ??
        await _NotebooksPageState.expanded(prefs);
    final restored = await _restoreBooksFromPayload(bookPayloads, loadBlock);
    final history = _openingHistory.merged(data['bookOpenedAt'], restored);
    final restoredFolders = ReadingFolders.restore(folderNames, restored);
    try {
      final sync = <String, Object?>{};
      if (provider != null) {
        final remote = ReadingSnapshot(restored, restoredDailyMinutes);
        final revision = (prefs.getInt('readcon_local_revision') ?? 0) + 1;
        // Commit the remote baseline with the library. A merged reading
        // delta remains pending until its upload succeeds.
        final synced = revision;
        sync['${provider}_checksum'] = remoteTag;
        sync['${provider}_synced_revision'] = synced;
        sync['${provider}_reading_base'] = remote.encode(synced);
        if (delta != null) {
          if (!remote.unique) throw StateError(appMessages.invalidBook);
          restoredMinutes += delta.apply(restored, restoredDailyMinutes, days);
          sync['readcon_local_revision'] = synced + 1;
        }
      }
      for (final b in restored) {
        for (final note in b.audioNotes) {
          await note.store();
        }
      }
      if (!canApply()) throw StateError(message);
      // Edits made during a long restore may still be inside the editor's
      // snapshot timer or the Dart debounce, outside the local write queue.
      _notebookKey.currentState?.flush();
      _checkNotebookExport();
      await _localWrites.run(() async {
        final layers = <String,Object?>{
          for (final old in books) for (final key in BookPages.of(old).keys(old)) key: null,
        };
        final snapshots = [
          for (final book in restored) BookPages.of(book).prepare(book, layers, _digests),
        ];
        await prefs.writeBatch({
          ...layers,
          ..._notebookBatch(prefs, notebookData, bookPayloads, restored),
          for (final b in [...books, ...restored]) 'readcon_position:${b.storageId}': null,
          'books': snapshots.map((b) => b.row).toList(),
          if (kIsWeb) 'readcon_headers': incoming.map((d) => d.header()).toList(),
          'flashcard_decks': [
            ...incoming.map(encodeLocalDeck),
            ...restoredUnreadableDecks,
          ],
          'schemaVersion': StudySchema.version,
          'readcon_document_storage_version': 2,
          'readingFolders': restoredFolders.toList(),
          'catalogs': restoredCatalogs,
          'readingDays': days,
          'readingMinutesByDay': jsonEncode(restoredDailyMinutes),
          'minutes': restoredMinutes,
          'goal': remoteGoal > 0 ? remoteGoal : 20,
          ...display,
          ...history.fields,
          if (preferences != null)
            'readcon_appearance_preferences': jsonEncode(preferences.toJson()),
          ..._nextRevision(prefs),
          ...sync,
        });
        for (final snapshot in snapshots) { snapshot.commit(); }
      });
    } catch (_) {
      for (final book in restored) {
        for (final note in book.audioNotes) {
          await note.release();
        }
        if (!previousDocumentIds.contains(book.storageId)) {
          await DocumentStorage.delete(book.storageId);
        }
        final output = book.pdfOutputStorageId;
        if (output != null && !previousDocumentIds.contains(output)) {
          await DocumentStorage.delete(output);
        }
      }
      rethrow;
    }
    if (!mounted) return;
    setState(() {
      if (notebookData != null) _notebookKey = GlobalKey();
      _unreadableBookEntries.clear();
      _readingPath = '';
      _readingFolders
        ..clear()
        ..addAll(restoredFolders);
      books
        ..clear()
        ..addAll(restored);
      _newAnnotations = _countNewAnnotations();
      flashcardDecks
        ..clear()
        ..addAll(incoming);
      _openingHistory = history;
      _bookOrder = _parseBookOrder(display[_bookOrderKey]) ?? _bookOrder;
      _restoredDeckOrder = display[_deckOrderKey] as int?;
      _savedDeckOrder = incoming.toList();
      _unreadableDeckEntries
        ..clear()
        ..addAll(restoredUnreadableDecks);
      _libraryLoadFailed = false;
      _warningText = restoredUnreadableDecks.isNotEmpty
          ? (s) => s.unreadableRecordsPreserved
          : null;
      minutes = restoredMinutes;
      dailyGoal = remoteGoal > 0 ? remoteGoal : 20;
      readingMinutesByDay
        ..clear()
        ..addAll(restoredDailyMinutes);
      readingDays
        ..clear()
        ..addAll(days);
      catalogs
        ..clear()
        ..addAll(restoredCatalogs);
    });
    _refreshStudyProgress();
    if (preferences != null) await widget.onPreferencesChanged(preferences);
    if (local) {
      _scheduleGoogleDriveSync(prefs);
      _scheduleOneDriveSync(prefs);
    }
    for (final book in restored) {
      previousDocumentIds.remove(book.storageId);
      previousDocumentIds.remove(book.pdfOutputStorageId);
    }
    for (final id in previousDocumentIds) {
      try {
        await DocumentStorage.delete(id);
      } catch (error) {
        debugPrint('Backup cleanup: $error');
      }
    }
  }

  Future<void> _syncGoogleDrive({bool interactiveAuth = true}) async {
    if (!mounted) return;
    if (_driveQueued) {
      if (interactiveAuth) _syncNotice(_driveStatus == _DriveStatus.syncing
          ? _driveProgress : appMessages.driveQueued);
      if (!interactiveAuth) _driveFollowUp = true;
      return;
    }
    _driveQueued = true;
    _refreshCloud(_cloudDescription);
    _driveSchedule.cancel();
    try {
      await _cloudSync.run(() => _syncGoogleDriveNow(interactiveAuth));
    } finally {
      _driveQueued = false;
      _refreshCloud(_cloudDescription);
      if (_driveFollowUp && mounted) {
        _driveFollowUp = false;
        final prefs = await PreferencesStore.getInstance();
        if (prefs.getInt('readcon_local_revision') !=
            prefs.getInt('readcon_google_drive_synced_revision')) {
          _scheduleGoogleDriveSync(prefs);
        }
      }
    }
  }

  Future<void> _syncGoogleDriveNow(
    bool interactiveAuth, {
    bool retry = false,
  }) async {
    if (!mounted) return;
    try {
      if (_backupBlocked) {
        throw StateError(
          _appStrings(context).librarySyncBlocked,
        );
      }
      final prefs = await PreferencesStore.getInstance();
      if (!mounted) return;
      final clientId = googleDriveWebClientId.trim();
      if (clientId.isEmpty) {
        throw StateError(AppLocalizations.of(context)!.driveWebClientMissing);
      }
      if (!interactiveAuth &&
          (prefs.getInt(DriveSchedule.key) == 0 ||
              prefs.getBool('readcon_google_drive_linked') != true))
        return;
      _showDriveStatus(_DriveStatus.syncing);
      _phase(appMessages.driveConnecting);
      final token = await getGoogleDriveToken(
        clientId,
        interactiveAuth && !retry,
      );
      if (!mounted) return;
      if (token.isEmpty) {
        if (!interactiveAuth || retry) throw _DriveAuthorizationExpired();
        throw StateError(AppLocalizations.of(context)!.driveTapToAuthorize);
      }
      _phase(appMessages.driveComparing);
      if (prefs.getBool('readcon_google_drive_linked') != true) {
        await prefs.setBool('readcon_google_drive_linked', true);
      }
      if (!mounted) return;
      final remoteData = await _findGoogleDriveBackup(token);
      if (!mounted) return;
      final remoteExists = remoteData != null;
      final remoteTag =
          remoteData?['md5Checksum']?.toString() ??
          remoteData?['modifiedTime']?.toString();
      final lastTag = prefs.getString('readcon_google_drive_checksum');
      final checkpoint = await _driveCheckpoint();
      if (!mounted) return;
      if (!_localWrites.isCurrent(checkpoint)) throw StateError(appMessages.libraryBusy);
      final localRevision = prefs.getInt('readcon_local_revision') ?? 0;
      final lastRevision = prefs.getInt('readcon_google_drive_synced_revision');
      late final reading = ReadingSnapshot(books, readingMinutesByDay);
      final delta = lastRevision == localRevision || lastTag == null ||
          remoteTag == null || lastTag == remoteTag ? null : reading.changes(
        prefs.getString('readcon_google_drive_reading_base'), lastRevision,
        prefs.getInt('readcon_content_revision'), localRevision,
      );
      final localChanged = lastRevision == null
          ? localRevision > 0 ||
                books.isNotEmpty ||
                prefs.getString(_NotebooksPageState.storageKey) != null ||
                flashcardDecks.any(
                  (deck) =>
                      (!deck.inbox && deck.name != 'Default') ||
                      deck.cardCount > 0,
                ) ||
                _readingFolders.isNotEmpty ||
                catalogs.isNotEmpty ||
                minutes > 0 ||
                readingDays.isNotEmpty ||
                readingMinutesByDay.isNotEmpty ||
                _unreadableDeckEntries.isNotEmpty
          : localRevision != lastRevision;
      final remoteChanged =
          remoteExists && (lastTag == null || remoteTag != lastTag);
      var direction = '';
      if (remoteData != null && localChanged && remoteChanged && delta == null) {
        if (!interactiveAuth) {
          _showDriveStatus(_DriveStatus.failed);
          if (mounted) {
            _messages.showTimedNotice(
              SnackBar(content: Text('${_appStrings(context).googleDriveLabel} · ${_appStrings(context).automaticConflict}')),
            );
          }
          return;
        }
        final choice = await showSyncConflictDialog(
          context,
          localTime: prefs.getString('readcon_local_modified_at'),
          cloudTime: remoteData['modifiedTime']?.toString(),
        );
        if (!mounted) return;
        direction = choice ?? 'cancel';
      } else if (remoteExists && remoteChanged) {
        direction = 'remote';
      } else if (localChanged || !remoteExists) {
        direction = 'local';
      } else {
        direction = 'none';
      }
      if (direction == 'cancel') {
        _showDriveStatus(_DriveStatus.failed);
        return;
      }
      if (direction == 'none') {
        _showDriveStatus(
          _DriveStatus.done,
          label: _appStrings(context).driveAlreadySynced,
        );
        return;
      }
      if (direction == 'remote') {
        if (!mounted) return;
        if (_restoreBlocked) {
          _deferDownload(prefs, false);
          return;
        }
        _phase(appMessages.driveReceiving);
        final fileId = remoteData!['id']?.toString();
        if (fileId == null || fileId.isEmpty)
          throw FormatException(
            AppLocalizations.of(context)!.invalidDriveBackupId,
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
            AppLocalizations.of(context)!.driveDownloadError(response.text),
          );
        final data = StudySchema.migrate(
          jsonDecode(response.text) as Map<String, dynamic>,
        );
        final read = _blobReader(token);
        await _resolveCloudAudio(data, read);
        if (!mounted) return;
        if (data['schema'] != 2 || data['books'] is! List)
          throw FormatException(
            AppLocalizations.of(context)!.driveBackupIncompatible,
          );
        await _applyCloudBackup(
          data, checkpoint, provider: 'readcon_google_drive',
          remoteTag: remoteTag, delta: delta,
          loadBlock: (hash) => read('ReadCon-block-$hash.json'),
        );
      } else {
        final baseline = reading.encode(localRevision);
        _phase(appMessages.driveListing);
        final inventory = await _blobNames(token);
        _phase(appMessages.driveSending);
        final count = _annotationKeys;
        final payload = jsonEncode(
          await _backupPayload(
            audio: (note) => _cloudNote(note, token, inventory),
            saveBlock: _blockWriter(token, inventory),
          ),
        );
        if (!mounted) return;
        if (!_localWrites.isCurrent(checkpoint)) throw StateError(appMessages.libraryBusy);
        // A large block upload may have taken minutes. A decision made
        // against the old manifest cannot authorize replacing a newer one.
        final latest = await _findGoogleDriveBackup(token);
        if (!mounted) return;
        if (!_localWrites.isCurrent(checkpoint)) throw StateError(appMessages.libraryBusy);
        if (latest?['id'] != remoteData?['id'] ||
            latest?['md5Checksum'] != remoteData?['md5Checksum'] ||
            latest?['modifiedTime'] != remoteData?['modifiedTime']) {
          if (interactiveAuth && !retry && latest != null) {
            await _syncGoogleDriveNow(true, retry: true);
            return;
          }
          throw StateError(appMessages.changedBackup);
        }
        _phase(appMessages.driveFinishing);
        final uploaded = await _uploadGoogleDriveBackup(
          token,
          payload,
          fileId: remoteData?['id']?.toString(),
        );
        await _recordBackup(count);
        final tag =
            uploaded['md5Checksum']?.toString() ??
            uploaded['modifiedTime']?.toString();
        await prefs.writeBatch({
          'readcon_google_drive_checksum': tag,
          'readcon_google_drive_synced_revision': localRevision,
          'readcon_google_drive_reading_base': baseline,
        });
        await _cleanupBackup(prefs, inventory, token, uploaded, interactiveAuth);
      }
      if (mounted && direction == 'remote' && delta != null) {
        if (!retry) {
          await _syncGoogleDriveNow(interactiveAuth, retry: true);
          return;
        }
        _driveFollowUp = true;
      }
      if (!mounted) return;
      final strings = _appStrings(context);
      _showDriveStatus(
        _DriveStatus.done,
        label: direction == 'remote'
            ? strings.driveLibraryDownloaded
            : strings.driveLibraryUploaded,
      );
    } on _DriveAuthorizationExpired {
      if (!retry && mounted && _driveStatus == _DriveStatus.syncing) {
        await _syncGoogleDriveNow(interactiveAuth, retry: true);
        return;
      }
      _driveSchedule.cancel();
      _showDriveStatus(_DriveStatus.reconnect);
    } catch (e) {
      if (mounted) {
        final progress = _driveProgress;
        _showDriveStatus(_DriveStatus.failed);
        if (_driveTimedOut(e)) {
          _syncNotice('$progress · ${appMessages.errorTimeout}');
          return;
        }
        if (!interactiveAuth) return;
        final details = e.toString().toLowerCase();
        final message =
            details.contains('invalid_client') ||
                details.contains('invalid client')
            ? AppLocalizations.of(context)!.driveContactSupport
            : AppLocalizations.of(context)!.driveSyncError(errorText(e));
        _messages.showTimedNotice(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted && _driveStatus == _DriveStatus.syncing) {
        _showDriveStatus(_DriveStatus.idle);
      }
    }
  }

  Future<_DriveResponse> _oneDriveRequest(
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
      final streamed = await client
          .send(request)
          .timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamed)
          .timeout(const Duration(seconds: 60));
      if (response.statusCode == 401) {
        forgetOneDriveToken(token);
        throw _DriveAuthorizationExpired();
      }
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

  Future<String> _oneDriveAppFolder(String token) async {
    final uri = Uri.https(
      'graph.microsoft.com',
      '/v1.0/me/drive/special/approot',
    );
    final response = await _oneDriveRequest('GET', uri, token: token);
    if (response.statusCode != 200)
      throw Exception(appMessages.oneDriveAppFolderMissing);
    final folder = jsonDecode(response.text);
    if (folder is! Map || folder['id'] is! String || folder['folder'] is! Map) {
      throw FormatException(appMessages.invalidOneDriveAppFolder);
    }
    return folder['id'] as String;
  }

  Future<Map<String, dynamic>?> _findOneDriveBackup(
    String token,
    String folderId, {
    String name = 'ReadCon-backup.json',
  }) async {
    final uri = Uri.https(
      'graph.microsoft.com',
      '/v1.0/me/drive/items/$folderId:/$name',
      {
        '\$select':
            'id,name,eTag,lastModifiedDateTime,@microsoft.graph.downloadUrl',
      },
    );
    final response = await _oneDriveRequest('GET', uri, token: token);
    if (response.statusCode == 404) return null;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(response.text);
    }
    final decoded = jsonDecode(response.text);
    if (decoded is! Map) {
      throw FormatException(appMessages.invalidOneDriveResponse);
    }
    return Map<String, dynamic>.from(decoded);
  }

  Future<Map<String, dynamic>> _uploadOneDriveBackup(
    String token,
    String payload, {
    String name = 'ReadCon-backup.json',
    required String folderId,
    String? etag,
    String? fileId,
  }) async {
    final strings = AppLocalizations.of(context)!;
    final media = utf8.encode(payload);
    final path = '/v1.0/me/drive/items/$folderId:/$name:';
    final headers = {if (etag != null && etag.isNotEmpty) 'If-Match': etag};
    if (media.length > driveChunkSize) {
      final item = fileId == null ? path : '/v1.0/me/drive/items/$fileId';
      final init = await _oneDriveRequest(
        'POST',
        Uri.https('graph.microsoft.com', '$item/createUploadSession'),
        token: token,
        headers: headers,
        body: utf8.encode(
          jsonEncode({
            'item': {
              '@microsoft.graph.conflictBehavior': fileId == null
                  ? 'fail'
                  : 'replace',
            },
          }),
        ),
      );
      if (init.statusCode == 412 || init.statusCode == 409) {
        throw StateError(strings.oneDriveConcurrentChange);
      }
      if (init.statusCode != 200 && init.statusCode != 201) {
        throw Exception(strings.driveUploadInitError(init.text));
      }
      final url = Uri.tryParse(
        jsonDecode(init.text)['uploadUrl']?.toString() ?? '',
      );
      if (url == null || url.scheme != 'https' || url.host.isEmpty) {
        throw Exception(strings.driveTransferUrlMissing);
      }
      // The pre-authorized OneDrive URL must not receive the Graph bearer token.
      return uploadDriveChunks(media, DriveProvider.microsoft, (
        chunk,
        range,
      ) async {
        final part = await http
            .put(
              url,
              headers: {
                'Content-Range': range,
                'Content-Type': 'application/octet-stream',
              },
              body: chunk,
            )
            .timeout(const Duration(minutes: 2));
        if (part.statusCode == 412 || part.statusCode == 409) {
          throw StateError(strings.oneDriveConcurrentChange);
        }
        return (
          status: part.statusCode,
          body: utf8.decode(part.bodyBytes, allowMalformed: true),
          range: null,
        );
      });
    }
    final response = await _oneDriveRequest(
      'PUT',
      Uri.https('graph.microsoft.com', '$path/content'),
      token: token,
      body: media,
      contentType: 'application/json',
      headers: headers,
    );
    if (response.statusCode == 412) {
      throw StateError(strings.oneDriveConcurrentChange);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(response.text);
    }
    final decoded = jsonDecode(response.text);
    if (decoded is! Map) {
      throw FormatException(appMessages.invalidOneDriveResponse);
    }
    return Map<String, dynamic>.from(decoded);
  }

  Future<void> _syncOneDrive({bool interactiveAuth = true}) async {
    if (!mounted) return;
    if (_oneQueued) {
      if (interactiveAuth) _syncNotice(_oneStatus == _DriveStatus.syncing
          ? _driveProgress : appMessages.driveQueued);
      if (!interactiveAuth) _oneFollowUp = true;
      return;
    }
    _oneQueued = true;
    _refreshCloud(_cloudDescription);
    _oneSchedule.cancel();
    try {
      await _cloudSync.run(() => _syncOneDriveNow(interactiveAuth));
    } finally {
      _oneQueued = false;
      _refreshCloud(_cloudDescription);
      if (_oneFollowUp && mounted) {
        _oneFollowUp = false;
        final prefs = await PreferencesStore.getInstance();
        if (prefs.getInt('readcon_local_revision') !=
            prefs.getInt('readcon_onedrive_app_synced_revision')) {
          _scheduleOneDriveSync(prefs);
        }
      }
    }
  }

  Future<void> _syncOneDriveNow(
    bool interactiveAuth, {
    bool retry = false,
  }) async {
    if (!mounted) return;
    try {
      if (_backupBlocked) {
        throw StateError(
          _appStrings(context).librarySyncBlocked,
        );
      }
      final prefs = await PreferencesStore.getInstance();
      if (!mounted) return;
      if (!interactiveAuth &&
          (prefs.getInt(DriveSchedule.oneDriveKey) == 0 ||
              prefs.getBool('readcon_onedrive_app_linked') != true))
        return;
      _showDriveStatus(_DriveStatus.syncing, oneDrive: true);
      _phase(appMessages.driveConnecting);
      final token = await _getOneDriveAccessToken(
        interactiveAuth: interactiveAuth && !retry,
      );
      if (!mounted) return;
      if (token.isEmpty) {
        _oneSchedule.cancel();
        _showDriveStatus(_DriveStatus.reconnect, oneDrive: true);
        return;
      }
      _phase(appMessages.driveComparing);
      if (prefs.getBool('readcon_onedrive_app_linked') != true) {
        await prefs.setBool('readcon_onedrive_app_linked', true);
      }
      if (!mounted) return;
      final folderId = await _oneDriveAppFolder(token);
      final remoteData = await _findOneDriveBackup(token, folderId);
      if (!mounted) return;
      final remoteExists = remoteData != null;
      final remoteTag =
          remoteData?['eTag']?.toString() ??
          remoteData?['lastModifiedDateTime']?.toString();
      final lastTag = prefs.getString('readcon_onedrive_app_checksum');
      final checkpoint = await _driveCheckpoint();
      if (!mounted) return;
      if (!_localWrites.isCurrent(checkpoint)) throw StateError(appMessages.libraryBusy);
      final localRevision = prefs.getInt('readcon_local_revision') ?? 0;
      final lastRevision = prefs.getInt('readcon_onedrive_app_synced_revision');
      late final reading = ReadingSnapshot(books, readingMinutesByDay);
      final delta = lastRevision == localRevision || lastTag == null ||
          remoteTag == null || lastTag == remoteTag ? null : reading.changes(
        prefs.getString('readcon_onedrive_app_reading_base'), lastRevision,
        prefs.getInt('readcon_content_revision'), localRevision,
      );
      final localChanged = lastRevision == null
          ? localRevision > 0 ||
                books.isNotEmpty ||
                prefs.getString(_NotebooksPageState.storageKey) != null ||
                flashcardDecks.any(
                  (deck) =>
                      (!deck.inbox && deck.name != 'Default') ||
                      deck.cardCount > 0,
                ) ||
                _readingFolders.isNotEmpty ||
                catalogs.isNotEmpty ||
                minutes > 0 ||
                readingDays.isNotEmpty ||
                readingMinutesByDay.isNotEmpty ||
                _unreadableDeckEntries.isNotEmpty
          : localRevision != lastRevision;
      final remoteChanged =
          remoteExists && (lastTag == null || remoteTag != lastTag);

      var direction = '';
      if (remoteData != null && localChanged && remoteChanged && delta == null) {
        if (!interactiveAuth) {
          _showDriveStatus(_DriveStatus.failed, oneDrive: true);
          if (mounted) {
            _messages.showTimedNotice(
              SnackBar(content: Text('${_appStrings(context).oneDriveLabel} · ${_appStrings(context).automaticConflict}')),
            );
          }
          return;
        }
        final choice = await showSyncConflictDialog(
          context,
          localTime: prefs.getString('readcon_local_modified_at'),
          cloudTime: remoteData['lastModifiedDateTime']?.toString(),
          oneDrive: true,
        );
        if (!mounted) return;
        direction = choice ?? 'cancel';
      } else if (remoteExists && remoteChanged) {
        direction = 'remote';
      } else if (localChanged || !remoteExists) {
        direction = 'local';
      } else {
        direction = 'none';
      }

      if (direction == 'cancel') {
        _showDriveStatus(_DriveStatus.failed, oneDrive: true);
        return;
      }
      if (direction == 'none') {
        _showDriveStatus(
          _DriveStatus.done,
          oneDrive: true,
          label: _appStrings(context).oneDriveAlreadySynced,
        );
        return;
      }

      if (direction == 'remote') {
        if (!mounted) return;
        if (_restoreBlocked) {
          _deferDownload(prefs, true);
          return;
        }
        _phase(appMessages.driveReceiving);
        final url = Uri.tryParse(
          remoteData!['@microsoft.graph.downloadUrl']?.toString() ?? '',
        );
        if (url == null || url.scheme != 'https' || url.host.isEmpty) {
          throw FormatException(appMessages.invalidOneDriveUrl);
        }
        final response = await http
            .get(url)
            .timeout(const Duration(seconds: 60));
        if (!mounted) return;
        if (response.statusCode != 200)
          throw Exception(appMessages.oneDriveDownloadFailure);
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is! Map) {
          throw FormatException(appMessages.oneDriveBadCopy);
        }
        final data = StudySchema.migrate(Map<String, dynamic>.from(decoded));
        final read = _blobReader(token, folderId);
        await _resolveCloudAudio(data, read);
        if (!mounted) return;
        if (data['schema'] != 2 || data['books'] is! List) {
          throw FormatException(
            AppLocalizations.of(context)!.oneDriveBackupIncompatible,
          );
        }

        await _applyCloudBackup(
          data, checkpoint, provider: 'readcon_onedrive_app',
          remoteTag: remoteTag, delta: delta,
          loadBlock: (hash) => read('ReadCon-block-$hash.json'),
        );
      } else {
        final baseline = reading.encode(localRevision);
        _phase(appMessages.driveListing);
        final inventory = await _blobNames(token, folderId);
        _phase(appMessages.driveSending);
        final count = _annotationKeys;
        final payload = jsonEncode(
          await _backupPayload(
            audio: (note) => _cloudNote(note, token, inventory, folder: folderId),
            saveBlock: _blockWriter(token, inventory, folderId),
          ),
        );
        if (!mounted) return;
        if (!_localWrites.isCurrent(checkpoint)) throw StateError(appMessages.libraryBusy);
        _phase(appMessages.driveFinishing);
        final uploaded = await _uploadOneDriveBackup(
          token,
          payload,
          folderId: folderId,
          etag: remoteData?['eTag']?.toString(),
          fileId: remoteData?['id']?.toString(),
        );
        await _recordBackup(count);
        final tag =
            uploaded['eTag']?.toString() ??
            uploaded['lastModifiedDateTime']?.toString();
        await prefs.writeBatch({
          'readcon_onedrive_app_checksum': tag,
          'readcon_onedrive_app_synced_revision': localRevision,
          'readcon_onedrive_app_reading_base': baseline,
        });
        await _cleanupBackup(prefs, inventory, token, uploaded, interactiveAuth, folder: folderId);
      }

      if (mounted && direction == 'remote' && delta != null) {
        if (!retry) {
          await _syncOneDriveNow(interactiveAuth, retry: true);
          return;
        }
        _oneFollowUp = true;
      }
      if (!mounted) return;
      final strings = _appStrings(context);
      _showDriveStatus(
        _DriveStatus.done,
        oneDrive: true,
        label: direction == 'remote'
            ? strings.oneDriveLibraryDownloaded
            : strings.oneDriveLibraryUploaded,
      );
    } on _DriveAuthorizationExpired {
      if (!retry && mounted) {
        await _syncOneDriveNow(interactiveAuth, retry: true);
        return;
      }
      _oneSchedule.cancel();
      _showDriveStatus(_DriveStatus.reconnect, oneDrive: true);
    } catch (error) {
      if (!mounted) return;
      if (_driveTimedOut(error)) {
        final progress = _driveProgress;
        _showDriveStatus(_DriveStatus.failed, oneDrive: true);
        _syncNotice('$progress · ${appMessages.errorTimeout}');
        return;
      }
      final details = error.toString().toLowerCase();
      final reconnect =
          details.contains('readcon_onedrive_login_required') ||
          details.contains('readcon_onedrive_auth_required') ||
          details.contains('interaction_required') ||
          details.contains('login_required');
      if (reconnect) _oneSchedule.cancel();
      _showDriveStatus(
        reconnect ? _DriveStatus.reconnect : _DriveStatus.failed,
        oneDrive: true,
      );
      if (interactiveAuth && !reconnect) {
        final strings = _appStrings(context);
        final message = microsoftOneDriveWebClientId.trim().isEmpty
            ? strings.oneDriveClientMissing
            : strings.oneDriveSyncError;
        _messages.showTimedNotice(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted && _oneStatus == _DriveStatus.syncing) {
        _showDriveStatus(_DriveStatus.idle, oneDrive: true);
      }
    }
  }

  Future<void> _assignCollection(Book book) async {
    final strings = _appStrings(context);
    var name = book.collection;
    final names =
        books
            .map((b) => b.collection)
            .where((n) => n.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    final next = await showDialog<String>(
      barrierDismissible: false,
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(strings.bookCollection),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              initialValue: name,
              onChanged: (v) => name = v.trim(),
              decoration: InputDecoration(labelText: strings.bookCollection),
            ),
            for (final n in names)
              ListTile(title: Text(n), onTap: () => Navigator.pop(ctx, n)),
            TextButton(
              onPressed: () => Navigator.pop(ctx, ''),
              child: Text(strings.noCollection),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, name),
            child: Text(strings.saveButton),
          ),
        ],
      ),
    );
    if (next == null || next == book.collection || !mounted) return;
    final old = book.collection;
    setState(() => book.collection = next);
    try {
      await _save();
    } catch (e) {
      book.collection = old;
      if (mounted) {
        setState(() {});
        _messages.showTimedNotice(SnackBar(content: Text(errorText(e))));
      }
    }
  }

  void _bookMenu(Book b) => showModalBottomSheet(
    context: context,
    builder: (c) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            enabled: !_libraryLoadFailed && !_editingFolders,
            leading: const Icon(Icons.drive_file_move_outline),
            title: Text(
              _appStrings(context).uiMoveToFolder,
            ),
            subtitle: Text(
              b.folderPath.isEmpty
                  ? _appStrings(context).rootFolder
                  : b.folderPath,
            ),
            onTap: () {
              Navigator.pop(c);
              _moveReadingBook(b);
            },
          ),
          ListTile(
            leading: const Icon(Icons.collections_bookmark_outlined),
            title: Text(_appStrings(context).bookCollection),
            subtitle: Text(
              b.collection.isEmpty
                  ? _appStrings(context).noCollection
                  : b.collection,
            ),
            onTap: () {
              Navigator.pop(c);
              _assignCollection(b);
            },
          ),
          ListTile(
            leading: const Icon(Icons.edit_note),
            title: Text(AppLocalizations.of(context)!.bookAnnotationsTitle),
            onTap: () {
              Navigator.pop(c);
              _note(b);
            },
          ),
          ListTile(
            enabled: !_libraryLoadFailed,
            leading: const Icon(Icons.delete_outline),
            title: Text(AppLocalizations.of(context)!.removeFromLibraryTitle),
            onTap: () async {
              if (_libraryLoadFailed || !books.contains(b)) {
                Navigator.pop(c);
                return;
              }
              final index = books.indexOf(b);
              setState(() => books.removeAt(index));
              try {
                await _localWrites.run(() => _saveNow(scheduleSync: true, removed: b));
              } catch (error) {
                if (mounted) {
                  setState(
                    () => books.insert(math.min(index, books.length), b),
                  );
                  _messages.showTimedNotice(
                    SnackBar(content: Text(_appStrings(context).uiCouldNotRemoveBook(errorText(error)))),
                  );
                }
                return;
              }
              await DocumentStorage.delete(b.storageId);
              for (final a in b.audioNotes) {
                await a.release();
              }
              if (b.pdfOutputStorageId != null) {
                await DocumentStorage.delete(b.pdfOutputStorageId!);
              }
              if (c.mounted) Navigator.pop(c);
            },
          ),
        ],
      ),
    ),
  );
  void _note(Book b) => _editBookNote(context, b, _save);

}

Widget libraryList({
  required List<Widget> header,
  required int folderCount,
  required IndexedWidgetBuilder folderBuilder,
  required int bookCount,
  required IndexedWidgetBuilder bookBuilder,
}) => ListView.builder(
  padding: _pagePadding,
  itemCount: header.length + folderCount + bookCount,
  itemBuilder: (context, i) {
    if (i < header.length) return header[i];
    final index = i - header.length;
    if (index < folderCount) return folderBuilder(context, index);
    return bookBuilder(context, index - folderCount);
  },
);

Widget libraryBookCard(BuildContext context, Book b, String path, {
  required VoidCallback? toggle,
  required VoidCallback menu,
  required VoidCallback open,
}) {
  final progress = _appStrings(context).readProgress(
    b.ext.toUpperCase(), (b.progress * 100).round(),
  );
  return Card(
    key: ObjectKey(b),
    margin: const EdgeInsets.only(bottom: 10),
    child: ListTile(
      contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 8, 4, 8),
      titleAlignment: ListTileTitleAlignment.center,
      leading: b.ext == 'pdf'
          ? _PdfBookCover(storageId: b.storageId)
          : Container(
              width: 48,
              height: 58,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                _bookIcon(b.ext),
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
          Text(progress),
          const SizedBox(height: 5),
          LinearProgressIndicator(
            value: b.progress,
            minHeight: 3,
            semanticsLabel: progress,
          ),
          if (b.folderPath != path)
            Text(
              b.folderPath,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
      minTileHeight: 76,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _FavoriteButton(
            b.favorite,
            toggle,
          ),
          IconButton(
            tooltip: MaterialLocalizations.of(context).moreButtonTooltip,
            icon: const Icon(Icons.more_vert),
            onPressed: menu,
          ),
        ],
      ),
      onTap: open,
    ),
  );
}

IconData _bookIcon(String e) => e == 'pdf'
      ? Icons.picture_as_pdf
      : e == 'cbz'
      ? Icons.collections_bookmark
      : e == 'epub'
      ? Icons.auto_stories
      : Icons.description;

class _PdfBookCover extends StatefulWidget {
  const _PdfBookCover({required this.storageId});

  final String storageId;

  @override
  State<_PdfBookCover> createState() => _PdfBookCoverState();
}

class _PdfBookCoverState extends State<_PdfBookCover> {
  static final Map<String, Future<Uint8List?>> _cache = {};
  static Future<void> _queue = Future<void>.value();

  late Future<Uint8List?> _cover;

  @override
  void initState() {
    super.initState();
    _cover = _load(widget.storageId);
  }

  @override
  void didUpdateWidget(covariant _PdfBookCover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.storageId != widget.storageId) {
      _cover = _load(widget.storageId);
    }
  }

  static Future<T> _serialize<T>(Future<T> Function() task) {
    final result = Completer<T>();
    _queue = _queue.then((_) async {
      try {
        result.complete(await task());
      } catch (error, stackTrace) {
        result.completeError(error, stackTrace);
      }
    });
    return result.future;
  }

  static Future<Uint8List?> _load(String storageId) {
    final cached = _cache.remove(storageId);
    if (cached != null) {
      _cache[storageId] = cached;
      return cached;
    }
    late final Future<Uint8List?> future;
    future = _serialize<Uint8List?>(() async {
      PdfDocument? document;
      ui.Image? image;
      try {
        ({String? revision, Uint8List? bytes})? cover;
        try {
          cover = await DocumentStorage.coverInfo(storageId);
          if (cover.bytes != null) return cover.bytes;
        } catch (_) {
          // A derived cache is optional; failure must not hide the book.
        }
        await pdfStartup.ready();
        final fileSize = await DocumentStorage.length(storageId);
        document = kIsWeb
            ? await PdfDocument.openData(
                await DocumentStorage.readAll(storageId),
                sourceName: storageId,
                maxSizeToCacheOnMemory: 2 * 1024 * 1024,
              )
            : await PdfDocument.openCustom(
                fileSize: fileSize,
                sourceName: storageId,
                read: (buffer, position, size) => DocumentStorage.readRange(
                  storageId,
                  buffer,
                  position,
                  size,
                ),
                maxSizeToCacheOnMemory: 2 * 1024 * 1024,
              );
        if (document.pages.isEmpty) return null;
        final page = await document.pages.first.ensureLoaded();
        const width = 180.0;
        final height = (width * page.height / page.width).clamp(1.0, 320.0);
        image = await page.renderForDisplay(
          fullWidth: width,
          fullHeight: height,
          pixelSizeThreshold: 60000,
        );
        if (image == null) return null;
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        if (png == null) return null;
        final bytes = png.buffer.asUint8List(
          png.offsetInBytes,
          png.lengthInBytes,
        );
        if (cover != null) {
          try {
            await DocumentStorage.writeCover(storageId, cover.revision, bytes);
          } catch (_) {
            // Quota or a concurrent delete must not prevent displaying it.
          }
        }
        return bytes;
      } catch (error) {
        debugPrint('Could not render PDF cover for $storageId: $error');
        return null;
      } finally {
        image?.dispose();
        await document?.dispose();
      }
    }).then((bytes) {
      if (identical(_cache[storageId], future)) {
        _cache.remove(storageId);
      }
      return bytes;
    }, onError: (Object error, StackTrace trace) {
      if (identical(_cache[storageId], future)) _cache.remove(storageId);
      debugPrint('Could not load PDF cover for $storageId: $error');
      return null;
    });
    _cache[storageId] = future;
    if (_cache.length > 48) _cache.remove(_cache.keys.first);
    return future;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 48,
      height: 58,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: FutureBuilder<Uint8List?>(
          future: _cover,
          builder: (context, snapshot) {
            final bytes = snapshot.data;
            if (bytes == null) {
              return ColoredBox(
                color: colorScheme.primaryContainer,
                child: Icon(
                  Icons.picture_as_pdf,
                  color: colorScheme.primary,
                ),
              );
            }
            return Image.memory(
              bytes,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => ColoredBox(
                color: colorScheme.primaryContainer,
                child: Icon(
                  Icons.picture_as_pdf,
                  color: colorScheme.primary,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

Future<void> _editBookNote(BuildContext context, Book book, Future<void> Function() save) async {
  var draft = book.note;
  var busy = false, failed = false;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, update) => PopScope(
        canPop: !busy,
        child: AlertDialog(
          title: Text(_appStrings(ctx).bookNotesTitle),
          content: TextFormField(
            initialValue: draft,
            maxLines: 6,
            readOnly: busy,
            onChanged: (value) => draft = value,
            decoration: InputDecoration(
              hintText: _appStrings(ctx).noteInputHint,
              errorText: failed ? _appStrings(context).uiCouldNotSaveTryAgain : null,
            ),
          ),
          actions: [
            TextButton(onPressed: busy ? null : () => Navigator.pop(ctx), child: Text(_appStrings(ctx).cancel)),
            FilledButton(
              onPressed: busy ? null : () async {
                if (busy) return;
                update(() => busy = true);
                final original = book.note;
                book.note = draft;
                try {
                  await save();
                  if (ctx.mounted) Navigator.pop(ctx);
                } catch (_) {
                  book.note = original;
                  if (ctx.mounted) update(() { busy = false; failed = true; });
                }
              },
              child: Text(_appStrings(ctx).saveButton),
            ),
          ],
        ),
      ),
    ),
  );
}

const _menuRadius = BorderRadius.all(Radius.circular(16));

class _AppSelect<T> extends StatelessWidget {
  const _AppSelect({
    super.key,
    required this.initialValue,
    required this.items,
    required this.onChanged,
    this.decoration = const InputDecoration(),
  });

  final T? initialValue;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final InputDecoration decoration;

  @override
  Widget build(BuildContext context) => ButtonTheme(
    alignedDropdown: true,
    child: DropdownButtonFormField<T>(
      initialValue: initialValue,
      items: items,
      onChanged: onChanged,
      decoration: decoration,
      isExpanded: true,
      borderRadius: _menuRadius,
      dropdownColor: Theme.of(context).colorScheme.surfaceContainer,
      elevation: 4,
      menuMaxHeight: MediaQuery.sizeOf(context).height * .5,
    ),
  );
}

class AnnotationDigests {
  final _cache = Expando<(String,Object?,List<PdfHighlightBox>,String)>();
  int computed = 0;

  String key(String storage, Object item) {
    final highlight = item is BookHighlight ? item : null;
    final state = highlight == null ? null : (highlight.color, highlight.quote, highlight.note, highlight.style);
    final old = _cache[item];
    if (old != null && old.$1 == storage && old.$2 == state &&
        (highlight == null || listEquals(old.$3, highlight.pdfBoxes))) {
      return old.$4;
    }
    computed++;
    final value = sha256.convert(utf8.encode(jsonEncode([storage, item is BookAudioNote ? item.id : item]))).toString();
    _cache[item] = (storage, state, highlight?.pdfBoxes.toList() ?? const <PdfHighlightBox>[], value);
    return value;
  }
}

String decodeArticle(List<int> bytes, String? contentType) {
  if (bytes.length >= 3 && bytes[0] == 239 && bytes[1] == 187 && bytes[2] == 191) {
    return utf8.decode(bytes, allowMalformed: true);
  }
  final charset = RegExp(r'''charset\s*=\s*["']?([\w.-]+)''', caseSensitive: false);
  final head = latin1.decode(bytes.take(4096).toList());
  final encoding = (charset.firstMatch(contentType ?? '')?[1] ??
      RegExp(r'<meta\b[^>]*>', caseSensitive: false)
          .allMatches(head)
          .map((m) => charset.firstMatch(m[0]!)?[1])
          .whereType<String>()
          .firstOrNull)?.toLowerCase();
  if (!const {'windows-1252', 'cp1252', 'iso-8859-1', 'latin1', 'iso8859-1'}.contains(encoding)) {
    try {
      return utf8.decode(bytes);
    } on FormatException {
      if (encoding != null) return utf8.decode(bytes, allowMalformed: true);
    }
  }
  const windows = '€\u0081‚ƒ„…†‡ˆ‰Š‹Œ\u008dŽ\u008f\u0090‘’“”•–—˜™š›œ\u009džŸ';
  return String.fromCharCodes(bytes.map(
    (b) => b >= 128 && b < 160 ? windows.codeUnitAt(b - 128) : b,
  ));
}


class AnnotationCounter {
  AnnotationCounter(this._digests);
  final AnnotationDigests _digests;
  int _count = 0;
  List<String> _bookKeys(Book b) => [
    ...?BookPages.of(b).digests,
    for (final item in [
      ...b.inkStrokes, ...b.highlights, ...b.markups, ...b.textAnnotations,
      ...b.audioNotes,
    ])
      _digests.key(b.storageId, item),
  ];
  final _keysByBook = Map<Book, List<String>>.identity();
  // Current multiplicity minus the backup multiplicity, including duplicates.
  final _balance = <String, int>{};
  int count(List<Book> books, List<String>? backup, int backedUpCount, [Book? changed]) {
    var added = _count;
    void adjust(String key, int delta) {
      final before = _balance[key] ?? 0;
      final after = before + delta;
      added += math.max(0, after) - math.max(0, before);
      if (after == 0) {
        _balance.remove(key);
      } else {
        _balance[key] = after;
      }
    }

    if (changed == null || !_keysByBook.containsKey(changed)) {
      changed = null;
      _keysByBook.clear();
      _balance.clear();
      added = backup == null ? -backedUpCount : 0;
      for (final key in backup ?? const <String>[]) {
        adjust(key, -1);
      }
    }
    for (final book in changed == null ? books : [changed]) {
      final previous = _keysByBook[book] ?? const <String>[];
      // A successful page commit already computed these hashes. A full
      // recount still reads the live objects (e.g. during a backup).
      final committed = changed == null ? null : BookPages.of(book).committedDigests;
      final keys = _keysByBook[book] = committed == null ? _bookKeys(book) : [
        ...committed,
        for (final note in book.audioNotes) _digests.key(book.storageId, note),
      ];
      // Keep the common prefix and suffix in the multiset. Repeated keys
      // are significant, so a set difference would undercount duplicates.
      var start = 0, oldEnd = previous.length, end = keys.length;
      while (start < oldEnd && start < end && previous[start] == keys[start]) {
        start++;
      }
      while (oldEnd > start && end > start && previous[oldEnd - 1] == keys[end - 1]) {
        oldEnd--;
        end--;
      }
      for (var i = start; i < oldEnd; i++) {
        adjust(previous[i], -1);
      }
      for (var i = start; i < end; i++) {
        adjust(keys[i], 1);
      }
    }
    return _count = added;
  }
}

int nextStudyReview(List<FlashcardDeck> decks, DateTime now) {
  var review = -1;
  for (final deck in decks) {
    if (deck.archived) continue;
    final ms = deck.nextReviewMillis(now);
    if (ms == null) continue;
    if (ms <= now.millisecondsSinceEpoch) return 0;
    final due = (ms + 999) ~/ 1000;
    if (review < 0 || due < review) review = due;
  }
  return review;
}
