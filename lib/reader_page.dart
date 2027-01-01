// ignore_for_file: curly_braces_in_flow_control_structures

part of 'main.dart';

// Map both global points through the same frame, outside the callout rotation.
Offset calloutPageDelta(RenderBox box, Offset previous, Offset current) =>
    box.globalToLocal(current) - box.globalToLocal(previous);

// Keep UTF-16 offsets. Looking up the selected string would restart at
// the first occurrence of a repeated word on a PDF page.
int? speechWordStart(String source, int index) {
  if (index < 0 || index >= source.length) return null;
  final space = RegExp(r'\s');
  if (space.hasMatch(source[index])) return null;
  var start = index, end = index + 1;
  while (start > 0 && !space.hasMatch(source[start - 1])) {
    start--;
  }
  while (end < source.length && !space.hasMatch(source[end])) {
    end++;
  }
  final words = RegExp(r"[\p{L}\p{N}\p{M}]+(?:[-’'][\p{L}\p{N}\p{M}]+)*", unicode: true);
  for (final word in words.allMatches(source.substring(start, end))) {
    if (index < start + word.end) return start + word.start;
  }
  return null;
}

int? pdfSpeechOffset(String source, List<PdfRect> rects, Offset point) {
  for (var i = 0; i < math.min(source.length, rects.length); i++) {
    final box = rects[i];
    if (box.isNotEmpty && point.dx >= box.left && point.dx <= box.right &&
        point.dy >= box.bottom && point.dy <= box.top) {
      final offset = speechWordStart(source, i);
      if (offset != null) return offset;
    }
  }
  return null;
}

int? speechTapOffset(RenderEditable editable, String source, Offset global,
    {int Function(int)? mapOffset}) {
  final point = editable.globalToLocal(global);
  final index = editable.getPositionForPoint(global).offset;
  // A tap on the right half of a glyph places the caret after it.
  for (final i in [index, index - 1]) {
    final original = mapOffset?.call(i) ?? i;
    if (i < 0 || original >= source.length) continue;
    final boxes = editable.getBoxesForSelection(
      TextSelection(baseOffset: i, extentOffset: i + 1),
    );
    if (boxes.any((box) => box.toRect().contains(point))) {
      return speechWordStart(source, original);
    }
  }
  return null;
}

class ReaderPage extends StatefulWidget {
  const ReaderPage({
    super.key,
    required this.book,
    required this.onSave,
    this.onPosition,
    this.preferences = const AppPreferences(),
    this.onPreferencesChanged = _ignoreAppearancePreferenceChange,
    this.flashcardDecks = const [],
    this.onAddFlashcard,
    required this.onMinute,
    this.cloudActions,
    this.savePreference,
    this.onTheme,
  });
  final Book book;
  final Future<void> Function() onSave;
  final Future<void> Function()? onPosition;
  final AppPreferences preferences;
  final Future<void> Function(AppPreferences) onPreferencesChanged;
  final List<FlashcardDeck> flashcardDecks;
  final Future<void> Function(String deckId, BookFlashcard card)?
  onAddFlashcard;
  final VoidCallback onMinute;
  final List<Widget> Function(BuildContext)? cloudActions;
  final Future<void> Function(String, Object)? savePreference;
  final VoidCallback? onTheme;
  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

TextStyle _annotationStyle(BookTextAnnotation a) => TextStyle(
  inherit: false, color: Color(a.color), fontSize: a.fontSize, height: 1.2,
);

TextPainter _annotationPainter(BookTextAnnotation a) => TextPainter(
  text: TextSpan(text: a.text, style: _annotationStyle(a)),
  textDirection: TextDirection.ltr,
)..layout(maxWidth: math.max(1.0, a.width - 6));

Size _annotationField(BookTextAnnotation a, TextPainter painter) => Size(
  math.min(a.width, math.max(40.0, painter.width + 6)), painter.height + 6,
);

class _ReaderPageState extends State<ReaderPage> with WidgetsBindingObserver, _UndoOwner<ReaderPage> {
  late AppPreferences _preferences = widget.preferences;
  bool stylusMode = false;
  bool get _compactDevice =>
      MediaQueryData.fromView(View.of(context)).size.shortestSide < 600;
  bool get _touchLocked => stylusMode;
  bool _touchMenu = false;
  bool _readingMode = false;
  Timer? _autoTimer;
  int? _previousPlace;
  int _paceStart = 0, _paceSeconds = 0;
  List<ReaderChapter> _chapters = [];
  Future<void>? _outlineReady;
  late final _breaks = ReaderHyphens(text);
  int _displayOffset(int pos) => _hyphens ? _breaks.display(pos) : pos;
  int _sourceOffset(int pos, [int start = 0]) =>
      _hyphens ? _breaks.original(_breaks.display(start) + pos) : start + pos;
  String _shownText(int start, int end) =>
      _hyphens ? _breaks.slice(text, start, end) : text.substring(start, end);
  bool _barsHidden = false;
  bool _selectionNearBottom = false;
  late ReaderHistory _history;
  bool _restoringHistory = false;
  int _pendingEdits = 0;
  final _regions = <int, List<Rect>>{};
  final _vertices = <Offset>[];
  int? _vertexPage;
  Size _vertexArea = Size.zero;

  Future<void> _saveAnnotationEdit() async {
    final history = _history;
    final snapshot = _restoringHistory ? null : _AnnotationSnapshot(widget.book);
    final revision = history._reserve();
    _pendingEdits++;
    try {
      await widget.onSave();
      if (snapshot != null) history._insert(revision, snapshot);
    } finally {
      _pendingEdits--;
      if (mounted) setState(() {});
    }
  }

  Future<void> _moveHistory(bool redo) async {
    if (!mounted || _restoringHistory || _pendingEdits > 0 ||
        (redo ? !_history.canRedo : !_history.canUndo)) return;
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    setState(() {
      _restoringHistory = true;
      _clearObjectSelection();
      _history.move(widget.book, redo: redo);
      _inkIndex.invalidate();
    });
    try {
      await _persistReaderChanges();
    } catch (error) {
      _history.move(widget.book, redo: !redo);
      _inkIndex.invalidate();
      if (mounted) ScaffoldMessenger.of(context).showTimedNotice(
        SnackBar(content: Text(_appStrings(context).saveMarkupError(errorText(error)))),
      );
    } finally {
      _restoringHistory = false;
      if (mounted) setState(() {});
    }
  }
  bool _readerMenuOpen = false;
  Timer? _hideBarsTimer;
  final _readerPointers = <int>{};
  static const _pageDragThreshold = 12.0;
  Drag? _pageDrag;
  Offset? _barTapOrigin;
  Duration _barTapStart = Duration.zero;

  Widget _guard(Widget child) => RawGestureDetector(
    behavior: HitTestBehavior.opaque,
    gestures: {
      if (stylusMode)
        _PenGesture: GestureRecognizerFactoryWithHandlers<_PenGesture>(
          _PenGesture.new,
          (gesture) => gesture.accepts = (event) => !_isStylus(event),
        ),
    },
    child: child,
  );

  ReaderTool get _initialPenTool => widget.book.ext == 'cbz'
      ? ReaderTool.highlighter
      : ReaderTool.textHighlight;
  String get _modeLabel => _compactDevice
      ? _appStrings(context).uiDisableTouch
      : _appStrings(context).stylusModeLabel;
  final _penSurfaces = <_PenSurfaceState>{};
  _PenSurfaceState? _shortcutSurface;
  final _hoverWarning = ValueNotifier(false);
  bool _reportedLargePage = false;
  double get _eraserRadius => _preferences.readerEraserRadius;
  int? _highlightColor;
  double get _markerWidth => _preferences.readerMarkerWidth;
  final _textMetrics = <(String, String, double), Size>{};
  final _hoverReady = ValueNotifier<bool>(false);
  late final PenHoverButton penHover;
  late final void Function() _stopPenHover;

  bool _canUseHoverButton() =>
      _preferences.stylusButtonTool.isNotEmpty &&
      inkPointerId == null &&
      _activeMarkupPointerId == null &&
      ModalRoute.of(context)?.isCurrent == true;
  bool isSpeaking = false;
  bool _choosingWord = false;
  int _pickRequest = 0;
  bool isSpeechPaused = false;
  String? currentSpeechChunk;
  late double _preferredFontSize;
  final _textBodyKey = GlobalKey();
  bool get _flowing => widget.book.ext != 'pdf' && widget.book.ext != 'cbz';
  bool get _hasDrawing =>
      _flowing &&
      (widget.book.inkStrokes.isNotEmpty ||
          widget.book.markups.isNotEmpty ||
          widget.book.textAnnotations.isNotEmpty);
  Map<String, dynamic>? get _layout =>
      _hasDrawing ? widget.book.drawingLayout : null;
  double get _readerFontSize =>
      (_layout?['font'] as num?)?.toDouble() ?? _preferredFontSize;
  set _readerFontSize(double value) => _preferredFontSize = value;
  double get _lineSpacing =>
      (_layout?['spacing'] as num?)?.toDouble() ??
      _preferences.readerLineSpacing;
  RenderEditable? get _editable => _findEditable(_textBodyKey.currentContext);
  RenderEditable? _findEditable(BuildContext? scope) {
    RenderEditable? found;
    void scan(RenderObject node) {
      if (node is RenderEditable) {
        found = node;
      } else {
        node.visitChildren(scan);
      }
    }

    final root = scope?.findRenderObject();
    if (root != null) scan(root);
    return found;
  }

  int _visibleOffset() {
    if (_usesPaginatedText)
      return _textPageRanges.elementAtOrNull(_currentInkPage)?.start ?? 0;
    final editable = _editable;
    if (editable == null) return 0;
    final viewport = RenderAbstractViewport.of(editable) as RenderBox;
    final shown = editable.getPositionForPoint(viewport.localToGlobal(Offset(_sides + 2, 2))).offset;
    return _sourceOffset(shown).clamp(0, text.length);
  }

  Future<void> _goToOffset(int offset) async {
    if (text.isEmpty) return;
    offset = offset.clamp(0, text.length - 1);
    if (_usesPaginatedText) {
      final page = _textPageRanges.indexWhere(
        (r) => offset >= r.start && offset < r.end,
      );
      await _navigateToPage(math.max(0, page));
      return;
    }
    final scrollPosition = _readerScrollPosition;
    final editable = _editable;
    if (scrollPosition == null || editable == null) return;
    final caret = editable.getLocalRectForCaret(TextPosition(offset: _displayOffset(offset)));
    final top = RenderAbstractViewport.of(editable)
        .getOffsetToReveal(editable, 0, rect: caret)
        .offset;
    await scrollPosition.animateTo(
      (top - 2).clamp(0.0, scrollPosition.maxScrollExtent),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  ReaderTool? activeTool;
  final GlobalKey _snapshotBoundaryKey = GlobalKey();
  final GlobalKey _selectedPdfImageKey = GlobalKey();
  Timer? _progressSaveTimer;
  bool _restoringPdfPage = false;
  final tts = ReadConTts();
  late String text;
  late List<String> comicPages;
  ArchiveClient? _archive;
  final _comicImages = <String, Future<Uint8List>>{};

  Future<Uint8List> _comicBytes(String name) {
    final bytes = _comicImages.remove(name) ?? _archive!.bytes(name);
    _comicImages[name] = bytes;
    if (_comicImages.length > (_spread ? 6 : 3)) {
      _comicImages.remove(_comicImages.keys.first);
    }
    return bytes;
  }
  void _prefetchComic(int index) {
    final first = _firstPage(index) + _stride;
    for (var i = first; i < math.min(first + _stride, comicPages.length); i++) {
      final name = comicPages[i];
      final future = _comicBytes(name);
      unawaited(future.then<void>((_) {}, onError: (Object error, StackTrace trace) {
        if (identical(_comicImages[name], future)) _comicImages.remove(name);
      }));
    }
  }

  bool _documentLoading = true;
  Object? _documentLoadError;
  int _pdfFileSize = 0;
  Uint8List? _loadedPdfBytes;
  final scroll = ScrollController();
  late final PageController comicController;
  Future<void>? _observedPdfSave;
  late PdfViewerController pdfController;
  late PdfTextSearcher pdfTextSearcher;
  String activeSearchQuery = '';
  List<int> textSearchMatches = [];
  int textSearchIndex = -1;
  int _ocrGeneration = 0;
  final _comicIndex = <int, String>{};
  final _comicSearch = <int, String>{};
  String recognizedComicText = '';
  bool selectedTextIsOcr = false;
  Timer? readingTimer;
  int? selectionStart, selectionEnd;
  bool _addingHighlight = false;
  int _textSelectionRevision = 0;
  int comicPageIndex = 0;
  bool _isRestoringTextPage = false;
  bool _textPageRestorationScheduled = false;
  bool _pageMetricsInitialized = false;
  List<TextRange> _textPageRanges = const [];
  int _pdfSelectionRequestId = 0;
  final _selectionPointers = <int>{};
  VoidCallback? _pendingTextMarkup;
  final _eraserHits = Set<Object>.identity();
  // A shortcut that starts on the last ink sample must not immediately
  // erase the stroke it just committed. Allow a deliberate return pass.
  final _shortcutInk = <InkStroke>{};
  final _pdfLayers = PdfLayerIndex();
  final _pictures = InkPagePictures();
  final _pdfPage = ValueNotifier<int>(0);
  final _inkIndex = InkPageIndex();

  List<InkStroke> _pageInk(int page) =>
      _visibleItems(_inkIndex.page(widget.book.inkStrokes, page));

  List<T> _visibleItems<T>(List<T> items) {
    final preview = _markupPreview;
    if (preview == null && _eraserHits.isEmpty) return items;
    return [
      for (final item in items)
        if (!_eraserHits.contains(item))
          if (preview != null && item is BookMarkup && item.id == preview.id)
            preview as T
          else if (preview != null && item is BookMarkup && preview.sharesSelectionWith(item))
            item.copyWith(color: preview.color, opacity: preview.opacity) as T
          else
            item,
    ];
  }
  double? _pageNavigationPreview;
  String selectedText = '';
  List<PdfHighlightBox> selectedPdfBoxes = [];
  double speechRate = readerSpeechRate(deviceValue(_rateKey));
  int _speechSession = 0;
  Completer<void>? _waitingForVoice;

  void _releaseVoice() {
    _waitingForVoice?.complete();
    _waitingForVoice = null;
  }

  Timer? sleepTimer;
  final _inkRepaint = ValueNotifier<int>(0);
  static const _idleMarkup = AlwaysStoppedAnimation<int>(0);
  final _markupRepaint = ValueNotifier<int>(0);
  List<double> _inkWidths = [];
  int? inkPointerId;
  int inkPage = 0;
  List<Offset>? activeInkPoints;
  int? fingerPointerId;
  Offset? fingerDownPosition;
  List<Offset>? activeMarkupPoints;
  int? activeMarkupPage;
  int? _activeMarkupPointerId;
  ReaderTool? _activeMarkupPointerTool;
  BookMarkup? _markupPreview;
  final _objectActionsKey = GlobalKey();
  Set<Object> _selectedMarks = const {};
  int? _selectedIndex;
  void _clearObjectSelection() {
    _selectedMarks = const {};
    _selectedIndex = null;
    _selectedType = null;
  }
  String? _selectedType;
  void _selectObject(String type, int? index) {
    if (index == null && _selectedType != type) return;
    _selectedMarks = const {};
    _selectedType = index == null ? null : type;
    _selectedIndex = index;
  }

  int? get selectedMarkupIndex =>
      _selectedType == 'markup' ? _selectedIndex : null;
  int? get selectedImageIndex =>
      _selectedType == 'image' ? _selectedIndex : null;
  int? get selectedTextAnnotationIndex =>
      _selectedType == 'text' ? _selectedIndex : null;
  set selectedMarkupIndex(int? v) => _selectObject('markup', v);
  set selectedImageIndex(int? v) => _selectObject('image', v);
  set selectedTextAnnotationIndex(int? v) => _selectObject('text', v);
  BookImage? _imageTransformStart;
  bool _imageTransformChanged = false;
  double _imageTransformLastScale = 1;
  double _imageTransformLastRotation = 0;
  BookTextAnnotation? _textTransformStart;
  bool _textTransformChanged = false;
  double _textTransformLastScale = 1;
  double _textTransformLastRotation = 0;
  BookMarkup? _calloutTransformStart;
  Offset _lastCalloutFocus = Offset.zero;
  bool _calloutTransformChanged = false;
  double _calloutTransformLastScale = 1;
  double _calloutTransformLastRotation = 0;
  AudioRecorder? _audioRecorder;
  int _audioRequest = 0;
  final _playCommands = SerialTasks();
  AudioPlayer? _audioPlayer;
  bool _audioBusy = false;
  BookAudioNote? _playingNote;
  StreamSubscription<void>? _audioComplete;
  StreamSubscription<Duration>? _audioPosition;
  Duration _playPosition = Duration.zero;
  Duration? _playDuration;
  Timer? _audioTicker;
  double _level = 0;
  bool _readingLevel = false;
  Timer? _audioRecordingLimit;
  Future<String?>? _recordingDecision;
  String? _audioRecordingPath;
  DateTime? _audioRecordingStartedAt;
  int? _audioRecordingPage;
  bool _isRecordingAudio = false;
  bool _audioSheetOpen = false;
  StateSetter? _audioSheetStateSetter;

  @override
  void initState() {
    super.initState();
    _history = ReaderHistory(widget.book);
    penHover = PenHoverButton(
      _canUseHoverButton,
      (ready) => _hoverReady.value = ready,
      minimumPress: const Duration(seconds: 2),
      onWarning: (value) => _hoverWarning.value = value,
      onDrag: _shortcutDrag,
    );
    _stopPenHover = observePenHover(penHover);
    _readerFontSize = _preferences.readerFontSize;
    _restoringPdfPage = widget.book.ext == 'pdf';
    WidgetsBinding.instance.addObserver(this);
    keys.HardwareKeyboard.instance.addHandler(_handlePageKey);
    text = '';
    comicPages = [];
    comicController = PageController();
    PreferencesStore.getInstance().then((prefs) {
      if (mounted) {
        final display = _displayPreferences(prefs);
        _highlightColor = display[_highlightKey] as int? ?? 0xffffeb3b;
        speechRate = readerSpeechRate(display[_rateKey] as String? ?? '');
        setState(() {
          _readingMode = display[_readingModeKey] == true;
          _scheduleBarHiding();
          stylusMode = prefs.getBool('readcon_stylus_highlighter') ?? false;
          if (stylusMode) activeTool = _initialPenTool;
        });
      }
    });
    pdfController = PdfViewerController();
    pdfTextSearcher = PdfTextSearcher(pdfController);
    unawaited(_loadDocument());
  }

  final _readingClock = Stopwatch();
  int _creditedMinutes = 0;
  bool _routeCurrent = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _routeCurrent = ModalRoute.of(context)?.isCurrent == true;
    _trackReading(WidgetsBinding.instance.lifecycleState);
  }

  void _trackReading(AppLifecycleState? state) {
    readingTimer?.cancel();
    _readingClock.stop();
    if (state != null && state != AppLifecycleState.resumed) _stopScroll();
    if (!_routeCurrent || _documentLoading || _documentLoadError != null ||
        (state != null && state != AppLifecycleState.resumed)) return;
    _readingClock.start();
    _scheduleMinute();
  }

  void _scheduleMinute() {
    final remaining = Duration(minutes: _creditedMinutes + 1) - _readingClock.elapsed;
    readingTimer = Timer(remaining, () {
      if (!mounted || !_readingClock.isRunning) return;
      while (_creditedMinutes < _readingClock.elapsed.inMinutes) {
        _creditedMinutes++;
        widget.onMinute();
      }
      _scheduleMinute();
    });
  }

  Future<void> _loadDocument() async {
    try {
      final isPdf = widget.book.ext == 'pdf';
      if (isPdf) await pdfStartup.ready();
      final ext = widget.book.ext;
      if (ext == 'epub' || ext == 'cbz') {
        _archive = ArchiveClient(widget.book.storageId);
      }
      final loadedBytes = isPdf || _archive != null
          ? Uint8List(0)
          : await DocumentStorage.readAll(widget.book.storageId);
      final loadedPdfBytes = isPdf && kIsWeb
          ? await widget.book.readPdfSource()
          : null;
      final loadedPdfFileSize = isPdf
          ? await DocumentStorage.length(widget.book.storageId)
          : 0;
      var loadedText = isPdf || _archive != null
          ? ''
          : utf8.decode(loadedBytes, allowMalformed: true);
      var loadedComicPages = <String>[];
      if (ext == 'cbz') {
        loadedComicPages = await _archive!.comics();
      } else if (ext == 'epub') {
        try {
          final book = await _archive!.epubBook();
          loadedText = book.text;
          _chapters = [
            for (final c in book.sections) ReaderChapter(c.title, c.offset, c.depth),
          ];
        } finally {
          _archive?.dispose();
          _archive = null;
        }
      }
      if (!mounted) return;

      var loadedComicPageIndex = 0;
      if (widget.book.ext == 'cbz' && loadedComicPages.isNotEmpty) {
        final savedPage =
            widget.book.currentPage ??
            (widget.book.progress > 0
                ? (widget.book.progress * loadedComicPages.length).ceil()
                : 1);
        loadedComicPageIndex = (savedPage - 1).clamp(
          0,
          loadedComicPages.length - 1,
        );
      }

      if (const {'html', 'htm'}.contains(widget.book.ext)) {
        loadedText = readerHtmlText(loadedText);
      }

      if (!mounted) return;
      setState(() {
        text = loadedText;
        _paceStart = _flowing ? widget.book.textOffset ?? 0 : (widget.book.currentPage ?? 1) - 1;
        _measuredPages.clear();
        comicPages = loadedComicPages;
        comicPageIndex = loadedComicPageIndex;
        _pdfFileSize = loadedPdfFileSize;
        _loadedPdfBytes = loadedPdfBytes;
        _documentLoading = false;
      });

      _trackReading(WidgetsBinding.instance.lifecycleState);
      if (loadedComicPages.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _prefetchComic(loadedComicPageIndex);
        });
      }
      if (loadedComicPageIndex > 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && comicController.hasClients) {
            comicController.jumpToPage(loadedComicPageIndex ~/ _stride);
          }
        });
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted ||
            widget.book.ext == 'pdf' ||
            widget.book.ext == 'cbz' ||
            _usesPaginatedText) {
          return;
        }
        final position = _readerScrollPosition;
        if (position != null) {
          final offset = widget.book.textOffset;
          if (offset != null && _editable != null) {
            unawaited(_goToOffset(offset));
            return;
          }
          final target =
              widget.book.progress > 0 || widget.book.currentPage == null
              ? position.maxScrollExtent * widget.book.progress
              : (widget.book.currentPage! - 1) * position.viewportDimension;
          scroll.jumpTo(target.clamp(0.0, position.maxScrollExtent).toDouble());
        }
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _documentLoadError = error;
          _documentLoading = false;
        });
      }
    }
  }

  @override
  void didUpdateWidget(covariant ReaderPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.book, widget.book)) {
      _history = ReaderHistory(widget.book);
      _regions.clear();
      _vertices.clear();
    }
    if (oldWidget.preferences == widget.preferences) return;
    final previous = _preferences;
    _preferences = widget.preferences;
    if (previous.readerFontSize != _preferences.readerFontSize) {
      _readerFontSize = _preferences.readerFontSize;
    }
    if (previous.readerPageFlow != _preferences.readerPageFlow ||
        previous.readerTwoPages != _preferences.readerTwoPages) {
      _resetPageFlow();
    }
  }

  void _resetPageFlow() {
    if (widget.book.ext == 'cbz') {
      final target = comicPageIndex ~/ _stride;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && comicController.hasClients) {
          comicController.jumpToPage(target);
        }
      });
    }
    _textPageRestorationScheduled = false;
    _pageMetricsInitialized = false;
    _isRestoringTextPage = _usesPaginatedText;
    if (!_usesPaginatedText &&
        widget.book.ext != 'pdf' &&
        widget.book.ext != 'cbz') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final position = _readerScrollPosition;
        if (!mounted || position == null) return;
        final offset = widget.book.textOffset;
        if (offset != null && _editable != null) {
          unawaited(_goToOffset(offset));
          return;
        }
        final target = widget.book.progress * position.maxScrollExtent;
        scroll.jumpTo(target.clamp(0.0, position.maxScrollExtent).toDouble());
      });
    }
  }

  @override
  void dispose() {
    _stopScroll();
    keys.HardwareKeyboard.instance.removeHandler(_handlePageKey);
    _setLandscape(false);
    _hideBarsTimer?.cancel();
    _pdfQueues[widget.book]?.flush();
    _archive?.dispose();
    _stopPenHover();
    _shortcutSurface = null;
    penHover.reset();
    _hoverReady.dispose();
    _hoverWarning.dispose();
    _pictures.dispose();
    _pdfPage.dispose();
    _inkRepaint.dispose();
    _markupRepaint.dispose();
    WidgetsBinding.instance.removeObserver(this);
    readingTimer?.cancel();
    sleepTimer?.cancel();
    _pendingTextMarkup = null;
    final saveProgress = _progressSaveTimer?.isActive ?? false;
    _progressSaveTimer?.cancel();
    if (saveProgress) _persistReadingPosition();
    _audioRecordingLimit?.cancel();
    final recorder = _audioRecorder;
    if (recorder != null) {
      unawaited(_discardAudioRecording().whenComplete(recorder.dispose));
    }
    _audioTicker?.cancel();
    _audioPosition?.cancel();
    _audioComplete?.cancel();
    _audioRequest++;
    final player = _audioPlayer;
    if (player != null) unawaited(player.dispose());
    pdfTextSearcher.dispose();
    _speechSession++;
    _releaseVoice();
    if (isSpeaking) unawaited(tts.stop());
    scroll.dispose();
    comicController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _trackReading(state);
    if (state != AppLifecycleState.resumed) {
      if (!_documentLoading && _documentLoadError == null) {
        _saveCurrentReadingPosition();
      }
      if (_isRecordingAudio) unawaited(_stopAudioRecording());
    }
  }

  void _saveCurrentReadingPosition() {
    if (widget.book.ext == 'pdf') {
      try {
        final page = pdfController.pageNumber ?? widget.book.currentPage;
        if (_restoringPdfPage || page == null) return;
        if (page == _pdfPage.value && _progressSaveTimer == null) return;
        if (page != _pdfPage.value) {
          widget.book.currentPage = page;
          if (pdfController.pageCount > 0) {
            widget.book.progress =
                _lastVisible(page - 1, pdfController.pageCount) / pdfController.pageCount;
          }
        }
      } catch (_) {}
    } else if (widget.book.ext == 'cbz') {
      if (comicPages.isEmpty) return;
      widget.book.currentPage = comicPageIndex + 1;
      if (comicPages.isNotEmpty) {
        widget.book.progress = _lastVisible(comicPageIndex, comicPages.length) / comicPages.length;
      }
    } else {
      final position = _readerScrollPosition;
      if (position != null && position.viewportDimension > 0) {
        if (_editable != null) widget.book.textOffset = _visibleOffset();
        widget.book.currentPage = _readingPageIndex + 1;
        if (position.maxScrollExtent > 0) {
          widget.book.progress = (position.pixels / position.maxScrollExtent)
              .clamp(0.0, 1.0);
        }
      }
    }
    _persistReadingPosition();
  }

  void _handlePdfPageChanged(int? pageNumber) {
    if (!mounted || pageNumber == null || _restoringPdfPage ||
        pageNumber == _pdfPage.value) return;
    final selected = _selectedIndex != null || selectedText.isNotEmpty;
    final previous = _pdfPage.value > 0
        ? _pdfPage.value
        : widget.book.currentPage ?? 1;
    if (_firstPage(previous - 1) != _firstPage(pageNumber - 1)) {
      _clearObjectSelection();
      _pdfSelectionRequestId++;
      final selection = pdfController.textSelectionDelegate;
      if (selection.hasSelectedText || selection.textSelectionPointRange != null) {
        unawaited(selection.clearTextSelection());
      }
      if (selectedText.isNotEmpty || selectedPdfBoxes.isNotEmpty ||
          _pendingTextMarkup != null) {
        _clearTextSelection();
      }
    }
    widget.book.currentPage = pageNumber;
    if (pdfController.pageCount > 0) {
      widget.book.progress = (_lastVisible(pageNumber - 1, pdfController.pageCount) / pdfController.pageCount).clamp(
        0.0,
        1.0,
      );
    }
    _schedulePositionSave();
    if (!mounted) return;
    _pdfPage.value = pageNumber;
    if (selected) setState(() {});
  }

  void _schedulePositionSave() {
    _progressSaveTimer?.cancel();
    _progressSaveTimer = Timer(const Duration(milliseconds: 700), () {
      _progressSaveTimer = null;
      _persistReadingPosition();
    });
  }

  void _persistReadingPosition() => unawaited(_writePosition());

  Future<void> _writePosition() async {
    _progressSaveTimer?.cancel();
    _progressSaveTimer = null;
    try {
      await Future<void>.sync(widget.onPosition ?? widget.onSave);
    } catch (error) {
      debugPrint('Could not save reading position: $error');
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showTimedNotice(
          SnackBar(content: Text(_appStrings(context).positionSaveFailed)),
        );
      }
    }
  }

  Future<void> _restorePdfReadingPosition(
    PdfDocument document,
    PdfViewerController controller,
  ) async {
    if (!mounted) return;
    _restoringPdfPage = true;
    try {
      final pageCount = document.pages.length;
      if (pageCount == 0) return;
      final savedPage =
          widget.book.currentPage ??
          (widget.book.progress > 0
              ? (widget.book.progress * pageCount).ceil()
              : 1);
      final targetPage = savedPage.clamp(1, pageCount).toInt();
      if (controller.pageNumber != targetPage) {
        await controller.goToPage(
          pageNumber: targetPage,
          duration: Duration.zero,
        );
      }
      if (!mounted) return;
      _pdfPage.value = targetPage;
      _paceStart = targetPage - 1;
      await _applyTrim(targetPage);
      // Opening a PDF is not a reading edit, even for an unread first page.
      if (targetPage != savedPage) {
        widget.book.currentPage = targetPage;
        widget.book.progress = _lastVisible(targetPage - 1, pageCount) / pageCount;
        await _writePosition();
      }
    } finally {
      _restoringPdfPage = false;
      if (mounted) setState(() {});
    }
  }

  void _setReaderState(VoidCallback update) => setState(update);

  String? get _readerFontFamily =>
      (_layout?['family'] ?? _preferences.readerFontFamily) == 'system'
      ? null
      : (_layout?['family'] as String?) ?? _preferences.readerFontFamily;

  Future<void> _updateReaderPreferences(AppPreferences value) async {
    final previousFontSize = _readerFontSize;
    final previous = _preferences;
    if (_hasDrawing &&
        (value.readerFontSize != _readerFontSize ||
            value.readerLineSpacing != _lineSpacing ||
            value.readerPageFlow != _preferences.readerPageFlow ||
            value.readerTwoPages != _preferences.readerTwoPages ||
            value.readerFontFamily != _preferences.readerFontFamily)) {
      ScaffoldMessenger.of(context).showTimedNotice(
        SnackBar(
          content: Text(
            _appStrings(context).fixedBookLayoutHint,
          ),
        ),
      );
    }
    setState(() {
      _preferences = value;
      if (value.readerFontSize != _readerFontSize) {
        _readerFontSize = value.readerFontSize;
      }
      if (value.readerPageFlow != previous.readerPageFlow ||
          value.readerTwoPages != previous.readerTwoPages) {
        _resetPageFlow();
      }
    });
    try {
      await widget.onPreferencesChanged(value);
    } catch (error) {
      if (mounted) {
        if (identical(_preferences, value)) {
          setState(() {
            _preferences = previous;
            _readerFontSize = previousFontSize;
            if (value.readerPageFlow != previous.readerPageFlow ||
                value.readerTwoPages != previous.readerTwoPages) {
              _resetPageFlow();
            }
          });
        }
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(
              _appStrings(context).appearanceSaveError(errorText(error)),
            ),
          ),
        );
      }
    }
  }

  Future<void> _openReaderAppearanceSettings() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => AppearanceSettingsSheet(
      preferences: _preferences.copyWith(readerFontSize: _readerFontSize),
      onChanged: _updateReaderPreferences,
    ),
  );

  Future<void> _adjustReadingSize(int delta) async {
    if (_hasDrawing) {
      ScaffoldMessenger.of(context).showTimedNotice(
        SnackBar(
          content: Text(
            _appStrings(context).drawingLayoutHint,
          ),
        ),
      );
      return;
    }
    if (widget.book.ext == 'pdf') {
      try {
        if (!pdfController.isReady) {
          if (mounted) {
            ScaffoldMessenger.of(context).showTimedNotice(
              SnackBar(
                content: Text(AppLocalizations.of(context)!.pdfNotReady),
              ),
            );
          }
          return;
        }
        if (delta > 0) {
          await pdfController.zoomUp();
        } else {
          await pdfController.zoomDown();
        }
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showTimedNotice(
            SnackBar(
              content: Text(AppLocalizations.of(context)!.pdfZoomError(errorText(error))),
            ),
          );
        }
      }
      return;
    }
    await _updateReaderPreferences(
      _preferences.copyWith(
        readerFontSize: (_readerFontSize + delta).clamp(14, 34).toDouble(),
      ),
    );
  }

  bool get _canHighlightSelection {
    if (selectedText.trim().isEmpty || selectedTextIsOcr) return false;
    if (widget.book.ext == 'pdf') return selectedPdfBoxes.isNotEmpty;
    return widget.book.ext != 'cbz' &&
        selectionStart != null &&
        selectionEnd != null &&
        selectionStart! >= 0 &&
        selectionEnd! <= text.length &&
        selectionStart! < selectionEnd!;
  }

  // Vertical ink uses continuous coordinates. Preserve that canvas until
  // its annotations are removed, just like the other locked layout settings.
  bool get _spread => _preferences.readerTwoPages &&
      (!_flowing || _layout == null || _layout!['horizontal'] == true);

  int get _stride => _spread ? 2 : 1;
  int _firstPage(int page) => page ~/ _stride * _stride;
  int _lastVisible(int page, int count) =>
      math.min(_firstPage(page) + _stride, count);

  Widget _pagedReader({
    required PageController controller,
    required ScrollPhysics? physics,
    required int itemCount,
    required IndexedWidgetBuilder itemBuilder,
    required ValueChanged<int> onPageChanged,
  }) {
    final stride = _stride;
    return PageView.builder(
      controller: controller,
      scrollDirection: _pageAxis,
      pageSnapping: _pageAxis == Axis.horizontal,
      physics: physics,
      itemCount: (itemCount + stride - 1) ~/ stride,
      onPageChanged: (index) => onPageChanged(index * stride),
      itemBuilder: (context, index) {
        if (stride == 1) return itemBuilder(context, index);
        final first = index * stride;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: itemBuilder(context, first)),
            const VerticalDivider(width: 1),
            Expanded(
              child: first + 1 < itemCount
                  ? itemBuilder(context, first + 1)
                  : const SizedBox.shrink(),
            ),
          ],
        );
      },
    );
  }

  Axis get _pageAxis {
    if (!_spread && _flowing && _usesPaginatedText) return Axis.horizontal;
    return switch (_preferences.readerPageFlow) {
      ReaderPageFlow.horizontal => Axis.horizontal,
      ReaderPageFlow.vertical => Axis.vertical,
      ReaderPageFlow.automatic =>
        widget.book.ext == 'cbz' || (_spread && _flowing)
            ? Axis.horizontal
            : Axis.vertical,
    };
  }

  bool get _usesPaginatedText =>
      widget.book.ext != 'pdf' &&
      widget.book.ext != 'cbz' &&
      (_spread || (_layout?['horizontal'] as bool? ??
          (_preferences.readerPageFlow == ReaderPageFlow.horizontal)));

  int get _readingPageCount {
    if (widget.book.ext == 'pdf') {
      try {
        return pdfController.pageCount;
      } catch (_) {
        return 0;
      }
    }
    if (widget.book.ext == 'cbz') return comicPages.length;
    if (_usesPaginatedText) return _textPageRanges.length;
    final position = _readerScrollPosition;
    if (position == null ||
        !position.hasContentDimensions ||
        position.viewportDimension <= 0)
      return 1;
    return (position.maxScrollExtent / position.viewportDimension).ceil() + 1;
  }

  int get _readingPageIndex {
    if (widget.book.ext == 'pdf') {
      try {
        return ((pdfController.pageNumber ?? widget.book.currentPage ?? 1) - 1)
            .clamp(0, math.max(0, _readingPageCount - 1))
            .toInt();
      } catch (_) {
        return 0;
      }
    }
    if (widget.book.ext == 'cbz' || _usesPaginatedText) {
      return comicPageIndex
          .clamp(0, math.max(0, _readingPageCount - 1))
          .toInt();
    }
    final position = _readerScrollPosition;
    if (position == null ||
        !position.hasContentDimensions ||
        position.viewportDimension <= 0)
      return 0;
    if (position.extentAfter == 0) return _readingPageCount - 1;
    return (position.pixels / position.viewportDimension)
        .floor()
        .clamp(0, math.max(0, _readingPageCount - 1))
        .toInt();
  }

  bool _handlePageKey(keys.KeyEvent event) {
    final state = WidgetsBinding.instance.lifecycleState;
    if (!mounted || !_routeCurrent || event.synthesized ||
        event is! keys.KeyDownEvent || _documentLoading ||
        _documentLoadError != null || _readerMenuOpen || _choosingWord ||
        _readerPointers.isNotEmpty ||
        (state != null && state != AppLifecycleState.resumed) ||
        _PaneScope.maybeOf(context, listen: false)?.isActive() == false) {
      return false;
    }
    final key = event.logicalKey;
    final keyboard = keys.HardwareKeyboard.instance;
    if ((keyboard.isControlPressed || keyboard.isMetaPressed) && !keyboard.isAltPressed &&
        (key == keys.LogicalKeyboardKey.keyZ || key == keys.LogicalKeyboardKey.keyY)) {
      final field = FocusManager.instance.primaryFocus?.context
          ?.findAncestorWidgetOfExactType<EditableText>();
      if (field != null && !field.readOnly) return false;
      final redo = key == keys.LogicalKeyboardKey.keyY || keyboard.isShiftPressed;
      unawaited(_moveHistory(redo));
      return true;
    }
    final volume = key == keys.LogicalKeyboardKey.audioVolumeUp ||
        key == keys.LogicalKeyboardKey.audioVolumeDown;
    if (volume && (isSpeaking || _playingNote != null || _isRecordingAudio)) {
      return false;
    }
    final step = switch (key) {
      keys.LogicalKeyboardKey.audioVolumeUp || keys.LogicalKeyboardKey.pageDown => 1,
      keys.LogicalKeyboardKey.audioVolumeDown || keys.LogicalKeyboardKey.pageUp => -1,
      _ => 0,
    };
    if (step == 0) return false;
    final focus = FocusManager.instance.primaryFocus?.context;
    final editable = focus?.findAncestorWidgetOfExactType<EditableText>();
    if (editable != null && !editable.readOnly) return false;
    final target = _firstPage(_readingPageIndex) + step * _stride;
    if (target < 0 || target >= _readingPageCount) return false;
    unawaited(_navigateToPage(target));
    return true;
  }

  Future<void> _navigateToPage(int index) async {
    final lastPage = _readingPageCount - 1;
    if (lastPage < 0) return;
    final page = index.clamp(0, lastPage).toInt();
    if (page != _readingPageIndex) _clearObjectSelection();
    setState(() => _pageNavigationPreview = null);
    if (widget.book.ext == 'pdf') {
      await pdfController.goToPage(pageNumber: page + 1);
      await _applyTrim(page + 1);
      return;
    }
    if (widget.book.ext == 'cbz' || _usesPaginatedText) {
      if (comicController.hasClients) {
        await comicController.animateToPage(
          page ~/ _stride,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
      return;
    }
    final position = _readerScrollPosition;
    if (position == null) return;
    await position.animateTo(
      (page * position.viewportDimension)
          .clamp(0.0, position.maxScrollExtent)
          .toDouble(),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  void _scheduleTextMarkup(VoidCallback apply) {
    _pendingTextMarkup = apply;
    if (_selectionPointers.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            identical(_pendingTextMarkup, apply) &&
            _selectionPointers.isEmpty) {
          _pendingTextMarkup = null;
          apply();
        }
      });
      WidgetsBinding.instance.ensureVisualUpdate();
    }
  }

  void _onReaderMenuOpened() {
    _readerMenuOpen = true;
    _hideBarsTimer?.cancel();
  }

  void _onReaderMenuClosed() {
    _readerMenuOpen = false;
    _scheduleBarHiding();
  }

  bool get _showSelectionActions =>
      _vertices.isNotEmpty || (!_choosingWord && _searchSelection.isNotEmpty);

  void _scheduleBarHiding() {
    _hideBarsTimer?.cancel();
    if (!mounted || !_readingMode || _barsHidden || _readerMenuOpen ||
        _readerPointers.isNotEmpty) return;
    _hideBarsTimer = Timer(const Duration(seconds: 2), () {
      if (_showSelectionActions) return;
      setState(() => _barsHidden = true);
    });
  }

  void _trackBarTap(PointerEvent event) {
    final origin = _barTapOrigin;
    if (origin != null && (event.position - origin).distance > _pageDragThreshold) {
      _barTapOrigin = null;
    }
  }

  void _finishReaderPointer(PointerEvent event) {
    if (!_readerPointers.remove(event.pointer) || _readerPointers.isNotEmpty) return;
    _trackBarTap(event);
    final reveal = event is PointerUpEvent &&
        _barTapOrigin != null &&
        event.timeStamp - _barTapStart < kLongPressTimeout;
    _barTapOrigin = null;
    if (!_readingMode) return;
    if (_barsHidden) {
      if (!reveal || _showSelectionActions) return;
      setState(() => _barsHidden = false);
    }
    _scheduleBarHiding();
  }

  void _handleReaderPointerDown(PointerDownEvent event) {
    if (!_showSelectionActions) {
      final size = context.size;
      _selectionNearBottom = size != null && event.localPosition.dy > size.height - 120;
    }
    if (event.position.dy >= MediaQuery.paddingOf(context).top + kToolbarHeight || _barsHidden) {
      _stopScroll();
    }
    _barTapOrigin = _barsHidden && !_showSelectionActions && _readerPointers.isEmpty
        ? event.position
        : null;
    _barTapStart = event.timeStamp;
    _readerPointers.add(event.pointer);
    _hideBarsTimer?.cancel();
    if (_choosingWord || (stylusMode && !_isStylus(event))) return;
    if (isTextMarkupTool(activeTool)) _selectionPointers.add(event.pointer);
    if (selectedImageIndex == null) return;
    for (final key in [_selectedPdfImageKey, _objectActionsKey]) {
      final box = key.currentContext?.findRenderObject();
      if (box is RenderBox && box.hasSize &&
          box.size.contains(box.globalToLocal(event.position))) return;
    }
    setState(() => selectedImageIndex = null);
  }

  Future<void> _navigateToSavedPage(int storedPage) {
    return _navigateToPage(
      widget.book.ext == 'pdf' ? storedPage - 1 : storedPage,
    );
  }

  Future<void> _navigateToSavedHighlight(BookHighlight highlight) async {
    if (widget.book.ext == 'pdf' && highlight.pdfBoxes.isNotEmpty) {
      await _navigateToSavedPage(highlight.pdfBoxes.first.page);
      return;
    }
    if (_flowing) await _goToOffset(highlight.start);
  }

  Future<int?> _showPageJumpDialog(
    AppLocalizations strings,
    int currentPage,
    int pageCount,
  ) async {
    var pageInput = '$currentPage';
    String? errorText;
    final requestedPage = await showDialog<int>(
      barrierDismissible: false,
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          void submit() {
            final page = int.tryParse(pageInput.trim());
            if (page == null || page < 1 || page > pageCount) {
              setDialogState(
                () => errorText = strings.pageNumberRangeError(pageCount),
              );
              return;
            }
            Navigator.pop(dialogContext, page - 1);
          }

          return AlertDialog(
            title: Text(strings.jumpToPage),
            content: TextFormField(
              key: const ValueKey('reader-page-number-input'),
              initialValue: pageInput,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (value) => pageInput = value,
              decoration: InputDecoration(
                labelText: strings.pageNumber,
                errorText: errorText,
              ),
              onFieldSubmitted: (_) => submit(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(strings.cancel),
              ),
              FilledButton(onPressed: submit, child: Text(strings.goToPage)),
            ],
          );
        },
      ),
    );
    if (requestedPage != null && mounted) {
      await _navigateToPage(requestedPage);
      return requestedPage;
    }
    return null;
  }

  Widget _pageNavigationBar(AppLocalizations strings) => AnimatedBuilder(
    animation: widget.book.ext == 'pdf' ? _pdfPage : scroll,
    builder: (context, _) {
      final pageCount = _readingPageCount;
      if (pageCount <= 1) return const SizedBox.shrink();
      final pageIndex = _firstPage(_readingPageIndex);
      final sliderValue = (_pageNavigationPreview ?? pageIndex.toDouble())
          .clamp(0.0, (pageCount - 1).toDouble())
          .toDouble();
      final displayedPage = _firstPage(sliderValue.round()) + 1;
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
        child: Row(
          children: [
            IconButton(
              tooltip: strings.previousPage,
              onPressed: pageIndex > 0
                  ? () => unawaited(_navigateToPage(pageIndex - _stride))
                  : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: _guard(Slider(
                activeColor: _preferences.readerBackground.foreground,
                inactiveColor: _preferences.readerBackground.foreground.withValues(alpha: .32),
                min: 0,
                max: (pageCount - 1).toDouble(),
                divisions: pageCount - 1,
                value: sliderValue,
                onChanged: (value) =>
                    setState(() => _pageNavigationPreview = value),
                onChangeEnd: (value) =>
                    unawaited(_navigateToPage(value.round())),
              )),
            ),
            SizedBox(
              child: _guard(Tooltip(
                message: strings.jumpToPage,
                child: TextButton(
                  onPressed: () =>
                      _showPageJumpDialog(strings, displayedPage, pageCount),
                  child: Text(
                    _spread && displayedPage < pageCount
                        ? strings.readerSpread(displayedPage, displayedPage + 1, pageCount)
                        : strings.readerPageIndicator(displayedPage, pageCount),
                    textAlign: TextAlign.center,
                  ),
                ),
              )),
            ),
            IconButton(
              tooltip: strings.nextPage,
              onPressed: pageIndex + _stride < pageCount
                  ? () => unawaited(_navigateToPage(pageIndex + _stride))
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      );
    },
  );

  final _measuredPages = <(Size, double, double, String?, double, TextStyle?), List<TextRange>>{};

  // Measure actual lines in narrow columns. Lay out a bounded chunk at a
  // time and keep its last partial page for the next chunk.
  List<TextRange> _bookPages(Size area) {
    final scale = (_layout?['scale'] as num?)?.toDouble() ??
        MediaQuery.textScalerOf(context).scale(16) / 16;
    final style = Theme.of(context).textTheme.bodyLarge?.copyWith(
      fontSize: _readerFontSize,
      height: _lineSpacing,
      fontFamily: _readerFontFamily,
    );
    final key = (area, _readerFontSize, _lineSpacing, _readerFontFamily, scale, style);
    final cached = _measuredPages.remove(key);
    if (cached != null) {
      _measuredPages[key] = cached;
      return cached;
    }
    final pages = <TextRange>[];
    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      textAlign: _justify ? TextAlign.justify : TextAlign.start,
      textScaler: TextScaler.linear(scale),
    );
    try {
      var start = 0;
      while (start < text.length) {
        final limit = math.min(start + 8192, text.length);
        painter.text = TextSpan(text: _shownText(start, limit), style: style);
        painter.layout(maxWidth: math.max(1.0, area.width - _sides * 2 - 2));
        final base = start;
        var height = 0.0;
        for (final line in painter.computeLineMetrics()) {
          if (height > 0 && height + line.height > area.height - 58) {
            final offset = painter.getPositionForOffset(
              Offset(0, line.baseline - line.ascent / 2),
            ).offset;
            final end = _sourceOffset(offset, base);
            if (end > start) {
              pages.add(TextRange(start: start, end: end));
              start = end;
            }
            height = 0;
          }
          height += line.height;
        }
        if ((limit == text.length || start == base) && start < limit) {
          pages.add(TextRange(start: start, end: limit));
          start = limit;
        }
      }
    } finally {
      painter.dispose();
    }
    _measuredPages[key] = pages;
    if (_measuredPages.length > 3) {
      _measuredPages.remove(_measuredPages.keys.first);
    }
    return pages;
  }

  List<TextRange> _paginateText(Size area) {
    if (text.isNotEmpty && (_layout?['measured'] == true ||
        (_layout == null && _spread) || _hyphens || _justify || _sides != 26)) {
      return _bookPages(area);
    }
    final contentWidth = (area.width - _sides * 2).clamp(1.0, double.infinity);
    final contentHeight = (area.height - 56).clamp(1.0, double.infinity);
    final averageCharacterWidth = _readerFontSize * .52;
    final lineHeight = _readerFontSize * _lineSpacing;
    final charactersPerPage = math.max(
      120,
      (contentWidth / averageCharacterWidth * contentHeight / lineHeight)
          .floor(),
    );
    if (text.isEmpty) return const [TextRange(start: 0, end: 0)];
    final pages = <TextRange>[];
    var start = 0;
    while (start < text.length) {
      var end = math.min(start + charactersPerPage, text.length);
      if (end < text.length) {
        final wordBoundary = text.lastIndexOf(' ', end);
        if (wordBoundary > start + (charactersPerPage * .65).floor()) {
          end = wordBoundary + 1;
        }
      }
      pages.add(TextRange(start: start, end: end));
      start = end;
    }
    return pages;
  }

  void _scheduleTextPageRestoration() {
    if (_textPageRestorationScheduled) return;
    _textPageRestorationScheduled = true;
    _isRestoringTextPage = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !comicController.hasClients) {
        _isRestoringTextPage = false;
        return;
      }
      if (!_usesPaginatedText || _textPageRanges.isEmpty) return;
      final target = restoredTextPage(
        _textPageRanges,
        widget.book.textOffset,
        widget.book.progress,
        widget.book.currentPage,
      );
      widget.book.textOffset ??= _textPageRanges[target].start;
      comicController.jumpToPage(target ~/ _stride);
      comicPageIndex = target;
      widget.book.currentPage = target + 1;
      widget.book.progress = _lastVisible(target, _textPageRanges.length) / _textPageRanges.length;
      _isRestoringTextPage = false;
      _persistReadingPosition();
      if (mounted) setState(() {});
    });
  }

  void _handleTextPageChanged(int page, int pageCount) {
    if (_isRestoringTextPage || pageCount == 0) return;
    _clearObjectSelection();
    if (_firstPage(page) != _firstPage(comicPageIndex) &&
        (selectionStart != null || selectedText.isNotEmpty)) {
      _clearTextSelection();
    }
    comicPageIndex = page;
    widget.book.textOffset = _textPageRanges[page].start;
    widget.book.currentPage = page + 1;
    widget.book.progress = _lastVisible(page, pageCount) / pageCount;
    _persistReadingPosition();
    if (mounted) setState(() {});
  }

  void _clearTextSelection() {
    _pendingTextMarkup = null;
    _selectionEditor = null;
    _textSelectionRevision++;
    selectedText = '';
    selectionStart = null;
    selectionEnd = null;
    selectedPdfBoxes = [];
    selectedTextIsOcr = false;
    _scheduleBarHiding();
  }

  Future<void> _toggleStylusMode() async {
    penHover.reset();
    setState(() {
      _vertices.clear();
      _regions.clear();
      activeTool = stylusMode ? null : _initialPenTool;
      _shortcutInk.clear();
      _activeMarkupPointerId = null;
      _activeMarkupPointerTool = null;
      _eraserHits.clear();
      activeMarkupPoints = null;
      activeMarkupPage = null;
      fingerPointerId = null;
      fingerDownPosition = null;
      activeInkPoints = null;
      inkPointerId = null;
      stylusMode = !stylusMode;
      if (stylusMode) {
        _clearTextSelection();
      }
    });
    final prefs = await PreferencesStore.getInstance();
    await prefs.setBool('readcon_stylus_highlighter', stylusMode);
    if (mounted) {
      ScaffoldMessenger.of(context).showTimedNotice(
        SnackBar(
          content: Text(
            _compactDevice
                ? (stylusMode
                      ? _appStrings(context).readerTouchDisabled
                      : _appStrings(context).uiTouchEnabled)
                : stylusMode
                ? AppLocalizations.of(context)!.stylusModeEnabled
                : AppLocalizations.of(context)!.stylusModeDisabled,
          ),
        ),
      );
    }
  }

  ScrollPosition? get _readerScrollPosition =>
      scroll.hasClients ? scroll.positions.first : null;

  int get _currentInkPage {
    if (widget.book.ext == 'cbz') return comicPageIndex;
    if (_usesPaginatedText && comicController.hasClients) {
      return (comicController.page ?? 0).round() * _stride;
    }
    if (widget.book.ext == 'pdf') {
      try {
        return pdfController.pageNumber ?? 1;
      } catch (_) {
        return 1;
      }
    }
    return _readingPageIndex;
  }

  int _virtualPageAt(Offset position, Size area) {
    if (_usesPaginatedText && comicController.hasClients) {
      return (comicController.page ?? 0).round() * _stride;
    }
    final documentY = (_readerScrollPosition?.pixels ?? 0.0) + position.dy;
    return area.height > 0 ? (documentY / area.height).floor() : 0;
  }

  bool _isStylus(PointerEvent event) =>
      event.kind == PointerDeviceKind.stylus ||
      event.kind == PointerDeviceKind.invertedStylus;

  bool _isStylusButtonPressed(PointerEvent event) =>
      isStylusButtonPressed(event.kind, event.buttons);

  bool _beginStylusButtonMarkup(
    PointerEvent event,
    Size area, {
    int? pageNumber,
  }) {
    if (_activeMarkupPointerId != null || !_isStylusButtonPressed(event)) {
      return false;
    }
    final tool = readerToolFromName(_preferences.stylusButtonTool);
    if (tool == null || !_usesMarkupGestures(tool)) return false;
    _shortcutInk.clear();
    if (inkPointerId != null) {
      if (inkPointerId != event.pointer || activeInkPoints == null) return false;
      final pieces = _commitInk();
      if (tool == ReaderTool.eraserSelect) _shortcutInk.addAll(pieces);
      if (_verticalMarkupFlow) pageNumber = null;
    }
    penHover.hold();
    _activeMarkupPointerId = event.pointer;
    _activeMarkupPointerTool = tool;
    _eraserHits.clear();
    activeMarkupPoints = [
      _normalizedMarkupPoint(event.localPosition, area, pageNumber),
    ];
    activeMarkupPage =
        pageNumber ??
        (widget.book.ext == 'pdf'
            ? pdfController.pageNumber ?? 1
            : widget.book.ext == 'cbz'
            ? comicPageIndex
            : _virtualPageAt(event.localPosition, area));
    activeInkPoints = null;
    inkPointerId = null;
    _previewEraser(area);
    setState(() {});
    return true;
  }

  ReaderTool? get _effectiveActiveMarkupTool =>
      _activeMarkupPointerTool ?? activeTool;

  bool _isToolActive(ReaderTool tool) =>
      activeTool == tool ||
      _activeMarkupPointerTool == tool ||
      (tool == ReaderTool.ink && stylusMode && activeTool == null);

  bool get _capturesMarkupPointers =>
      (stylusMode &&
          activeTool != ReaderTool.pan &&
          !isNativeTextSelectionTool(activeTool)) ||
      (activeTool != null && _usesMarkupGestures(activeTool!));

  bool _rejectPalm(PointerEvent event) =>
      stylusMode &&
      event.kind == PointerDeviceKind.touch &&
      (inkPointerId != null ||
          _activeMarkupPointerId != null ||
          event.radiusMajor >= 30);

  bool get _verticalMarkupFlow =>
      !_usesPaginatedText && widget.book.ext != 'pdf' && widget.book.ext != 'cbz';

  bool _freeStroke(ReaderTool tool) =>
      tool == ReaderTool.ink || tool == ReaderTool.highlighter || tool == ReaderTool.signature;

  Offset _strokePoint(Offset position, Size area, int page) {
    final point = _normalizedMarkupPoint(position, area, page);
    if (_usesPaginatedText || widget.book.ext == 'pdf' || widget.book.ext == 'cbz' || area.height <= 0) return point;
    return Offset(point.dx, math.max(0.0, ((_readerScrollPosition?.pixels ?? 0) + position.dy) / area.height) - page);
  }

  void _sampleInk(PointerEvent event, Size area) {
    final point = _strokePoint(event.localPosition, area, inkPage);
    final points = activeInkPoints!;
    if (points.isNotEmpty && (points.last - point).distance < .0015) return;
    points.add(point);
    _inkWidths.add(
      event is PointerUpEvent ? _inkWidths.last : penWidthFactor(event),
    );
  }

  List<InkStroke> _commitInk() {
    final modeler = InkStrokeModeler();
    for (final point in activeInkPoints!) {
      modeler.addPoint(point);
    }
    final stroke = InkStroke(
      page: inkPage,
      points: modeler.optimizedPath,
      widthFactors: _inkWidths.any((w) => w != 1) ? _inkWidths : const [],
      color: _preferences.readerMarkupColor,
      width: _preferences.readerMarkupWidth,
    );
    final pieces = splitInkPages(stroke);
    _inkIndex.invalidate();
    final items = widget.book.inkStrokes;
    items.addAll(pieces);
    activeInkPoints = null;
    inkPointerId = null;
    setState(() {});
    () async {
      try {
        if (widget.book.ext == 'pdf') {
          await _rebuildPdf();
        } else {
          await _saveAnnotationEdit();
        }
      } catch (error, stackTrace) {
        debugPrint('Saving handwriting failed: $error\n$stackTrace');
        _inkIndex.invalidate();
        items.removeWhere(pieces.contains);
        if (mounted) {
          setState(() {});
          ScaffoldMessenger.of(context).showTimedNotice(
            SnackBar(
              content: Text(
                AppLocalizations.of(context)!.saveHandwritingError(errorText(error)),
              ),
            ),
          );
        }
      }
    }();
    return pieces;
  }

  void _pointerDown(PointerDownEvent event, Size area, {int? pageNumber}) {
    if (_activeMarkupPointerId != null ||
        inkPointerId != null ||
        _rejectPalm(event))
      return;
    if (_isStylus(event)) {
      fingerPointerId = null;
      fingerDownPosition = null;
    }
    _shortcutInk.clear();
    if (_beginStylusButtonMarkup(event, area, pageNumber: pageNumber)) return;
    if (activeTool != null &&
        !(stylusMode && activeTool == ReaderTool.ink) &&
        _usesMarkupGestures(activeTool!) &&
        shouldRouteMarkupToolPointer(event.kind, stylusMode: stylusMode)) {
      _activeMarkupPointerId = event.pointer;
      _activeMarkupPointerTool = activeTool;
      _eraserHits.clear();
      activeMarkupPoints = [
        _normalizedMarkupPoint(event.localPosition, area, pageNumber),
      ];
      activeMarkupPage =
          pageNumber ??
          (widget.book.ext == 'pdf'
              ? pdfController.pageNumber ?? 1
              : widget.book.ext == 'cbz'
              ? comicPageIndex
              : _virtualPageAt(event.localPosition, area));
      _previewEraser(area);
      setState(() {});
      return;
    }
    if (stylusMode && activeTool != ReaderTool.pan && _isStylus(event)) {
      inkPointerId = event.pointer;
      inkPage = pageNumber ?? _virtualPageAt(event.localPosition, area);
      activeInkPoints = [];
      _inkWidths = [];
      _sampleInk(event, area);
      setState(() {});
      return;
    }
    if (event.kind == PointerDeviceKind.touch) {
      fingerPointerId = event.pointer;
      fingerDownPosition = event.localPosition;
    }
  }

  PointerEvent? _lastPenMove;

  void _pointerMove(PointerMoveEvent event, Size area, {int? pageNumber}) {
    // The translucent page overlay and its parent can both receive the
    // same physical move, with different local transforms.
    final source = event.original ?? event;
    if (identical(source, _lastPenMove)) return;
    _lastPenMove = source;
    if (_activeMarkupPointerId == null &&
        (inkPointerId == null || inkPointerId == event.pointer) &&
        _beginStylusButtonMarkup(
          event,
          area,
          pageNumber: inkPointerId == null ? pageNumber : inkPage,
        )) {
      return;
    }
    if (event.pointer == _activeMarkupPointerId &&
        _activeMarkupPointerTool != null &&
        activeMarkupPoints != null) {
      final tool = _activeMarkupPointerTool!;
      final point = _strokePoint(event.localPosition, area, activeMarkupPage!);
      if (tool == ReaderTool.laserPointer) {
        activeMarkupPoints![0] = point;
      } else if (tool == ReaderTool.ink ||
          tool == ReaderTool.highlighter ||
          tool == ReaderTool.eraser ||
          tool == ReaderTool.eraserSelect ||
          tool == ReaderTool.signature ||
          tool == ReaderTool.area ||
          tool == ReaderTool.perimeter ||
          tool == ReaderTool.polyLength ||
          tool == ReaderTool.polyLine) {
        activeMarkupPoints!.add(point);
      } else {
        if (activeMarkupPoints!.length == 1) {
          activeMarkupPoints!.add(point);
        } else {
          activeMarkupPoints![1] = point;
        }
      }
      final previousHits = _eraserHits.length;
      _previewEraser(area);
      if (tool == ReaderTool.eraser || tool == ReaderTool.eraserSelect) {
        activeMarkupPoints = [point];
        if (_eraserHits.length != previousHits) setState(() {});
      }
      _markupRepaint.value++;
      return;
    }
    if (event.pointer == inkPointerId && activeInkPoints != null) {
      _sampleInk(event, area);
      _inkRepaint.value++;
    }
  }

  void _pointerUp(PointerUpEvent event, Size area, {int? pageNumber}) {
    if (event.pointer == _activeMarkupPointerId &&
        _activeMarkupPointerTool != null &&
        activeMarkupPoints != null) {
      final points = List<Offset>.of(activeMarkupPoints!);
      final tool = _activeMarkupPointerTool!;
      final page = activeMarkupPage;
      final finalPoint = _strokePoint(event.localPosition, area, page!);
      if ({
        ReaderTool.ink,
        ReaderTool.highlighter,
        ReaderTool.eraser,
        ReaderTool.eraserSelect,
        ReaderTool.signature,
        ReaderTool.area,
        ReaderTool.perimeter,
        ReaderTool.polyLength,
        ReaderTool.polyLine,
      }.contains(tool)) {
        if (points.last != finalPoint) points.add(finalPoint);
      } else if (points.length == 1) {
        points.add(finalPoint);
      } else {
        points[1] = finalPoint;
      }
      if ((tool == ReaderTool.eraser || tool == ReaderTool.eraserSelect) &&
          activeMarkupPoints!.last != finalPoint) {
        activeMarkupPoints!.add(finalPoint);
        _previewEraser(area);
      }
      _shortcutInk.clear();
      _activeMarkupPointerId = null;
      _activeMarkupPointerTool = null;
      activeMarkupPoints = null;
      activeMarkupPage = null;
      unawaited(_finishMarkupGesture(tool, points, pageNumber ?? page, area));
      setState(() {});
      return;
    }
    if (event.pointer == inkPointerId && activeInkPoints != null) {
      _sampleInk(event, area);
      _commitInk();
      return;
    }

    if (event.kind == PointerDeviceKind.touch &&
        event.pointer == fingerPointerId &&
        fingerDownPosition != null) {
      final delta = event.localPosition - fingerDownPosition!;
      int? swipeStep;
      final horizontalFlow = _pageAxis == Axis.horizontal;
      if (delta.distance > _pageDragThreshold) {
        if (horizontalFlow && delta.dx.abs() >= delta.dy.abs()) {
          swipeStep = delta.dx < 0 ? 1 : -1;
        } else if (!horizontalFlow && delta.dy.abs() > delta.dx.abs()) {
          swipeStep = delta.dy < 0 ? 1 : -1;
        }
      }
      if (swipeStep != null) {
        if (widget.book.ext != 'pdf') {
          _turnPageByFinger(event.localPosition, area, step: swipeStep);
        }
      } else if (delta.distance <= _pageDragThreshold) {
        _turnPageByFinger(event.localPosition, area);
      }
    }
    fingerPointerId = null;
    fingerDownPosition = null;
  }

  void _pointerCancel(PointerCancelEvent event) {
    if (event.pointer == _activeMarkupPointerId) {
      _shortcutInk.clear();
      _activeMarkupPointerId = null;
      _activeMarkupPointerTool = null;
      _eraserHits.clear();
      activeMarkupPoints = null;
      activeMarkupPage = null;
      if (mounted) setState(() {});
    }
    if (event.pointer == inkPointerId) {
      activeInkPoints = null;
      inkPointerId = null;
      if (mounted) setState(() {});
    }
    if (event.pointer == fingerPointerId) {
      fingerPointerId = null;
      fingerDownPosition = null;
    }
  }

  bool _usesMarkupGestures(ReaderTool tool) => {
    ReaderTool.ink,
    ReaderTool.highlighter,
    ReaderTool.lassoSelect,
    ReaderTool.eraserSelect,
    ReaderTool.select,
    ReaderTool.line,
    ReaderTool.arrow,
    ReaderTool.polyLine,
    ReaderTool.rectangle,
    ReaderTool.ellipse,
    ReaderTool.polygon,
    ReaderTool.cloud,
    ReaderTool.tape,
    ReaderTool.laserPointer,
    ReaderTool.callout,
    ReaderTool.note,
    ReaderTool.pin,
    ReaderTool.hyperlink,
    ReaderTool.stamp,
    ReaderTool.signature,
    ReaderTool.length,
    ReaderTool.perimeter,
    ReaderTool.polyLength,
    ReaderTool.area,
    ReaderTool.volume,
    ReaderTool.rectangleArea,
    ReaderTool.redaction,
    ReaderTool.calibration,
  }.contains(tool);

  int _markupColorFor(ReaderTool tool) => switch (tool) {
    ReaderTool.lassoSelect => 0xff607d8b,
    ReaderTool.pin => 0xffc62828,
    ReaderTool.signature || ReaderTool.redaction => 0xff202020,
    _ => _preferences.readerMarkupColor,
  };

  String _previewMeasure(int page, Size area) {
    final tool = _effectiveActiveMarkupTool;
    if (tool == null ||
        !isTransientMeasurementTool(tool) ||
        widget.book.ext != 'pdf')
      return '';
    final strings = AppLocalizations.of(context)!;
    final unit = widget.book.calibrationScales.containsKey(page)
        ? widget.book.calibrationUnits[page] ?? strings.customUnit
        : strings.pointsUnit;
    final path = switch (tool) {
      ReaderTool.polyLength || ReaderTool.area || ReaderTool.perimeter =>
        simplifyMarkupPoints(activeMarkupPoints!, area),
      _ => activeMarkupPoints!,
    };
    final value = _markupMeasurement(tool, path, page, area);
    return readerMeasurePreview(tool, _decimal(context).format(value), unit, strings);
  }

  double _markupWidthFor(ReaderTool tool) => tool == ReaderTool.highlighter
      ? _markerWidth
      : (tool == ReaderTool.eraser || tool == ReaderTool.eraserSelect)
      ? _eraserRadius * 2
      : _preferences.readerMarkupWidth;

  Offset _normalizedMarkupPoint(Offset position, Size area, [int? pageNumber]) {
    var y = position.dy;
    if (!_usesPaginatedText &&
        widget.book.ext != 'pdf' &&
        widget.book.ext != 'cbz') {
      final page =
          pageNumber ?? activeMarkupPage ?? _virtualPageAt(position, area);
      final documentY = (_readerScrollPosition?.pixels ?? 0.0) + position.dy;
      y = documentY - page * area.height;
    }
    return Offset(
      area.width <= 0
          ? 0
          : (position.dx / area.width).clamp(0.0, 1.0).toDouble(),
      area.height <= 0 ? 0 : (y / area.height).clamp(0.0, 1.0).toDouble(),
    );
  }

  int _markupPageNumber(Size area, [int? pageNumber]) {
    if (pageNumber != null) return pageNumber;
    if (widget.book.ext == 'pdf') return pdfController.pageNumber ?? 1;
    if (widget.book.ext == 'cbz') return comicPageIndex;
    return _virtualPageAt(Offset.zero, area);
  }

  List<BookMarkup> _pdfTextHighlightMarkups(
    Iterable<PdfHighlightBox> boxes, {
    required int color,
    required String text,
    String kind = 'textHighlight',
  }) {
    final boxesByPage = <int, List<PdfHighlightBox>>{};
    for (final box in boxes) {
      boxesByPage.putIfAbsent(box.page, () => []).add(box);
    }
    return [
      for (final entry in boxesByPage.entries)
        BookMarkup(
          page: entry.key,
          kind: kind,
          points: const [],
          quads: [for (final box in entry.value) box.normalizedQuad],
          color: color,
          fillColor: color,
          text: text,
        ),
    ];
  }

  List<BookMarkup> get _pdfDisplayMarkups {
    final markups = List<BookMarkup>.of(_visibleItems(widget.book.markups));
    for (final highlight in widget.book.highlights) {
      if (_eraserHits.contains(highlight)) continue;
      markups.addAll(
        _pdfTextHighlightMarkups(
          highlight.pdfBoxes,
          color: highlight.color,
          text: highlight.quote,
        ),
      );
    }
    final selectedTool = isTextMarkupTool(activeTool) ? activeTool : null;
    if (selectedTool != null && selectedPdfBoxes.isNotEmpty) {
      markups.addAll(
        _pdfTextHighlightMarkups(
          unmarkedPdfBoxes(
            widget.book.markups,
            selectedPdfBoxes,
            selectedTool.name,
            selectedText,
          ),
          color: _preferences.readerMarkupColor,
          text: selectedText,
          kind: selectedTool.name,
        ),
      );
    }
    return markups;
  }

  void _queueTextSelectionMarkup(
    ReaderTool tool,
    String quote,
    int start,
    int end,
  ) {
    _scheduleTextMarkup(() {
      unawaited(_saveTextSelectionMarkup(tool, quote, start, end));
    });
  }

  Future<void> _saveTextSelectionMarkup(
    ReaderTool tool,
    String quote,
    int start,
    int end,
  ) async {
    if (!mounted ||
        !isTextMarkupTool(tool) ||
        quote.trim().isEmpty ||
        start < 0 ||
        end <= start ||
        end > text.length ||
        widget.book.highlights.any(
          (highlight) =>
              highlight.start == start &&
              highlight.end == end &&
              highlight.quote == quote &&
              highlight.style == tool.name,
        )) {
      return;
    }
    final markup = BookHighlight(
      start: start,
      end: end,
      quote: quote,
      color: _preferences.readerMarkupColor,
      note: '',
      style: tool.name,
    );
    widget.book.highlights.add(markup);
    setState(_clearTextSelection);
    try {
      await _saveAnnotationEdit();
    } catch (error) {
      widget.book.highlights.remove(markup);
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.saveHighlightError(errorText(error)),
            ),
          ),
        );
      }
    }
  }

  void _queuePdfTextSelectionMarkup(
    ReaderTool tool,
    String quote,
    List<PdfHighlightBox> boxes,
  ) {
    if (boxes.isEmpty) return;
    _scheduleTextMarkup(() {
      if (mounted) {
        unawaited(_addTextMarkup(tool, quote: quote, boxes: boxes));
      }
    });
  }

  Future<void> _activateTool(ReaderTool tool) async {
    if (_choosingWord) _cancelPick();
    penHover.reset();
    if (activeTool != tool) {
      _vertices.clear();
      _regions.clear();
      _pendingTextMarkup = null;
      _pdfSelectionRequestId++;
    }
    if (_selectedIndex != null) {
      setState(_clearObjectSelection);
    }
    if (tool == ReaderTool.textSelect) {
      setState(() {
        activeTool = tool;
        _activeMarkupPointerId = null;
        _activeMarkupPointerTool = null;
        _eraserHits.clear();
        activeMarkupPoints = null;
        activeMarkupPage = null;
        selectedMarkupIndex = null;
        activeInkPoints = null;
        inkPointerId = null;
        _clearTextSelection();
      });
      return;
    }
    if (isTextMarkupTool(tool)) {
      _pendingTextMarkup = null;
      setState(() {
        activeTool = tool;
        activeInkPoints = null;
        inkPointerId = null;
        _eraserHits.clear();
        activeMarkupPoints = null;
        _activeMarkupPointerId = null;
        _activeMarkupPointerTool = null;
        selectedMarkupIndex = null;
        _clearTextSelection();
      });
      return;
    }
    if (tool == ReaderTool.bookmark) {
      _deactivateMarkupTool();
      final current = widget.book.ext == 'pdf'
          ? (pdfController.pageNumber ?? 1)
          : widget.book.ext == 'cbz'
          ? comicPageIndex
          : _currentInkPage;
      final offsets = widget.book.bookmarkOffsets;
      var page = current;
      if (_flowing) {
        final anchor = _visibleOffset();
        final existing = widget.book.bookmarks.where((key) {
          final offset = offsets[key];
          return offset == anchor ||
              (offset == null ? key : _pageForOffset(offset)) == current;
        }).firstOrNull;
        if (existing != null) {
          page = existing;
        } else {
          while (widget.book.bookmarks.contains(page)) {
            page++;
          }
        }
      }
      final previousOffset = offsets[page];
      final wasBookmarked = widget.book.bookmarks.contains(page);
      if (wasBookmarked) {
        offsets.remove(page);
      } else if (_flowing) {
        offsets[page] = _visibleOffset();
      }
      if (wasBookmarked) {
        widget.book.bookmarks.remove(page);
      } else {
        widget.book.bookmarks.add(page);
        widget.book.bookmarks.sort();
      }
      try {
        await widget.onSave();
      } catch (error) {
        if (previousOffset == null) {
          offsets.remove(page);
        } else {
          offsets[page] = previousOffset;
        }
        if (wasBookmarked) {
          widget.book.bookmarks.add(page);
          widget.book.bookmarks.sort();
        } else {
          widget.book.bookmarks.remove(page);
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showTimedNotice(
            SnackBar(
              content: Text(
                AppLocalizations.of(context)!.saveBookmarkError(errorText(error)),
              ),
            ),
          );
        }
        return;
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(
              widget.book.bookmarks.contains(page)
                  ? AppLocalizations.of(context)!.bookmarkAdded(
                      current + (widget.book.ext == 'pdf' ? 0 : 1),
                    )
                  : AppLocalizations.of(context)!.bookmarkRemoved,
            ),
          ),
        );
      }
      return;
    }
    if (tool == ReaderTool.markupLibrary) {
      _deactivateMarkupTool();
      _showHighlights();
      return;
    }
    if (tool == ReaderTool.image || tool == ReaderTool.imgFromCamera) {
      _deactivateMarkupTool();
      if (widget.book.ext == 'pdf') {
        await _insertImage();
      } else if (mounted) {
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(content: Text(AppLocalizations.of(context)!.imageOnlyPdf)),
        );
      }
      return;
    }
    if (tool == ReaderTool.snapshot) {
      _deactivateMarkupTool();
      await _captureSnapshot();
      return;
    }
    if (tool == ReaderTool.audio) {
      _deactivateMarkupTool();
      await _openAudioNotes();
      return;
    }
    if (tool == ReaderTool.text) {
      return _activateTool(ReaderTool.callout);
    }
    setState(() {
      activeTool = tool;
      activeInkPoints = null;
      inkPointerId = null;
      _shortcutInk.clear();
      _activeMarkupPointerId = null;
      _activeMarkupPointerTool = null;
      activeMarkupPage = null;
      _eraserHits.clear();
      activeMarkupPoints = null;
      selectedMarkupIndex = null;
      _clearTextSelection();
    });
    if (const {ReaderTool.polyLength, ReaderTool.area, ReaderTool.perimeter}.contains(tool)) {
      ScaffoldMessenger.of(context).showTimedNotice(
        SnackBar(content: Text(_appStrings(context).tapVertices)),
      );
    }
  }

  String get _searchSelection =>
      selectedTextIsOcr || isTextMarkupTool(activeTool)
      ? ''
      : selectedText.trim();

  bool _available(ReaderTool t) {
    if (t == ReaderTool.pan && _touchLocked) return false;
    return widget.book.ext == 'pdf' ||
      !(widget.book.ext == 'cbz' && (isTextMarkupTool(t) || t == ReaderTool.textSelect)) &&
      !(isTransientMeasurementTool(t) ||
          const {
            ReaderTool.image,
            ReaderTool.imgFromCamera,
            ReaderTool.calibration,
            ReaderTool.redaction,
          }.contains(t));
  }

  String _hint(ReaderTool tool, String group) {
    if (widget.book.ext == 'cbz' && (isTextMarkupTool(tool) || tool == ReaderTool.textSelect)) {
      return _appStrings(context).freehandMarkerHint;
    }
    if (!_available(tool)) return _appStrings(context).uiPDFOnly;
    return switch (tool) {
      ReaderTool.lassoSelect => _appStrings(context).lassoSelectionHint,
      ReaderTool.textHighlight => _appStrings(context).uiHighlightAPassageWithoutANote,
      ReaderTool.highlighter => _appStrings(context).uiDrawATranslucentStroke,
      ReaderTool.audio => _appStrings(context).uiRecordOrListenOnThisPage,
      ReaderTool.select => _appStrings(context).uiTapToEditDuplicateOrDelete,
      ReaderTool.note ||
      ReaderTool.stamp ||
      ReaderTool.callout ||
      ReaderTool.pin ||
      ReaderTool.hyperlink => _appStrings(context).uiTapToInsertAndDragToMove,
      ReaderTool.perimeter ||
      ReaderTool.area => _appStrings(context).uiTraceTheOutline,
      ReaderTool.eraserSelect => _appStrings(context).uiDragAcrossItemsToErase,
      ReaderTool.textSelect => _appStrings(context).selectPassageHint,
      ReaderTool.pan => _appStrings(context).uiDragToNavigate,
      ReaderTool.bookmark => _appStrings(context).uiToggleThePageBookmark,
      ReaderTool.markupLibrary => _appStrings(context).uiFindAndExportAnnotations,
      ReaderTool.snapshot => _appStrings(context).uiCaptureAPageRegion,
      ReaderTool.image => _appStrings(context).uiChooseAnImageFile,
      ReaderTool.redaction => _appStrings(context).uiRemoveContentInACopy,
      ReaderTool.calibration => _appStrings(context).uiSetAReferenceDistance,
      _ =>
        isExternalSearchTool(tool)
            ? _appStrings(context).uiSearchForTheSelection
            : isTransientMeasurementTool(tool)
            ? _appStrings(context).uiDragToMeasure
            : tool.name.startsWith('text')
            ? _appStrings(context).uiSelectAPassage
            : _appStrings(context).uiDragOnThePageToDraw,
    };
  }

  Widget _sizeControl(ReaderTool tool) {
    final erasing = tool == ReaderTool.eraserSelect;
    final marker = tool == ReaderTool.highlighter;
    final label = erasing
        ? _appStrings(context).uiEraserSize
        : marker
        ? _appStrings(context).uiMarkerWidth
        : _appStrings(context).markupStrokeWidth;
    double width = erasing
        ? _eraserRadius
        : marker
        ? _markerWidth
        : _preferences.readerMarkupWidth;
    return StatefulBuilder(
      builder: (context, refresh) => Padding(
        padding: const EdgeInsetsDirectional.only(
          start: 56,
          end: 16,
          bottom: 8,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$label · ${width.round()}',
              style: Theme.of(context).textTheme.labelMedium,
            ),
            Row(
              children: [
                Expanded(
                  child: Slider(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    min: erasing
                        ? 6
                        : marker
                        ? 8
                        : 1,
                    max: erasing ? 24 : 40,
                    divisions: erasing
                        ? 18
                        : marker
                        ? 32
                        : 39,
                    value: width,
                    label: width.round().toString(),
                    onChanged: (value) => refresh(() => width = value),
                    onChangeEnd: (value) {
                      unawaited(_updateReaderPreferences(_preferences.copyWith(
                        readerEraserRadius: erasing ? value : null,
                        readerMarkerWidth: marker ? value : null,
                        readerMarkupWidth: !marker && !erasing ? value : null,
                      )));
                    },
                  ),
                ),
                SizedBox.square(
                  dimension: 48,
                  child: Center(
                    child: Container(
                      width: erasing ? width * 2 : 42,
                      height: erasing ? width * 2 : width,
                      decoration: BoxDecoration(
                        shape: erasing ? BoxShape.circle : BoxShape.rectangle,
                        border: erasing
                            ? Border.all(
                                color: Theme.of(context).colorScheme.onSurface,
                              )
                            : null,
                        color: erasing
                            ? null
                            : Color(_preferences.readerMarkupColor)
                                  .withValues(alpha: marker ? .4 : 1),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openToolPicker() async {
    final query = _searchSelection;
    final strings = _appStrings(context);
    ReaderTool? expanded = activeTool;
    final tool = await showModalBottomSheet<ReaderTool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * .8,
          child: StatefulBuilder(
            builder: (context, updateSheet) => ListView(
              padding: const EdgeInsets.all(12),
              children: [
                ListTile(
                  title: Text(
                    strings.toolPickerTitle,
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(strings.toolPickerHint),
                ),
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    for (final color in const [
                      0xff185d9b,
                      0xff202020,
                      0xffc62828,
                      0xff2e7d32,
                      0xff6a1b9a,
                      0xffff9800,
                      0xffffeb3b,
                    ])
                      IconButton(
                        tooltip: _swatchName(color, strings),
                        isSelected: _preferences.readerMarkupColor == color,
                        icon: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(color),
                            border: Border.all(color: Theme.of(context).colorScheme.outline),
                          ),
                          child: _preferences.readerMarkupColor == color
                              ? Icon(
                                  Icons.check,
                                  color: _inkFor(Color(color)),
                                  size: 20,
                                )
                              : null,
                        ),
                        onPressed: () {
                          unawaited(
                            _updateReaderPreferences(
                              _preferences.copyWith(readerMarkupColor: color),
                            ),
                          );
                          updateSheet(() {});
                        },
                      ),
                  ],
                ),
                for (final group in <(String, List<ReaderTool>)>[
                  (
                    strings.inkAndSelection,
                    [
                      ReaderTool.ink,
                      ReaderTool.highlighter,
                      ReaderTool.lassoSelect,
                      ReaderTool.textSelect,
                      ReaderTool.eraserSelect,
                      ReaderTool.select,
                      if (_available(ReaderTool.pan)) ReaderTool.pan,
                    ],
                  ),
                  (
                    strings.drawingAndShapes,
                    [
                      ReaderTool.line,
                      ReaderTool.arrow,
                      ReaderTool.polyLine,
                      ReaderTool.rectangle,
                      ReaderTool.ellipse,
                      ReaderTool.polygon,
                      ReaderTool.cloud,
                      ReaderTool.tape,
                      ReaderTool.laserPointer,
                    ],
                  ),
                  (
                    strings.textAndReview,
                    [
                      ReaderTool.callout,
                      ReaderTool.textHighlight,
                      ReaderTool.textUnderline,
                      ReaderTool.textSquiggly,
                      ReaderTool.textStrike,
                      ReaderTool.note,
                      ReaderTool.pin,
                      ReaderTool.markupLibrary,
                    ],
                  ),
                  if (query.isNotEmpty)
                    (strings.externalSearch, externalSearchActions),
                  (
                    strings.insert,
                    [
                      ReaderTool.image,
                      ReaderTool.hyperlink,
                      ReaderTool.audio,
                      ReaderTool.snapshot,
                      ReaderTool.bookmark,
                      ReaderTool.stamp,
                    ],
                  ),
                  (
                    strings.measurementAndRedaction,
                    [
                      ReaderTool.calibration,
                      ReaderTool.length,
                      ReaderTool.perimeter,
                      ReaderTool.polyLength,
                      ReaderTool.area,
                      ReaderTool.volume,
                      ReaderTool.rectangleArea,
                      ReaderTool.redaction,
                    ],
                  ),
                ]) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 14, 12, 4),
                    child: Text(
                      group.$1,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  for (final tool in group.$2) ...[
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                      ),
                      minLeadingWidth: 24,
                      horizontalTitleGap: 16,
                      leading: Icon(tool.icon),
                      enabled: _available(tool),
                      subtitle: Text(_hint(tool, group.$1)),
                      title: Text(tool.localizedLabel(strings)),
                      selected: activeTool == tool,
                      selectedColor: Theme.of(sheetContext).colorScheme.onPrimaryContainer,
                      selectedTileColor: Theme.of(sheetContext)
                          .colorScheme
                          .primaryContainer,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      trailing:
                          const [
                            ReaderTool.ink,
                            ReaderTool.highlighter,
                            ReaderTool.eraserSelect,
                          ].contains(tool)
                          ? IconButton(
                              tooltip:
                                  '${tool.localizedLabel(strings)} · ${strings.markupStrokeWidth}',
                              color: activeTool == tool
                                  ? Theme.of(sheetContext).colorScheme.onPrimaryContainer
                                  : null,
                              icon: Icon(
                                expanded == tool
                                    ? Icons.expand_less
                                    : Icons.tune,
                              ),
                              onPressed: () => updateSheet(
                                () => expanded = expanded == tool ? null : tool,
                              ),
                            )
                          : activeTool == tool
                          ? Icon(
                              Icons.check_circle,
                              color: Theme.of(sheetContext).colorScheme.onPrimaryContainer,
                            )
                          : null,
                      onTap: () {
                        if (isExternalSearchTool(tool)) {
                          Navigator.pop(sheetContext);
                          unawaited(_launchExternalTextSearch(context, tool, query));
                        } else {
                          Navigator.pop(sheetContext, tool);
                        }
                      },
                    ),
                    if (tool == expanded &&
                        const [
                          ReaderTool.ink,
                          ReaderTool.highlighter,
                          ReaderTool.eraserSelect,
                        ].contains(tool))
                      _sizeControl(tool),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
    if (tool != null && mounted) await _activateTool(tool);
  }

  void _turnPageByFinger(Offset tap, Size area, {int? step}) {
    if (_touchLocked) return;
    step ??= tap.dx < area.width * .35 ? -1 : 1;
    if (_spread) {
      final next = _firstPage(_readingPageIndex) + step * _stride;
      if (next >= 0 && next < _readingPageCount) {
        unawaited(_navigateToPage(next));
      }
      return;
    }
    if (_usesPaginatedText) {
      unawaited(_navigateToPage(comicPageIndex + step));
      return;
    }
    if (widget.book.ext == 'cbz') {
      if (comicPages.isEmpty || !comicController.hasClients) return;
      final next = (comicPageIndex + step).clamp(0, comicPages.length - 1);
      comicController.animateToPage(
        next,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
      return;
    }
    if (widget.book.ext == 'pdf') {
      try {
        final next = ((pdfController.pageNumber ?? 1) + step).clamp(
          1,
          pdfController.pageCount,
        );
        unawaited(_navigateToPage(next - 1));
      } catch (_) {}
      return;
    }
    final position = _readerScrollPosition;
    if (position == null) return;
    final next = (position.pixels + area.height * step)
        .clamp(0.0, position.maxScrollExtent)
        .toDouble();
    scroll.animateTo(
      next,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final phone = _preferences.readerTwoPages && _compactDevice &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    _setLandscape(phone);
    final rotate = phone && media.orientation == Orientation.portrait;
    return AbsorbPointer(
      absorbing: _restoringHistory,
      child: RotatedBox(
      quarterTurns: rotate ? 1 : 0,
      child: MediaQuery(
        data: rotate ? media.copyWith(size: media.size.flipped) : media,
        child: Builder(builder: _buildReader),
      ),
      ),
    );
  }

  bool _landscape = false;

  void _setLandscape(bool enabled) {
    if (_landscape == enabled) return;
    _landscape = enabled;
    unawaited(_applyOrientation(enabled));
  }

  Future<void> _applyOrientation(bool enabled) async {
    try {
      if (kIsWeb) {
        await readerLandscape(enabled);
      } else {
        await keys.SystemChrome.setPreferredOrientations(enabled
            ? [keys.DeviceOrientation.landscapeLeft, keys.DeviceOrientation.landscapeRight]
            : []);
      }
    } catch (_) {
      // The rotated viewport also works when the platform refuses a lock.
    }
  }

  PopupMenuItem<String> _modeItem(String value, String label, bool enabled) =>
      PopupMenuItem<String>(
        value: value,
        child: Semantics(
          checked: enabled,
          child: Row(
            children: [
              // The app bar follows the page, but the popup follows the app.
              Icon(
                enabled ? Icons.check_box : Icons.check_box_outline_blank,
                color: Theme.of(context).colorScheme.onSurface,
              ),
              const SizedBox(width: 10),
              Flexible(child: Text(label)),
            ],
          ),
        ),
      );

  Widget _buildReader(BuildContext context) {
    final isPdf = widget.book.ext == 'pdf';
    final strings = _appStrings(context);
    final ink = _preferences.readerBackground.foreground;
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 560;
    final split = _PaneScope.maybeOf(context)?.splitReader;
    final statistics = AppSettingsScope.maybeOf(context)?.onStatistics;
    final dockTop = _barsHidden && _selectionNearBottom && _searchSelection.isNotEmpty;
    final actions = _readerActions(context, strings, isPdf, ink, dockTop);
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _handleReaderPointerDown,
      onPointerMove: _trackBarTap,
      onPointerUp: (event) {
        _finishReaderPointer(event);
        if (!_selectionPointers.remove(event.pointer)) return;
        final apply = _pendingTextMarkup;
        if (apply != null) _scheduleTextMarkup(apply);
      },
      onPointerCancel: (event) {
        _finishReaderPointer(event);
        if (!_selectionPointers.remove(event.pointer)) return;
        _pendingTextMarkup = null;
        _pdfSelectionRequestId++;
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: _preferences.readerBackground.color,
        extendBody: _barsHidden,
        extendBodyBehindAppBar: dockTop,
        appBar: dockTop
            ? PreferredSize(preferredSize: const Size.fromHeight(64), child: actions!)
            : _barsHidden ? null : AppBar(
          leading: Navigator.of(context).canPop()
              ? _guard(const BackButton())
              : null,
          backgroundColor: _preferences.readerBackground.color,
          foregroundColor: _preferences.readerBackground.foreground,
          surfaceTintColor: Colors.transparent,
          title: Text(
            widget.book.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            ...<Widget>[
              if (!compact) ...[
                IconButton(
                  tooltip: strings.savedMarkups,
                  onPressed: _showHighlights,
                  icon: ListenableBuilder(
                    listenable: _pdfPage,
                    builder: (_, _) => Badge(
                      isLabelVisible: widget.book.audioNotes.any(
                        (n) => n.page == _currentInkPage,
                      ),
                      label: const Icon(
                        Icons.headphones,
                        size: 12,
                        color: Colors.white,
                      ),
                      child: const Icon(Icons.edit_note),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: strings.searchInBook,
                  onPressed: _searchBook,
                  icon: const Icon(Icons.search),
                ),
                IconButton(
                  tooltip: strings.readerAppearance,
                  icon: const Icon(Icons.tune),
                  onPressed: _openReaderAppearanceSettings,
                ),
              ],
              PopupMenuButton<int>(
                tooltip: isPdf
                    ? '${strings.zoomOut} / ${strings.zoomIn}'
                    : strings.fontSize,
                icon: const Icon(Icons.text_fields),
                onOpened: _onReaderMenuOpened,
                onCanceled: _onReaderMenuClosed,
                onSelected: (v) {
                  _onReaderMenuClosed();
                  unawaited(_adjustReadingSize(v));
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: -1,
                    child: Text(
                      isPdf ? strings.zoomOut : strings.decreaseText,
                    ),
                  ),
                  PopupMenuItem(
                    value: 1,
                    child: Text(
                      isPdf ? strings.zoomIn : strings.increaseText,
                    ),
                  ),
                ],
              ),
              ...?widget.cloudActions?.call(context),
              if (_supportConfigured(context)) _supportButton(context),
            ].map((action) => _guard(
              SizedBox(width: _barActionWidth(width), child: action),
            )),
            _guard(_bulletinButton(context)),
            Listener(
              onPointerDown: (event) => _touchMenu = !_isStylus(event),
              child: PopupMenuButton<String>(
                tooltip: MaterialLocalizations.of(context).moreButtonTooltip,
                color: Theme.of(context).colorScheme.surfaceContainer,
                onOpened: _onReaderMenuOpened,
                onCanceled: _onReaderMenuClosed,
                itemBuilder: (_) => [
                  _modeItem('readingMode', strings.readingMode, _readingMode),
                  _modeItem('stylus', _modeLabel, stylusMode),
                  if (!_documentLoading && _documentLoadError == null && (!stylusMode || !_touchMenu)) ...[
                    PopupMenuItem(value: 'contents', child: Text(strings.readerContents)),
                    if (_previousPlace != null)
                      PopupMenuItem(value: 'return', child: Text(strings.readerReturn)),
                    if (_flowing || isPdf)
                      PopupMenuItem(value: 'comfort', child: Text(strings.readerComfort)),
                    PopupMenuItem(value: 'eta', child: Text(strings.readerEta)),
                    if (!stylusMode && !_capturesMarkupPointers)
                      PopupMenuItem(value: 'auto', child: Text(_autoTimer == null
                          ? strings.readerScroll : strings.readerStopScroll)),
                  ],
                  if (!stylusMode || !_touchMenu) ...[
                    if (compact) ...[
                      PopupMenuItem(
                        value: 'saved',
                        child: Text(strings.savedMarkups),
                      ),
                      PopupMenuItem(
                        value: 'search',
                        child: Text(strings.searchInBook),
                      ),
                    ],
                    if (widget.book.ext == 'cbz')
                      PopupMenuItem(
                        value: 'ocr',
                        child: Text(strings.comicOcr),
                      ),
                    if (isPdf &&
                        widget.book.calibrationScales.containsKey(
                          _currentInkPage,
                        ))
                      PopupMenuItem(
                        value: 'scale',
                        child: Text(strings.clearScale),
                      ),
                    if (isSpeaking)
                      PopupMenuItem(
                        value: 'stop',
                        child: Text(AppLocalizations.of(context)!.stopReading),
                      ),
                    PopupMenuItem(
                      value: 'tts',
                      child: Text(AppLocalizations.of(context)!.readAloud),
                    ),
                    PopupMenuItem(
                      value: 'voice',
                      child: Text(AppLocalizations.of(context)!.voiceSpeed),
                    ),
                    PopupMenuItem(
                      value: 'sleep',
                      child: Text(AppLocalizations.of(context)!.readingTimer),
                    ),
                    PopupMenuItem(
                      value: 'note',
                      child: Text(AppLocalizations.of(context)!.bookAnnotation),
                    ),
                    const PopupMenuDivider(),
                    if (compact)
                      PopupMenuItem(
                        value: 'appearance',
                        child: Text(strings.readerAppearance),
                      ),
                    if (split != null)
                      PopupMenuItem(value: 'split', child: Text(strings.uiSplitScreen)),
                    if (statistics != null)
                      PopupMenuItem(value: 'stats', child: Text(strings.readingStatisticsTitle)),
                    if (widget.onTheme != null)
                      PopupMenuItem(value: 'theme', child: Text(strings.appTheme)),
                  ],
                ],
                onSelected: (v) async {
                  if (v == 'readingMode') {
                    setState(() => _readingMode = !_readingMode);
                    unawaited(_saveReaderPreference(_readingModeKey, _readingMode));
                  }
                  _onReaderMenuClosed();
                  if (v == 'contents') return _contents();
                  if (v == 'comfort') return _comfort();
                  if (v == 'eta') return _showReadingEstimate();
                  if (v == 'auto') return _autoScroll();
                  if (v == 'return' && _previousPlace != null) {
                    final target = _previousPlace!;
                    setState(() => _previousPlace = null);
                    return _jumpChapter(target);
                  }
                  if (v == 'appearance') await _openReaderAppearanceSettings();
                  if (v == 'split') split?.call();
                  if (v == 'stats') statistics?.call();
                  if (v == 'theme') widget.onTheme?.call();
                  if (v == 'saved') {
                    _showHighlights();
                    return;
                  }
                  if (v == 'search') {
                    _searchBook();
                    return;
                  }
                  if (v == 'ocr') {
                    await _ocrComicPage();
                    return;
                  }
                  if (v == 'scale') {
                    await _setScale([_currentInkPage], null, '');
                    return;
                  }
                  if (v == 'stylus') {
                    await _toggleStylusMode();
                    return;
                  }
                  if (v == 'stop') {
                    await _stopSpeaking();
                    return;
                  }
                  if (v == 'tts') {
                    await _speak();
                    return;
                  }
                  if (v == 'voice') {
                    await _voiceSettings();
                    return;
                  }
                  if (v == 'sleep') {
                    await _sleepSettings();
                    return;
                  }
                  if (v == 'note' && context.mounted) {
                    await _editBookNote(context, widget.book, widget.onSave);
                  }
                },
              ),
            ),
          ],
        ),
        body: _PenZoom(locked: stylusMode, child: _guard(_documentLoading
            ? Center(child: CircularProgressIndicator(color: ink))
            : _documentLoadError != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    '${strings.documentOpenFailure}: ${errorText(_documentLoadError!)}',
                    style: TextStyle(color: ink),
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : LayoutBuilder(
                builder: (context, constraints) {
                  final viewportSize = constraints.biggest;
                  final leafWidth = math.max(1.0, (viewportSize.width - 1) / 2);
                  if (_flowing && !viewportSize.isEmpty) {
                    if (!_hasDrawing || widget.book.drawingLayout == null) {
                      widget.book.drawingLayout = {
                        'w': _spread ? leafWidth : viewportSize.width,
                        'h': viewportSize.height,
                        'font': _preferredFontSize,
                        'spacing': _preferences.readerLineSpacing,
                        'family': _preferences.readerFontFamily,
                        'horizontal': _usesPaginatedText,
                        'measured': _spread || _hyphens || _justify || _sides != 26,
                        'scale':
                            MediaQuery.textScalerOf(context).scale(16) / 16,
                      };
                    }
                    final layout = _layout;
                    if (layout != null)
                      constraints = BoxConstraints.tight(
                        Size(
                          (layout['w'] as num).toDouble(),
                          (layout['h'] as num).toDouble(),
                        ),
                      );
                  }
                  final paginatedText = _usesPaginatedText;
                  final textPageRanges = paginatedText
                      ? _paginateText(_spread && _layout == null
                          ? Size(leafWidth, viewportSize.height)
                          : constraints.biggest)
                      : const <TextRange>[];
                  if (paginatedText) {
                    if (!listEquals(_textPageRanges, textPageRanges)) {
                      _textPageRestorationScheduled = false;
                    }
                    _textPageRanges = textPageRanges;
                    _scheduleTextPageRestoration();
                  } else if (!isPdf &&
                      widget.book.ext != 'cbz' &&
                      !_pageMetricsInitialized) {
                    _pageMetricsInitialized = true;
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) setState(() {});
                    });
                  }
                  late final pageGraphics = ReaderGraphicsIndex(
                    _visibleItems(widget.book.markups),
                  );
                  final transient = _markupPreview != null ||
                      selectedPdfBoxes.isNotEmpty;
                  final layers = transient ? PdfLayerIndex() : _pdfLayers;
                  if (isPdf) {
                    layers.update(widget.book, () => _pdfDisplayMarkups, _eraserHits, transient: transient);
                  }
                  final pdfMarkupsByPage = layers.markups;
                  final pdfImagesByPage = layers.images;
                  final pdfTextByPage = layers.text;
                  final pdfViewerParams = PdfViewerParams(
                    panEnabled: !_touchLocked,
                    scaleEnabled: !_touchLocked,
                    limitRenderingCache: true,
                    maxImageBytesCachedOnMemory: 64 * 1024 * 1024,
                    backgroundColor: _preferences.readerBackground.color,
                    pageImageColorFilter:
                        _preferences.readerBackground.pdfFilter,
                    layoutStrategy: switch ((_spread, _pageAxis)) {
                      (true, Axis.horizontal) => const HorizontalPdfSpreads(),
                      (true, Axis.vertical) => const FacingPagesLayout(
                        coverPage: false,
                        fitMode: PdfFitMode.fit,
                      ),
                      (false, Axis.horizontal) => const SequentialPagesLayout(
                        scrollDirection: Axis.horizontal,
                        fitMode: PdfFitMode.fit,
                      ),
                      (false, Axis.vertical) => const SequentialPagesLayout(),
                    },
                    paging: _pageAxis == Axis.horizontal ||
                            (_spread && _preferences.readerPageFlow == ReaderPageFlow.automatic)
                        ? const PdfPaging()
                        : null,
                    onPageChanged: _handlePdfPageChanged,
                    onViewerReady: (document, controller) {
                      _outlineReady = _readOutline(document);
                      if (mounted && widget.book.pdfOutputDirty) _schedulePdfOutput();
                      unawaited(
                        _restorePdfReadingPosition(document, controller),
                      );
                    },
                    pagePaintCallbacks: [
                      pdfTextSearcher.pageTextMatchPaintCallback,
                    ],
                    pageOverlaysBuilder: (overlayContext, pageRect, page) {
                      final pageMarkups = [
                        ...?pdfMarkupsByPage[page.pageNumber],
                        for (final rect in _regions[page.pageNumber] ?? const <Rect>[])
                          BookMarkup(page: page.pageNumber, kind: 'redaction',
                              points: [rect.topLeft, rect.bottomRight]),
                        if (_vertexPage == page.pageNumber && _vertices.isNotEmpty)
                          BookMarkup(page: page.pageNumber, kind: 'polyLine',
                              points: _vertices, color: _preferences.readerMarkupColor),
                      ];
                      final pageInk = _pageInk(page.pageNumber);
                      final pageImages =
                          pdfImagesByPage[page.pageNumber] ??
                          const <MapEntry<int, BookImage>>[];
                      final pageText =
                          pdfTextByPage[page.pageNumber] ??
                          const <MapEntry<int, BookTextAnnotation>>[];
                      final pageHasMarkups = pageMarkups.isNotEmpty;
                      final pageHasInk = pageInk.isNotEmpty;
                      final pageHasText = pageText.isNotEmpty;
                      final pageHasImages = pageImages.isNotEmpty;
                      final acceptsPointerInput = _capturesMarkupPointers;
                      if (!_choosingWord && !acceptsPointerInput &&
                          !stylusMode &&
                          !pageHasMarkups &&
                          !pageHasInk &&
                          !pageHasText &&
                          !pageHasImages &&
                          _preferences.stylusButtonTool.isEmpty)
                        return const [];
                      final area = pageRect.size;
                      return [
                        if (_vertexPage == page.pageNumber)
                          for (final point in _vertices)
                            Positioned(
                              left: point.dx * area.width - 4, top: point.dy * area.height - 4,
                              child: IgnorePointer(child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Color(_preferences.readerMarkupColor),
                                  shape: BoxShape.circle, border: Border.all(color: Colors.white)),
                                child: const SizedBox.square(dimension: 8),
                              )),
                            ),
                        Positioned.fill(
                          child: Listener(
                            behavior: HitTestBehavior.translucent,
                            onPointerDown: (event) {
                              if (!acceptsPointerInput &&
                                  _isStylusButtonPressed(event)) {
                                _pointerDown(
                                  event,
                                  area,
                                  pageNumber: page.pageNumber,
                                );
                              }
                            },
                            onPointerMove: (event) {
                              if (!acceptsPointerInput &&
                                  (event.pointer == _activeMarkupPointerId ||
                                      _isStylusButtonPressed(event))) {
                                _pointerMove(event, area, pageNumber: page.pageNumber);
                              }
                            },
                            onPointerUp: (event) {
                              if (!acceptsPointerInput &&
                                  event.pointer == _activeMarkupPointerId) {
                                _pointerUp(
                                  event,
                                  area,
                                  pageNumber: page.pageNumber,
                                );
                              }
                            },
                            onPointerCancel: (event) {
                              if (event.pointer == _activeMarkupPointerId) {
                                _pointerCancel(event);
                              }
                            },
                            child: Stack(
                              children: [
                                IgnorePointer(
                                  child: _DrawingLayers(
                                    painter: _InkPainter(
                                      pictures: _pictures,
                                      signal:
                                          inkPage == page.pageNumber &&
                                              activeInkPoints != null
                                          ? _inkRepaint
                                          : null,
                                      strokes: pageInk,
                                      page: page.pageNumber,
                                      active:
                                          activeInkPoints == null ||
                                              inkPage != page.pageNumber
                                          ? null
                                          : InkStroke(
                                              page: inkPage,
                                              points: activeInkPoints!,
                                              widthFactors: _inkWidths,
                                              color: _preferences
                                                  .readerMarkupColor,
                                              width: _preferences
                                                  .readerMarkupWidth,
                                            ),
                                    ),
                                  ),
                                ),
                                Positioned.fill(
                                  child: IgnorePointer(
                                    child: ListenableBuilder(
                                      listenable: activeMarkupPage == page.pageNumber ? _markupRepaint : _idleMarkup,
                                      builder: (_, _) => _DrawingLayers(painter: _MarkupPainter(
                                        markups: pageMarkups,
                                        page: page.pageNumber,
                                        active:
                                            activeMarkupPoints == null ||
                                                activeMarkupPage !=
                                                    page.pageNumber
                                            ? null
                                            : BookMarkup(
                                                preview: true,
                                                page: page.pageNumber,
                                                kind:
                                                    _effectiveActiveMarkupTool
                                                        ?.name ??
                                                    'ink',
                                                points: activeMarkupPoints!,
                                                text: _previewMeasure(
                                                  activeMarkupPage ?? inkPage,
                                                  area,
                                                ),
                                                color: _markupColorFor(
                                                  _effectiveActiveMarkupTool ??
                                                      ReaderTool.ink,
                                                ),
                                                width: _markupWidthFor(
                                                  _effectiveActiveMarkupTool ??
                                                      ReaderTool.ink,
                                                ),
                                              ),
                                      ),
                                    )),
                                  ),
                                ),
                                ...pageImages.map(
                                  (entry) => _positionPdfImage(
                                    entry.value,
                                    entry.key,
                                    area,
                                    page.width,
                                    page.height,
                                  ),
                                ),
                                ...pageText.map(
                                  (entry) => _positionTextAnnotation(
                                    entry.value,
                                    area,
                                    index: entry.key,
                                  ),
                                ),
                                if (_capturesMarkupPointers ||
                                    _preferences.stylusButtonTool.isNotEmpty)
                                  Positioned.fill(
                                    child: _PenSurface(
                                      reader: this,
                                      area: area,
                                      page: page.pageNumber,
                                    ),
                                  ),
                                ...pageMarkups
                                    .where(
                                      (markup) =>
                                          (!markup.hidden &&
                                          (markup.hasTextBox ||
                                              markup.kind == 'pin')),
                                    )
                                    .map(
                                      (markup) => _positionCalloutInteraction(
                                        markup,
                                        area,
                                        index: widget.book.markups.indexWhere(
                                          (item) => item.id == markup.id,
                                        ),
                                      ),
                                    ),
                                if (_choosingWord)
                                  Positioned.fill(
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTapUp: (tap) => _pickPdfWord(
                                        page.pageNumber,
                                        Offset(
                                          tap.localPosition.dx / area.width * page.width,
                                          (1 - tap.localPosition.dy / area.height) * page.height,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ];
                    },
                    buildContextMenu: (context, params) {
                      final delegate = params.textSelectionDelegate;
                      if (!params.isTextSelectionEnabled || delegate.hasSelectedText ||
                          delegate.isSelectingAllText) return null;
                      return Align(
                        alignment: Alignment.topLeft,
                        child: AdaptiveTextSelectionToolbar.buttonItems(
                          anchors: TextSelectionToolbarAnchors(primaryAnchor: params.anchorA),
                          buttonItems: [
                            ContextMenuButtonItem(
                              type: ContextMenuButtonType.selectAll,
                              onPressed: () => delegate.selectAllText(),
                            ),
                          ],
                        ),
                      );
                    },
                    textSelectionParams: PdfTextSelectionParams(
                      enabled: !_choosingWord && activeTool != ReaderTool.pan,
                      calcSelectionHandleOffset: (_, anchor, _) =>
                          pdfSelectionHandleOffset(
                            anchor,
                            pdfController.textSelectionDelegate.textSelectionPointRange,
                            pdfController.pages,
                            pdfController.layout.pageLayouts,
                            pdfController.currentZoom,
                          ),
                      onTextSelectionChange: (selection) async {
                        final requestId = ++_pdfSelectionRequestId;
                        _pendingTextMarkup = null;
                        if (!selection.hasSelectedText) {
                          if (mounted) {
                            setState(() {
                              selectedText = '';
                              selectedPdfBoxes = [];
                              selectedTextIsOcr = false;
                            });
                            _scheduleBarHiding();
                          }
                          return;
                        }
                        if (mounted &&
                            selectedText.isNotEmpty &&
                            !isTextMarkupTool(activeTool)) {
                          setState(() {
                            selectedText = '';
                            selectedPdfBoxes = [];
                          });
                        }
                        try {
                          final quote = (await selection.getSelectedText())
                              .trim();
                          final ranges = await selection
                              .getSelectedTextRanges();
                          if (requestId != _pdfSelectionRequestId) return;
                          final boxes = <PdfHighlightBox>[];
                          for (final range in ranges) {
                            if (range.pageNumber < 1 ||
                                range.pageNumber > pdfController.pages.length) {
                              continue;
                            }
                            final page =
                                pdfController.pages[range.pageNumber - 1];
                            for (final fragment
                                in range.enumerateFragmentBoundingRects()) {
                              final rect = fragment.bounds;
                              if (rect.isEmpty) continue;
                              boxes.add(
                                PdfHighlightBox(
                                  rangeText: range.pageText.fullText.substring(fragment.start, fragment.end),
                                  offset: fragment.start,
                                  page: range.pageNumber,
                                  pageWidth: page.width,
                                  pageHeight: page.height,
                                  left: rect.left,
                                  bottom: rect.bottom,
                                  right: rect.right,
                                  top: rect.top,
                                ),
                              );
                            }
                          }
                          if (mounted && requestId == _pdfSelectionRequestId) {
                            setState(() {
                              selectedText = quote;
                              selectedPdfBoxes = boxes;
                              selectedTextIsOcr = false;
                            });
                            final selectedTool = activeTool;
                            if (isTextMarkupTool(selectedTool)) {
                              _queuePdfTextSelectionMarkup(
                                selectedTool!,
                                quote,
                                boxes,
                              );
                            }
                          }
                        } catch (error) {
                          if (!mounted ||
                              !context.mounted ||
                              requestId != _pdfSelectionRequestId)
                            return;
                          debugPrint(
                            'Could not read the selected PDF text: $error',
                          );
                          setState(() {
                            selectedText = '';
                            selectedPdfBoxes = [];
                          });
                          ScaffoldMessenger.of(context).showTimedNotice(
                            SnackBar(
                              content: Text(
                                _appStrings(context)
                                    .pdfTextSelectionError(errorText(error)),
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  );
                  final reader = isPdf
                      ? (kIsWeb
                            ? PdfViewer.data(
                                _loadedPdfBytes!,
                                sourceName: widget.book.storageId,
                                controller: pdfController,
                                params: pdfViewerParams,
                              )
                            : PdfViewer.custom(
                                fileSize: _pdfFileSize,
                                read: (buffer, position, size) =>
                                    DocumentStorage.readRange(
                                      widget.book.storageId,
                                      buffer,
                                      position,
                                      size,
                                    ),
                                sourceName: widget.book.storageId,
                                controller: pdfController,
                                params: pdfViewerParams,
                              ))
                      : widget.book.ext == 'cbz'
                      ? _pagedReader(
                          controller: comicController,
                          physics: _touchLocked || _capturesMarkupPointers
                              ? const NeverScrollableScrollPhysics()
                              : null,
                          itemCount: comicPages.length,
                          itemBuilder: (pageContext, index) => LayoutBuilder(
                            builder: (pageContext, pageConstraints) {
                              final area = Size(
                                pageConstraints.maxWidth,
                                pageConstraints.maxHeight,
                              );
                              final acceptsPointerInput =
                                  _capturesMarkupPointers;
                              final pageReader = InteractiveViewer(
                                child: Center(
                                  child: FutureBuilder<Uint8List>(
                                    key: ValueKey(comicPages[index]),
                                    future: _comicBytes(comicPages[index]),
                                    builder: (context, snapshot) {
                                      if (snapshot.hasError) {
                                        return IconButton(
                                          icon: Icon(Icons.refresh, color: ink),
                                          onPressed: () => setState(() {
                                            _comicImages.remove(comicPages[index]);
                                          }),
                                        );
                                      }
                                      if (!snapshot.hasData) {
                                        return CircularProgressIndicator(color: ink);
                                      }
                                      return Image.memory(
                                        snapshot.requireData,
                                        fit: BoxFit.contain,
                                        // Keep sufficient pixels for InteractiveViewer's
                                        // full supported zoom (2.5x). OCR uses the original bytes.
                                        cacheWidth: area.width.isFinite
                                            ? math.max(1, (area.width * MediaQuery.devicePixelRatioOf(pageContext) * 2.5).ceil())
                                            : null,
                                      );
                                    },
                                  ),
                                ),
                              );
                              final pageNotes = _visibleItems(
                                widget.book.textAnnotations,
                              ).where((annotation) => annotation.page == index);
                              return Listener(
                                behavior: HitTestBehavior.translucent,
                                onPointerDown: (event) {
                                  if (!acceptsPointerInput &&
                                      _isStylusButtonPressed(event)) {
                                    _pointerDown(
                                      event,
                                      area,
                                      pageNumber: index,
                                    );
                                  }
                                },
                                onPointerMove: (event) {
                                  if (!acceptsPointerInput &&
                                      (event.pointer ==
                                              _activeMarkupPointerId ||
                                          _isStylusButtonPressed(event))) {
                                    _pointerMove(event, area, pageNumber: index);
                                  }
                                },
                                onPointerUp: (event) {
                                  if (!acceptsPointerInput &&
                                      event.pointer == _activeMarkupPointerId) {
                                    _pointerUp(event, area, pageNumber: index);
                                  }
                                },
                                onPointerCancel: (event) {
                                  if (event.pointer == _activeMarkupPointerId) {
                                    _pointerCancel(event);
                                  }
                                },
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    if (_capturesMarkupPointers)
                                      IgnorePointer(child: pageReader)
                                    else
                                      pageReader,
                                    Positioned.fill(
                                      child: IgnorePointer(
                                        child: _DrawingLayers(
                                          painter: _InkPainter(
                                            pictures: _pictures,
                                            signal:
                                                inkPage == index &&
                                                    activeInkPoints != null
                                                ? _inkRepaint
                                                : null,
                                            strokes: _pageInk(index),
                                            page: index,
                                            active:
                                                activeInkPoints == null ||
                                                    inkPage != index
                                                ? null
                                                : InkStroke(
                                                    page: inkPage,
                                                    points: activeInkPoints!,
                                                    widthFactors: _inkWidths,
                                                    color: _preferences
                                                        .readerMarkupColor,
                                                    width: _preferences
                                                        .readerMarkupWidth,
                                                  ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Positioned.fill(
                                      child: IgnorePointer(
                                        child: ListenableBuilder(
                                          listenable: activeMarkupPage == index ? _markupRepaint : _idleMarkup,
                                          builder: (_, _) => _DrawingLayers(painter: _MarkupPainter(
                                            markups: pageGraphics.page(index),
                                            page: index,
                                            active:
                                                activeMarkupPoints == null ||
                                                    activeMarkupPage != index
                                                ? null
                                                : BookMarkup(
                                                    preview: true,
                                                    page: index,
                                                    kind:
                                                        _effectiveActiveMarkupTool
                                                            ?.name ??
                                                        'ink',
                                                    points: activeMarkupPoints!,
                                                    text: _previewMeasure(
                                                      activeMarkupPage ??
                                                          inkPage,
                                                      area,
                                                    ),
                                                    color: _markupColorFor(
                                                      _effectiveActiveMarkupTool ??
                                                          ReaderTool.ink,
                                                    ),
                                                    width: _markupWidthFor(
                                                      _effectiveActiveMarkupTool ??
                                                          ReaderTool.ink,
                                                    ),
                                                  ),
                                          ),
                                        )),
                                      ),
                                    ),
                                    ...pageNotes.map(
                                      (annotation) => _positionTextAnnotation(
                                        annotation,
                                        area,
                                        index: widget.book.textAnnotations
                                            .indexOf(annotation),
                                      ),
                                    ),
                                    if (_capturesMarkupPointers ||
                                        _preferences
                                            .stylusButtonTool
                                            .isNotEmpty)
                                      Positioned.fill(
                                        child: _PenSurface(
                                          reader: this,
                                          area: area,
                                          page: index,
                                        ),
                                      ),
                                    ...pageGraphics.page(index)
                                        .where(
                                          (markup) =>
                                              markup.page == index &&
                                              (!markup.hidden &&
                                                  (markup.hasTextBox ||
                                                      markup.kind == 'pin')),
                                        )
                                        .map(
                                          (markup) =>
                                              _positionCalloutInteraction(
                                                markup,
                                                area,
                                                index: widget.book.markups
                                                    .indexWhere(
                                                      (item) =>
                                                          item.id == markup.id,
                                                    ),
                                              ),
                                        ),
                                  ],
                                ),
                              );
                            },
                          ),
                          onPageChanged: (index) {
                            setState(() {
                              comicPageIndex = index;
                              _clearObjectSelection();
                              _ocrGeneration++;
                              recognizedComicText = _comicIndex[index] ?? '';
                              selectedText = '';
                              selectedTextIsOcr = false;
                            });
                            if (comicPages.isNotEmpty) {
                              _prefetchComic(index);
                              widget.book.currentPage = index + 1;
                              widget.book.progress =
                                  _lastVisible(index, comicPages.length) / comicPages.length;
                              _persistReadingPosition();
                            }
                          },
                        )
                      : paginatedText
                      ? _pagedReader(
                          controller: comicController,
                          physics:
                              _touchLocked ||
                                  _capturesMarkupPointers ||
                                  selectedTextAnnotationIndex != null
                              ? const NeverScrollableScrollPhysics()
                              : null,
                          itemCount: textPageRanges.length,
                          onPageChanged: (index) => _handleTextPageChanged(
                            index,
                            textPageRanges.length,
                          ),
                          itemBuilder: (pageContext, index) => LayoutBuilder(
                            builder: (pageContext, pageConstraints) {
                              final area = Size(
                                pageConstraints.maxWidth,
                                pageConstraints.maxHeight,
                              );
                              final range = textPageRanges[index];
                              final pageNotes = _visibleItems(
                                widget.book.textAnnotations,
                              ).where((annotation) => annotation.page == index);
                              final pageReader = Padding(
                                padding: EdgeInsets.fromLTRB(_sides, 28, _sides, 28),
                                child: Align(
                                  alignment: Alignment.topLeft,
                                  child: _selectableTextRange(range),
                                ),
                              );
                              if (_choosingWord) return pageReader;
                              final acceptsPointerInput =
                                  _capturesMarkupPointers;
                              return Stack(
                                fit: StackFit.expand,
                                children: [
                                  IgnorePointer(
                                    ignoring: acceptsPointerInput ||
                                        activeTool == ReaderTool.pan,
                                    child: pageReader,
                                  ),
                                  if (_barsHidden &&
                                      activeTool == null &&
                                      !_touchLocked &&
                                      selectedTextAnnotationIndex == null &&
                                      _pageAxis == Axis.horizontal)
                                    Positioned.fill(
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.translucent,
                                        excludeFromSemantics: true,
                                        onHorizontalDragStart: (details) {
                                          _pageDrag = comicController.position.drag(
                                            details,
                                            () => _pageDrag = null,
                                          );
                                        },
                                        onHorizontalDragUpdate: (details) =>
                                            _pageDrag?.update(details),
                                        onHorizontalDragEnd: (details) =>
                                            _pageDrag?.end(details),
                                        onHorizontalDragCancel: () =>
                                            _pageDrag?.cancel(),
                                      ),
                                    ),
                                  Positioned.fill(
                                    child: IgnorePointer(
                                      child: _DrawingLayers(
                                        painter: _InkPainter(
                                          pictures: _pictures,
                                          signal:
                                              inkPage == index &&
                                                  activeInkPoints != null
                                              ? _inkRepaint
                                              : null,
                                          strokes: _pageInk(index),
                                          page: index,
                                          active:
                                              activeInkPoints == null ||
                                                  inkPage != index
                                              ? null
                                              : InkStroke(
                                                  page: inkPage,
                                                  points: activeInkPoints!,
                                                  widthFactors: _inkWidths,
                                                  color: _preferences
                                                      .readerMarkupColor,
                                                  width: _preferences
                                                      .readerMarkupWidth,
                                                ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned.fill(
                                    child: IgnorePointer(
                                      child: ListenableBuilder(
                                        listenable: activeMarkupPage == index ? _markupRepaint : _idleMarkup,
                                        builder: (_, _) => _DrawingLayers(painter: _MarkupPainter(
                                          markups: pageGraphics.page(index),
                                          page: index,
                                          active:
                                              activeMarkupPoints == null ||
                                                  activeMarkupPage != index
                                              ? null
                                              : BookMarkup(
                                                  preview: true,
                                                  page: index,
                                                  kind:
                                                      _effectiveActiveMarkupTool
                                                          ?.name ??
                                                      'ink',
                                                  points: activeMarkupPoints!,
                                                  text: _previewMeasure(
                                                    activeMarkupPage ?? inkPage,
                                                    area,
                                                  ),
                                                  color: _markupColorFor(
                                                    _effectiveActiveMarkupTool ??
                                                        ReaderTool.ink,
                                                  ),
                                                  width: _markupWidthFor(
                                                    _effectiveActiveMarkupTool ??
                                                        ReaderTool.ink,
                                                  ),
                                                ),
                                        ),
                                      )),
                                    ),
                                  ),
                                  ...pageNotes.map(
                                    (annotation) => _positionTextAnnotation(
                                      annotation,
                                      area,
                                      index: widget.book.textAnnotations
                                          .indexOf(annotation),
                                    ),
                                  ),
                                  if (_capturesMarkupPointers ||
                                      _preferences.stylusButtonTool.isNotEmpty)
                                    Positioned.fill(
                                      child: _PenSurface(
                                        reader: this,
                                        area: area,
                                        page: index,
                                      ),
                                    ),
                                  ...pageGraphics.page(index)
                                      .where(
                                        (markup) =>
                                            markup.page == index &&
                                            (!markup.hidden &&
                                                (markup.hasTextBox ||
                                                    markup.kind == 'pin')),
                                      )
                                      .map(
                                        (markup) => _positionCalloutInteraction(
                                          markup,
                                          area,
                                          index: widget.book.markups.indexWhere(
                                            (item) => item.id == markup.id,
                                          ),
                                        ),
                                      ),
                                ],
                              );
                            },
                          ),
                        )
                      : NotificationListener<ScrollNotification>(
                          onNotification: (notification) {
                            if (notification.depth != 0) return false;
                            if (notification.metrics.maxScrollExtent > 0) {
                              widget.book.progress =
                                  (notification.metrics.pixels /
                                          notification.metrics.maxScrollExtent)
                                      .clamp(0.0, 1.0);
                              if (notification.metrics.viewportDimension > 0) {
                                widget.book.currentPage = _readingPageIndex + 1;
                              }
                              if (notification is ScrollEndNotification) {
                                if (_editable != null) widget.book.textOffset = _visibleOffset();
                                _schedulePositionSave();
                              }
                            }
                            return false;
                          },
                          child: ListView(
                            controller: scroll,
                            physics: _touchLocked || _capturesMarkupPointers
                                ? const NeverScrollableScrollPhysics()
                                : null,
                            padding: EdgeInsets.fromLTRB(_sides, 28, _sides, 100),
                            children: [
                              Text(
                                widget.book.name.replaceAll(
                                  RegExp(r'\.[^.]+$'),
                                  '',
                                ),
                                style: TextStyle(
                                  fontSize: _readerFontSize + 8,
                                  fontFamily: _readerFontFamily,
                                  color:
                                      _preferences.readerBackground.foreground,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 26),
                              KeyedSubtree(
                                key: _textBodyKey,
                                child: IgnorePointer(
                                  ignoring: !_choosingWord && activeTool == ReaderTool.pan,
                                  child: _selectableTextRange(
                                    TextRange(start: 0, end: text.length),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );

                  if (isPdf || widget.book.ext == 'cbz') {
                    return RepaintBoundary(
                      key: _snapshotBoundaryKey,
                      child: reader,
                    );
                  }

                  final area = _spread && _layout != null
                      ? Size(constraints.maxWidth * 2 + 1, constraints.maxHeight)
                      : constraints.biggest;
                  final acceptsPointerInput =
                      !_usesPaginatedText && _capturesMarkupPointers;
                  return FittedBox(
                    fit: BoxFit.contain,
                    child: SizedBox.fromSize(
                      size: area,
                      child: MediaQuery(
                        data: MediaQuery.of(context).copyWith(
                          textScaler: _layout == null
                              ? MediaQuery.textScalerOf(context)
                              : TextScaler.linear(
                                  (_layout!['scale'] as num).toDouble(),
                                ),
                        ),
                        child: RepaintBoundary(
                          key: _snapshotBoundaryKey,
                          child: Listener(
                            behavior: HitTestBehavior.translucent,
                            onPointerDown: (event) {
                              if (!acceptsPointerInput &&
                                  _isStylusButtonPressed(event)) {
                                _pointerDown(event, area);
                              }
                            },
                            onPointerMove: (event) {
                              if (!acceptsPointerInput &&
                                  (event.pointer == _activeMarkupPointerId ||
                                      _isStylusButtonPressed(event))) {
                                _pointerMove(event, area);
                              }
                            },
                            onPointerUp: (event) {
                              if (!acceptsPointerInput &&
                                  event.pointer == _activeMarkupPointerId) {
                                _pointerUp(event, area);
                              }
                            },
                            onPointerCancel: (event) {
                              if (event.pointer == _activeMarkupPointerId) {
                                _pointerCancel(event);
                              }
                            },
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (_choosingWord)
                                  reader
                                else ...[
                                if (!_usesPaginatedText &&
                                    _capturesMarkupPointers)
                                  IgnorePointer(child: reader)
                                else
                                  reader,
                                if (!_usesPaginatedText)
                                  Positioned.fill(
                                    child: AnimatedBuilder(
                                      animation: scroll,
                                      builder: (context, _) {
                                        final offset =
                                            _readerScrollPosition?.pixels ??
                                            0.0;
                                        final firstPage = area.height > 0
                                            ? (offset / area.height).floor()
                                            : 0;
                                        final pageOffset = area.height > 0
                                            ? offset - firstPage * area.height
                                            : 0.0;
                                        final visibleNotes =
                                            _visibleItems(
                                              widget.book.textAnnotations,
                                            ).where(
                                              (annotation) =>
                                                  annotation.page >=
                                                      firstPage - 1 &&
                                                  annotation.page <=
                                                      firstPage + 2,
                                            );
                                        return Stack(
                                          children: [
                                            Positioned.fill(
                                              child: IgnorePointer(
                                                child: _DrawingLayers(
                                                  painter: _VirtualPageInkPainter(
                                                    pictures: _pictures,
                                                    signal:
                                                        activeInkPoints == null
                                                        ? null
                                                        : _inkRepaint,
                                                    strokes: [
                                                      for (var p = firstPage - 1; p <= firstPage + 2; p++)
                                                        ..._pageInk(p),
                                                    ],
                                                    active:
                                                        activeInkPoints == null
                                                        ? null
                                                        : InkStroke(
                                                            page: inkPage,
                                                            points:
                                                                activeInkPoints!,
                                                            widthFactors:
                                                                _inkWidths,
                                                            color: _preferences
                                                                .readerMarkupColor,
                                                            width: _preferences
                                                                .readerMarkupWidth,
                                                          ),
                                                    firstPage: firstPage,
                                                    pageHeight: area.height,
                                                    pageOffset: pageOffset,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            Positioned.fill(
                                              child: IgnorePointer(
                                                child: ListenableBuilder(
                                                  listenable: activeMarkupPage != null ? _markupRepaint : _idleMarkup,
                                                  builder: (_, _) => _DrawingLayers(painter: _VirtualPageMarkupPainter(
                                                    markups: pageGraphics.window(firstPage),
                                                    active:
                                                        activeMarkupPoints ==
                                                                null ||
                                                            activeMarkupPage ==
                                                                null
                                                        ? null
                                                        : BookMarkup(
                                                            preview: true,
                                                            page:
                                                                activeMarkupPage ??
                                                                inkPage,
                                                            kind:
                                                                _effectiveActiveMarkupTool
                                                                    ?.name ??
                                                                'ink',
                                                            points:
                                                                activeMarkupPoints!,
                                                            text: _previewMeasure(
                                                              activeMarkupPage ??
                                                                  inkPage,
                                                              area,
                                                            ),
                                                            color: _markupColorFor(
                                                              _effectiveActiveMarkupTool ??
                                                                  ReaderTool
                                                                      .ink,
                                                            ),
                                                            width: _markupWidthFor(
                                                              _effectiveActiveMarkupTool ??
                                                                  ReaderTool
                                                                      .ink,
                                                            ),
                                                          ),
                                                    firstPage: firstPage,
                                                    pageHeight: area.height,
                                                    pageOffset: pageOffset,
                                                  ),
                                                )),
                                              ),
                                            ),
                                            ...visibleNotes.map(
                                              (annotation) =>
                                                  _positionTextAnnotation(
                                                    annotation,
                                                    area,
                                                    index: widget
                                                        .book
                                                        .textAnnotations
                                                        .indexOf(annotation),
                                                    topOffset:
                                                        (annotation.page -
                                                                firstPage) *
                                                            area.height -
                                                        pageOffset,
                                                  ),
                                            ),
                                          ],
                                        );
                                      },
                                    ),
                                  ),
                                if (!_usesPaginatedText &&
                                    (_capturesMarkupPointers ||
                                        _preferences
                                            .stylusButtonTool
                                            .isNotEmpty))
                                  Positioned.fill(
                                    child: _PenSurface(
                                      reader: this,
                                      area: area,
                                    ),
                                  ),
                                if (!_usesPaginatedText)
                                  Positioned.fill(
                                    child: AnimatedBuilder(
                                      animation: scroll,
                                      builder: (context, _) {
                                        final offset =
                                            _readerScrollPosition?.pixels ??
                                            0.0;
                                        final firstPage = area.height > 0
                                            ? (offset / area.height).floor()
                                            : 0;
                                        final pageOffset = area.height > 0
                                            ? offset - firstPage * area.height
                                            : 0.0;
                                        return Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            ...pageGraphics.window(firstPage)
                                                .where(
                                                  (markup) =>
                                                      (!markup.hidden &&
                                                          (markup.hasTextBox ||
                                                              markup.kind ==
                                                                  'pin')) &&
                                                      markup.page >=
                                                          firstPage - 1 &&
                                                      markup.page <=
                                                          firstPage + 2,
                                                )
                                                .map(
                                                  (markup) =>
                                                      _positionCalloutInteraction(
                                                        markup,
                                                        area,
                                                        index: widget
                                                            .book
                                                            .markups
                                                            .indexWhere(
                                                              (item) =>
                                                                  item.id ==
                                                                  markup.id,
                                                            ),
                                                        topOffset:
                                                            (markup.page -
                                                                    firstPage) *
                                                                area.height -
                                                            pageOffset,
                                                      ),
                                                ),
                                          ],
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ))),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        floatingActionButton: _barsHidden || _selectedIndex == null
            ? null
            : Material(
                key: _objectActionsKey,
                elevation: 4,
                borderRadius: BorderRadius.circular(20),
                child: _guard(_objectActions()),
              ),
        bottomNavigationBar: dockTop ? null : actions,
      ),
    );
  }

  Widget? _readerActions(BuildContext context, AppLocalizations strings,
      bool isPdf, Color ink, bool dockTop) {
    if (_barsHidden && !_showSelectionActions) return null;
    return ColoredBox(
          color: _preferences.readerBackground.color,
          child: Theme(
            data: Theme.of(context).copyWith(
              iconTheme: IconThemeData(
                color: ink,
              ),
              textButtonTheme: TextButtonThemeData(
                style: TextButton.styleFrom(
                  foregroundColor: ink,
                  disabledForegroundColor: ink.withValues(alpha: .5),
                ),
              ),
              iconButtonTheme: IconButtonThemeData(
                style: IconButton.styleFrom(
                  foregroundColor: ink,
                  disabledForegroundColor: ink.withValues(alpha: .5),
                ),
              ),
            ),
            child: SafeArea(
              bottom: !dockTop,
              top: dockTop,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_vertices.isNotEmpty)
                    Row(children: [
                      IconButton(
                        tooltip: strings.cancel,
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(_vertices.clear),
                      ),
                      IconButton(
                        tooltip: strings.undo,
                        icon: const Icon(Icons.undo),
                        onPressed: () => setState(() => _vertices.removeLast()),
                      ),
                      Text('${_vertices.length}'),
                      Expanded(child: TextButton.icon(
                        icon: const Icon(Icons.check),
                        label: Text(strings.finishVertices),
                        onPressed: _vertices.length < (activeTool == ReaderTool.polyLength ? 2 : 3)
                            ? null : () {
                          final points = List.of(_vertices);
                          setState(_vertices.clear);
                          unawaited(_finishMarkupGesture(
                            activeTool!, points, _vertexPage, _vertexArea, precise: true,
                          ));
                        },
                      )),
                    ]),
                  if (_choosingWord)
                    Row(
                      children: [
                        const SizedBox(width: 12),
                        Expanded(child: Text(_pickPrompt, style: TextStyle(color: ink))),
                        _guard(TextButton(onPressed: _cancelPick, child: Text(strings.cancel))),
                      ],
                    ),
                  if (!_barsHidden) _pageNavigationBar(strings),
                  if (!_barsHidden && activeSearchQuery.isNotEmpty)
                    _guard(_searchStatusBar(isPdf)),
                  _guard(Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: SingleChildScrollView(
                      key: ValueKey(_showSelectionActions),
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!isPdf && selectedText.isNotEmpty && !selectedTextIsOcr) ...[
                            TextButton.icon(
                              onPressed: () => keys.Clipboard.setData(keys.ClipboardData(text: selectedText)),
                              icon: const Icon(Icons.copy),
                              label: Text(MaterialLocalizations.of(context).copyButtonLabel),
                            ),
                            IconButton(
                              tooltip: strings.uiSelectAll,
                              onPressed: () {
                                final editor = _selectionEditor ?? FocusManager.instance.primaryFocus
                                    ?.context?.findAncestorStateOfType<EditableTextState>();
                                if (editor != null && editor.mounted) {
                                  editor.selectAll(SelectionChangedCause.toolbar);
                                }
                              },
                              icon: const Icon(Icons.select_all),
                            ),
                          ],
                          if (isPdf && selectedText.isNotEmpty && !selectedTextIsOcr &&
                              pdfController.isReady) ...[
                            if (pdfController.textSelectionDelegate.isCopyAllowed)
                              TextButton.icon(
                                onPressed: () => pdfController.textSelectionDelegate.copyTextSelection(),
                                icon: const Icon(Icons.copy),
                                label: Text(MaterialLocalizations.of(context).copyButtonLabel),
                              ),
                            if (!pdfController.textSelectionDelegate.isSelectingAllText)
                              IconButton(
                                tooltip: strings.uiSelectAll,
                                onPressed: () => pdfController.textSelectionDelegate.selectAllText(),
                                icon: const Icon(Icons.select_all),
                              ),
                          ],
                          if (_searchSelection.isNotEmpty)
                            _searchMenu(_searchSelection),
                          if (_canHighlightSelection &&
                              !isTextMarkupTool(activeTool))
                            TextButton.icon(
                              onPressed: _addingHighlight
                                  ? null
                                  : _addHighlight,
                              onLongPress: _chooseHighlightColor,
                              icon: const Icon(Icons.highlight),
                              label: Text(strings.highlight),
                            ),
                          if (_canHighlightSelection &&
                              !isTextMarkupTool(activeTool))
                            IconButton(
                              tooltip: strings.chooseHighlighterColor,
                              onPressed: _chooseHighlightColor,
                              icon: _highlightSwatch(_highlightColor ?? 0xffffeb3b, ink),
                            ),
                          if (selectedText.isNotEmpty &&
                              !isTextMarkupTool(activeTool))
                            IconButton(
                              tooltip: strings.dictionaryLookup,
                              onPressed: _lookupTerm,
                              icon: const Icon(Icons.menu_book_outlined),
                            ),
                          if (selectedText.isNotEmpty &&
                              !isTextMarkupTool(activeTool))
                            Tooltip(
                              message: AppLocalizations.of(context)!
                                  .createFlashcardFromSelection,
                              child: TextButton.icon(
                                onPressed: _addFlashcard,
                                icon: const Icon(Icons.style_outlined),
                                label: Text(
                                  AppLocalizations.of(context)!
                                      .flashcardCreateButton,
                                ),
                              ),
                            ),
                          IconButton(
                            tooltip: strings.undo,
                            onPressed: _history.canUndo && _pendingEdits == 0 ? () => _moveHistory(false) : null,
                            icon: const Icon(Icons.undo),
                          ),
                          IconButton(
                            tooltip: strings.redoEdit,
                            onPressed: _history.canRedo && _pendingEdits == 0 ? () => _moveHistory(true) : null,
                            icon: const Icon(Icons.redo),
                          ),
                          Tooltip(
                            message: strings.annotationTools,
                            child: TextButton.icon(
                              onPressed: _openToolPicker,
                              icon: Icon(
                                activeTool?.icon ?? Icons.build_outlined,
                              ),
                              label: Text(
                                activeTool?.localizedLabel(strings) ??
                                    strings.tools,
                              ),
                            ),
                          ),
                          for (final tool in ReaderTool.values)
                            if (_available(tool) &&
                                (!isExternalSearchTool(tool) ||
                                    _searchSelection.isNotEmpty) &&
                                tool != ReaderTool.text &&
                                tool != ReaderTool.eraser &&
                                tool != ReaderTool.signature &&
                                _preferences.favoriteReaderTools.contains(
                                  tool.name,
                                ))
                              IconButton(
                                tooltip: tool.localizedLabel(strings),
                                onPressed: isExternalSearchTool(tool)
                                    ? () => _launchExternalTextSearch(
                                        context,
                                        tool,
                                        _searchSelection,
                                      )
                                    : () => _activateTool(tool),
                                style: IconButton.styleFrom(
                                  backgroundColor: _isToolActive(tool)
                                      ? Theme.of(context)
                                            .colorScheme
                                            .primaryContainer
                                      : Colors.transparent,
                                  foregroundColor: _isToolActive(tool)
                                      ? Theme.of(context)
                                            .colorScheme
                                            .onPrimaryContainer
                                      : ink,
                                ),
                                icon: Icon(tool.icon),
                              ),
                          if (!stylusMode)
                            TextButton.icon(
                              onPressed: _toggleStylusMode,
                              icon: const Icon(Icons.draw_outlined),
                              label: Text(_modeLabel),
                            ),
                          IconButton(
                            tooltip: strings.stopReading,
                            onPressed: isSpeaking ? _stopSpeaking : null,
                            icon: const Icon(Icons.stop_circle_outlined),
                          ),
                          IconButton(
                            tooltip: !isSpeaking
                                ? strings.playReading
                                : isSpeechPaused
                                ? strings.resumeReading
                                : strings.pauseReading,
                            onPressed: _speak,
                            icon: Icon(
                              isSpeaking && !isSpeechPaused
                                  ? Icons.pause
                                  : Icons.play_arrow,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${(widget.book.progress * 100).round()}%',
                            style: TextStyle(color: ink),
                          ),
                        ],
                      ),
                    ),
                  )),
                ],
              ),
            ),
          ),
    );
  }

  Widget _searchMenu(String query) {
    final strings = _appStrings(context);
    final foreground = _preferences.readerBackground.foreground;
    final scheme = Theme.of(context).colorScheme;
    return TextFieldTapRegion(
      child: PopupMenuButton<ReaderTool>(
        tooltip: strings.externalSearch,
        color: scheme.surfaceContainer,
        onOpened: _onReaderMenuOpened,
        onCanceled: _onReaderMenuClosed,
        onSelected: (_) => _onReaderMenuClosed(),
        itemBuilder: (_) => [
          for (final tool in externalSearchActions)
            PopupMenuItem(
              value: tool,
              onTap: () => unawaited(_launchExternalTextSearch(context, tool, query)),
              child: Row(
                children: [
                  Icon(tool.icon, color: scheme.onSurface),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      tool.localizedLabel(strings),
                      style: TextStyle(color: scheme.onSurface),
                    ),
                  ),
                ],
              ),
            ),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.search, color: foreground),
              const SizedBox(width: 4),
              Text(
                strings.externalSearch,
                style: TextStyle(color: foreground),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _selectableTextRange(TextRange range) {
    final body = _selectableBody(range);
    if (!_choosingWord) return body;
    return _wordTarget(body, range.textInside(text), (offset) {
      _beginAt(range.start + offset);
    }, mapOffset: (i) => _sourceOffset(i, range.start) - range.start);
  }

  EditableTextState? _selectionEditor;

  Widget _selectableBody(TextRange range) => SelectableText.rich(
    contextMenuBuilder: (_, editor) {
      _selectionEditor = editor;
      return const SizedBox.shrink();
    },
    key: ValueKey(
      'reader-selectable-${range.start}-${range.end}-$_textSelectionRevision',
    ),
    TextSpan(
      style: TextStyle(
        fontSize: _readerFontSize,
        height: _lineSpacing,
        fontFamily: _readerFontFamily,
        color: _preferences.readerBackground.foreground,
      ),
      children: _textSpans(range),
    ),
    textAlign: _justify ? TextAlign.justify : TextAlign.start,
    selectionColor: isTextMarkupTool(activeTool)
        ? Color(_preferences.readerMarkupColor).withValues(
            alpha: activeTool == ReaderTool.textHighlight ? .45 : .25,
          )
        : Theme.of(context).colorScheme.primary.withValues(alpha: .22),
    onSelectionChanged: (selection, cause) {
      if (!selection.isValid) return;
      final start = _sourceOffset(selection.start, range.start);
      final end = _sourceOffset(selection.end, range.start);
      if (!selection.isCollapsed &&
          start >= range.start &&
          end <= range.end &&
          end <= text.length) {
        final quote = text.substring(start, end).trim();
        final selectedTool = activeTool;
        setState(() {
          selectionStart = start;
          selectionEnd = end;
          selectedText = quote;
          selectedTextIsOcr = false;
        });
        if (isTextMarkupTool(selectedTool)) {
          _queueTextSelectionMarkup(selectedTool!, quote, start, end);
        }
      } else if (selection.isCollapsed) {
        _pendingTextMarkup = null;
        if (selectedText.isNotEmpty) setState(_clearTextSelection);
      }
    },
  );

  final _highlightIndex = ReaderHighlightIndex();
  final _spanPages = <(int, int), List<InlineSpan>>{};
  Object? _spanInputs;

  List<InlineSpan> _textSpans([TextRange? range]) {
    final pageStart = range?.start ?? 0;
    final pageEnd = range?.end ?? text.length;
    // Search replaces its match list. Highlights can also change in place.
    final inputs = (text, textSearchMatches, activeSearchQuery, textSearchIndex,
        activeTool, selectionStart, selectionEnd, _preferences.readerMarkupColor);
    if (_highlightIndex.update(_visibleItems(widget.book.highlights)) ||
        inputs != _spanInputs) {
      _spanPages.clear();
      _spanInputs = inputs;
    }
    final key = (pageStart, pageEnd);
    final cached = _spanPages.remove(key);
    if (cached != null) return _spanPages[key] = cached;
    final marks = _highlightIndex.range(pageStart, pageEnd);
    final boundaries = <int>{pageStart, pageEnd};
    if (isTextMarkupTool(activeTool)) {
      for (final edge in [selectionStart, selectionEnd]) {
        if (edge != null && edge > pageStart && edge < pageEnd) {
          boundaries.add(edge);
        }
      }
    }
    for (final mark in marks) {
      if (mark.end <= pageStart || mark.start >= pageEnd) continue;
      boundaries.add(mark.start.clamp(pageStart, pageEnd).toInt());
      boundaries.add(mark.end.clamp(pageStart, pageEnd).toInt());
    }
    final search = TextOccurrenceCursor(
      textSearchMatches, activeSearchQuery.length, textSearchIndex,
    );
    for (var i = search.seekPage(pageStart); i < textSearchMatches.length; i++) {
      final match = textSearchMatches[i];
      if (match >= pageEnd) break;
      final matchEnd = match + activeSearchQuery.length;
      boundaries.add(match.clamp(pageStart, pageEnd).toInt());
      boundaries.add(matchEnd.clamp(pageStart, pageEnd).toInt());
    }

    final positions = boundaries.toList()..sort();
    final spans = <InlineSpan>[];
    final matchingMarks = <BookHighlight>[];
    var nextMark = 0;
    for (var i = 0; i < positions.length - 1; i++) {
      final start = positions[i], end = positions[i + 1];
      if (end <= start) continue;
      matchingMarks.removeWhere((mark) => mark.end < end);
      while (nextMark < marks.length && marks[nextMark].start <= start) {
        final mark = marks[nextMark++];
        if (mark.end >= end) matchingMarks.add(mark);
      }
      BookHighlight? savedHighlight;
      final decorations = <TextDecoration>[];
      Color? decorationColor;
      var hasWavyDecoration = false;
      for (final mark in matchingMarks) {
        switch (mark.style) {
          case 'textHighlight':
            savedHighlight = mark;
            break;
          case 'textUnderline':
            decorations.add(TextDecoration.underline);
            decorationColor = Color(mark.color);
            break;
          case 'textSquiggly':
            decorations.add(TextDecoration.underline);
            decorationColor = Color(mark.color);
            hasWavyDecoration = true;
            break;
          case 'textStrike':
            decorations.add(TextDecoration.lineThrough);
            decorationColor = Color(mark.color);
            break;
        }
      }
      final activeTextTool = isTextMarkupTool(activeTool) ? activeTool : null;
      final activeSelection =
          activeTextTool != null &&
          selectionStart != null &&
          selectionEnd != null &&
          selectionStart! <= start &&
          selectionEnd! >= end;
      final activeHighlight =
          activeSelection && activeTextTool == ReaderTool.textHighlight;
      if (activeSelection) {
        switch (activeTextTool) {
          case ReaderTool.textUnderline:
            decorations.add(TextDecoration.underline);
            decorationColor = Color(_preferences.readerMarkupColor);
            break;
          case ReaderTool.textSquiggly:
            decorations.add(TextDecoration.underline);
            decorationColor = Color(_preferences.readerMarkupColor);
            hasWavyDecoration = true;
            break;
          case ReaderTool.textStrike:
            decorations.add(TextDecoration.lineThrough);
            decorationColor = Color(_preferences.readerMarkupColor);
            break;
          default:
            break;
        }
      }
      final match = search.match(start, end);
      final isSearchMatch = match != 0;
      final searchColor = match == 2
          ? const Color(0xffffab91)
          : const Color(0xffffe082);
      spans.add(
        TextSpan(
          text: _shownText(start, end),
          style: TextStyle(
            backgroundColor: isSearchMatch
                ? searchColor
                : activeHighlight
                ? Color(_preferences.readerMarkupColor).withValues(alpha: .5)
                : savedHighlight == null
                ? null
                : Color(savedHighlight.color),
            decoration: decorations.isEmpty
                ? null
                : TextDecoration.combine(decorations),
            decorationColor: decorations.isEmpty ? null : decorationColor,
            decorationThickness: decorations.isEmpty ? null : 3,
            decorationStyle: hasWavyDecoration
                ? TextDecorationStyle.wavy
                : null,
          ),
        ),
      );
    }
    if (spans.isEmpty)
      spans.add(TextSpan(text: _shownText(pageStart, pageEnd)));
    if (_spanPages.length >= 4) _spanPages.remove(_spanPages.keys.first);
    return _spanPages[key] = spans;
  }

  Future<void> _editTextAnnotation(int index) async {
    if (index < 0 || index >= widget.book.textAnnotations.length) return;
    final original = widget.book.textAnnotations[index];
    var text = original.text;
    var fontSize = original.fontSize
        .clamp(kMinAnnotationFont, kMaxAnnotationFont)
        .toDouble();
    final accepted = await showDialog<bool>(
      barrierDismissible: false,
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          scrollable: true,
          title: Text(AppLocalizations.of(context)!.editInsertedTextTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: original.text,
                minLines: 2,
                maxLines: 6,
                onChanged: (value) => setDialogState(() => text = value),
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context)!.contentLabel,
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${AppLocalizations.of(context)!.fontSize}: '
                  '${fontSize.round()}',
                ),
              ),
              Slider(
                value: fontSize,
                min: kMinAnnotationFont,
                max: kMaxAnnotationFont,
                divisions: 136,
                onChanged: (value) => setDialogState(() => fontSize = value),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            FilledButton(
              onPressed: text.trim().isEmpty
                  ? null
                  : () => Navigator.pop(dialogContext, true),
              child: Text(AppLocalizations.of(context)!.saveButton),
            ),
          ],
        ),
      ),
    );
    text = text.trim();
    if (accepted != true || !mounted || text.isEmpty) return;

    final updated = _fitText(original.copyWith(text: text, fontSize: fontSize));
    final items = widget.book.textAnnotations;
    index = items.indexOf(original);
    if (index < 0) return;
    items[index] = updated;
    setState(() {});
    try {
      if (widget.book.ext == 'pdf') {
        await _rebuildPdf();
      } else {
        await _saveAnnotationEdit();
      }
    } catch (error) {
      if (index < items.length &&
          identical(items[index], updated)) {
        items[index] = original;
      }
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.editInsertedTextError(errorText(error)),
            ),
          ),
        );
      }
    }
  }

  Widget _positionPdfImage(
    BookImage image,
    int index,
    Size area,
    double pageWidth,
    double pageHeight,
  ) {
    final scaleX = area.width / pageWidth;
    final scaleY = area.height / pageHeight;
    final top = (pageHeight - image.y - image.height) * scaleY;
    final width = image.width * scaleX;
    final height = image.height * scaleY;
    final selected = selectedImageIndex == index;
    return Positioned(
      left: image.x * scaleX,
      top: top,
      width: width,
      height: height,
      child: Transform.rotate(
        angle: image.rotation,
        child: GestureDetector(
          key: selected ? _selectedPdfImageKey : null,
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => selectedImageIndex = index),
          onScaleStart: (details) {
            _imageTransformStart = image;
            _imageTransformChanged = false;
            _imageTransformLastScale = 1;
            _imageTransformLastRotation = 0;
            setState(() => selectedImageIndex = index);
          },
          onScaleUpdate: (details) {
            final start = _imageTransformStart;
            if (start == null) return;
            final current = widget.book.images[index];
            final scaleFactor = details.scale / _imageTransformLastScale;
            final rotationDelta =
                details.rotation - _imageTransformLastRotation;
            _imageTransformLastScale = details.scale;
            _imageTransformLastRotation = details.rotation;
            widget.book.images[index] = fitBookImage(
              current,
              Size(pageWidth, pageHeight),
              scale: scaleFactor,
              delta: Offset(details.focalPointDelta.dx / scaleX, -details.focalPointDelta.dy / scaleY),
              rotation: rotationDelta,
            );
            _imageTransformChanged = true;
            setState(() {});
          },
          onScaleEnd: (_) => unawaited(_finishImageTransform(index)),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: selected
                  ? Border.all(
                      color: Theme.of(context).colorScheme.primary,
                      width: 2,
                    )
                  : null,
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.memory(
                  _imageBytes(image.data, () => base64Decode(image.data)),
                  fit: BoxFit.fill,
                  gaplessPlayback: true,
                ),
                if (selected)
                  Positioned(
                    left: 2,
                    top: 2,
                    child: Material(
                      color: Theme.of(context).colorScheme.surface,
                      shape: const CircleBorder(),
                      elevation: 2,
                      child: IconButton(
                        key: ValueKey('delete-pdf-image-$index'),
                        tooltip: AppLocalizations.of(context)!.deleteButton,
                        constraints: const BoxConstraints.tightFor(
                          width: 34,
                          height: 34,
                        ),
                        padding: EdgeInsets.zero,
                        iconSize: 18,
                        onPressed: () => unawaited(_deleteImage(index)),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ),
                  ),
                if (selected)
                  Positioned(
                    right: 2,
                    bottom: 2,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onPanStart: (_) =>
                          _beginImageHandleTransform(image, index),
                      onPanUpdate: (details) => _resizeImageFromHandle(
                        index,
                        details.delta,
                        scaleX,
                        scaleY,
                        pageWidth,
                        pageHeight,
                      ),
                      onPanEnd: (_) => unawaited(_finishImageTransform(index)),
                      onPanCancel: () => unawaited(_finishImageTransform(index)),
                      child: const Icon(Icons.open_in_full, size: 22),
                    ),
                  ),
                if (selected)
                  Positioned(
                    right: 2,
                    top: 2,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onPanStart: (_) =>
                          _beginImageHandleTransform(image, index),
                      onPanUpdate: (details) =>
                          _rotateImageFromHandle(index, details.delta.dx),
                      onPanEnd: (_) => unawaited(_finishImageTransform(index)),
                      onPanCancel: () => unawaited(_finishImageTransform(index)),
                      child: const Icon(Icons.rotate_right, size: 22),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _deleteImage(int index) async {
    if (index < 0 || index >= widget.book.images.length) return;
    await _eraseItems({widget.book.images[index]});
  }

  void _beginImageHandleTransform(BookImage image, int index) {
    _imageTransformStart = image;
    _imageTransformChanged = false;
    setState(() => selectedImageIndex = index);
  }

  void _resizeImageFromHandle(
    int index,
    Offset delta,
    double scaleX,
    double scaleY,
    double pageWidth,
    double pageHeight,
  ) {
    final current = widget.book.images[index];
    final ratio = current.width / current.height;
    final widthDelta = (delta.dx / scaleX + delta.dy / scaleY * ratio) / 2;
    final factor = math.max(0.0, 1 + widthDelta / current.width);
    widget.book.images[index] = fitBookImage(
      current,
      Size(pageWidth, pageHeight),
      scale: factor,
      delta: Offset(widthDelta / 2, -widthDelta / ratio / 2),
    );
    _imageTransformChanged = true;
    setState(() {});
  }

  void _rotateImageFromHandle(int index, double deltaX) {
    final current = widget.book.images[index];
    final page = pdfController.pages[current.page - 1];
    widget.book.images[index] = fitBookImage(
      current,
      Size(page.width, page.height),
      rotation: deltaX * .01,
    );
    _imageTransformChanged = true;
    setState(() {});
  }

  Future<void> _finishImageTransform(int index) async {
    final original = _imageTransformStart;
    final changed = _imageTransformChanged;
    _imageTransformStart = null;
    _imageTransformChanged = false;
    final items = widget.book.images;
    if (!changed || original == null || index >= items.length) return;
    final updated = items[index];
    try {
      await _rebuildPdf();
    } catch (error) {
      final current = items.indexOf(updated);
      if (current >= 0) items[current] = original;
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.insertImageError(errorText(error)),
            ),
          ),
        );
      }
    }
  }

  void _beginCalloutTransform(int index, Offset focus) {
    if (index < 0 || index >= widget.book.markups.length) return;
    _lastCalloutFocus = focus;
    _calloutTransformStart = widget.book.markups[index];
    _calloutTransformChanged = false;
    _calloutTransformLastScale = 1;
    _calloutTransformLastRotation = 0;
    setState(() => selectedMarkupIndex = index);
  }

  void _updateCalloutTransform(
    int index,
    ScaleUpdateDetails details,
    Size area,
    RenderBox box,
  ) {
    if (_calloutTransformStart == null ||
        index < 0 ||
        index >= widget.book.markups.length ||
        area.width <= 0 ||
        area.height <= 0) {
      return;
    }
    final current = widget.book.markups[index];
    if (current.points.isEmpty) return;
    final scaleFactor = details.scale / _calloutTransformLastScale;
    final rotationDelta = details.rotation - _calloutTransformLastRotation;
    _calloutTransformLastScale = details.scale;
    _calloutTransformLastRotation = details.rotation;
    final anchor = current.hasTextBox
        ? readerCalloutLayout(current, area, _calloutSize(current)).anchor.scale(1 / area.width, 1 / area.height)
        : current.points.first;
    final delta = calloutPageDelta(box, _lastCalloutFocus, details.focalPoint);
    _lastCalloutFocus = details.focalPoint;
    final nextRotation = current.rotation + rotationDelta;
    widget.book.markups[index] = current.copyWith(
      points: [
        Offset(
          (anchor.dx + delta.dx / area.width).clamp(0.0, 1.0).toDouble(),
          (anchor.dy + delta.dy / area.height).clamp(0.0, 1.0).toDouble(),
        ),
      ],
      fontSize: (current.fontSize * scaleFactor)
          .clamp(kMinAnnotationFont, kMaxAnnotationFont)
          .toDouble(),
      rotation: math.atan2(math.sin(nextRotation), math.cos(nextRotation)),
    );
    if (delta != Offset.zero || scaleFactor != 1 || rotationDelta != 0) {
      _calloutTransformChanged = true;
      setState(() {});
    }
  }

  Future<void> _finishCalloutTransform() async {
    final original = _calloutTransformStart;
    final changed = _calloutTransformChanged;
    _calloutTransformStart = null;
    _calloutTransformChanged = false;
    if (!changed || original == null) return;
    try {
      await _persistReaderChanges();
    } catch (error) {
      final currentIndex = widget.book.markups.indexWhere(
        (markup) => markup.id == original.id,
      );
      if (currentIndex >= 0) widget.book.markups[currentIndex] = original;
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.saveMarkupPropertiesError(errorText(error)),
            ),
          ),
        );
      }
    }
  }

  Future<void> _changeObjects(VoidCallback apply, VoidCallback rollback) async {
    setState(apply);
    try {
      await _persistReaderChanges();
    } catch (e) {
      rollback();
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(content: Text(_appStrings(context).saveMarkupError(errorText(e)))),
        );
      }
    }
  }

  Future<void> _changeSelection(
    BookMarkup target,
    BookMarkup Function(BookMarkup) update, {
    bool deselect = false,
  }) async {
    final list = widget.book.markups;
    if (!list.contains(target)) return;
    final originals = <BookMarkup, BookMarkup>{};
    await _changeObjects(
      () {
        for (var i = 0; i < list.length; i++) {
          final item = list[i];
          if (!target.sharesSelectionWith(item) ||
              item.flags & PdfMarkupOperations.flagReadOnly != 0) continue;
          final next = update(item);
          originals[next] = item;
          list[i] = next;
        }
        if (deselect) selectedMarkupIndex = null;
      },
      () {
        for (var i = 0; i < list.length; i++) {
          final original = originals[list[i]];
          if (original != null) list[i] = original;
        }
      },
    );
  }

  Future<void> _toggleFlag(BookMarkup m, int flag) async {
    if (m.flags & PdfMarkupOperations.flagReadOnly != 0) return;
    await _changeSelection(
      m,
      (item) => item.copyWith(flags: item.flags ^ flag),
      deselect: (m.flags ^ flag) & PdfMarkupOperations.flagHidden != 0,
    );
  }

  Widget _objectActions() {
    if (_selectedType == 'marks') {
      final targets = _selectedMarks;
      final lockedCount = targets.whereType<BookMarkup>().where((m) => m.protected).length;
      final editable = targets.length - lockedCount;
      return Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.edit_outlined, size: 16),
        Text(' $editable '),
        if (lockedCount > 0) ...[
          const Icon(Icons.lock_outline, size: 16),
          Text(' $lockedCount '),
        ],
        IconButton(
          tooltip: _appStrings(context).deleteButton,
          icon: const Icon(Icons.delete_outline),
          onPressed: editable == 0 ? null : () => _eraseItems(targets, onlyPage: _selectedIndex),
        ),
        CloseButton(onPressed: () => setState(_clearObjectSelection)),
      ]);
    }
    final b = widget.book;
    final i = _selectedIndex!;
    final m = selectedMarkupIndex == null ? null : b.markups.elementAtOrNull(i);
    final a = selectedTextAnnotationIndex == null
        ? null
        : b.textAnnotations.elementAtOrNull(i);
    final image = selectedImageIndex == null
        ? null
        : b.images.elementAtOrNull(i);
    final item = m ?? a ?? image;
    final objectPage = m?.page ?? a?.page ?? image?.page;
    final base = b.ext == 'pdf' ? 1 : 0;
    if (item == null || objectPage == null ||
        (!_verticalMarkupFlow &&
            _firstPage(objectPage - base) != _firstPage(_currentInkPage - base))) {
      return const SizedBox.shrink();
    }
    final strings = _appStrings(context);
    final locked = m?.protected ?? false;
    Future<void> duplicate() async {
      if (m != null) {
        await _saveMarkups(PdfMarkupOperations(b.markups).duplicateSelection(m));
      } else if (a != null) {
        final copy = _fitText(
          a.copyWith(x: math.min(a.pageWidth - a.width, a.x + 12), y: a.y + 12),
        );
        await _changeObjects(
          () => b.textAnnotations.add(copy),
          () => b.textAnnotations.remove(copy),
        );
      } else if (image != null) {
        final page = pdfController.pages[image.page - 1];
        final copy = fitBookImage(
          image,
          Size(page.width, page.height),
          delta: const Offset(-12, -12),
        );
        await _changeObjects(
          () => b.images.add(copy),
          () => b.images.remove(copy),
        );
      }
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!locked && image == null)
            IconButton(
              key: m == null ? null : ValueKey('edit-callout-${m.id}'),
              tooltip: m == null
                  ? strings.editInsertedTextTitle
                  : strings.markupProperties,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () =>
                  m == null ? _editTextAnnotation(i) : _editMarkup(m),
            ),
          if (image != null)
            IconButton(
              tooltip: strings.rotation,
              icon: const Icon(Icons.rotate_right),
              onPressed: () => _changeObjects(
                () {
                  final page = pdfController.pages[image.page - 1];
                  b.images[i] = fitBookImage(image, Size(page.width, page.height), rotation: math.pi / 2);
                },
                () => b.images[i] = image,
              ),
            ),
          if (!locked && image == null)
            PopupMenuButton<int>(
              tooltip: strings.colorLabel,
              onOpened: _onReaderMenuOpened,
              onCanceled: _onReaderMenuClosed,
              icon: Icon(
                Icons.palette_outlined,
                color: Color(m?.color ?? a!.color),
              ),
              itemBuilder: (_) => [
                for (final color in [
                  0xff185d9b,
                  0xffc62828,
                  0xff2e7d32,
                  0xff6a1b9a,
                  0xff202020,
                ])
                  PopupMenuItem(
                    value: color,
                    child: Icon(Icons.circle, color: Color(color)),
                  ),
              ],
              onSelected: (color) {
                _onReaderMenuClosed();
                if (m != null) {
                  unawaited(
                    _changeSelection(
                      m,
                      (line) => line.copyWith(color: color),
                    ),
                  );
                } else if (a != null) {
                  unawaited(
                    _changeObjects(
                      () => b.textAnnotations[i] = a.copyWith(color: color),
                      () => b.textAnnotations[i] = a,
                    ),
                  );
                }
              },
            ),
          IconButton(
            tooltip: _appStrings(context).uiDuplicate,
            icon: const Icon(Icons.copy),
            onPressed: duplicate,
          ),
          if (m != null && m.flags & PdfMarkupOperations.flagReadOnly == 0) ...[
            IconButton(
              tooltip: locked
                  ? _appStrings(context).uiUnlock
                  : _appStrings(context).uiLock,
              icon: Icon(locked ? Icons.lock : Icons.lock_open),
              onPressed: () => _toggleFlag(m, PdfMarkupOperations.flagLocked),
            ),
            if (!locked)
              IconButton(
                tooltip: _appStrings(context).uiHide,
                icon: const Icon(Icons.visibility_off_outlined),
                onPressed: () => _toggleFlag(m, PdfMarkupOperations.flagHidden),
              ),
          ],
          if (!locked)
            IconButton(
              tooltip: strings.deleteButton,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _eraseItems({
                item,
                if (m != null) ...b.markups.where(m.sharesSelectionWith),
              }),
            ),
          CloseButton(
            onPressed: () => setState(() {
              _selectedIndex = null;
              _selectedType = null;
            }),
          ),
        ],
      ),
    );
  }

  Widget _positionCalloutInteraction(
    BookMarkup markup,
    Size area, {
    required int index,
    double topOffset = 0,
  }) {
    if (markup.points.isEmpty ||
        index < 0 ||
        _capturesMarkupPointers ||
        markup.hidden)
      return const SizedBox.shrink();
    final pin = markup.kind == 'pin';
    final layout = pin ? null : readerCalloutLayout(markup, area, _calloutSize(markup));
    final anchor = layout?.anchor ?? markup.points.first.scale(area.width, area.height);
    final scale = layout?.factor ?? markupScale(area.width);
    final width = (layout?.box.width ?? 28.0) * scale;
    final height = (layout?.box.height ?? 28.0) * scale;
    final selected = selectedMarkupIndex == index;
    return Positioned(
      left: anchor.dx - (pin ? 14 * scale : 0),
      top: anchor.dy + topOffset - (pin ? 14 * scale : 0),
      child: Builder(
        builder: (boxContext) => Transform.rotate(
          angle: pin ? 0 : markup.rotation,
          alignment: Alignment.topLeft,
          child: Listener(
            onPointerDown: (_) => setState(() => selectedMarkupIndex = index),
            child: GestureDetector(
              key: ValueKey('callout-markup-${markup.id}'),
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => selectedMarkupIndex = index),
              onDoubleTap: markup.protected
                  ? null
                  : () => unawaited(_editMarkup(markup)),
              onScaleStart: markup.protected
                  ? null
                  : (details) => _beginCalloutTransform(index, details.focalPoint),
              onScaleUpdate: markup.protected
                  ? null
                  : (details) => _updateCalloutTransform(
                      index,
                      details,
                      area,
                      boxContext.findRenderObject()! as RenderBox,
                    ),
              onScaleEnd: markup.protected
                  ? null
                  : (_) => unawaited(_finishCalloutTransform()),
              child: Container(
                width: width,
                height: height,
                decoration: BoxDecoration(
                  border: selected
                      ? Border.all(
                          color: Theme.of(context).colorScheme.primary,
                          width: 1.5,
                        )
                      : null,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  final _annotationSizes = <(String, double, double), Size>{};

  Size _annotationSize(BookTextAnnotation a) {
    if (_annotationSizes.length >= 256) _annotationSizes.clear();
    return _annotationSizes.putIfAbsent((a.text, a.fontSize, a.width), () {
      final painter = _annotationPainter(a);
      final size = _annotationField(a, painter);
      painter.dispose();
      return size;
    });
  }

  BookTextAnnotation _fitText(BookTextAnnotation a) {
    final size = _annotationSize(a);
    final c = math.cos(a.rotation).abs(), s = math.sin(a.rotation).abs();
    final dx = (size.width * c + size.height * s) / 2;
    final dy = (size.width * s + size.height * c) / 2;
    double fit(double start, double length, double half, double limit) {
      if (half * 2 > limit) return math.max(0.0, (limit - length) / 2);
      return (start + length / 2).clamp(half, limit - half) - length / 2;
    }
    return a.copyWith(
      x: fit(a.x, size.width, dx, a.pageWidth),
      y: fit(a.y, size.height, dy, a.pageHeight),
    );
  }

  Widget _positionTextAnnotation(
    BookTextAnnotation annotation,
    Size area, {
    required int index,
    double topOffset = 0,
  }) {
    final scaleX = area.width / annotation.pageWidth;
    final scaleY = area.height / annotation.pageHeight;
    final selected = selectedTextAnnotationIndex == index;
    if (annotation.pageWidth <= 0 || annotation.pageHeight <= 0 ||
        annotation.width <= 0 || area.isEmpty) return const SizedBox.shrink();
    final size = _annotationSize(annotation);
    // Preserve the glyph aspect ratio when a reflowable page changes shape.
    final textScale = math.min(scaleX, scaleY);
    final fieldWidth = size.width * textScale;
    final fieldHeight = size.height * textScale;
    return Positioned(
      left: annotation.x * scaleX,
      top: annotation.y * scaleY + topOffset,
      width: fieldWidth,
      height: fieldHeight,
      child: Builder(
        builder: (boxContext) => Transform.rotate(
          angle: annotation.rotation,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => selectedTextAnnotationIndex = index),
            onDoubleTap: () => unawaited(_editTextAnnotation(index)),
            onScaleStart: (details) {
              _textTransformStart = annotation;
              _textTransformChanged = false;
              _textTransformLastScale = 1;
              _textTransformLastRotation = 0;
              setState(() => selectedTextAnnotationIndex = index);
            },
            onScaleUpdate: (details) {
              final start = _textTransformStart;
              if (start == null) return;
              final current = widget.book.textAnnotations[index];
              final scaleFactor = details.scale / _textTransformLastScale;
              final rotationDelta =
                  details.rotation - _textTransformLastRotation;
              _textTransformLastScale = details.scale;
              _textTransformLastRotation = details.rotation;
              final nextWidth = (current.width * scaleFactor)
                  .clamp(40.0, annotation.pageWidth)
                  .toDouble();
              final nextFontSize = (current.fontSize * scaleFactor)
                  .clamp(kMinAnnotationFont, kMaxAnnotationFont)
                  .toDouble();
              final dx = details.focalPointDelta.dx / scaleX;
              final dy = details.focalPointDelta.dy / scaleY;
              widget.book.textAnnotations[index] = _fitText(
                current.copyWith(
                  x: (current.x + dx)
                      .clamp(0.0, annotation.pageWidth - nextWidth)
                      .toDouble(),
                  y: (current.y + dy)
                      .clamp(0.0, annotation.pageHeight)
                      .toDouble(),
                  width: nextWidth,
                  fontSize: nextFontSize,
                  rotation: current.rotation + rotationDelta,
                ),
              );
              _textTransformChanged = true;
              setState(() {});
            },
            onScaleEnd: (_) => unawaited(_finishTextTransform(index)),
            child: DecoratedBox(
              key: ValueKey('text-annotation-$index'),
              decoration: BoxDecoration(
                color: selected ? const Color(0x22ffeb3b) : null,
                border: selected
                    ? Border.all(
                        color: Theme.of(context).colorScheme.primary,
                        width: 1.5,
                      )
                    : null,
                borderRadius: BorderRadius.circular(3),
              ),
              child: SizedBox.expand(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: FittedBox(
                        fit: BoxFit.fill,
                        child: SizedBox.fromSize(
                          size: size,
                          child: Padding(
                            padding: const EdgeInsets.all(3),
                            child: Text(annotation.text, style: _annotationStyle(annotation),
                                textDirection: TextDirection.ltr, textScaler: TextScaler.noScaling),
                          ),
                        ),
                      ),
                    ),
                    if (selected)
                      Positioned(
                        right: -9,
                        bottom: -9,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onPanStart: (_) =>
                              _beginTextHandleTransform(annotation, index),
                          onPanUpdate: (details) => _resizeTextFromHandle(
                            index,
                            details.delta.dx,
                            textScale,
                            annotation.pageWidth,
                          ),
                          onPanEnd: (_) =>
                              unawaited(_finishTextTransform(index)),
                          onPanCancel: () => unawaited(_finishTextTransform(index)),
                          child: const Icon(Icons.open_in_full, size: 22),
                        ),
                      ),
                    if (selected)
                      Positioned(
                        right: -9,
                        top: -9,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onPanStart: (_) =>
                              _beginTextHandleTransform(annotation, index),
                          onPanUpdate: (details) => _rotateTextFromHandle(
                            index,
                            details.globalPosition,
                            boxContext,
                            fieldWidth,
                            fieldHeight,
                          ),
                          onPanEnd: (_) =>
                              unawaited(_finishTextTransform(index)),
                          onPanCancel: () => unawaited(_finishTextTransform(index)),
                          child: const Icon(Icons.rotate_right, size: 22),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _beginTextHandleTransform(BookTextAnnotation annotation, int index) {
    _textTransformStart = annotation;
    _textTransformChanged = false;
    setState(() => selectedTextAnnotationIndex = index);
  }

  void _resizeTextFromHandle(
    int index,
    double deltaX,
    double scaleX,
    double pageWidth,
  ) {
    final current = widget.book.textAnnotations[index];
    final maxWidth = (pageWidth - current.x).clamp(40.0, pageWidth).toDouble();
    final nextWidth = (current.width + deltaX / scaleX)
        .clamp(40.0, maxWidth)
        .toDouble();
    final scaleFactor = nextWidth / current.width;
    widget.book.textAnnotations[index] = _fitText(
      current.copyWith(
        width: nextWidth,
        fontSize: (current.fontSize * scaleFactor)
            .clamp(kMinAnnotationFont, kMaxAnnotationFont)
            .toDouble(),
      ),
    );
    _textTransformChanged = true;
    setState(() {});
  }

  void _rotateTextFromHandle(
    int index,
    Offset pointer,
    BuildContext boxContext,
    double w,
    double h,
  ) {
    final box = boxContext.findRenderObject() as RenderBox;
    final center = box.localToGlobal(box.size.center(Offset.zero));
    final angle = (pointer - center).direction - Offset(w, -h).direction;
    final snap = (angle / (math.pi / 2)).round() * math.pi / 2;
    widget.book.textAnnotations[index] = _fitText(widget.book.textAnnotations[index]
        .copyWith(rotation: (snap - angle).abs() < .08 ? snap : angle));
    _textTransformChanged = true;
    setState(() {});
  }

  Future<void> _finishTextTransform(int index) async {
    final original = _textTransformStart;
    final changed = _textTransformChanged;
    _textTransformStart = null;
    _textTransformChanged = false;
    final items = widget.book.textAnnotations;
    if (!changed || original == null || index >= items.length) return;
    final updated = items[index];
    try {
      await _persistReaderChanges();
    } catch (error) {
      final current = items.indexOf(updated);
      if (current >= 0) items[current] = original;
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.insertTextError(errorText(error))),
          ),
        );
      }
    }
  }

  Future<void> _addFlashcard() async {
    if (selectedText.isEmpty) return;
    final question = TextEditingController();
    final answer = TextEditingController(text: selectedText);
    final tagsController = TextEditingController();
    final hierarchy = _DeckIndex(widget.flashcardDecks);
    final destinations = widget.flashcardDecks
        .where((deck) => !deck.folder && !deck.archived)
        .toList();
    var selectedDeckId = destinations.firstOrNull?.id;
    var cardType = 'basic';
    try {
      final accepted = await showDialog<bool>(
        barrierDismissible: false,
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: Text(AppLocalizations.of(context)!.newFlashcardTitle),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(AppLocalizations.of(context)!.flashcardCreationHint),
                  const SizedBox(height: 12),
                  if (destinations.isNotEmpty)
                    _AppSelect<String>(
                      initialValue: selectedDeckId,
                      decoration: InputDecoration(
                        labelText: AppLocalizations.of(context)!.deckName,
                      ),
                      items: [
                        for (final deck in destinations)
                          DropdownMenuItem(
                            value: deck.id,
                            child: Text(
                              _trail(context, deck, widget.flashcardDecks, hierarchy),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) =>
                          setDialogState(() => selectedDeckId = value),
                    ),
                  _AppSelect<String>(
                    initialValue: cardType,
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
                        setDialogState(() => cardType = value ?? 'basic'),
                  ),
                  TextField(
                    controller: question,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context)!.questionLabel,
                      helperText: cardType == 'cloze'
                          ? AppLocalizations.of(context)!.clozeSyntaxHelp
                          : null,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: answer,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context)!.answerLabel,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: tagsController,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context)!.tagsLabel,
                      hintText: AppLocalizations.of(context)!.tagsHint,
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
              ListenableBuilder(
                listenable: Listenable.merge([question, answer]),
                builder: (_, _) => FilledButton(
                  onPressed: question.text.trim().isEmpty || answer.text.trim().isEmpty ||
                          (cardType == 'cloze' && _ankiClozeOrdinals(question.text).isEmpty)
                      ? null : () => Navigator.pop(dialogContext, true),
                  child: Text(AppLocalizations.of(context)!.saveButton),
                ),
              ),
            ],
          ),
        ),
      );
      if (accepted != true ||
          question.text.trim().isEmpty ||
          answer.text.trim().isEmpty) {
        return;
      }
      final card = BookFlashcard(
        front: question.text.trim(),
        back: answer.text.trim(),
        type: cardType,
        tags: tagsController.text
            .split(',')
            .map((tag) => tag.trim())
            .where((tag) => tag.isNotEmpty)
            .toSet()
            .toList(),
      );
      if (widget.onAddFlashcard != null && destinations.isNotEmpty) {
        await widget.onAddFlashcard!(
          selectedDeckId ?? destinations.first.id,
          card,
        );
      } else {
        widget.book.flashcards.add(card);
        try {
          await widget.onSave();
        } catch (_) {
          widget.book.flashcards.remove(card);
          rethrow;
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(content: Text(AppLocalizations.of(context)!.flashcardAdded)),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.flashcardSaveError(errorText(error)),
            ),
          ),
        );
      }
    } finally {
      question.dispose();
      answer.dispose();
      tagsController.dispose();
    }
  }

  Future<void> _lookupTerm() async {
    final strings = _appStrings(context);
    final selectedWord =
        RegExp(r"[\p{L}][\p{L}\p{M}'-]*", unicode: true).firstMatch(selectedText)?.group(0) ??
        selectedText.trim();
    var portuguese = strings.localeName.startsWith('pt');
    var entered = selectedWord;
    final term = await showDialog<String>(
      barrierDismissible: false,
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.lookupTerm),
        content: StatefulBuilder(builder: (ctx, update) => SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _AppSelect<bool>(
              initialValue: portuguese,
              items: [
                DropdownMenuItem(value: true, child: Text(strings.portuguese)),
                DropdownMenuItem(value: false, child: Text(strings.english)),
              ],
              onChanged: (v) => update(() => portuguese = v == true),
            ),
            TextFormField(
              initialValue: selectedWord,
              autofocus: true,
              textCapitalization: TextCapitalization.none,
              decoration: InputDecoration(
                labelText: portuguese ? strings.readerPtTerm : strings.englishTerm,
                hintText: portuguese ? null : strings.termHint,
              ),
              onChanged: (v) => entered = v,
              onFieldSubmitted: (value) => Navigator.pop(dialogContext, value),
            ),
            if (portuguese) Text(strings.readerWikiSource),
          ]),
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, entered),
            child: Text(strings.search),
          ),
        ],
      ),
    );
    final query = term?.trim() ?? '';
    if (query.isEmpty) return;
    if (query.length > 80) {
      if (mounted)
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(content: Text(strings.dictionarySearchPrompt)),
        );
      return;
    }

    if (!mounted) return;
    if (portuguese) {
      if (!RegExp(r"^[\p{L}][\p{L}\p{M}' -]*$", unicode: true).hasMatch(query)) {
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(content: Text(strings.dictionarySearchPrompt)),
        );
        return;
      }
      return _portugueseLookup(query.toLowerCase());
    }
    if (!RegExp(r"^[A-Za-z][A-Za-z' -]*$").hasMatch(query)) {
      if (mounted)
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(content: Text(strings.dictionaryEnglishInputInvalid)),
        );
      return;
    }

    try {
      final uri = Uri.https(
        'api.dictionaryapi.dev',
        '/api/v2/entries/en/$query',
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 12));
      final body = utf8.decode(response.bodyBytes);
      if (response.statusCode == 404) {
        if (mounted) {
          await showDialog<void>(
            context: context,
            builder: (d) => AlertDialog(
              title: Text(query),
              content: Text(strings.dictionaryNoDefinitionFound),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(d),
                  child: Text(strings.close),
                ),
              ],
            ),
          );
        }
        return;
      }
      if (response.statusCode != 200)
        throw Exception(strings.dictionaryResponseError(response.statusCode));
      final decoded = jsonDecode(body);
      final entries = decoded is List ? decoded : const [];
      final definitions = <String>[];
      for (final entry in entries) {
        final phonetic = entry['phonetic']?.toString();
        if (phonetic != null && phonetic.isNotEmpty)
          definitions.add('${strings.pronunciation}: $phonetic');
        final meanings = entry['meanings'] as List? ?? const [];
        for (final meaning in meanings) {
          final partOfSpeech = meaning['partOfSpeech']?.toString() ?? '';
          if (partOfSpeech.isNotEmpty) definitions.add(partOfSpeech);
          final items = meaning['definitions'] as List? ?? const [];
          for (final item in items.take(4)) {
            final definition = item['definition']?.toString() ?? '';
            if (definition.isEmpty) continue;
            definitions.add('• $definition');
            final example = item['example']?.toString();
            if (example != null && example.isNotEmpty)
              definitions.add('${strings.exampleName}: $example');
          }
        }
      }
      final result = definitions.isEmpty
          ? strings.dictionaryNoDefinitionForTerm
          : definitions.join('\n\n');
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (d) => AlertDialog(
          title: Text(strings.dictionaryTitle(query)),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SelectableText(result),
                  const SizedBox(height: 10),
                  Text(
                    strings.dictionarySource,
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(d),
              child: Text(strings.close),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(content: Text(strings.dictionaryLookupError(errorText(e)))),
        );
    }
  }

  Future<void> _ocrComicPage() async {
    if (comicPages.isEmpty) return;
    final page = comicPageIndex;
    final request = ++_ocrGeneration;
    final entry = comicPages[page];
    final language = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(AppLocalizations.of(context)!.pageTextLanguage),
            ),
            ...<String, String>{
              'latin': AppLocalizations.of(context)!.languageLatin,
              'chinese': AppLocalizations.of(context)!.languageChinese,
              'japanese': AppLocalizations.of(context)!.languageJapanese,
              'korean': AppLocalizations.of(context)!.languageKorean,
              'devanagari': AppLocalizations.of(context)!.languageDevanagari,
            }.entries.map(
              (option) => ListTile(
                title: Text(option.value),
                onTap: () => Navigator.pop(sheetContext, option.key),
              ),
            ),
          ],
        ),
      ),
    );
    if (language == null || !mounted || request != _ocrGeneration) return;

    try {
      final extension =
          RegExp(
            r'\.(png|jpe?g|webp)$',
            caseSensitive: false,
          ).firstMatch(entry)?.group(1) ??
          'png';
      final recognizedText = await recognizeComicImage(
        await _comicBytes(entry),
        language,
        fileExtension: extension,
      );
      if (!mounted || request != _ocrGeneration || page != comicPageIndex) return;
      final result = recognizedText.trim();
      setState(() {
        recognizedComicText = result;
        if (result.isEmpty) {
          _comicIndex.remove(page);
          _comicSearch.remove(page);
        } else {
          _comicIndex[page] = result;
          _comicSearch[page] = result.toLowerCase();
        }
        selectedText = recognizedComicText;
        selectedTextIsOcr = recognizedComicText.isNotEmpty;
      });
      var query = '';
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, update) => AlertDialog(
            title: Text(_appStrings(context).recognizedTextTitle),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: SelectableText(
                  result.isEmpty
                      ? _appStrings(context).noTextRecognized
                      : result,
                  onSelectionChanged: (selection, _) {
                    final next =
                        selection.isValid &&
                            !selection.isCollapsed &&
                            selection.end <= result.length
                        ? selection.textInside(result).trim()
                        : '';
                    if (query != next) update(() => query = next);
                  },
                ),
              ),
            ),
            actions: [
              if (query.isNotEmpty) _searchMenu(query),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(_appStrings(context).close),
              ),
            ],
          ),
        ),
      );
    } catch (error) {
      if (mounted && request == _ocrGeneration) {
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.ocrPageError(errorText(error))),
          ),
        );
      }
    }
  }

  bool _exportingAnnotations = false;

  Future<void> _exportEditablePdf() async {
    if (_exportingAnnotations || !pdfController.isReady) return;
    final strings = _appStrings(context);
    final book = widget.book;
    final pages = pdfController.pages.map((p) => Size(p.width, p.height)).toList();
    final annotations = <Map<String, dynamic>>[];
    _exportingAnnotations = true;
    try {
      final ink = List.of(book.inkStrokes);
      final marks = List.of(book.markups);
      final images = List.of(book.images);
      final texts = List.of(book.textAnnotations);
      for (final h in book.highlights) {
        final byPage = <int, List<List<List<double>>>>{};
        for (final box in h.pdfBoxes) {
          (byPage[box.page] ??= []).add([
            for (final point in box.normalizedQuad.points) [point.dx, point.dy],
          ]);
        }
        for (final entry in byPage.entries) {
          annotations.add({
            'page': entry.key, 'subtype': 'Highlight', 'color': h.color,
            'contents': h.note, 'quads': entry.value, 'opacity': .34,
          });
        }
      }
      Map<String, dynamic> appearance(_PdfRaster raster) => {
        'png': base64Encode(raster.bytes), 'left': raster.bounds.x,
        'bottom': raster.bounds.y, 'rw': raster.bounds.width, 'rh': raster.bounds.height,
      };
      for (final stroke in ink) {
        if (stroke.points.isEmpty) continue;
        annotations.add({
          ...stroke.toJson(), 'subtype': 'Ink', 'opacity': (stroke.color >>> 24) / 255,
          if (stroke.points.length == 1)
            ...appearance(await _inkPng(strings, [stroke],
                pages[stroke.page - 1].width, pages[stroke.page - 1].height)),
        });
      }
      for (final m in marks.where((m) => !m.hidden)) {
        final size = pages[m.page - 1];
        final subtype = editablePdfSubtype(m);
        annotations.add({
          'page': m.page, 'subtype': subtype, 'id': m.id, 'contents': m.text,
          'author': m.author, 'replies': m.replies, 'color': m.color,
          'flags': m.protected ? 192 : 0, 'width': m.width,
          'opacity': subtype == 'Highlight' ? m.opacity * .3 : m.opacity,
          'points': [for (final p in m.points) [p.dx, p.dy]],
          'quads': [
            for (final q in m.quads) [for (final p in q.points) [p.dx, p.dy]],
          ],
          if (subtype == 'Stamp')
            ...appearance(await _markupPng(strings, [m], m.page, size.width, size.height)),
        });
      }
      for (final image in images) {
        final size = pages[image.page - 1];
        annotations.add({
          'page': image.page, 'subtype': 'Stamp',
          ...appearance(await _imageOnPagePng(strings, image, base64Decode(image.data),
              size.width, size.height)),
        });
      }
      for (final text in texts) {
        final size = pages[text.page - 1];
        annotations.add({
          'page': text.page, 'subtype': 'FreeText', 'contents': text.text,
          'fontSize': text.fontSize, 'color': text.color,
          ...appearance(await _textAnnotationsPng(strings, [text], size.width, size.height)),
        });
      }
      final result = await addPdfVectors(
        await book.readPdfSource(), jsonEncode({'annotations': annotations}),
      );
      if (!mounted) return;
      final name = book.name.replaceFirst(RegExp(r'\.pdf$', caseSensitive: false), '')
          .replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
      await FilePicker.saveFile(fileName: '$name-ReadCon.pdf',
          mimeType: 'application/pdf', bytes: result);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showTimedNotice(
        SnackBar(content: Text(strings.saveMarkupPdfError(errorText(error)))),
      );
    } finally {
      _exportingAnnotations = false;
    }
  }

  Future<void> _showHighlights() async {
    final b = widget.book;
    final strings = AppLocalizations.of(context)!;
    final selected = <Object>{};
    var query = '';
    String? filter;
    int? color;
    final strokes = <int, List<InkStroke>>{};
    for (final stroke in b.inkStrokes) {
      (strokes[stroke.page] ??= []).add(stroke);
    }
    final rows =
        <
          ({
            Object item,
            int page,
            String type,
            String label,
            int? color,
            IconData icon,
          })
        >[];
    void add(
      Object item,
      int page,
      String type,
      String label,
      IconData icon, [
      int? color,
    ]) {
      rows.add((
        item: item,
        page: page,
        type: type,
        label: label.isEmpty ? type : label,
        color: color,
        icon: icon,
      ));
    }

    void collect() {
      rows.clear();
      for (final h in b.highlights) {
        add(
          h,
          h.pdfBoxes.firstOrNull?.page ?? _pageForOffset(h.start),
          strings.highlight,
          [h.quote, if (h.note.isNotEmpty) h.note].join(' — '),
          Icons.highlight,
          h.color,
        );
      }
      for (final group in readerMarkupGroups(b.markups)) {
        final m = group.first;
        final tool = readerToolFromName(m.kind);
        add(
          m,
          m.page,
          tool?.localizedLabel(strings) ?? strings.bookAnnotation,
          group.map((part) => part.text.trim()).join(' '),
          tool?.icon ?? Icons.draw,
          m.color,
        );
      }
      for (final note in b.audioNotes) {
        add(
          note,
          note.page,
          strings.toolAudioNote,
          audioNoteTitle(note, strings),
          Icons.headphones,
        );
      }
      for (final page in b.bookmarks) {
        final offset = b.bookmarkOffsets[page];
        final label = offset == null
            ? strings.bookmarkPageLabel(page + (b.ext == 'pdf' ? 0 : 1))
            : text.substring(
                offset.clamp(0, text.length),
                (offset + 80).clamp(0, text.length),
              );
        add(
          page,
          offset == null ? page : _pageForOffset(offset),
          _appStrings(context).uiBookmarks,
          label,
          Icons.bookmark,
        );
      }
      for (final entry in strokes.entries) {
        add(
          entry.value,
          entry.key,
          strings.toolPen,
          '${_appStrings(context).uiHandwriting} · ${entry.value.length} ${_appStrings(context).uiStrokes}',
          Icons.gesture,
        );
      }
      for (final a in b.textAnnotations) {
        add(
          a,
          a.page,
          strings.insertedTextKind,
          a.text,
          Icons.text_fields,
          a.color,
        );
      }
      if (!rows.any((row) => row.type == filter)) filter = null;
      if (!rows.any((row) => row.color == color)) color = null;
      rows.sort((a, b) => a.page.compareTo(b.page));
    }

    collect();
    String pageLabel(int p) =>
        strings.handwritingPageLabel(p + (b.ext == 'pdf' ? 0 : 1));
    final removal = await showModalBottomSheet<Set<Object>>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheet).bottom,
          ),
          child: FractionallySizedBox(
            heightFactor: .86,
            child: StatefulBuilder(
              builder: (sheet, refresh) {
                final visible = rows
                    .where(
                      (row) =>
                          (filter == null || filter == row.type) &&
                          (color == null || color == row.color) &&
                          foldReaderSearch(
                            '${row.label} ${row.type} ${pageLabel(row.page)}',
                          ).contains(query),
                    )
                    .toList();
                // Bulk delete and Markdown export must use the same visible set.
                retainVisibleAnnotations(selected, visible.map((row) => row.item));
                void toggle(Object item) => refresh(() {
                  if (item is BookMarkup && item.protected) return;
                  if (!selected.remove(item)) selected.add(item);
                });
                Future<void> remove(Set<Object> items) async {
                  if (await _confirmRemoval(
                        sheet,
                        '${strings.deleteSavedMarkupTooltip} (${items.length})?',
                      ) &&
                      sheet.mounted)
                    Navigator.pop(sheet, items);
                }

                String markdown() => [
                  '# ${b.name}',
                  for (final row in visible)
                    if (selected.isEmpty || selected.contains(row.item))
                      '- ${pageLabel(row.page)} · ${row.type} — ${row.label}',
                ].join('\n');
                return Column(
                  children: [
                    Text(
                      strings.savedMarkups,
                      style: Theme.of(sheet).textTheme.titleMedium,
                    ),
                    Wrap(
                      children: [
                        if (kIsWeb && b.ext == 'pdf')
                          TextButton.icon(
                            label: Text(strings.editablePdf),
                            icon: const Icon(Icons.picture_as_pdf),
                            onPressed: () {
                              Navigator.pop(sheet);
                              unawaited(_exportEditablePdf());
                            },
                          ),
                        IconButton(
                          tooltip: strings.copyCards,
                          icon: const Icon(Icons.copy),
                          onPressed: visible.isEmpty
                              ? null
                              : () => keys.Clipboard.setData(
                                  keys.ClipboardData(text: markdown()),
                                ),
                        ),
                        IconButton(
                          tooltip: _appStrings(context).uiExportMarkdown,
                          icon: const Icon(Icons.download),
                          onPressed: visible.isEmpty
                              ? null
                              : () => _saveDocument(
                                  sheet,
                                  'ReadCon.md',
                                  markdown(),
                                ),
                        ),
                        IconButton(
                          tooltip: _appStrings(context).uiSelectAll,
                          icon: const Icon(Icons.select_all),
                          onPressed: visible.isEmpty
                              ? null
                              : () => refresh(() {
                                  selected
                                    ..clear()
                                    ..addAll(
                                      visible
                                          .map((r) => r.item)
                                          .where(
                                            (item) =>
                                                item is! BookMarkup ||
                                                !item.protected,
                                          ),
                                    );
                                }),
                        ),
                        if (selected.isNotEmpty) ...[
                          IconButton(
                            tooltip: strings.cancel,
                            icon: const Icon(Icons.deselect),
                            onPressed: () => refresh(selected.clear),
                          ),
                          TextButton.icon(
                            onPressed: () => remove(selected),
                            icon: const Icon(Icons.delete),
                            label: Text('${selected.length}'),
                          ),
                        ],
                        const CloseButton(),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextField(
                        decoration: InputDecoration(
                          hintText: strings.searchAnnotations,
                          prefixIcon: const Icon(Icons.search),
                        ),
                        onChanged: (v) =>
                            refresh(() => query = foldReaderSearch(v.trim())),
                      ),
                    ),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.all(8),
                      child: Row(
                        spacing: 8,
                        children: [
                          for (final type in rows.map((r) => r.type).toSet())
                            FilterChip(
                              label: Text(type),
                              selected: filter == type,
                              onSelected: (v) =>
                                  refresh(() => filter = v ? type : null),
                            ),
                          for (final c
                              in rows
                                  .map((r) => r.color)
                                  .whereType<int>()
                                  .toSet())
                            FilterChip(
                              label: CircleAvatar(
                                radius: 10,
                                backgroundColor: Color(c),
                              ),
                              selected: color == c,
                              onSelected: (v) =>
                                  refresh(() => color = v ? c : null),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: visible.isEmpty
                          ? Center(
                              child: Text(
                                rows.isEmpty
                                    ? strings.noSavedAnnotations
                                    : strings.noSearchMatches,
                              ),
                            )
                          : ListView.builder(
                              itemCount: visible.length,
                              itemBuilder: (_, i) {
                                final row = visible[i], item = row.item;
                                return ListTile(
                                  selected: selected.contains(item),
                                  leading: selected.isEmpty
                                      ? Icon(
                                          row.icon,
                                          color: row.color == null
                                              ? null
                                              : Color(row.color!),
                                        )
                                      : Checkbox(
                                          value: selected.contains(item),
                                          onChanged: item is BookMarkup && item.protected
                                              ? null
                                              : (_) => toggle(item),
                                        ),
                                  onLongPress: () => toggle(item),
                                  title: Text(
                                    row.label,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  subtitle: Text(
                                    '${pageLabel(row.page)} · ${row.type}',
                                  ),
                                  onTap: () {
                                    if (selected.isNotEmpty) {
                                      toggle(item);
                                      return;
                                    }
                                    Navigator.pop(sheet);
                                    if (item is BookHighlight) {
                                      unawaited(
                                        _navigateToSavedHighlight(item),
                                      );
                                    } else if (item is int &&
                                        b.bookmarkOffsets.containsKey(item)) {
                                      unawaited(
                                        _goToOffset(b.bookmarkOffsets[item]!),
                                      );
                                    } else {
                                      unawaited(_navigateToSavedPage(row.page));
                                    }
                                  },
                                  trailing: Wrap(
                                    children: [
                                      if (item is BookAudioNote)
                                        IconButton(
                                          icon: const Icon(Icons.play_arrow),
                                          onPressed: () => _playAudioNote(item),
                                        ),
                                      if (item is BookMarkup &&
                                          (item.hidden || item.protected))
                                        IconButton(
                                          icon: Icon(
                                            item.hidden
                                                ? Icons.visibility
                                                : Icons.lock_open,
                                          ),
                                          tooltip: item.hidden
                                              ? _appStrings(context).uiShow
                                              : _appStrings(context).uiUnlock,
                                          onPressed: item.flags & PdfMarkupOperations.flagReadOnly != 0
                                              ? null
                                              : () async {
                                            await _toggleFlag(
                                              item,
                                              item.hidden
                                                  ? PdfMarkupOperations
                                                        .flagHidden
                                                  : PdfMarkupOperations
                                                        .flagLocked,
                                            );
                                            if (sheet.mounted) refresh(collect);
                                          },
                                        )
                                      else if (item is BookHighlight ||
                                          item is BookMarkup ||
                                          item is BookTextAnnotation)
                                        IconButton(
                                          icon: const Icon(Icons.edit_outlined),
                                          onPressed: () async {
                                            if (item is BookMarkup) {
                                              await _editMarkup(item);
                                            }
                                            if (item is BookTextAnnotation) {
                                              await _editTextAnnotation(
                                                b.textAnnotations.indexOf(item),
                                              );
                                            }
                                            if (item is BookHighlight &&
                                                mounted) {
                                              final result = await _readerInput(
                                                context,
                                                strings.toolNote,
                                                initial: item.note,
                                                multiline: true,
                                                allowEmpty: true,
                                              );
                                              if (result == null || !mounted)
                                                return;
                                              final previous = item.note;
                                              item.note = result.text;
                                              try {
                                                await _persistReaderChanges();
                                              } catch (error) {
                                                item.note = previous;
                                                if (mounted)
                                                  ScaffoldMessenger.of(
                                                    context,
                                                  ).showTimedNotice(
                                                    SnackBar(
                                                      content: Text(
                                                        strings
                                                            .saveHighlightError(
                                                              errorText(error),
                                                            ),
                                                      ),
                                                    ),
                                                  );
                                              }
                                            }
                                            if (sheet.mounted) refresh(collect);
                                          },
                                        ),
                                      IconButton(
                                        tooltip:
                                            strings.deleteSavedMarkupTooltip,
                                        icon: const Icon(Icons.delete_outline),
                                        onPressed:
                                            item is BookMarkup && item.protected
                                            ? null
                                            : () => remove({item}),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
    if (removal == null || !mounted) return;
    await _eraseItems(expandReaderSelection(removal, b.markups));
  }

  Future<void> _eraseItems(Set<Object> removal, {int? onlyPage}) async {
    final b = widget.book;
    final strings = _appStrings(context);
    final locked = removal.whereType<BookMarkup>().where((m) => m.protected).length;
    removal = removal
        .where((item) => item is! BookMarkup || !item.protected)
        .toSet();
    if (removal.isEmpty) return;
    final quotes = <BookHighlight, String>{};
    if (onlyPage != null) {
      for (final h in removal.whereType<BookHighlight>()) {
        final kept = h.pdfBoxes.where((b) => b.page != onlyPage).toList();
        if (kept.isEmpty || !h.pdfBoxes.any((box) => box.page == onlyPage))
          continue;
        final parts = <String>[];
        for (final page in kept.map((b) => b.page).toSet()) {
          final boxes = kept.where((b) => b.page == page).toList();
          final ranges = boxes.map((b) => b.rangeText).whereType<String>();
          if (ranges.isNotEmpty) {
            parts.addAll(ranges);
          } else if (b.ext != 'pdf') {
            // Text documents use character offsets and have no PDF controller.
            parts
              ..clear()
              ..add(h.quote);
            break;
          } else {
            // Older highlights only have geometry. Recover their text before editing.
            try {
              final content = await pdfController.pages[page - 1]
                  .loadStructuredText();
              parts.add(
                pdfTextInBoxes(content.fullText, content.charRects, boxes),
              );
            } catch (error) {
              if (mounted) {
                ScaffoldMessenger.of(context).showTimedNotice(
                  SnackBar(content: Text(strings.saveHighlightError(errorText(error)))),
                );
              }
              return;
            }
          }
        }
        quotes[h] = parts.join('\n').trim();
      }
      if (!mounted) return;
    }
    if (_pendingEdits == 0) _history._captureBeforeErase(b);
    final count = removal.length;
    final undo = <void Function()>[];
    void erase<T>(List<T> list, Set<Object> targets) {
      for (var i = list.length - 1; i >= 0; i--) {
        final item = list[i];
        if (!targets.contains(item)) continue;
        final index = i;
        list.removeAt(index);
        undo.add(() {
          if (list.contains(item)) return;
          final position = math.min(list.length, index);
          final selected = _selectedIndex;
          if (selected != null && position <= selected &&
              ((_selectedType == 'markup' && identical(list, b.markups)) ||
                  (_selectedType == 'image' && identical(list, b.images)) ||
                  (_selectedType == 'text' && identical(list, b.textAnnotations)))) {
            _selectedIndex = selected + 1;
          }
          list.insert(position, item);
        });
      }
    }

    final offsets = Map.of(b.bookmarkOffsets);
    if (onlyPage != null) {
      for (final h in removal.whereType<BookHighlight>().toList()) {
        if (h.pdfBoxes.any((box) => box.page != onlyPage)) {
          final original = List.of(h.pdfBoxes);
          final oldQuote = h.quote;
          h.quote = quotes[h] ?? oldQuote;
          h.pdfBoxes.removeWhere((box) => box.page == onlyPage);
          removal.remove(h);
          undo.add(() {
            h.quote = oldQuote;
            final remaining = h.pdfBoxes.toSet();
            h.pdfBoxes
              ..clear()
              ..addAll(
                original.where(
                  (box) => box.page == onlyPage || remaining.contains(box),
                ),
              );
          });
        }
      }
    }
    erase(b.images, removal);
    erase(b.highlights, removal);
    erase(b.markups, removal);
    erase(b.textAnnotations, removal);
    _inkIndex.invalidate();
    erase(b.inkStrokes, removal);
    erase(
      b.inkStrokes,
      removal.whereType<List<InkStroke>>().expand((s) => s).toSet(),
    );
    final rebuild = undo.isNotEmpty;
    erase(b.bookmarks, removal);
    erase(b.audioNotes, removal);
    b.bookmarkOffsets.removeWhere((page, _) => removal.contains(page));
    setState(_clearObjectSelection);
    try {
      if (rebuild) {
        await _persistReaderChanges();
      } else {
        await widget.onSave();
      }
    } catch (error) {
      _inkIndex.invalidate();
      for (final restore in undo.reversed) {
        restore();
      }
      for (final page in removal.whereType<int>()) {
        if (offsets.containsKey(page)) b.bookmarkOffsets[page] = offsets[page]!;
      }
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(content: Text(strings.deleteMarkupError(errorText(error)))),
        );
      }
      return;
    }
    if (removal.any((item) => item is BookAudioNote)) {
      await _stopRemovedAudio(removal);
    }
    final erased = _history._entries[_history._index];
    var restored = false;
    if (mounted) {
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      final notice = ScaffoldMessenger.of(context).showTimedNotice(
        SnackBar(
          content: Text(
            locked == 0 ? strings.uiItemsDeleted(count)
                : '${strings.uiItemsDeleted(count)} · ${strings.itemsKeptLocked(locked)}',
          ),
          action: SnackBarAction(
            label: strings.undo,
            onPressed: () async {
              if (!mounted || restored) return;
              restored = true;
              if (rebuild && !removal.any((item) => item is int || item is BookAudioNote) &&
                  identical(erased, _history._entries[_history._index]) && erased.matches(b)) {
                await _moveHistory(false);
                return;
              }
              _inkIndex.invalidate();
              for (final restore in undo.reversed) {
                restore();
              }
              for (final page in removal.whereType<int>()) {
                if (offsets.containsKey(page))
                  b.bookmarkOffsets.putIfAbsent(page, () => offsets[page]!);
              }
              b.bookmarks.sort();
              setState(() {});
              try {
                if (rebuild) {
                  await _persistReaderChanges();
                } else {
                  await widget.onSave();
                }
              } catch (error) {
                if (mounted)
                  ScaffoldMessenger.of(context).showTimedNotice(
                    SnackBar(content: Text(strings.saveMarkupError(errorText(error)))),
                  );
              }
            },
          ),
        ),
      );
      _trackUndo(notice);
      if (removal.any((item) => item is BookAudioNote)) await notice.closed;
    }
    if (!restored) {
      for (final note in removal.whereType<BookAudioNote>()) {
        await note.release();
      }
    }
  }

  int _pageForOffset(int offset) {
    if (_usesPaginatedText)
      return math.max(
        0,
        _textPageRanges.indexWhere((r) => r.start <= offset && offset < r.end),
      );
    final editable = _editable, position = _readerScrollPosition;
    if (editable == null ||
        position == null ||
        position.viewportDimension <= 0 ||
        text.isEmpty)
      return 0;
    final caret = editable.getLocalRectForCaret(
      TextPosition(offset: _displayOffset(offset.clamp(0, text.length))),
    );
    final top = RenderAbstractViewport.of(editable)
        .getOffsetToReveal(editable, 0, rect: caret)
        .offset;
    return math.max(
      0,
      ((top + caret.height) / position.viewportDimension).floor(),
    );
  }

  Future<String?> _chooseSpeechStart() {
    final chosen = selectedText.trim().isNotEmpty;
    return showModalBottomSheet<String>(
      context: context,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(
                  _appStrings(context).uiStartReading,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              if (chosen)
                ListTile(
                  leading: const Icon(Icons.short_text),
                  title: Text(
                    _appStrings(context).uiOnlyTheSelectedText,
                  ),
                  subtitle: Text(
                    selectedText.trim(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => Navigator.pop(sheet, 'selection'),
                ),
              if (chosen && widget.book.ext != 'cbz')
                ListTile(
                  leading: const Icon(Icons.play_arrow_outlined),
                  title: Text(
                    _appStrings(context).uiFromTheSelection,
                  ),
                  onTap: () => Navigator.pop(sheet, 'fromSelection'),
                ),
              ListTile(
                leading: const Icon(Icons.my_location),
                title: Text(
                  _appStrings(context).uiChoosePosition,
                ),
                onTap: () => Navigator.pop(sheet, 'word'),
              ),
              if (widget.book.ext != 'cbz')
                ListTile(
                  leading: const Icon(Icons.first_page),
                  title: Text(
                    _appStrings(context).uiFromTheBeginning,
                  ),
                  onTap: () => Navigator.pop(sheet, 'start'),
                ),
              if (_readingPageCount > 1 && widget.book.ext != 'cbz')
                ListTile(
                  leading: const Icon(Icons.find_in_page_outlined),
                  title: Text(
                    _appStrings(context).uiChooseAPage,
                  ),
                  onTap: () => Navigator.pop(sheet, 'page'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String get _pickPrompt => _appStrings(context).uiTapAWordToStartReading;

  void _cancelPick() {
    _pickRequest++;
    setState(() => _choosingWord = false);
  }

  void _missedWord() {
    ScaffoldMessenger.of(context).showTimedNotice(
      SnackBar(content: Text(_appStrings(context).uiTapDirectlyOnAWord)),
    );
  }

  Widget _wordTarget(Widget body, String source, ValueChanged<int> pick, {int Function(int)? mapOffset}) =>
      Builder(builder: (scope) => Stack(
        children: [
          IgnorePointer(child: body),
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (tap) {
                final editable = _findEditable(scope);
                if (editable == null) return;
                final offset = speechTapOffset(editable, source, tap.globalPosition,
                    mapOffset: mapOffset);
                if (offset != null) {
                  pick(offset);
                  return;
                }
                _missedWord();
              },
            ),
          ),
        ],
      ));

  Future<void> _pickPdfWord(int page, Offset point) async {
    final request = ++_pickRequest;
    try {
      final data = await pdfController.pages[page - 1].loadStructuredText()
          .timeout(const Duration(seconds: 12));
      if (!mounted || !_choosingWord || request != _pickRequest) return;
      final offset = pdfSpeechOffset(data.fullText, data.charRects, point);
      if (offset == null) {
        if (data.fullText.trim().isEmpty) {
          ScaffoldMessenger.of(context).showTimedNotice(
            SnackBar(content: Text(_appStrings(context).noReadableTextFound)),
          );
        } else {
          _missedWord();
        }
        return;
      }
      _beginAt(offset, page: page);
    } catch (error) {
      if (mounted && _choosingWord && request == _pickRequest) {
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(content: Text(_appStrings(context).pdfTextSelectionError(errorText(error)))),
        );
      }
    }
  }

  void _beginAt(int offset, {int? page}) {
    if (!_choosingWord || isSpeaking) return;
    _cancelPick();
    unawaited(_startSpeech('word', wordOffset: offset, wordPage: page));
  }

  Stream<String> _speechContent(
    String start, int session, int wordOffset, int? wordPage,
  ) async* {
    if (start == 'selection') {
      yield selectedText.trim();
    } else if (widget.book.ext == 'cbz') {
      yield recognizedComicText.substring(wordOffset).trim();
    } else if (widget.book.ext == 'pdf') {
      final selectionOffset = selectedPdfBoxes.firstOrNull?.offset;
      final first = wordPage ?? (start == 'start'
          ? 1
          : start == 'fromSelection'
          ? selectedPdfBoxes.firstOrNull?.page ?? _readingPageIndex + 1
          : _readingPageIndex + 1);
      final count = pdfController.pageCount;
      for (
        var p = first;
        p <= count && mounted && session == _speechSession;
        p++
      ) {
        String content;
        try {
          content =
              (await pdfController.pages[p - 1].loadStructuredText().timeout(
                const Duration(seconds: 12),
              )).fullText;
        } catch (error) {
          if (!mounted || session != _speechSession) return;
          final retry = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: Text(_appStrings(ctx).uiCouldNotReadPage(p)),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(_appStrings(ctx).uiSkipPage)),
                FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(_appStrings(ctx).uiRetry)),
              ],
            ),
          );
          if (retry == null) return;
          if (retry) p--;
          continue;
        }
        if (!mounted || session != _speechSession) return;
        if (p == first && start == 'word') content = content.substring(wordOffset);
        if (p == first && start == 'fromSelection') {
          if (selectionOffset == null) throw FormatException(_appStrings(context).uiSelectThePassageAgain);
          content = content.substring(selectionOffset.clamp(0, content.length));
        }
        if (content.trim().isEmpty) continue;
        if (p != pdfController.pageNumber) await _navigateToPage(p - 1);
        yield content;
      }
    } else {
      final offset = start == 'word'
          ? wordOffset
          : start == 'start'
          ? 0
          : start == 'fromSelection'
          ? selectionStart ?? 0
          : _visibleOffset();
      yield text.substring(offset.clamp(0, text.length));
    }
  }

  Future<void> _stopSpeaking() async {
    final session = ++_speechSession;
    _releaseVoice();
    sleepTimer?.cancel();
    sleepTimer = null;
    currentSpeechChunk = null;
    try {
      await tts.stop();
    } finally {
      if (mounted && session == _speechSession) {
        setState(() {
          isSpeaking = false;
          isSpeechPaused = false;
          currentSpeechChunk = null;
        });
      }
    }
  }

  Future<void> _speak() async {
    final strings = _appStrings(context);
    if (isSpeaking) {
      final session = _speechSession;
      if (isSpeechPaused) {
        final chunk = currentSpeechChunk;
        if (chunk == null) {
          setState(() => isSpeechPaused = false);
          _releaseVoice();
          return;
        }
        try {
          await tts.resume(chunk);
          if (!mounted || session != _speechSession) return;
          setState(() => isSpeechPaused = false);
          _releaseVoice();
        } catch (error) {
          if (!mounted || session != _speechSession) return;
          await _stopSpeaking();
          if (mounted) {
            ScaffoldMessenger.of(context).showTimedNotice(
              SnackBar(content: Text(strings.startReadAloudError(errorText(error)))),
            );
          }
        }
      } else {
        if (mounted) setState(() => isSpeechPaused = true);
        try {
          if (currentSpeechChunk != null) await tts.pause();
        } catch (error) {
          if (mounted && session == _speechSession) {
            setState(() => isSpeechPaused = false);
            _releaseVoice();
            ScaffoldMessenger.of(context).showTimedNotice(
              SnackBar(content: Text(strings.startReadAloudError(errorText(error)))),
            );
          }
        }
      }
      return;
    }

    if (_choosingWord) {
      _cancelPick();
      return;
    }
    final start = await _chooseSpeechStart();
    if (!mounted || start == null || isSpeaking) return;
    if (start == 'word') {
      if (widget.book.ext == 'cbz') {
        final source = recognizedComicText;
        if (source.isEmpty) {
          ScaffoldMessenger.of(context).showTimedNotice(
            SnackBar(content: Text(strings.ocrForReadAloudHint)),
          );
          return;
        }
        final offset = await showDialog<int>(
          context: context,
          builder: (dialog) => AlertDialog(
            title: Text(_pickPrompt),
            content: SingleChildScrollView(
              child: _wordTarget(SelectableText(source), source,
                  (i) => Navigator.pop(dialog, i)),
            ),
            actions: [TextButton(onPressed: () => Navigator.pop(dialog), child: Text(strings.cancel))],
          ),
        );
        if (mounted && offset != null) await _startSpeech(start, wordOffset: offset);
        return;
      }
      _deactivateMarkupTool();
      setState(() {
        _pendingTextMarkup = null;
        _choosingWord = true;
      });
      return;
    }
    if (start == 'page') {
      final page = await _showPageJumpDialog(
        strings,
        _readingPageIndex + 1,
        _readingPageCount,
      );
      if (!mounted || page == null) return;
      // A spread reports its left page even when the right page was requested.
      if (widget.book.ext == 'pdf') {
        await _startSpeech(start, wordPage: page + 1);
        return;
      }
      if (_usesPaginatedText) {
        final range = _textPageRanges.elementAtOrNull(page);
        if (range != null) await _startSpeech('word', wordOffset: range.start);
        return;
      }
    }
    if (!mounted) return;
    await _startSpeech(start);
  }

  Future<void> _startSpeech(String start, {int wordOffset = 0, int? wordPage}) async {
    if (!mounted || isSpeaking) return;
    final strings = _appStrings(context);
    final session = ++_speechSession;
    final language = Localizations.localeOf(context).languageCode == 'pt'
        ? 'pt-BR'
        : 'en-US';
    setState(() {
      isSpeaking = true;
      isSpeechPaused = false;
    });
    var spoken = false;
    try {
      await tts.setSpeechRate(speechRate);
      await for (final content in _speechContent(start, session, wordOffset, wordPage)) {
        for (final chunk in speechChunks(content)) {
          if (!mounted || session != _speechSession) return;
          if (isSpeechPaused) {
            _waitingForVoice = Completer<void>();
            await _waitingForVoice!.future;
            if (!mounted || session != _speechSession) return;
          }
          currentSpeechChunk = chunk;
          spoken = true;
          await tts.speak(chunk, waitForCompletion: true, language: language);
          if (session == _speechSession) currentSpeechChunk = null;
        }
        if (!mounted || session != _speechSession) return;
      }
      if (!spoken && mounted && session == _speechSession) {
        final message = widget.book.ext == 'cbz'
            ? strings.ocrForReadAloudHint
            : strings.noReadableTextFound;
        ScaffoldMessenger.of(context)
            .showTimedNotice(SnackBar(content: Text(message)));
      }
    } catch (error) {
      if (mounted && session == _speechSession) {
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(content: Text(strings.startReadAloudError(errorText(error)))),
        );
      }
    } finally {
      if (session == _speechSession) currentSpeechChunk = null;
      if (mounted && session == _speechSession) {
        setState(() {
          isSpeaking = false;
          isSpeechPaused = false;
        });
      }
    }
  }

  Future<void> _saveReaderPreference(String key, Object value) async {
    try {
      if (widget.savePreference case final save?) {
        await save(key, value);
      } else {
        await (await PreferencesStore.getInstance()).writeBatch({key: value});
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(content: Text(_appStrings(context).appearanceSaveError(errorText(error)))),
        );
      }
    }
  }

  Future<void> _voiceSettings() async {
    var voices = installedVoices();
    var choice = deviceValue('readerVoice');
    String id(CardVoice voice) => jsonEncode([voice.name, voice.locale]);
    final original = speechRate;
    double value = speechRate;
    final saved = await showDialog<bool>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, setDialog) => AlertDialog(
          title: Text(AppLocalizations.of(context)!.readAloudSpeedTitle),
          scrollable: true,
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (kIsWeb) ...[
                  _AppSelect<String>(
                    key: ValueKey((choice, voices.length)),
                    initialValue: voices.any((v) => id(v) == choice)
                        ? choice
                        : '',
                    decoration: InputDecoration(
                      labelText: _appStrings(d).uiLocalVoice,
                    ),
                    items: [
                      DropdownMenuItem(
                        value: '',
                        child: Text(_appStrings(d).uiAutomaticLocalVoice),
                      ),
                      for (final voice in voices)
                        DropdownMenuItem(
                          value: id(voice),
                          child: Text(
                            '${voice.name} · ${voice.locale}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) => setDialog(() => choice = v ?? ''),
                  ),
                  TextButton.icon(
                    onPressed: () =>
                        setDialog(() => voices = installedVoices()),
                    icon: const Icon(Icons.refresh),
                    label: Text(_appStrings(d).uiRefreshVoices),
                  ),
                  Text(_appStrings(d).readerVoiceHint),
                ],
                Slider(
                  value: value,
                  min: .25,
                  max: 1.5,
                  divisions: 25,
                  label: '${(value * 100).round()}%',
                  onChanged: (v) => setDialog(() => value = v),
                  onChangeEnd: (v) {
                    speechRate = v;
                    unawaited(tts.setSpeechRate(v));
                  },
                ),
                Text(
                  AppLocalizations.of(context)!
                      .normalSpeechSpeed((value * 100).round()),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(d),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(d, true);
              },
              child: Text(AppLocalizations.of(context)!.saveButton),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (saved == true) {
      if (kIsWeb) saveDeviceValue('readerVoice', choice);
      await _saveReaderPreference(_rateKey, value.toString());
      if (!mounted) return;
    }
    final next = saved == true ? value : original;
    if (speechRate != next) {
      speechRate = next;
      await tts.setSpeechRate(next);
    }
  }

  Future<void> _sleepSettings() async {
    final mins = await showModalBottomSheet<int?>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text(AppLocalizations.of(context)!.stopVoiceAfter)),
            for (final m in [15, 30, 60])
              ListTile(
                title: Text(AppLocalizations.of(context)!.minutesValue(m)),
                onTap: () => Navigator.pop(c, m),
              ),
            ListTile(
              title: Text(AppLocalizations.of(context)!.disableTimer),
              onTap: () => Navigator.pop(c, 0),
            ),
          ],
        ),
      ),
    );
    if (!mounted || mins == null) return;
    sleepTimer?.cancel();
    sleepTimer = null;
    if (mins == 0) {
      if (mounted)
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(content: Text(AppLocalizations.of(context)!.timerDisabled)),
        );
      return;
    }
    sleepTimer = Timer(Duration(minutes: mins), () {
      sleepTimer = null;
      if (mounted && isSpeaking) unawaited(_stopSpeaking());
    });
    if (mounted)
      ScaffoldMessenger.of(context).showTimedNotice(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.voiceStopsInMinutes(mins),
          ),
        ),
      );
  }

  void _goToTextMatch(int index) {
    if (textSearchMatches.isEmpty || text.isEmpty) return;
    final next =
        ((index % textSearchMatches.length) + textSearchMatches.length) %
        textSearchMatches.length;
    setState(() => textSearchIndex = next);
    unawaited(_goToOffset(textSearchMatches[next]));
  }

  void _clearBookSearch() {
    if (widget.book.ext == 'pdf') pdfTextSearcher.resetTextSearch();
    setState(() {
      activeSearchQuery = '';
      textSearchMatches = [];
      textSearchIndex = -1;
    });
  }

  Widget _searchStatusBar(bool isPdf) {
    if (!isPdf) return _searchControls(false);
    return ListenableBuilder(
      listenable: pdfTextSearcher,
      builder: (_, _) => _searchControls(true),
    );
  }

  Widget _searchControls(bool isPdf) {
    final count = isPdf
        ? (pdfTextSearcher.totalMatchCount ?? pdfTextSearcher.matches.length)
        : textSearchMatches.length;
    final current = isPdf
        ? (pdfTextSearcher.currentIndex ?? -1) + 1
        : textSearchIndex + 1;
    final message = isPdf && pdfTextSearcher.isSearching
        ? _appStrings(context).uiSearchingPDFFound(count)
        : count == 0
        ? AppLocalizations.of(context)!.noSearchMatches
        : AppLocalizations.of(context)!.occurrenceCounter(current, count);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
      child: Row(
        children: [
          Icon(Icons.search, size: 18, color: _preferences.readerBackground.foreground),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: _preferences.readerBackground.foreground,
              ),
            ),
          ),
          IconButton(
            tooltip: AppLocalizations.of(context)!.previousOccurrence,
            visualDensity: VisualDensity.compact,
            onPressed: count == 0
                ? null
                : () async {
                    if (isPdf) {
                      await pdfTextSearcher.goToPrevMatch();
                    } else {
                      _goToTextMatch(textSearchIndex - 1);
                    }
                  },
            icon: const Icon(Icons.keyboard_arrow_up),
          ),
          IconButton(
            tooltip: AppLocalizations.of(context)!.nextOccurrence,
            visualDensity: VisualDensity.compact,
            onPressed: count == 0
                ? null
                : () async {
                    if (isPdf) {
                      await pdfTextSearcher.goToNextMatch();
                    } else {
                      _goToTextMatch(textSearchIndex + 1);
                    }
                  },
            icon: const Icon(Icons.keyboard_arrow_down),
          ),
          IconButton(
            tooltip: AppLocalizations.of(context)!.closeSearchTooltip,
            visualDensity: VisualDensity.compact,
            onPressed: _clearBookSearch,
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }

  Future<void> _searchBook() async {
    final comic = widget.book.ext == 'cbz';
    if (comic && _comicIndex.isEmpty) {
      ScaffoldMessenger.of(context).showTimedNotice(SnackBar(
        content: Text(_appStrings(context).ocrBeforeSearch),
      ));
      return;
    }
    final strings = _appStrings(context);
    var input = activeSearchQuery;
    final query = await showDialog<String>(
      barrierDismissible: false,
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(comic ? _appStrings(context).ocrSearchTitle : strings.searchInBook),
        content: TextFormField(
          initialValue: activeSearchQuery,
          onChanged: (value) => input = value,
          autofocus: true,
          decoration: InputDecoration(hintText: strings.wordOrPhrase),
          onFieldSubmitted: (value) => Navigator.pop(dialogContext, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, input),
            child: Text(strings.search),
          ),
        ],
      ),
    );
    final value = query?.trim() ?? '';
    if (value.isEmpty || !mounted) return;

    if (comic) {
      final needle = value.toLowerCase();
      final hits = _comicSearch.keys.where((p) =>
          _comicSearch[p]!.contains(needle)).toList()..sort();
      if (hits.isEmpty) {
        ScaffoldMessenger.of(context).showTimedNotice(SnackBar(
          content: Text(_appStrings(context).uiNoResultsOnRecognizedPages),
        ));
        return;
      }
      final target = await showDialog<int>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: Text(value),
          children: [
            for (final p in hits)
              SimpleDialogOption(onPressed: () => Navigator.pop(ctx, p), child: Text(_appStrings(ctx).uiPageNumber(p + 1))),
          ],
        ),
      );
      if (mounted && target != null) await _navigateToPage(target);
      return;
    }

    if (widget.book.ext == 'pdf') {
      if (!pdfController.isReady) {
        ScaffoldMessenger.of(context)
            .showTimedNotice(SnackBar(content: Text(strings.pdfLoading)));
        return;
      }
      setState(() {
        activeSearchQuery = value;
        textSearchMatches = [];
        textSearchIndex = -1;
      });
      pdfTextSearcher.resetTextSearch();
      pdfTextSearcher.startTextSearch(
        value,
        caseInsensitive: true,
        goToFirstMatch: true,
      );
      return;
    }

    if (text.isEmpty) {
      ScaffoldMessenger.of(context)
          .showTimedNotice(SnackBar(content: Text(strings.bookHasNoText)));
      return;
    }
    final matches = findTextOccurrences(text, value);
    setState(() {
      activeSearchQuery = value;
      textSearchMatches = matches;
      textSearchIndex = matches.isEmpty ? -1 : 0;
    });
    if (matches.isEmpty) {
      ScaffoldMessenger.of(context)
          .showTimedNotice(SnackBar(content: Text(strings.noSearchMatches)));
    } else {
      _goToTextMatch(0);
    }
  }
}

int restoredTextPage(List<TextRange> ranges, int? offset, double progress, int? page) {
  if (ranges.isEmpty) return 0;
  if (offset != null) {
    final index = ranges.lastIndexWhere((range) => range.start <= offset);
    return math.max(0, index);
  }
  final index = progress > 0 ? (progress * ranges.length).ceil() - 1 : (page ?? 1) - 1;
  return index.clamp(0, ranges.length - 1);
}
