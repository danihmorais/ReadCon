// ignore_for_file: curly_braces_in_flow_control_structures

part of 'main.dart';

class ReaderPage extends StatefulWidget {
  const ReaderPage({
    super.key,
    required this.book,
    required this.onSave,
    this.preferences = const AppPreferences(),
    this.onPreferencesChanged = _ignoreAppearancePreferenceChange,
    this.flashcardDecks = const [],
    this.onAddFlashcard,
    required this.onMinute,
  });
  final Book book;
  final Future<void> Function() onSave;
  final AppPreferences preferences;
  final Future<void> Function(AppPreferences) onPreferencesChanged;
  final List<FlashcardDeck> flashcardDecks;
  final Future<void> Function(String deckId, BookFlashcard card)?
  onAddFlashcard;
  final VoidCallback onMinute;
  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> with WidgetsBindingObserver {
  bool stylusMode = false;
  bool insertTextMode = false;
  bool isSpeaking = false;
  bool isSpeechPaused = false;
  String? currentSpeechChunk;
  late double _readerFontSize;
  ReaderTool? activeTool;
  final GlobalKey _snapshotBoundaryKey = GlobalKey();
  final GlobalKey _selectedPdfImageKey = GlobalKey();
  int pdfRevision = 0;
  Future<void>? _pdfRebuildInFlight;
  bool _pdfRebuildRequested = false;
  Timer? _pdfProgressSaveTimer;
  bool _restoringPdfPage = false;
  final tts = ReadConTts();
  late String text;
  late List<ArchiveFile> comicPages;
  bool _documentLoading = true;
  Object? _documentLoadError;
  int _pdfFileSize = 0;
  Uint8List? _loadedPdfBytes;
  final scroll = ScrollController();
  late final PageController comicController;
  late PdfViewerController pdfController;
  late PdfTextSearcher pdfTextSearcher;
  String activeSearchQuery = '';
  List<int> textSearchMatches = [];
  int textSearchIndex = -1;
  String recognizedComicText = '';
  bool selectedTextIsOcr = false;
  bool stopReadingRequested = false;
  Timer? readingTimer;
  int? selectionStart, selectionEnd;
  int _textSelectionRevision = 0;
  int comicPageIndex = 0;
  bool _isRestoringTextPage = false;
  bool _textPageRestorationScheduled = false;
  bool _pageMetricsInitialized = false;
  List<TextRange> _textPageRanges = const [];
  int _pdfSelectionRequestId = 0;
  Timer? _textMarkupSaveTimer;
  Timer? _pdfTextMarkupSaveTimer;
  Timer? _externalSearchTimer;
  dynamic _pendingExternalSearchWindow;
  ReaderTool? _pendingExternalSearchTool;
  String? _pendingExternalSearchQuery;
  bool _pendingExternalSearchWindowAttempted = false;
  String? _lastSavedPdfTextMarkupKey;
  double? _pageNavigationPreview;
  String selectedText = '';
  List<PdfHighlightBox> selectedPdfBoxes = [];
  double speechRate = .48;
  Timer? sleepTimer;
  int? inkPointerId;
  int inkPage = 0;
  List<Offset>? activeInkPoints;
  int? fingerPointerId;
  Offset? fingerDownPosition;
  List<Offset>? activeMarkupPoints;
  int? activeMarkupPage;
  int? _activeMarkupPointerId;
  ReaderTool? _activeMarkupPointerTool;
  int? selectedMarkupIndex;
  int? selectedImageIndex;
  int? selectedTextAnnotationIndex;
  BookImage? _imageTransformStart;
  bool _imageTransformChanged = false;
  double _imageTransformLastScale = 1;
  double _imageTransformLastRotation = 0;
  BookTextAnnotation? _textTransformStart;
  bool _textTransformChanged = false;
  double _textTransformLastScale = 1;
  double _textTransformLastRotation = 0;
  BookMarkup? _calloutTransformStart;
  bool _calloutTransformChanged = false;
  double _calloutTransformLastScale = 1;
  double _calloutTransformLastRotation = 0;
  AudioRecorder? _audioRecorder;
  AudioPlayer? _audioPlayer;
  Timer? _audioRecordingLimit;
  String? _audioRecordingPath;
  DateTime? _audioRecordingStartedAt;
  int? _audioRecordingPage;
  bool _isRecordingAudio = false;
  bool _audioSheetOpen = false;
  StateSetter? _audioSheetStateSetter;

  @override
  void initState() {
    super.initState();
    _readerFontSize = widget.preferences.readerFontSize;
    _restoringPdfPage =
        widget.book.ext == 'pdf' &&
        (widget.book.currentPage != null || widget.book.progress > 0);
    WidgetsBinding.instance.addObserver(this);
    text = '';
    comicPages = [];
    comicController = PageController();
    PreferencesStore.getInstance().then((prefs) {
      if (mounted) {
        setState(
          () =>
              stylusMode = prefs.getBool('readcon_stylus_highlighter') ?? false,
        );
      }
    });
    pdfController = PdfViewerController();
    pdfTextSearcher = PdfTextSearcher(pdfController)
      ..addListener(_onPdfSearchChanged);
    readingTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => widget.onMinute(),
    );
    unawaited(_loadDocument());
  }

  Future<void> _loadDocument() async {
    try {
      final isPdf = widget.book.ext == 'pdf';
      final pdfStorageId =
          widget.book.pdfOutputStorageId ?? widget.book.storageId;
      final loadedBytes = isPdf
          ? Uint8List(0)
          : await DocumentStorage.readAll(widget.book.storageId);
      final loadedPdfBytes = isPdf && kIsWeb
          ? await DocumentStorage.readAll(pdfStorageId)
          : null;
      final loadedPdfFileSize = isPdf
          ? await DocumentStorage.length(pdfStorageId)
          : 0;
      var loadedText = isPdf
          ? ''
          : utf8.decode(loadedBytes, allowMalformed: true);
      var loadedComicPages = <ArchiveFile>[];

      if (widget.book.ext == 'epub' || widget.book.ext == 'cbz') {
        final archive = ZipDecoder().decodeBytes(loadedBytes);
        if (widget.book.ext == 'cbz') {
          loadedComicPages =
              archive.files
                  .where(
                    (file) =>
                        file.isFile &&
                        RegExp(
                          r'\.(png|jpe?g|webp|gif)$',
                          caseSensitive: false,
                        ).hasMatch(file.name),
                  )
                  .toList()
                ..sort((a, b) => a.name.compareTo(b.name));
        } else {
          loadedText = archive.files
              .where(
                (file) =>
                    file.isFile &&
                    (file.name.endsWith('.xhtml') ||
                        file.name.endsWith('.html')),
              )
              .map(
                (file) => utf8.decode(
                  file.content as List<int>,
                  allowMalformed: true,
                ),
              )
              .join('\n');
        }
      }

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

      loadedText = loadedText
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

      if (!mounted) return;
      setState(() {
        text = loadedText;
        comicPages = loadedComicPages;
        comicPageIndex = loadedComicPageIndex;
        _pdfFileSize = loadedPdfFileSize;
        _loadedPdfBytes = loadedPdfBytes;
        _documentLoading = false;
      });

      if (loadedComicPageIndex > 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && comicController.hasClients) {
            comicController.jumpToPage(loadedComicPageIndex);
          }
        });
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted ||
            widget.book.ext == 'pdf' ||
            widget.book.ext == 'cbz' ||
            _usesHorizontalTextFlow) {
          return;
        }
        final position = _readerScrollPosition;
        if (position != null) {
          final target = widget.book.currentPage == null
              ? position.maxScrollExtent * widget.book.progress
              : (widget.book.currentPage! - 1) *
                  position.viewportDimension;
          scroll.jumpTo(
            target.clamp(0.0, position.maxScrollExtent).toDouble(),
          );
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
    if (oldWidget.preferences.readerFontSize !=
        widget.preferences.readerFontSize) {
      _readerFontSize = widget.preferences.readerFontSize;
    }
    if (oldWidget.preferences.readerPageFlow ==
        widget.preferences.readerPageFlow) {
      return;
    }
    _textPageRestorationScheduled = false;
    _pageMetricsInitialized = false;
    _isRestoringTextPage = _usesHorizontalTextFlow;
    if (!_usesHorizontalTextFlow &&
        widget.book.ext != 'pdf' &&
        widget.book.ext != 'cbz') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final position = _readerScrollPosition;
        if (!mounted || position == null) return;
        final target =
            ((widget.book.currentPage ?? 1) - 1) * position.viewportDimension;
        scroll.jumpTo(target.clamp(0.0, position.maxScrollExtent).toDouble());
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    readingTimer?.cancel();
    sleepTimer?.cancel();
    _textMarkupSaveTimer?.cancel();
    _pdfTextMarkupSaveTimer?.cancel();
    _cancelPendingExternalSearch();
    final savePdfProgress = _pdfProgressSaveTimer?.isActive ?? false;
    _pdfProgressSaveTimer?.cancel();
    if (savePdfProgress) _persistPdfReadingPosition();
    _audioRecordingLimit?.cancel();
    final recorder = _audioRecorder;
    if (recorder != null) {
      unawaited(_discardAudioRecording().whenComplete(recorder.dispose));
    }
    final player = _audioPlayer;
    if (player != null) unawaited(player.dispose());
    pdfTextSearcher.removeListener(_onPdfSearchChanged);
    pdfTextSearcher.dispose();
    tts.stop();
    scroll.dispose();
    comicController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _saveCurrentReadingPosition();
      if (_isRecordingAudio) unawaited(_stopAudioRecording());
    }
  }

  void _saveCurrentReadingPosition() {
    if (widget.book.ext == 'pdf') {
      _pdfProgressSaveTimer?.cancel();
      _pdfProgressSaveTimer = null;
      try {
        final page = pdfController.pageNumber ?? widget.book.currentPage;
        if (page != null) {
          widget.book.currentPage = page;
          if (pdfController.pageCount > 0) {
            widget.book.progress = page / pdfController.pageCount;
          }
        }
      } catch (_) {}
    } else if (widget.book.ext == 'cbz') {
      widget.book.currentPage = comicPageIndex + 1;
      if (comicPages.isNotEmpty) {
        widget.book.progress = (comicPageIndex + 1) / comicPages.length;
      }
    } else {
      final position = _readerScrollPosition;
      if (position != null && position.viewportDimension > 0) {
        widget.book.currentPage =
            (position.pixels / position.viewportDimension).floor() + 1;
        if (position.maxScrollExtent > 0) {
          widget.book.progress = (position.pixels / position.maxScrollExtent)
              .clamp(0.0, 1.0);
        }
      }
    }
    unawaited(
      widget.onSave().then<void>(
        (_) {},
        onError: (Object error) =>
            debugPrint('Could not save reading position: $error'),
      ),
    );
  }

  void _handlePdfPageChanged(int? pageNumber) {
    if (pageNumber == null || _restoringPdfPage) return;
    widget.book.currentPage = pageNumber;
    if (pdfController.pageCount > 0) {
      widget.book.progress = (pageNumber / pdfController.pageCount).clamp(
        0.0,
        1.0,
      );
    }
    _pdfProgressSaveTimer?.cancel();
    _pdfProgressSaveTimer = Timer(const Duration(milliseconds: 700), () {
      _pdfProgressSaveTimer = null;
      _persistPdfReadingPosition();
    });
    if (mounted) setState(() {});
  }

  void _persistPdfReadingPosition() {
    unawaited(
      widget.onSave().then<void>(
        (_) {},
        onError: (Object error) =>
            debugPrint('Could not save PDF reading position: $error'),
      ),
    );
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
      widget.book.currentPage = targetPage;
      widget.book.progress = targetPage / pageCount;
      await widget.onSave();
    } finally {
      _restoringPdfPage = false;
    }
  }

  void _setReaderState(VoidCallback update) => setState(update);

  String? get _readerFontFamily =>
      widget.preferences.readerFontFamily == 'system'
      ? null
      : widget.preferences.readerFontFamily;

  Future<void> _updateReaderPreferences(AppPreferences value) async {
    final previousFontSize = _readerFontSize;
    if (value.readerFontSize != _readerFontSize && mounted) {
      setState(() => _readerFontSize = value.readerFontSize);
    }
    try {
      await widget.onPreferencesChanged(value);
    } catch (error) {
      if (mounted) {
        if (value.readerFontSize != previousFontSize) {
          setState(() => _readerFontSize = previousFontSize);
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _appStrings(context).appearanceSaveError(error.toString()),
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
      preferences: widget.preferences.copyWith(readerFontSize: _readerFontSize),
      onChanged: _updateReaderPreferences,
    ),
  );

  Future<void> _adjustReadingSize(int delta) async {
    if (widget.book.ext == 'pdf') {
      try {
        if (!pdfController.isReady) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  AppLocalizations.of(context)!.pdfNotReady,
                ),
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
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context)!.pdfZoomError(error)),
            ),
          );
        }
      }
      return;
    }
    await _updateReaderPreferences(
      widget.preferences.copyWith(
        readerFontSize: (_readerFontSize + delta).clamp(14, 34).toDouble(),
      ),
    );
  }

  void _onPdfSearchChanged() {
    if (mounted) setState(() {});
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

  bool get _usesHorizontalPageFlow =>
      widget.preferences.readerPageFlow == ReaderPageFlow.horizontal ||
      (widget.preferences.readerPageFlow == ReaderPageFlow.automatic &&
          widget.book.ext == 'cbz');

  bool get _usesHorizontalTextFlow =>
      widget.book.ext != 'pdf' &&
      widget.book.ext != 'cbz' &&
      widget.preferences.readerPageFlow == ReaderPageFlow.horizontal;

  int get _readingPageCount {
    if (widget.book.ext == 'pdf') {
      try {
        return pdfController.pageCount;
      } catch (_) {
        return 0;
      }
    }
    if (widget.book.ext == 'cbz') return comicPages.length;
    if (_usesHorizontalTextFlow) return _textPageRanges.length;
    final position = _readerScrollPosition;
    if (position == null || position.viewportDimension <= 0) return 1;
    return (position.maxScrollExtent / position.viewportDimension).floor() + 1;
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
    if (widget.book.ext == 'cbz' || _usesHorizontalTextFlow) {
      return comicPageIndex
          .clamp(0, math.max(0, _readingPageCount - 1))
          .toInt();
    }
    final position = _readerScrollPosition;
    if (position == null || position.viewportDimension <= 0) return 0;
    return (position.pixels / position.viewportDimension)
        .floor()
        .clamp(0, math.max(0, _readingPageCount - 1))
        .toInt();
  }

  Future<void> _navigateToPage(int index) async {
    final lastPage = _readingPageCount - 1;
    if (lastPage < 0) return;
    final page = index.clamp(0, lastPage).toInt();
    setState(() => _pageNavigationPreview = null);
    if (widget.book.ext == 'pdf') {
      await pdfController.goToPage(pageNumber: page + 1);
      return;
    }
    if (widget.book.ext == 'cbz' || _usesHorizontalTextFlow) {
      if (comicController.hasClients) {
        await comicController.animateToPage(
          page,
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

  void _handleReaderPointerDown(PointerDownEvent event) {
    if (selectedImageIndex == null) return;
    final renderObject = _selectedPdfImageKey.currentContext
        ?.findRenderObject();
    if (renderObject is RenderBox &&
        renderObject.hasSize &&
        renderObject.size.contains(
          renderObject.globalToLocal(event.position),
        )) {
      return;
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
    if (widget.book.ext == 'cbz' || text.isEmpty) return;
    if (_usesHorizontalTextFlow) {
      final page = _textPageRanges.indexWhere(
        (range) =>
            highlight.start >= range.start && highlight.start < range.end,
      );
      await _navigateToPage(page < 0 ? 0 : page);
      return;
    }
    final position = _readerScrollPosition;
    if (position == null || !position.hasContentDimensions) return;
    await position.animateTo(
      (position.maxScrollExtent * (highlight.start / text.length))
          .clamp(0.0, position.maxScrollExtent)
          .toDouble(),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  Future<void> _showPageJumpDialog(
    AppLocalizations strings,
    int currentPage,
    int pageCount,
  ) async {
    var pageInput = '$currentPage';
    String? errorText;
    final requestedPage = await showDialog<int>(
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
    }
  }

  Widget _pageNavigationBar(AppLocalizations strings) => AnimatedBuilder(
    animation: scroll,
    builder: (context, _) {
      final pageCount = _readingPageCount;
      if (pageCount <= 1) return const SizedBox.shrink();
      final pageIndex = _readingPageIndex;
      final sliderValue = (_pageNavigationPreview ?? pageIndex.toDouble())
          .clamp(0.0, (pageCount - 1).toDouble())
          .toDouble();
      final displayedPage = sliderValue.round() + 1;
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
        child: Row(
          children: [
            IconButton(
              tooltip: strings.previousPage,
              onPressed: pageIndex > 0
                  ? () => unawaited(_navigateToPage(pageIndex - 1))
                  : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Slider(
                min: 0,
                max: (pageCount - 1).toDouble(),
                divisions: pageCount - 1,
                value: sliderValue,
                onChanged: (value) =>
                    setState(() => _pageNavigationPreview = value),
                onChangeEnd: (value) =>
                    unawaited(_navigateToPage(value.round())),
              ),
            ),
            SizedBox(
              child: Tooltip(
                message: strings.jumpToPage,
                child: TextButton(
                  onPressed: () =>
                      _showPageJumpDialog(strings, displayedPage, pageCount),
                  child: Text(
                    strings.readerPageIndicator(displayedPage, pageCount),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: strings.nextPage,
              onPressed: pageIndex < pageCount - 1
                  ? () => unawaited(_navigateToPage(pageIndex + 1))
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      );
    },
  );

  List<TextRange> _paginateText(Size area) {
    final contentWidth = (area.width - 52).clamp(1.0, double.infinity);
    final contentHeight = (area.height - 56).clamp(1.0, double.infinity);
    final averageCharacterWidth = _readerFontSize * .52;
    final lineHeight = _readerFontSize * widget.preferences.readerLineSpacing;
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

  void _scheduleTextPageRestoration(int pageCount) {
    if (_textPageRestorationScheduled) return;
    _textPageRestorationScheduled = true;
    _isRestoringTextPage = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !comicController.hasClients) {
        _isRestoringTextPage = false;
        return;
      }
      final target = ((widget.book.currentPage ?? 1) - 1)
          .clamp(0, pageCount - 1)
          .toInt();
      comicController.jumpToPage(target);
      comicPageIndex = target;
      widget.book.currentPage = target + 1;
      widget.book.progress = (target + 1) / pageCount;
      _isRestoringTextPage = false;
      unawaited(widget.onSave());
      if (mounted) setState(() {});
    });
  }

  void _handleTextPageChanged(int page, int pageCount) {
    if (_isRestoringTextPage || pageCount == 0) return;
    comicPageIndex = page;
    widget.book.currentPage = page + 1;
    widget.book.progress = (page + 1) / pageCount;
    unawaited(widget.onSave());
    if (mounted) setState(() {});
  }

  void _clearTextSelection() {
    _textSelectionRevision++;
    selectedText = '';
    selectionStart = null;
    selectionEnd = null;
    selectedPdfBoxes = [];
    selectedTextIsOcr = false;
  }

  Future<void> _toggleStylusMode() async {
    setState(() {
      if (!stylusMode && !isNativeTextSelectionTool(activeTool)) {
        activeTool = null;
      }
      _activeMarkupPointerId = null;
      _activeMarkupPointerTool = null;
      activeMarkupPoints = null;
      activeMarkupPage = null;
      stylusMode = !stylusMode;
      if (stylusMode) {
        insertTextMode = false;
        _clearTextSelection();
        activeInkPoints = null;
        inkPointerId = null;
      }
    });
    final prefs = await PreferencesStore.getInstance();
    await prefs.setBool('readcon_stylus_highlighter', stylusMode);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            stylusMode
                ? AppLocalizations.of(context)!.stylusModeEnabled
                : AppLocalizations.of(context)!.stylusModeDisabled,
          ),
        ),
      );
    }
  }

  Future<void> _undoInkStroke() async {
    final page = _currentInkPage(MediaQuery.sizeOf(context));
    final index = widget.book.inkStrokes.lastIndexWhere(
      (stroke) => stroke.page == page,
    );
    if (index < 0) return;
    final removed = widget.book.inkStrokes.removeAt(index);
    try {
      if (widget.book.ext == 'pdf') {
        await _rebuildPdf();
      } else {
        await widget.onSave();
      }
      if (mounted) setState(() {});
    } catch (error) {
      widget.book.inkStrokes.insert(index, removed);
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.undoStrokeError(error)),
          ),
        );
      }
    }
  }

  ScrollPosition? get _readerScrollPosition =>
      scroll.hasClients ? scroll.positions.first : null;

  int _currentInkPage(Size size) {
    if (widget.book.ext == 'cbz') return comicPageIndex;
    if (_usesHorizontalTextFlow && comicController.hasClients) {
      return (comicController.page ?? 0).round();
    }
    if (widget.book.ext == 'pdf') {
      try {
        return pdfController.pageNumber ?? 1;
      } catch (_) {
        return 1;
      }
    }
    final position = _readerScrollPosition;
    return position != null && size.height > 0
        ? (position.pixels / size.height).floor()
        : 0;
  }

  int _virtualPageAt(Offset position, Size area) {
    if (_usesHorizontalTextFlow && comicController.hasClients) {
      return (comicController.page ?? 0).round();
    }
    final documentY = (_readerScrollPosition?.pixels ?? 0.0) + position.dy;
    return area.height > 0 ? (documentY / area.height).floor() : 0;
  }

  double _virtualPageY(Offset position, Size area, int page) {
    if (_usesHorizontalTextFlow) {
      return position.dy;
    }
    final documentY = (_readerScrollPosition?.pixels ?? 0.0) + position.dy;
    return (documentY - page * area.height).clamp(0.0, area.height).toDouble();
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
    final tool = readerToolFromName(widget.preferences.stylusButtonTool);
    if (tool == null || !_usesMarkupGestures(tool)) return false;
    _activeMarkupPointerId = event.pointer;
    _activeMarkupPointerTool = tool;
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
    setState(() {});
    return true;
  }

  ReaderTool? get _effectiveActiveMarkupTool =>
      _activeMarkupPointerTool ?? activeTool;

  bool _isToolActive(ReaderTool tool) =>
      activeTool == tool ||
      _activeMarkupPointerTool == tool ||
      (tool == ReaderTool.text && insertTextMode) ||
      (tool == ReaderTool.ink && stylusMode && activeTool == null);

  bool get _capturesMarkupPointers =>
      (stylusMode && !isNativeTextSelectionTool(activeTool)) ||
      insertTextMode ||
      (activeTool != null && _usesMarkupGestures(activeTool!));

  void _pointerDown(PointerDownEvent event, Size area, {int? pageNumber}) {
    if (_activeMarkupPointerId != null) return;
    if (_beginStylusButtonMarkup(event, area, pageNumber: pageNumber)) return;
    if (activeTool != null &&
        _usesMarkupGestures(activeTool!) &&
        shouldRouteMarkupToolPointer(event.kind, stylusMode: stylusMode)) {
      _activeMarkupPointerId = event.pointer;
      _activeMarkupPointerTool = activeTool;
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
      setState(() {});
      return;
    }
    if (insertTextMode) return;
    if (stylusMode &&
        !isNativeTextSelectionTool(activeTool) &&
        _isStylus(event)) {
      inkPointerId = event.pointer;
      inkPage =
          pageNumber ??
          (widget.book.ext == 'cbz'
              ? comicPageIndex
              : _virtualPageAt(event.localPosition, area));
      final y = pageNumber == null && widget.book.ext != 'cbz'
          ? _virtualPageY(event.localPosition, area, inkPage)
          : event.localPosition.dy;
      activeInkPoints = [
        Offset(
          (event.localPosition.dx / area.width).clamp(0.0, 1.0).toDouble(),
          (y / area.height).clamp(0.0, 1.0).toDouble(),
        ),
      ];
      setState(() {});
      return;
    }
    if (event.kind == PointerDeviceKind.touch) {
      fingerPointerId = event.pointer;
      fingerDownPosition = event.localPosition;
    }
  }

  void _pointerMove(PointerMoveEvent event, Size area) {
    if (_activeMarkupPointerId == null &&
        _beginStylusButtonMarkup(event, area)) {
      return;
    }
    if (event.pointer == _activeMarkupPointerId &&
        _activeMarkupPointerTool != null &&
        activeMarkupPoints != null) {
      final tool = _activeMarkupPointerTool!;
      final point = _normalizedMarkupPoint(event.localPosition, area);
      if (tool == ReaderTool.ink ||
          tool == ReaderTool.highlighter ||
          tool == ReaderTool.eraser ||
          tool == ReaderTool.eraserSelect ||
          tool == ReaderTool.signature ||
          tool == ReaderTool.polyLine ||
          tool == ReaderTool.lassoSelect) {
        activeMarkupPoints!.add(point);
      } else {
        if (activeMarkupPoints!.length == 1) {
          activeMarkupPoints!.add(point);
        } else {
          activeMarkupPoints![1] = point;
        }
      }
      setState(() {});
      return;
    }
    if (stylusMode &&
        !isNativeTextSelectionTool(activeTool) &&
        _isStylus(event) &&
        event.pointer == inkPointerId &&
        activeInkPoints != null) {
      final y = widget.book.ext == 'pdf' || widget.book.ext == 'cbz'
          ? event.localPosition.dy
          : _virtualPageY(event.localPosition, area, inkPage);
      activeInkPoints!.add(
        Offset(
          (event.localPosition.dx / area.width).clamp(0.0, 1.0).toDouble(),
          (y / area.height).clamp(0.0, 1.0).toDouble(),
        ),
      );
      setState(() {});
      return;
    }
  }

  void _pointerUp(PointerUpEvent event, Size area, {int? pageNumber}) {
    if (event.pointer == _activeMarkupPointerId &&
        _activeMarkupPointerTool != null &&
        activeMarkupPoints != null) {
      final points = List<Offset>.of(activeMarkupPoints!);
      final tool = _activeMarkupPointerTool!;
      final page = activeMarkupPage;
      final finalPoint = _normalizedMarkupPoint(
        event.localPosition,
        area,
        pageNumber ?? page,
      );
      if ({
        ReaderTool.ink,
        ReaderTool.highlighter,
        ReaderTool.eraser,
        ReaderTool.eraserSelect,
        ReaderTool.signature,
        ReaderTool.polyLine,
        ReaderTool.lassoSelect,
      }.contains(tool)) {
        if (points.last != finalPoint) points.add(finalPoint);
      } else if (points.length == 1) {
        points.add(finalPoint);
      } else {
        points[1] = finalPoint;
      }
      _activeMarkupPointerId = null;
      _activeMarkupPointerTool = null;
      activeMarkupPoints = null;
      activeMarkupPage = null;
      unawaited(_finishMarkupGesture(tool, points, pageNumber ?? page, area));
      setState(() {});
      return;
    }
    if (insertTextMode &&
        (event.kind == PointerDeviceKind.touch || _isStylus(event))) {
      unawaited(
        _insertTextAt(event.localPosition, area, pageNumber: pageNumber),
      );
      return;
    }

    if (stylusMode &&
        !isNativeTextSelectionTool(activeTool) &&
        _isStylus(event) &&
        event.pointer == inkPointerId &&
        activeInkPoints != null) {
      final modeler = InkStrokeModeler();
      for (final point in activeInkPoints!) {
        modeler.addPoint(point);
      }
      final stroke = InkStroke(
        page: inkPage,
        points: modeler.optimizedPath,
        color: widget.preferences.readerMarkupColor,
        width: widget.preferences.readerMarkupWidth,
      );
      widget.book.inkStrokes.add(stroke);
      activeInkPoints = null;
      inkPointerId = null;
      setState(() {});
      () async {
        try {
          if (widget.book.ext == 'pdf') {
            await _rebuildPdf();
          } else {
            await widget.onSave();
          }
        } catch (error, stackTrace) {
          debugPrint('Saving handwriting failed: $error\n$stackTrace');
          widget.book.inkStrokes.remove(stroke);
          if (mounted) {
            setState(() {});
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  AppLocalizations.of(context)!.saveHandwritingError(error),
                ),
              ),
            );
          }
        }
      }();
      return;
    }

    if (event.kind == PointerDeviceKind.touch &&
        event.pointer == fingerPointerId &&
        fingerDownPosition != null) {
      final delta = event.localPosition - fingerDownPosition!;
      int? swipeStep;
      final horizontalFlow =
          widget.book.ext == 'cbz' ||
          _usesHorizontalTextFlow ||
          (widget.book.ext == 'pdf' && _usesHorizontalPageFlow);
      if (delta.distance > 12) {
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
      } else if (delta.distance <= 12) {
        _turnPageByFinger(event.localPosition, area);
      }
    }
    fingerPointerId = null;
    fingerDownPosition = null;
  }

  void _pointerCancel(PointerCancelEvent event) {
    if (event.pointer == _activeMarkupPointerId) {
      _activeMarkupPointerId = null;
      _activeMarkupPointerTool = null;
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
    _ => widget.preferences.readerMarkupColor,
  };

  double _markupWidthFor(ReaderTool tool) => tool == ReaderTool.highlighter
      ? 18
      : widget.preferences.readerMarkupWidth;

  Offset _normalizedMarkupPoint(Offset position, Size area, [int? pageNumber]) {
    var y = position.dy;
    if (widget.book.ext != 'pdf' && widget.book.ext != 'cbz') {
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
          quads: [
            for (final box in entry.value)
              PdfMarkupQuad([
                Offset(
                  box.left / box.pageWidth,
                  (box.pageHeight - box.top) / box.pageHeight,
                ),
                Offset(
                  box.right / box.pageWidth,
                  (box.pageHeight - box.top) / box.pageHeight,
                ),
                Offset(
                  box.right / box.pageWidth,
                  (box.pageHeight - box.bottom) / box.pageHeight,
                ),
                Offset(
                  box.left / box.pageWidth,
                  (box.pageHeight - box.bottom) / box.pageHeight,
                ),
              ]),
          ],
          color: color,
          fillColor: color,
          text: text,
        ),
    ];
  }

  List<BookMarkup> get _pdfDisplayMarkups {
    final markups = List<BookMarkup>.of(widget.book.markups);
    for (final highlight in widget.book.highlights) {
      markups.addAll(
        _pdfTextHighlightMarkups(
          highlight.pdfBoxes,
          color: highlight.color,
          text: highlight.quote,
        ),
      );
    }
    final selectedTool = isTextMarkupTool(activeTool) ? activeTool : null;
    if (selectedTool != null &&
        selectedPdfBoxes.isNotEmpty &&
        _pdfTextMarkupKey(selectedTool, selectedText, selectedPdfBoxes) !=
            _lastSavedPdfTextMarkupKey) {
      markups.addAll(
        _pdfTextHighlightMarkups(
          selectedPdfBoxes,
          color: widget.preferences.readerMarkupColor,
          text: selectedText,
          kind: selectedTool.name,
        ),
      );
    }
    return markups;
  }

  String _pdfTextMarkupKey(
    ReaderTool tool,
    String quote,
    List<PdfHighlightBox> boxes,
  ) => [
    tool.name,
    quote,
    for (final box in boxes)
      '${box.page}:${box.left},${box.top},${box.right},${box.bottom}',
  ].join('|');

  void _queueTextSelectionMarkup(
    ReaderTool tool,
    String quote,
    int start,
    int end,
  ) {
    _textMarkupSaveTimer?.cancel();
    _textMarkupSaveTimer = Timer(const Duration(milliseconds: 450), () {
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
      color: widget.preferences.readerMarkupColor,
      note: '',
      style: tool.name,
    );
    widget.book.highlights.add(markup);
    setState(_clearTextSelection);
    try {
      await widget.onSave();
    } catch (error) {
      widget.book.highlights.remove(markup);
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.saveHighlightError(error),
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
    _pdfTextMarkupSaveTimer?.cancel();
    _pdfTextMarkupSaveTimer = Timer(const Duration(milliseconds: 450), () {
      if (mounted) {
        unawaited(_addTextMarkup(tool, quote: quote, boxes: boxes));
      }
    });
  }

  Future<void> _activateTool(ReaderTool tool) async {
    if (activeTool != tool) {
      _textMarkupSaveTimer?.cancel();
      _pdfTextMarkupSaveTimer?.cancel();
      _pdfSelectionRequestId++;
      _cancelPendingExternalSearch();
    }
    if (selectedImageIndex != null) {
      setState(() => selectedImageIndex = null);
    }
    if (tool == ReaderTool.textSelect) {
      setState(() {
        activeTool = tool;
        _activeMarkupPointerId = null;
        _activeMarkupPointerTool = null;
        activeMarkupPoints = null;
        activeMarkupPage = null;
        selectedMarkupIndex = null;
        insertTextMode = false;
        activeInkPoints = null;
        inkPointerId = null;
        _clearTextSelection();
      });
      return;
    }
    if (isTextMarkupTool(tool) || isExternalSearchTool(tool)) {
      _textMarkupSaveTimer?.cancel();
      _pdfTextMarkupSaveTimer?.cancel();
      setState(() {
        activeTool = tool;
        insertTextMode = false;
        activeInkPoints = null;
        inkPointerId = null;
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
      final page = widget.book.ext == 'pdf'
          ? (pdfController.pageNumber ?? 1)
          : widget.book.ext == 'cbz'
          ? comicPageIndex
          : _currentInkPage(MediaQuery.sizeOf(context));
      final wasBookmarked = widget.book.bookmarks.contains(page);
      if (wasBookmarked) {
        widget.book.bookmarks.remove(page);
      } else {
        widget.book.bookmarks.add(page);
        widget.book.bookmarks.sort();
      }
      try {
        await widget.onSave();
      } catch (error) {
        if (wasBookmarked) {
          widget.book.bookmarks.add(page);
          widget.book.bookmarks.sort();
        } else {
          widget.book.bookmarks.remove(page);
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context)!.saveBookmarkError(error),
              ),
            ),
          );
        }
        return;
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.book.bookmarks.contains(page)
                  ? AppLocalizations.of(
                      context,
                    )!.bookmarkAdded(page + (widget.book.ext == 'pdf' ? 0 : 1))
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
        ScaffoldMessenger.of(context).showSnackBar(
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
    if (tool == ReaderTool.textCleaner) {
      _deactivateMarkupTool();
      await _clearCurrentTextMarkups();
      return;
    }
    setState(() {
      activeTool = tool;
      insertTextMode = false;
      activeInkPoints = null;
      activeMarkupPoints = null;
      selectedMarkupIndex = null;
      _clearTextSelection();
    });
  }

  Future<void> _openToolPicker() async {
    final strings = _appStrings(context);
    final tool = await showModalBottomSheet<ReaderTool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * .8,
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              ListTile(
                title: Text(
                  strings.toolPickerTitle,
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(strings.toolPickerHint),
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
                    ReaderTool.pan,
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
                (
                  strings.externalSearch,
                  [
                    ReaderTool.searchGoogle,
                    ReaderTool.searchChatGpt,
                  ],
                ),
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
                ...group.$2.map(
                  (tool) => ListTile(
                    leading: Icon(tool.icon),
                    title: Text(tool.localizedLabel(strings)),
                    selected: activeTool == tool,
                    selectedTileColor: Theme.of(sheetContext)
                        .colorScheme
                        .primaryContainer,
                    hoverColor: Colors.transparent,
                    focusColor: Colors.transparent,
                    splashColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    trailing: activeTool == tool
                        ? Icon(
                            Icons.check_circle,
                            color: Theme.of(sheetContext).colorScheme.primary,
                          )
                        : null,
                    onTap: () => Navigator.pop(sheetContext, tool),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    if (tool != null && mounted) await _activateTool(tool);
  }

  void _turnPageByFinger(Offset tap, Size area, {int? step}) {
    step ??= tap.dx < area.width * .35 ? -1 : 1;
    if (_usesHorizontalTextFlow) {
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
        pdfController.goToPage(pageNumber: next);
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
    final isPdf = widget.book.ext == 'pdf';
    final strings = _appStrings(context);
    return Listener(
      onPointerDown: _handleReaderPointerDown,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
      backgroundColor: widget.preferences.readerBackground.color,
      appBar: AppBar(
        backgroundColor: widget.preferences.readerBackground.color,
        foregroundColor: widget.preferences.readerBackground.foreground,
        surfaceTintColor: Colors.transparent,
        title: Text(
          widget.book.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (widget.book.ext == 'cbz')
            IconButton(
              tooltip: strings.comicOcr,
              onPressed: _ocrComicPage,
              icon: const Icon(Icons.document_scanner_outlined),
            ),
          if (isPdf)
            IconButton(
              tooltip: strings.insertImagePdf,
              onPressed: _insertImage,
              icon: const Icon(Icons.add_photo_alternate_outlined),
            ),
          IconButton(
            tooltip: strings.savedMarkups,
            onPressed: _showHighlights,
            icon: const Icon(Icons.edit_note),
          ),
          IconButton(
            tooltip: strings.searchInBook,
            onPressed: _searchBook,
            icon: const Icon(Icons.search),
          ),
          IconButton(
            tooltip: isPdf ? strings.zoomOut : strings.decreaseText,
              onPressed: () => unawaited(_adjustReadingSize(-1)),
            icon: const Icon(Icons.text_decrease),
          ),
          IconButton(
            tooltip: isPdf ? strings.zoomIn : strings.increaseText,
              onPressed: () => unawaited(_adjustReadingSize(1)),
            icon: const Icon(Icons.text_increase),
          ),
          IconButton(
            tooltip: _appStrings(context).readerAppearance,
            onPressed: _openReaderAppearanceSettings,
            icon: const Icon(Icons.palette_outlined),
          ),
          PopupMenuButton<String>(
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'stylus',
                child: Row(
                  children: [
                    Icon(
                      stylusMode
                          ? Icons.check_box
                          : Icons.check_box_outline_blank,
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        AppLocalizations.of(context)!.stylusModeLabel,
                      ),
                    ),
                  ],
                ),
              ),
              if (stylusMode)
                PopupMenuItem(
                  value: 'undo-ink',
                  child: Text(AppLocalizations.of(context)!.undoLastStroke),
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
            ],
            onSelected: (v) async {
              if (v == 'stylus') {
                await _toggleStylusMode();
                return;
              }
              if (v == 'undo-ink') {
                await _undoInkStroke();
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
              if (v == 'note') {
                final c = TextEditingController(text: widget.book.note);
                await showDialog(
                  context: context,
                  builder: (d) => AlertDialog(
                    title: Text(AppLocalizations.of(context)!.bookAnnotation),
                    content: TextField(controller: c, maxLines: 5),
                    actions: [
                      FilledButton(
                        onPressed: () async {
                          widget.book.note = c.text;
                          await widget.onSave();
                          if (d.mounted) Navigator.pop(d);
                        },
                        child: Text(AppLocalizations.of(context)!.saveButton),
                      ),
                    ],
                  ),
                );
                c.dispose();
              }
            },
          ),
        ],
      ),
      body: _documentLoading
          ? const Center(child: CircularProgressIndicator())
          : _documentLoadError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Não foi possível abrir este documento: $_documentLoadError',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : LayoutBuilder(
        builder: (context, constraints) {
          final horizontalTextFlow = _usesHorizontalTextFlow;
          final textPageRanges = horizontalTextFlow
              ? _paginateText(constraints.biggest)
              : const <TextRange>[];
          if (horizontalTextFlow) {
            _textPageRanges = textPageRanges;
            _scheduleTextPageRestoration(textPageRanges.length);
          } else if (!isPdf &&
              widget.book.ext != 'cbz' &&
              !_pageMetricsInitialized) {
            _pageMetricsInitialized = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) setState(() {});
            });
          }
          final pdfMarkupsByPage = <int, List<BookMarkup>>{};
          final pdfInkByPage = <int, List<InkStroke>>{};
          final pdfImagesByPage = <int, List<MapEntry<int, BookImage>>>{};
          final pdfTextByPage =
              <int, List<MapEntry<int, BookTextAnnotation>>>{};
          if (isPdf) {
            for (final markup in _pdfDisplayMarkups) {
              (pdfMarkupsByPage[markup.page] ??= []).add(markup);
            }
            for (final stroke in widget.book.inkStrokes) {
              (pdfInkByPage[stroke.page] ??= []).add(stroke);
            }
            for (final entry in widget.book.images.asMap().entries) {
              (pdfImagesByPage[entry.value.page] ??= []).add(entry);
            }
            for (final entry in widget.book.textAnnotations.asMap().entries) {
              (pdfTextByPage[entry.value.page] ??= []).add(entry);
            }
          }
          final pdfViewerParams = PdfViewerParams(
                    limitRenderingCache: true,
                    maxImageBytesCachedOnMemory: 64 * 1024 * 1024,
                    backgroundColor: widget.preferences.readerBackground.color,
                    layoutStrategy: _usesHorizontalPageFlow
                        ? const SequentialPagesLayout(
                            scrollDirection: Axis.horizontal,
                            fitMode: PdfFitMode.fit,
                          )
                        : const SequentialPagesLayout(),
                      paging: _usesHorizontalPageFlow
                          ? const PdfPaging()
                          : null,
                    onPageChanged: _handlePdfPageChanged,
                    onViewerReady: (document, controller) {
                      unawaited(
                        _restorePdfReadingPosition(document, controller),
                      );
                    },
                    pagePaintCallbacks: [
                      pdfTextSearcher.pageTextMatchPaintCallback,
                    ],
                    pageOverlaysBuilder: (overlayContext, pageRect, page) {
                      final pageMarkups =
                          pdfMarkupsByPage[page.pageNumber] ??
                          const <BookMarkup>[];
                      final pageInk =
                            pdfInkByPage[page.pageNumber] ??
                            const <InkStroke>[];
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
                      if (!acceptsPointerInput &&
                          !pageHasMarkups &&
                          !pageHasInk &&
                          !pageHasText &&
                          !pageHasImages &&
                          widget.preferences.stylusButtonTool.isEmpty)
                        return const [];
                      final area = pageRect.size;
                      return [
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
                                _pointerMove(event, area);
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
                                  child: CustomPaint(
                                    painter: _InkPainter(
                                      strokes: pageInk,
                                      page: page.pageNumber,
                                      active:
                                          activeInkPoints == null ||
                                              inkPage != page.pageNumber
                                          ? null
                                          : InkStroke(
                                              page: inkPage,
                                              points: activeInkPoints!,
                                              color: widget
                                                  .preferences
                                                  .readerMarkupColor,
                                              width: widget
                                                  .preferences
                                                  .readerMarkupWidth,
                                            ),
                                    ),
                                  ),
                                ),
                                Positioned.fill(
                                  child: IgnorePointer(
                                    child: CustomPaint(
                                      painter: _MarkupPainter(
                                        markups: pageMarkups,
                                        page: page.pageNumber,
                                        active:
                                            activeMarkupPoints == null ||
                                                activeMarkupPage !=
                                                    page.pageNumber
                                            ? null
                                            : BookMarkup(
                                                page: page.pageNumber,
                                                kind:
                                                    _effectiveActiveMarkupTool
                                                        ?.name ??
                                                    'ink',
                                                points: activeMarkupPoints!,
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
                                    ),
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
                                if (acceptsPointerInput)
                                  Positioned.fill(
                                    child: Listener(
                                      behavior: HitTestBehavior.opaque,
                                      onPointerDown: (event) => _pointerDown(
                                        event,
                                        area,
                                        pageNumber: page.pageNumber,
                                      ),
                                      onPointerMove: (event) =>
                                          _pointerMove(event, area),
                                      onPointerUp: (event) => _pointerUp(
                                        event,
                                        area,
                                        pageNumber: page.pageNumber,
                                      ),
                                      onPointerCancel: _pointerCancel,
                                      child: const SizedBox.expand(),
                                    ),
                                  ),
                                ...pageMarkups
                                    .where(
                                      (markup) =>
                                          markup.kind ==
                                          ReaderTool.callout.name,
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
                            ),
                          ),
                        ),
                      ];
                    },
                    textSelectionParams: PdfTextSelectionParams(
                      onTextSelectionChange: (selection) async {
                        final requestId = ++_pdfSelectionRequestId;
                        if (!selection.hasSelectedText) {
                          _pdfTextMarkupSaveTimer?.cancel();
                          if (isExternalSearchTool(activeTool) ||
                              _pendingExternalSearchWindow != null) {
                            _cancelPendingExternalSearch();
                          }
                          if (mounted) {
                            setState(() {
                              selectedText = '';
                              selectedPdfBoxes = [];
                              selectedTextIsOcr = false;
                            });
                          }
                          return;
                        }
                        final selectionTool = activeTool;
                        if (isExternalSearchTool(selectionTool)) {
                          _prepareExternalSearchWindow(selectionTool!);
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
                                  range.pageNumber >
                                      pdfController.pages.length) {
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
                            if (mounted &&
                                requestId == _pdfSelectionRequestId) {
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
                            } else if (isExternalSearchTool(selectedTool)) {
                              _queueExternalTextSearch(selectedTool!, quote);
                            }
                          }
                        } catch (error) {
                          if (!mounted ||
                              !context.mounted ||
                              requestId != _pdfSelectionRequestId)
                            return;
                          _cancelPendingExternalSearch();
                          debugPrint(
                            'Could not read the selected PDF text: $error',
                          );
                          setState(() {
                            selectedText = '';
                            selectedPdfBoxes = [];
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                _appStrings(context)
                                    .pdfTextSelectionError(error),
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
                        sourceName:
                            '${widget.book.pdfOutputStorageId ?? widget.book.storageId}-${pdfRevision}',
                        key: ValueKey<int>(pdfRevision),
                        controller: pdfController,
                        params: pdfViewerParams,
                      )
                    : PdfViewer.custom(
                        fileSize: _pdfFileSize,
                        read: (buffer, position, size) =>
                            DocumentStorage.readRange(
                              widget.book.pdfOutputStorageId ??
                                  widget.book.storageId,
                              buffer,
                              position,
                              size,
                            ),
                        key: ValueKey<int>(pdfRevision),
                        sourceName:
                            '${widget.book.pdfOutputStorageId ?? widget.book.storageId}-${pdfRevision}',
                        controller: pdfController,
                        params: pdfViewerParams,
                      ))
              :,
                )
              : widget.book.ext == 'cbz'
              ? PageView.builder(
                  controller: comicController,
                  physics: _capturesMarkupPointers
                      ? const NeverScrollableScrollPhysics()
                      : null,
                  itemCount: comicPages.length,
                  itemBuilder: (pageContext, index) => LayoutBuilder(
                    builder: (pageContext, pageConstraints) {
                      final area = Size(
                        pageConstraints.maxWidth,
                        pageConstraints.maxHeight,
                      );
                      final acceptsPointerInput = _capturesMarkupPointers;
                      final pageReader = InteractiveViewer(
                        child: Center(
                          child: Image.memory(
                            Uint8List.fromList(
                              comicPages[index].content as List<int>,
                            ),
                            fit: BoxFit.contain,
                          ),
                        ),
                      );
                      final pageNotes = widget.book.textAnnotations.where(
                        (annotation) => annotation.page == index,
                      );
                      return Listener(
                        behavior: HitTestBehavior.translucent,
                        onPointerDown: (event) {
                          if (!acceptsPointerInput &&
                              _isStylusButtonPressed(event)) {
                            _pointerDown(event, area, pageNumber: index);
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
                                child: CustomPaint(
                                  painter: _InkPainter(
                                    strokes: widget.book.inkStrokes,
                                    page: index,
                                    active:
                                        activeInkPoints == null ||
                                            inkPage != index
                                        ? null
                                        : InkStroke(
                                            page: inkPage,
                                            points: activeInkPoints!,
                                            color: widget
                                                .preferences
                                                .readerMarkupColor,
                                            width: widget
                                                .preferences
                                                .readerMarkupWidth,
                                          ),
                                  ),
                                ),
                              ),
                            ),
                            Positioned.fill(
                              child: IgnorePointer(
                                child: CustomPaint(
                                  painter: _MarkupPainter(
                                    markups: widget.book.markups,
                                    page: index,
                                    active:
                                        activeMarkupPoints == null ||
                                            activeMarkupPage != index
                                        ? null
                                        : BookMarkup(
                                            page: index,
                                            kind:
                                                _effectiveActiveMarkupTool
                                                    ?.name ??
                                                'ink',
                                            points: activeMarkupPoints!,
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
                                ),
                              ),
                            ),
                            ...pageNotes.map(
                              (annotation) => _positionTextAnnotation(
                                annotation,
                                area,
                                index: widget.book.textAnnotations.indexOf(
                                  annotation,
                                ),
                              ),
                            ),
                            if (_capturesMarkupPointers)
                              Positioned.fill(
                                child: Listener(
                                  behavior: HitTestBehavior.opaque,
                                  onPointerDown: (event) => _pointerDown(
                                    event,
                                    area,
                                    pageNumber: index,
                                  ),
                                  onPointerMove: (event) =>
                                      _pointerMove(event, area),
                                  onPointerUp: (event) => _pointerUp(
                                    event,
                                    area,
                                    pageNumber: index,
                                  ),
                                  onPointerCancel: _pointerCancel,
                                  child: const SizedBox.expand(),
                                ),
                              ),
                            ...widget.book.markups
                                .where(
                                  (markup) =>
                                      markup.page == index &&
                                      markup.kind == ReaderTool.callout.name,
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
                        ),
                      );
                    },
                  ),
                  onPageChanged: (index) {
                    setState(() {
                      comicPageIndex = index;
                      recognizedComicText = '';
                      selectedText = '';
                      selectedTextIsOcr = false;
                    });
                    if (comicPages.isNotEmpty) {
                      widget.book.currentPage = index + 1;
                      widget.book.progress = (index + 1) / comicPages.length;
                      widget.onSave();
                    }
                  },
                )
              : horizontalTextFlow
              ? PageView.builder(
                  controller: comicController,
                  physics:
                      _capturesMarkupPointers ||
                          selectedTextAnnotationIndex != null
                      ? const NeverScrollableScrollPhysics()
                      : null,
                  itemCount: textPageRanges.length,
                  onPageChanged: (index) =>
                      _handleTextPageChanged(index, textPageRanges.length),
                  itemBuilder: (pageContext, index) => LayoutBuilder(
                    builder: (pageContext, pageConstraints) {
                      final area = Size(
                        pageConstraints.maxWidth,
                        pageConstraints.maxHeight,
                      );
                      final range = textPageRanges[index];
                      final pageNotes = widget.book.textAnnotations.where(
                        (annotation) => annotation.page == index,
                      );
                      final pageReader = Padding(
                        padding: const EdgeInsets.fromLTRB(26, 28, 26, 28),
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: _selectableTextRange(range),
                        ),
                      );
                      final acceptsPointerInput = _capturesMarkupPointers;
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          if (acceptsPointerInput)
                            IgnorePointer(child: pageReader)
                          else
                            pageReader,
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: _InkPainter(
                                  strokes: widget.book.inkStrokes,
                                  page: index,
                                  active:
                                      activeInkPoints == null ||
                                          inkPage != index
                                      ? null
                                      : InkStroke(
                                          page: inkPage,
                                          points: activeInkPoints!,
                                          color: widget
                                              .preferences
                                              .readerMarkupColor,
                                          width: widget
                                              .preferences
                                              .readerMarkupWidth,
                                        ),
                                ),
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: _MarkupPainter(
                                  markups: widget.book.markups,
                                  page: index,
                                  active:
                                      activeMarkupPoints == null ||
                                          activeMarkupPage != index
                                      ? null
                                      : BookMarkup(
                                          page: index,
                                          kind:
                                              _effectiveActiveMarkupTool
                                                  ?.name ??
                                              'ink',
                                          points: activeMarkupPoints!,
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
                              ),
                            ),
                          ),
                          ...pageNotes.map(
                            (annotation) => _positionTextAnnotation(
                              annotation,
                              area,
                              index: widget.book.textAnnotations.indexOf(
                                annotation,
                              ),
                            ),
                          ),
                          if (acceptsPointerInput)
                            Positioned.fill(
                              child: Listener(
                                behavior: HitTestBehavior.opaque,
                                onPointerDown: (event) => _pointerDown(
                                  event,
                                  area,
                                  pageNumber: index,
                                ),
                                onPointerMove: (event) =>
                                    _pointerMove(event, area),
                                  onPointerUp: (event) => _pointerUp(
                                    event,
                                    area,
                                    pageNumber: index,
                                  ),
                                onPointerCancel: _pointerCancel,
                                child: const SizedBox.expand(),
                              ),
                            ),
                          ...widget.book.markups
                              .where(
                                (markup) =>
                                    markup.page == index &&
                                    markup.kind == ReaderTool.callout.name,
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
                    if (notification.metrics.maxScrollExtent > 0) {
                      widget.book.progress =
                          (notification.metrics.pixels /
                                  notification.metrics.maxScrollExtent)
                              .clamp(0.0, 1.0);
                      if (notification.metrics.viewportDimension > 0) {
                        widget.book.currentPage =
                            (notification.metrics.pixels /
                                    notification.metrics.viewportDimension)
                                .floor() +
                            1;
                      }
                      if (notification is ScrollEndNotification)
                        widget.onSave();
                    }
                    return false;
                  },
                  child: ListView(
                    controller: scroll,
                    physics: _capturesMarkupPointers
                        ? const NeverScrollableScrollPhysics()
                        : null,
                    padding: const EdgeInsets.fromLTRB(26, 28, 26, 100),
                    children: [
                      Text(
                        widget.book.name.replaceAll(RegExp(r'\.[^.]+$'), ''),
                        style: TextStyle(
                            fontSize: _readerFontSize + 8,
                          fontFamily: _readerFontFamily,
                            color:
                                widget.preferences.readerBackground.foreground,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 26),
                      _selectableTextRange(
                        TextRange(start: 0, end: text.length),
                      ),
                    ],
                  ),
                );

          if (isPdf || widget.book.ext == 'cbz') {
            return RepaintBoundary(key: _snapshotBoundaryKey, child: reader);
          }

          final area = constraints.biggest;
          final acceptsPointerInput =
              !_usesHorizontalTextFlow && _capturesMarkupPointers;
          return RepaintBoundary(
            key: _snapshotBoundaryKey,
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (event) {
                if (!acceptsPointerInput && _isStylusButtonPressed(event)) {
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
                  if (!_usesHorizontalTextFlow && _capturesMarkupPointers)
                    IgnorePointer(child: reader)
                  else
                    reader,
                  if (!_usesHorizontalTextFlow)
                    Positioned.fill(
                      child: AnimatedBuilder(
                        animation: scroll,
                        builder: (context, _) {
                          final offset = _readerScrollPosition?.pixels ?? 0.0;
                          final firstPage = area.height > 0
                              ? (offset / area.height).floor()
                              : 0;
                          final pageOffset = area.height > 0
                              ? offset - firstPage * area.height
                              : 0.0;
                          final visibleNotes = widget.book.textAnnotations
                              .where(
                                (annotation) =>
                                    annotation.page >= firstPage - 1 &&
                                    annotation.page <= firstPage + 2,
                              );
                          return Stack(
                            children: [
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: CustomPaint(
                                    painter: _VirtualPageInkPainter(
                                      strokes: widget.book.inkStrokes,
                                      active: activeInkPoints == null
                                          ? null
                                          : InkStroke(
                                              page: inkPage,
                                              points: activeInkPoints!,
                                              color: widget
                                                  .preferences
                                                  .readerMarkupColor,
                                              width: widget
                                                  .preferences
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
                                  child: CustomPaint(
                                    painter: _VirtualPageMarkupPainter(
                                      markups: widget.book.markups,
                                      active:
                                          activeMarkupPoints == null ||
                                              activeMarkupPage == null
                                          ? null
                                          : BookMarkup(
                                                page:
                                                    activeMarkupPage ?? inkPage,
                                              kind:
                                                  _effectiveActiveMarkupTool
                                                      ?.name ??
                                                  'ink',
                                              points: activeMarkupPoints!,
                                              color: _markupColorFor(
                                                _effectiveActiveMarkupTool ??
                                                    ReaderTool.ink,
                                              ),
                                              width: _markupWidthFor(
                                                _effectiveActiveMarkupTool ??
                                                    ReaderTool.ink,
                                              ),
                                            ),
                                      firstPage: firstPage,
                                      pageHeight: area.height,
                                      pageOffset: pageOffset,
                                    ),
                                  ),
                                ),
                              ),
                              ...visibleNotes.map(
                                (annotation) => _positionTextAnnotation(
                                  annotation,
                                  area,
                                  index: widget.book.textAnnotations.indexOf(
                                    annotation,
                                  ),
                                  topOffset:
                                      (annotation.page - firstPage) *
                                          area.height -
                                      pageOffset,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  if (!_usesHorizontalTextFlow && _capturesMarkupPointers)
                    Positioned.fill(
                      child: Listener(
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: (event) => _pointerDown(event, area),
                        onPointerMove: (event) => _pointerMove(event, area),
                        onPointerUp: (event) => _pointerUp(event, area),
                        onPointerCancel: _pointerCancel,
                        child: const SizedBox.expand(),
                      ),
                    ),
                  if (!_usesHorizontalTextFlow)
                    Positioned.fill(
                      child: AnimatedBuilder(
                        animation: scroll,
                        builder: (context, _) {
                          final offset = _readerScrollPosition?.pixels ?? 0.0;
                          final firstPage = area.height > 0
                              ? (offset / area.height).floor()
                              : 0;
                          final pageOffset = area.height > 0
                              ? offset - firstPage * area.height
                              : 0.0;
                          return Stack(
                            fit: StackFit.expand,
                            children: [
                              ...widget.book.markups
                                  .where(
                                    (markup) =>
                                        markup.kind ==
                                            ReaderTool.callout.name &&
                                        markup.page >= firstPage - 1 &&
                                        markup.page <= firstPage + 2,
                                  )
                                  .map(
                                    (markup) => _positionCalloutInteraction(
                                      markup,
                                      area,
                                      index: widget.book.markups.indexWhere(
                                        (item) => item.id == markup.id,
                                      ),
                                      topOffset:
                                          (markup.page - firstPage) *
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
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: ColoredBox(
        color: widget.preferences.readerBackground.color,
        child: Theme(
          data: Theme.of(context).copyWith(
            iconTheme: IconThemeData(
              color: widget.preferences.readerBackground.foreground,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: widget.preferences.readerBackground.foreground,
              ),
            ),
            iconButtonTheme: IconButtonThemeData(
              style: IconButton.styleFrom(
                foregroundColor: widget.preferences.readerBackground.foreground,
              ),
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
          children: [
            _pageNavigationBar(strings),
            if (activeSearchQuery.isNotEmpty) _searchStatusBar(isPdf),
            Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Tooltip(
                      message: strings.annotationTools,
                      child: TextButton.icon(
                        onPressed: _openToolPicker,
                        icon: Icon(activeTool?.icon ?? Icons.build_outlined),
                        label: Text(
                            activeTool?.localizedLabel(strings) ??
                                strings.tools,
                        ),
                      ),
                    ),
                    for (final tool in ReaderTool.values)
                      if (tool != ReaderTool.text &&
                          tool != ReaderTool.eraser &&
                          tool != ReaderTool.signature &&
                            tool != ReaderTool.textCleaner &&
                          widget.preferences.favoriteReaderTools.contains(
                            tool.name,
                          ))
                        IconButton(
                          tooltip: tool.localizedLabel(strings),
                          onPressed: () => _activateTool(tool),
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
                                : null,
                            hoverColor: Colors.transparent,
                            focusColor: Colors.transparent,
                            overlayColor: Colors.transparent,
                          ),
                          icon: Icon(tool.icon),
                        ),
                    if (selectedTextAnnotationIndex != null &&
                        selectedTextAnnotationIndex! <
                            widget.book.textAnnotations.length)
                      IconButton(
                        tooltip: AppLocalizations.of(context)!
                            .editInsertedTextTitle,
                        onPressed: () => unawaited(
                          _editTextAnnotation(selectedTextAnnotationIndex!),
                        ),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                    if (_canHighlightSelection &&
                        activeTool != ReaderTool.textHighlight)
                      TextButton.icon(
                        onPressed: _addHighlight,
                        icon: const Icon(Icons.edit_note),
                        label: Text(strings.highlight),
                      ),
                    if (selectedText.isNotEmpty)
                      IconButton(
                        tooltip: strings.dictionaryLookup,
                        onPressed: _lookupTerm,
                        icon: const Icon(Icons.menu_book_outlined),
                      ),
                    if (selectedText.isNotEmpty)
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
                    TextButton.icon(
                      onPressed: _toggleStylusMode,
                      icon: Icon(
                        stylusMode ? Icons.edit_off : Icons.draw_outlined,
                      ),
                      label: Text(
                        stylusMode
                            ? strings.finishWriting
                            : strings.stylusModeLabel,
                      ),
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
                    Text('${(widget.book.progress * 100).round()}%'),
                  ],
                ),
              ),
            ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }

  dynamic _prepareExternalSearchWindow(ReaderTool tool) {
    if (_pendingExternalSearchTool == tool &&
        _pendingExternalSearchWindowAttempted) {
      return _pendingExternalSearchWindow;
    }
    _cancelPendingExternalSearch();
    _pendingExternalSearchTool = tool;
    _pendingExternalSearchWindowAttempted = true;
    _pendingExternalSearchWindow =
        reader_search_window.openExternalSearchWindow();
    return _pendingExternalSearchWindow;
  }

  void _queueExternalTextSearch(ReaderTool tool, String selectedText) {
    final query = selectedText.trim();
    if (query.isEmpty) {
      _cancelPendingExternalSearch();
      return;
    }
    if (_pendingExternalSearchTool != tool) {
      _prepareExternalSearchWindow(tool);
    }
    _pendingExternalSearchQuery = query;
    _externalSearchTimer?.cancel();
    _externalSearchTimer = Timer(const Duration(milliseconds: 400), () {
      _externalSearchTimer = null;
      final pendingTool = _pendingExternalSearchTool;
      final pendingQuery = _pendingExternalSearchQuery;
      final searchWindow = _pendingExternalSearchWindow;
      _pendingExternalSearchTool = null;
      _pendingExternalSearchQuery = null;
      _pendingExternalSearchWindow = null;
      _pendingExternalSearchWindowAttempted = false;
      if (!mounted ||
          pendingTool == null ||
          pendingQuery == null ||
          activeTool != pendingTool) {
        reader_search_window.closeExternalSearchWindow(searchWindow);
        return;
      }
      unawaited(
        _launchExternalTextSearch(
          pendingTool,
          pendingQuery,
          searchWindow,
        ),
      );
    });
  }

  void _cancelPendingExternalSearch() {
    _externalSearchTimer?.cancel();
    _externalSearchTimer = null;
    reader_search_window.closeExternalSearchWindow(
      _pendingExternalSearchWindow,
    );
    _pendingExternalSearchWindow = null;
    _pendingExternalSearchTool = null;
    _pendingExternalSearchQuery = null;
    _pendingExternalSearchWindowAttempted = false;
  }

  Future<void> _launchExternalTextSearch(
    ReaderTool tool,
    String selectedText,
    dynamic searchWindow,
  ) async {
    final uri = externalSearchUri(tool, selectedText);
    if (reader_search_window.navigateExternalSearchWindow(
      searchWindow,
      uri.toString(),
    )) {
      return;
    }
    reader_search_window.closeExternalSearchWindow(searchWindow);
    try {
      final launched = await launchUrl(uri);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.browserPopupBlockedHint,
            ),
            action: SnackBarAction(
              label: AppLocalizations.of(context)!.openButton,
              onPressed: () => unawaited(launchUrl(uri)),
            ),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.browserPopupBlockedHint,
          ),
          action: SnackBarAction(
            label: AppLocalizations.of(context)!.openButton,
            onPressed: () => unawaited(launchUrl(uri)),
          ),
        ),
      );
    }
  }

  Widget _selectableTextRange(TextRange range) => SelectableText.rich(
    key: ValueKey(
      'reader-selectable-${range.start}-${range.end}-$_textSelectionRevision',
    ),
    TextSpan(
      style: TextStyle(
        fontSize: _readerFontSize,
        height: widget.preferences.readerLineSpacing,
        fontFamily: _readerFontFamily,
        color: widget.preferences.readerBackground.foreground,
      ),
      children: _textSpans(range),
    ),
    selectionColor: isTextMarkupTool(activeTool)
        ? Color(widget.preferences.readerMarkupColor).withValues(
            alpha: activeTool == ReaderTool.textHighlight ? .45 : .25,
          )
        : Theme.of(context).colorScheme.primary.withValues(alpha: .22),
    onSelectionChanged: (selection, cause) {
      if (!selection.isValid) return;
      final start = range.start + selection.start;
      final end = range.start + selection.end;
      if (!selection.isCollapsed &&
          start >= range.start &&
          end <= range.end &&
          end <= text.length) {
        final quote = text.substring(start, end).trim();
        final selectedTool = activeTool;
        if (isExternalSearchTool(selectedTool)) {
          _prepareExternalSearchWindow(selectedTool!);
        }
        setState(() {
          selectionStart = start;
          selectionEnd = end;
          selectedText = quote;
          selectedTextIsOcr = false;
        });
        if (isTextMarkupTool(selectedTool)) {
          _queueTextSelectionMarkup(selectedTool!, quote, start, end);
        } else if (isExternalSearchTool(selectedTool)) {
          _queueExternalTextSearch(selectedTool!, quote);
        }
      } else if (selection.isCollapsed) {
        _textMarkupSaveTimer?.cancel();
        if (isExternalSearchTool(activeTool)) {
          _cancelPendingExternalSearch();
        }
        if (selectedText.isNotEmpty) setState(_clearTextSelection);
      }
    },
  );

  List<InlineSpan> _textSpans([TextRange? range]) {
    final pageStart = range?.start ?? 0;
    final pageEnd = range?.end ?? text.length;
    final marks = [...widget.book.highlights]
      ..sort((a, b) => a.start.compareTo(b.start));
    final boundaries = <int>{pageStart, pageEnd};
    for (final mark in marks) {
      if (mark.end <= pageStart || mark.start >= pageEnd) continue;
      boundaries.add(mark.start.clamp(pageStart, pageEnd).toInt());
      boundaries.add(mark.end.clamp(pageStart, pageEnd).toInt());
    }
    for (final match in textSearchMatches) {
      final matchEnd = match + activeSearchQuery.length;
      if (matchEnd <= pageStart || match >= pageEnd) continue;
      boundaries.add(match.clamp(pageStart, pageEnd).toInt());
      boundaries.add(matchEnd.clamp(pageStart, pageEnd).toInt());
    }

    final positions = boundaries.toList()..sort();
    final spans = <InlineSpan>[];
    for (var i = 0; i < positions.length - 1; i++) {
      final start = positions[i], end = positions[i + 1];
      if (end <= start) continue;
      final matchingMarks = marks.where((mark) =>
          mark.start <= start && mark.end >= end && mark.end > mark.start).toList();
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
      final activeSelection = activeTextTool != null &&
          selectionStart != null && selectionEnd != null &&
          selectionStart! <= start && selectionEnd! >= end;
      final activeHighlight = activeSelection &&
          activeTextTool == ReaderTool.textHighlight;
      if (activeSelection) {
        switch (activeTextTool) {
          case ReaderTool.textUnderline:
            decorations.add(TextDecoration.underline);
            decorationColor = Color(widget.preferences.readerMarkupColor);
            break;
          case ReaderTool.textSquiggly:
            decorations.add(TextDecoration.underline);
            decorationColor = Color(widget.preferences.readerMarkupColor);
            hasWavyDecoration = true;
            break;
          case ReaderTool.textStrike:
            decorations.add(TextDecoration.lineThrough);
            decorationColor = Color(widget.preferences.readerMarkupColor);
            break;
          default:
            break;
        }
      }
      final matchIndex = textSearchMatches.indexWhere(
        (match) => match <= start && match + activeSearchQuery.length >= end,
      );
      final isSearchMatch = matchIndex >= 0;
      final searchColor = matchIndex == textSearchIndex
          ? const Color(0xffffab91)
          : const Color(0xffffe082);
      spans.add(TextSpan(
        text: text.substring(start, end),
        style: TextStyle(
          backgroundColor: isSearchMatch
              ? searchColor
              : activeHighlight
              ? Color(widget.preferences.readerMarkupColor).withValues(alpha: .5)
              : savedHighlight == null ? null : Color(savedHighlight.color),
          decoration: decorations.isEmpty
              ? null
              : TextDecoration.combine(decorations),
          decorationColor: decorations.isEmpty ? null : decorationColor,
          decorationThickness: decorations.isEmpty ? null : 3,
          decorationStyle: hasWavyDecoration ? TextDecorationStyle.wavy : null,
        ),
      ));
    }
    if (spans.isEmpty) spans.add(TextSpan(text: text.substring(pageStart, pageEnd)));
    return spans;
  }

  Future<void> _insertTextAt(
    Offset position,
    Size area, {
    int? pageNumber,
  }) async {
    var value = '';
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.insertTextPageTitle),
        content: TextFormField(
          key: const ValueKey('reader-text-insertion-input'),
          autofocus: true,
          minLines: 2,
          maxLines: 6,
          onChanged: (text) => value = text,
          decoration: InputDecoration(
            hintText: AppLocalizations.of(context)!.insertTextHint,
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(AppLocalizations.of(context)!.insert),
          ),
        ],
      ),
    );
    value = value.trim();
    if (accepted != true || value.isEmpty || !mounted) return;

    late final BookTextAnnotation annotation;
    if (widget.book.ext == 'pdf') {
      final number = (pageNumber ?? pdfController.pageNumber ?? 1)
          .clamp(1, pdfController.pages.length)
          .toInt();
      final page = pdfController.pages[number - 1];
      final width = (page.width * .58).clamp(80.0, page.width).toDouble();
      annotation = BookTextAnnotation(
        page: number,
        pageWidth: page.width,
        pageHeight: page.height,
        x: (position.dx / area.width * page.width)
            .clamp(0.0, page.width - width)
            .toDouble(),
        y: (position.dy / area.height * page.height)
            .clamp(0.0, page.height)
            .toDouble(),
        width: width,
        fontSize: 16,
        text: value,
        color: widget.preferences.readerMarkupColor,
      );
    } else {
      final isComic = widget.book.ext == 'cbz';
      final number = isComic
          ? (pageNumber ?? comicPageIndex)
          : _virtualPageAt(position, area);
      final y = isComic ? position.dy : _virtualPageY(position, area, number);
      final width = area.width * .58;
      annotation = BookTextAnnotation(
        page: number,
        pageWidth: area.width,
        pageHeight: area.height,
        x: position.dx.clamp(0.0, area.width - width).toDouble(),
        y: y.clamp(0.0, area.height).toDouble(),
        width: width,
        fontSize: 18,
        text: value,
        color: widget.preferences.readerMarkupColor,
      );
    }

    widget.book.textAnnotations.add(annotation);
    selectedTextAnnotationIndex = widget.book.textAnnotations.length - 1;
    insertTextMode = false;
    setState(() {});
    try {
      if (widget.book.ext == 'pdf') {
        await _rebuildPdf();
      } else {
        await widget.onSave();
      }
    } catch (error) {
      widget.book.textAnnotations.remove(annotation);
      selectedTextAnnotationIndex = null;
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.insertTextError(error)),
          ),
        );
      }
    }
  }

  Future<void> _editTextAnnotation(int index) async {
    if (index < 0 || index >= widget.book.textAnnotations.length) return;
    final original = widget.book.textAnnotations[index];
    var text = original.text;
    var fontSize = original.fontSize.clamp(8.0, 144.0).toDouble();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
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
                min: 8,
                max: 144,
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

    final updated = original.copyWith(text: text, fontSize: fontSize);
    widget.book.textAnnotations[index] = updated;
    setState(() {});
    try {
      if (widget.book.ext == 'pdf') {
        await _rebuildPdf();
      } else {
        await widget.onSave();
      }
    } catch (error) {
      if (index < widget.book.textAnnotations.length &&
          identical(widget.book.textAnnotations[index], updated)) {
        widget.book.textAnnotations[index] = original;
      }
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.editInsertedTextError(error),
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
            final resizedWidth = (current.width * scaleFactor)
                .clamp(28.0, pageWidth)
                .toDouble();
            final imageAspect = current.width / current.height;
            final resizedHeight = (resizedWidth / imageAspect)
                .clamp(28.0, pageHeight)
                .toDouble();
            final dx = details.focalPointDelta.dx / scaleX;
            final dy = details.focalPointDelta.dy / scaleY;
            final currentTop = pageHeight - current.y - current.height;
            final nextX = (current.x + dx)
                .clamp(0.0, pageWidth - resizedWidth)
                .toDouble();
            final nextTop = (currentTop + dy)
                .clamp(0.0, pageHeight - resizedHeight)
                .toDouble();
            widget.book.images[index] = current.copyWith(
              x: nextX,
              y: pageHeight - nextTop - resizedHeight,
              width: resizedWidth,
              height: resizedHeight,
              rotation: current.rotation + rotationDelta,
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
                  base64Decode(image.data),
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
    final removed = widget.book.images.removeAt(index);
    selectedImageIndex = null;
    _imageTransformStart = null;
    _imageTransformChanged = false;
    setState(() {});
    try {
      await _rebuildPdf();
    } catch (error) {
      widget.book.images.insert(index, removed);
      if (mounted) {
        setState(() => selectedImageIndex = index);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.insertImageError(error),
            ),
          ),
        );
      }
    }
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
    final requestedWidth = (current.width + widthDelta)
        .clamp(28.0, pageWidth - current.x)
        .toDouble();
    final top = pageHeight - current.y - current.height;
    final maxHeight = pageHeight - top;
    var height = requestedWidth / ratio;
    var width = requestedWidth;
    if (height > maxHeight) {
      height = maxHeight;
      width = height * ratio;
    }
    widget.book.images[index] = current.copyWith(
      width: width,
      height: height,
      y: pageHeight - top - height,
    );
    _imageTransformChanged = true;
    setState(() {});
  }

  void _rotateImageFromHandle(int index, double deltaX) {
    final current = widget.book.images[index];
    widget.book.images[index] = current.copyWith(
      rotation: current.rotation + deltaX * .01,
    );
    _imageTransformChanged = true;
    setState(() {});
  }

  Future<void> _finishImageTransform(int index) async {
    final original = _imageTransformStart;
    final changed = _imageTransformChanged;
    _imageTransformStart = null;
    _imageTransformChanged = false;
    if (!changed || original == null) return;
    try {
      await _rebuildPdf();
    } catch (error) {
      if (index < widget.book.images.length) {
        widget.book.images[index] = original;
      }
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.insertImageError(error),
            ),
          ),
        );
      }
    }
  }

  void _beginCalloutTransform(int index) {
    if (index < 0 || index >= widget.book.markups.length) return;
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
    final anchor = current.points.first;
    final delta = details.focalPointDelta;
    final nextRotation = current.rotation + rotationDelta;
    widget.book.markups[index] = current.copyWith(
      points: [
        Offset(
          (anchor.dx + delta.dx / area.width).clamp(0.0, 1.0).toDouble(),
          (anchor.dy + delta.dy / area.height).clamp(0.0, 1.0).toDouble(),
        ),
      ],
      fontSize: (current.fontSize * scaleFactor).clamp(8.0, 72.0).toDouble(),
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.saveMarkupPropertiesError(error),
            ),
          ),
        );
      }
    }
  }

  Widget _positionCalloutInteraction(
    BookMarkup markup,
    Size area, {
    required int index,
    double topOffset = 0,
  }) {
    if (markup.points.isEmpty) return const SizedBox.shrink();
    final anchor = Offset(
      markup.points.first.dx * area.width,
      markup.points.first.dy * area.height,
    );
    final textPainter = TextPainter(
      text: TextSpan(
        text: markup.text.isEmpty ? markup.kind : markup.text,
        style: TextStyle(fontSize: markup.fontSize),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: (area.width - anchor.dx).clamp(30.0, 320.0));
    final width = textPainter.width + 12;
    final height = textPainter.height + 8;
    final interactionWidth = math.max(width, 48.0);
    final selected = selectedMarkupIndex == index;
    final strings = AppLocalizations.of(context)!;
    return Positioned(
      left: anchor.dx,
      top: anchor.dy + topOffset,
      child: Listener(
        onPointerDown: (_) {
          if (selectedMarkupIndex != index) {
            setState(() => selectedMarkupIndex = index);
          }
        },
        child: Transform.rotate(
          angle: markup.rotation,
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: interactionWidth,
            height: height + 48,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  width: width,
                  height: height,
                  child: GestureDetector(
                    key: ValueKey('callout-markup-${markup.id}'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => selectedMarkupIndex = index),
                    onDoubleTap: () => unawaited(_editMarkup(markup)),
                    onScaleStart: (_) => _beginCalloutTransform(index),
                    onScaleUpdate: (details) =>
                        _updateCalloutTransform(index, details, area),
                    onScaleEnd: (_) => unawaited(_finishCalloutTransform()),
                    child: DecoratedBox(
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
                if (selected)
                  Positioned(
                    left: (interactionWidth - 40) / 2,
                    top: height + 2,
                    child: Material(
                      color: Theme.of(context).colorScheme.surface,
                      shape: const CircleBorder(),
                      elevation: 2,
                      child: IconButton(
                        key: ValueKey('edit-callout-${markup.id}'),
                        tooltip: strings.markupProperties,
                        visualDensity: VisualDensity.compact,
                        onPressed: () => unawaited(_editMarkup(markup)),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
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
    final textStyle = TextStyle(
      color: Color(annotation.color),
      fontSize: (annotation.fontSize * scaleY).clamp(10.0, 144.0).toDouble(),
      height: 1.2,
    );
    final maxWidth = (annotation.width * scaleX)
        .clamp(40.0, area.width)
        .toDouble();
    final textPainter = TextPainter(
      text: TextSpan(text: annotation.text, style: textStyle),
      textDirection: Directionality.of(context),
    )..layout(maxWidth: maxWidth - 6);
    final fieldWidth = (textPainter.width + 6).clamp(40.0, maxWidth).toDouble();
    return Positioned(
      left: annotation.x * scaleX,
      top: annotation.y * scaleY + topOffset,
      width: fieldWidth,
      child: Transform.rotate(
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
            final rotationDelta = details.rotation - _textTransformLastRotation;
            _textTransformLastScale = details.scale;
            _textTransformLastRotation = details.rotation;
            final nextWidth = (current.width * scaleFactor)
                .clamp(40.0, annotation.pageWidth)
                .toDouble();
            final nextFontSize = (current.fontSize * scaleFactor)
                .clamp(8.0, 144.0)
                .toDouble();
            final dx = details.focalPointDelta.dx / scaleX;
            final dy = details.focalPointDelta.dy / scaleY;
            widget.book.textAnnotations[index] = current.copyWith(
              x: (current.x + dx)
                  .clamp(0.0, annotation.pageWidth - nextWidth)
                  .toDouble(),
              y: (current.y + dy).clamp(0.0, annotation.pageHeight).toDouble(),
              width: nextWidth,
              fontSize: nextFontSize,
              rotation: current.rotation + rotationDelta,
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
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Text(annotation.text, style: textStyle),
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
                          scaleX,
                          annotation.pageWidth,
                        ),
                        onPanEnd: (_) => unawaited(_finishTextTransform(index)),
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
                        onPanUpdate: (details) =>
                            _rotateTextFromHandle(index, details.delta.dx),
                        onPanEnd: (_) => unawaited(_finishTextTransform(index)),
                        child: const Icon(Icons.rotate_right, size: 22),
                      ),
                    ),
                ],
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
    widget.book.textAnnotations[index] = current.copyWith(
      width: nextWidth,
      fontSize: (current.fontSize * scaleFactor).clamp(8.0, 144.0).toDouble(),
    );
    _textTransformChanged = true;
    setState(() {});
  }

  void _rotateTextFromHandle(int index, double deltaX) {
    final current = widget.book.textAnnotations[index];
    widget.book.textAnnotations[index] = current.copyWith(
      rotation: current.rotation + deltaX * .01,
    );
    _textTransformChanged = true;
    setState(() {});
  }

  Future<void> _finishTextTransform(int index) async {
    final original = _textTransformStart;
    final changed = _textTransformChanged;
    _textTransformStart = null;
    _textTransformChanged = false;
    if (!changed || original == null) return;
    try {
      await _persistReaderChanges();
    } catch (error) {
      if (index < widget.book.textAnnotations.length) {
        widget.book.textAnnotations[index] = original;
      }
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.insertTextError(error)),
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
    final destinations = widget.flashcardDecks
        .where((deck) => !deck.folder && !deck.archived)
        .toList();
    var selectedDeckId = destinations.firstOrNull?.id;
    var cardType = 'basic';
    try {
      final accepted = await showDialog<bool>(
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
                    DropdownButtonFormField<String>(
                      initialValue: selectedDeckId,
                      decoration: InputDecoration(
                        labelText: AppLocalizations.of(context)!.deckName,
                      ),
                      items: [
                        for (final deck in destinations)
                          DropdownMenuItem(
                            value: deck.id,
                            child: Text(deck.pathIn(widget.flashcardDecks)),
                          ),
                      ],
                      onChanged: (value) =>
                          setDialogState(() => selectedDeckId = value),
                    ),
                  DropdownButtonFormField<String>(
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
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(AppLocalizations.of(context)!.saveButton),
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.flashcardAdded)),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.flashcardSaveError(error),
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
        RegExp(r"[A-Za-z][A-Za-z'-]*").firstMatch(selectedText)?.group(0) ??
        selectedText.trim();
    final controller = TextEditingController(text: selectedWord);
    final term = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.lookupTerm),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.none,
          decoration: InputDecoration(
            labelText: strings.englishTerm,
            hintText: strings.termHint,
          ),
          onSubmitted: (value) => Navigator.pop(dialogContext, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: Text(strings.search),
          ),
        ],
      ),
    );
    final query = term?.trim() ?? '';
    if (query.isEmpty) return;
    if (query.length > 80) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(strings.dictionarySearchPrompt)));
      return;
    }

    if (!RegExp(r"^[A-Za-z][A-Za-z' -]*$").hasMatch(query)) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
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
              definitions.add('Exemplo: $example');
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.dictionaryLookupError(e))),
        );
    }
  }

  Future<void> _ocrComicPage() async {
    if (comicPages.isEmpty) return;
    final entry = comicPages[comicPageIndex];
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
    if (language == null) return;

    try {
      final extension =
          RegExp(
            r'\.(png|jpe?g|webp)$',
            caseSensitive: false,
          ).firstMatch(entry.name)?.group(1) ??
          'png';
      final recognizedText = await recognizeComicImage(
        Uint8List.fromList(entry.content as List<int>),
        language,
        fileExtension: extension,
      );
      if (!mounted) return;
      setState(() {
        recognizedComicText = recognizedText.trim();
        selectedText = recognizedComicText;
        selectedTextIsOcr = recognizedComicText.isNotEmpty;
      });
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(AppLocalizations.of(context)!.recognizedTextTitle),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: SelectableText(
                recognizedText.isEmpty
                    ? AppLocalizations.of(context)!.noTextRecognized
                    : recognizedText,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(AppLocalizations.of(context)!.close),
            ),
          ],
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.ocrPageError(error)),
          ),
        );
      }
    }
  }

  void _showHighlights() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * .72,
        child: StatefulBuilder(
          builder: (sheetContext, setSheetState) => ListView(
            children: [
              ListTile(
                title: Text(
                  _appStrings(context).markedTools,
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              if (widget.book.highlights.isEmpty &&
                  widget.book.textAnnotations.isEmpty &&
                  widget.book.inkStrokes.isEmpty &&
                  widget.book.markups.isEmpty &&
                  widget.book.audioNotes.isEmpty &&
                  widget.book.bookmarks.isEmpty)
                Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(AppLocalizations.of(context)!.noSavedAnnotations),
                ),
              ...widget.book.highlights.asMap().entries.map(
                (entry) => ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Color(entry.value.color),
                  ),
                  title: Text(
                    entry.value.quote,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: entry.value.note.isEmpty
                      ? null
                      : Text(entry.value.note),
                  trailing: Wrap(
                    spacing: 4,
                    children: [
                      IconButton(
                        tooltip: AppLocalizations.of(context)!.jumpToPage,
                        icon: const Icon(Icons.arrow_forward),
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          unawaited(_navigateToSavedHighlight(entry.value));
                        },
                      ),
                      IconButton(
                    tooltip: AppLocalizations.of(context)!
                        .deleteSavedMarkupTooltip,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      final removed = widget.book.highlights.removeAt(
                        entry.key,
                      );
                      if (mounted) setState(() {});
                      if (sheetContext.mounted) setSheetState(() {});
                      try {
                        if (widget.book.ext == 'pdf') {
                          await _rebuildPdf();
                        } else {
                          await widget.onSave();
                        }
                        if (sheetContext.mounted) setSheetState(() {});
                      } catch (error) {
                        widget.book.highlights.insert(entry.key, removed);
                        if (mounted) {
                          setState(() {});
                          if (sheetContext.mounted) setSheetState(() {});
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                AppLocalizations.of(context)!
                                    .deleteMarkupError(error),
                              ),
                            ),
                          );
                        }
                      }
                    },
                  ),
                    ],
                  ),
                ),
              ),
              ...widget.book.markups.asMap().entries.map(
                (entry) => ListTile(
                  leading: Icon(
                    ReaderTool.values
                            .where((tool) => tool.name == entry.value.kind)
                            .firstOrNull
                            ?.icon ??
                        Icons.draw_outlined,
                  ),
                  title: Text(
                    entry.value.text.isEmpty
                        ? (ReaderTool.values
                                  .where(
                                    (tool) => tool.name == entry.value.kind,
                                  )
                                  .firstOrNull
                                  ?.localizedLabel(
                                    AppLocalizations.of(context)!,
                                  ) ??
                              entry.value.kind)
                        : entry.value.text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${AppLocalizations.of(context)!.markupPageLabel(entry.value.page + (widget.book.ext == "pdf" ? 0 : 1))}'
                    '${entry.value.author.isEmpty ? '' : ' · ${entry.value.author}'}'
                    '${entry.value.replies.isEmpty ? '' : ' · ${AppLocalizations.of(context)!.repliesCount(entry.value.replies.length)}'}',
                  ),
                  onTap: () => unawaited(_editMarkup(entry.value)),
                  trailing: Wrap(
                    spacing: 4,
                    children: [
                      IconButton(
                        tooltip: AppLocalizations.of(context)!.jumpToPage,
                        icon: const Icon(Icons.arrow_forward),
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          unawaited(_navigateToSavedPage(entry.value.page));
                        },
                      ),
                      IconButton(
                    tooltip: AppLocalizations.of(context)!
                        .deleteSavedMarkupTooltip,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                          final removed = widget.book.markups.removeAt(
                            entry.key,
                          );
                      if (mounted) setState(() {});
                      if (sheetContext.mounted) setSheetState(() {});
                      try {
                        await _persistReaderChanges();
                        if (sheetContext.mounted) setSheetState(() {});
                      } catch (error) {
                        widget.book.markups.insert(entry.key, removed);
                        if (mounted) {
                          setState(() {});
                          if (sheetContext.mounted) setSheetState(() {});
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                AppLocalizations.of(context)!
                                    .deleteMarkupError(error),
                              ),
                            ),
                          );
                        }
                      }
                    },
                  ),
                    ],
                  ),
                ),
              ),
              ...widget.book.audioNotes.map(
                (note) => ListTile(
                  leading: const Icon(Icons.headphones),
                  title: Text(
                    note.name.isEmpty
                        ? AppLocalizations.of(context)!.toolAudioNote
                        : note.name,
                  ),
                  subtitle: Text(
                    '${AppLocalizations.of(context)!.audioNotePageLabel(note.page + (widget.book.ext == 'pdf' ? 0 : 1))} · ${(note.durationMs / 1000).round()} s',
                  ),
                  trailing: Wrap(
                    spacing: 4,
                    children: [
                      IconButton(
                        tooltip: AppLocalizations.of(context)!.jumpToPage,
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          unawaited(_navigateToSavedPage(note.page));
                        },
                        icon: const Icon(Icons.arrow_forward),
                      ),
                      IconButton(
                        tooltip: AppLocalizations.of(context)!
                            .playAudioNoteTooltip,
                    onPressed: () => unawaited(_playAudioNote(note)),
                    icon: const Icon(Icons.play_arrow),
                  ),
                    ],
                  ),
                ),
              ),
              ...widget.book.bookmarks.map(
                (page) => ListTile(
                  leading: const Icon(Icons.bookmark_outline),
                  title: Text(
                    AppLocalizations.of(context)!.bookmarkPageLabel(
                      page + (widget.book.ext == "pdf" ? 0 : 1),
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    if (widget.book.ext == 'pdf') {
                      pdfController.goToPage(pageNumber: page);
                    } else if (widget.book.ext == 'cbz') {
                      comicController.animateToPage(
                        page,
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOut,
                      );
                    } else if (scroll.hasClients) {
                      final position = _readerScrollPosition;
                      scroll.animateTo(
                        (page * MediaQuery.sizeOf(context).height)
                            .clamp(0.0, position?.maxScrollExtent ?? 0.0)
                            .toDouble(),
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOut,
                      );
                    }
                  },
                ),
              ),
              ...widget.book.inkStrokes.asMap().entries.map(
                (entry) => ListTile(
                  leading: const Icon(Icons.draw_outlined),
                  title: Text(AppLocalizations.of(context)!.freehandWriting),
                  subtitle: Text(
                    AppLocalizations.of(context)!.handwritingPageLabel(
                      entry.value.page + (widget.book.ext == "pdf" ? 0 : 1),
                    ),
                  ),
                  trailing: Wrap(
                    spacing: 4,
                    children: [
                      IconButton(
                        tooltip: AppLocalizations.of(context)!.jumpToPage,
                        icon: const Icon(Icons.arrow_forward),
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          unawaited(_navigateToSavedPage(entry.value.page));
                        },
                      ),
                      IconButton(
                    tooltip: AppLocalizations.of(context)!
                        .deleteHandwritingTooltip,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      final removed = widget.book.inkStrokes.removeAt(
                        entry.key,
                      );
                      if (mounted) setState(() {});
                      if (sheetContext.mounted) setSheetState(() {});
                      try {
                        if (widget.book.ext == 'pdf') {
                          await _rebuildPdf();
                        } else {
                          await widget.onSave();
                        }
                        if (sheetContext.mounted) setSheetState(() {});
                      } catch (error) {
                        widget.book.inkStrokes.insert(entry.key, removed);
                        if (mounted) {
                          setState(() {});
                          if (sheetContext.mounted) setSheetState(() {});
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                AppLocalizations.of(context)!
                                    .deleteHandwritingError(error),
                              ),
                            ),
                          );
                        }
                      }
                    },
                  ),
                    ],
                  ),
                ),
              ),
              ...widget.book.textAnnotations.asMap().entries.map(
                (entry) => ListTile(
                  leading: const Icon(Icons.text_fields),
                  title: Text(
                    entry.value.text,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    AppLocalizations.of(context)!.insertedTextPageLabel(
                      entry.value.page + (widget.book.ext == "pdf" ? 0 : 1),
                    ),
                  ),
                  trailing: Wrap(
                    spacing: 4,
                    children: [
                      IconButton(
                        tooltip: AppLocalizations.of(context)!.jumpToPage,
                        icon: const Icon(Icons.arrow_forward),
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          unawaited(_navigateToSavedPage(entry.value.page));
                        },
                      ),
                      IconButton(
                    tooltip: AppLocalizations.of(context)!
                        .deleteInsertedTextTooltip,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      final removed = widget.book.textAnnotations.removeAt(
                        entry.key,
                      );
                      if (mounted) setState(() {});
                      if (sheetContext.mounted) setSheetState(() {});
                      try {
                        if (widget.book.ext == 'pdf') {
                          await _rebuildPdf();
                        } else {
                          await widget.onSave();
                        }
                        if (sheetContext.mounted) setSheetState(() {});
                      } catch (error) {
                            widget.book.textAnnotations.insert(
                              entry.key,
                              removed,
                            );
                        if (mounted) {
                          setState(() {});
                          if (sheetContext.mounted) setSheetState(() {});
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                AppLocalizations.of(context)!
                                    .deleteInsertedTextError(error),
                              ),
                            ),
                          );
                        }
                      }
                    },
                  ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  List<String> _speechChunks(String value) {
    const limit = 2600;
    final chunks = <String>[];
    var remaining = value.trim();
    while (remaining.isNotEmpty) {
      if (remaining.length <= limit) {
        chunks.add(remaining);
        break;
      }
      var end = remaining.lastIndexOf(RegExp(r'[.!?;:\n]'), limit);
      if (end < (limit * .55).round()) end = remaining.lastIndexOf(' ', limit);
      if (end <= 0) end = limit;
      chunks.add(remaining.substring(0, end + 1).trim());
      remaining = remaining.substring(end + 1).trimLeft();
    }
    return chunks;
  }

  Future<void> _stopSpeaking() async {
    stopReadingRequested = true;
    sleepTimer?.cancel();
    sleepTimer = null;
    currentSpeechChunk = null;
    if (mounted) setState(() => isSpeechPaused = false);
    await tts.stop();
    if (mounted) {
      setState(() {
        isSpeaking = false;
        isSpeechPaused = false;
        currentSpeechChunk = null;
      });
    }
  }

  Future<void> _speak() async {
    final strings = _appStrings(context);
    if (isSpeaking) {
      if (isSpeechPaused) {
        final chunk = currentSpeechChunk;
        if (chunk == null) return;
        try {
          await tts.resume(chunk);
          if (mounted) setState(() => isSpeechPaused = false);
        } catch (error) {
          await tts.stop();
          if (mounted) {
            setState(() {
              isSpeaking = false;
              isSpeechPaused = false;
              currentSpeechChunk = null;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(strings.startReadAloudError(error))),
            );
          }
        }
      } else {
        if (mounted) setState(() => isSpeechPaused = true);
        try {
          await tts.pause();
        } catch (error) {
          if (mounted) {
            setState(() => isSpeechPaused = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(strings.startReadAloudError(error))),
            );
          }
        }
      }
      return;
    }

    var content = selectedText.trim();
    try {
      if (content.isEmpty && widget.book.ext == 'pdf') {
        final pageNumber = (pdfController.pageNumber ?? 1).clamp(
          1,
          pdfController.pageCount,
        );
        content =
            (await pdfController.pages[pageNumber - 1].loadStructuredText())
                .fullText
                .trim();
      } else if (content.isEmpty && widget.book.ext == 'cbz') {
        content = recognizedComicText.trim();
      } else if (content.isEmpty) {
        content = text.trim();
      }
      if (content.isEmpty) {
        final message = widget.book.ext == 'cbz'
            ? strings.ocrForReadAloudHint
            : strings.noReadableTextFound;
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(message)));
        }
        return;
      }

      stopReadingRequested = false;
      currentSpeechChunk = null;
      if (mounted) {
        setState(() {
          isSpeaking = true;
          isSpeechPaused = false;
        });
      }
      await tts.setSpeechRate(speechRate);
      for (final chunk in _speechChunks(content)) {
        if (stopReadingRequested) break;
        currentSpeechChunk = chunk;
        await tts.speak(chunk, waitForCompletion: true);
        if (stopReadingRequested) break;
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.startReadAloudError(error))),
        );
      }
    } finally {
      currentSpeechChunk = null;
      if (mounted) {
        setState(() {
          isSpeaking = false;
          isSpeechPaused = false;
        });
      }
    }
  }

  Future<void> _voiceSettings() async {
    double value = speechRate;
    await showDialog<void>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, setDialog) => AlertDialog(
          title: Text(AppLocalizations.of(context)!.readAloudSpeedTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Slider(
                value: value,
                min: .25,
                max: .75,
                divisions: 10,
                label: '${(value * 100).round()}%',
                onChanged: (v) => setDialog(() => value = v),
              ),
              Text(
                AppLocalizations.of(context)!
                    .normalSpeechSpeed((value * 100).round()),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(d),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            FilledButton(
              onPressed: () {
                setState(() => speechRate = value);
                Navigator.pop(d);
              },
              child: Text(AppLocalizations.of(context)!.saveButton),
            ),
          ],
        ),
      ),
    );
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
    if (mins == null) return;
    sleepTimer?.cancel();
    if (mins == 0) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.timerDisabled)),
        );
      return;
    }
    sleepTimer = Timer(Duration(minutes: mins), () {
      _stopSpeaking();
    });
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(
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
    if (scroll.hasClients) {
      final position = _readerScrollPosition;
      if (position == null) return;
      final target =
          position.maxScrollExtent * (textSearchMatches[next] / text.length);
      scroll.animateTo(
        target.clamp(0.0, position.maxScrollExtent),
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      );
    }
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
    final count = isPdf
        ? (pdfTextSearcher.totalMatchCount ?? pdfTextSearcher.matches.length)
        : textSearchMatches.length;
    final current = isPdf
        ? (pdfTextSearcher.currentIndex ?? -1) + 1
        : textSearchIndex + 1;
    final message = isPdf && pdfTextSearcher.isSearching
        ? 'Pesquisando PDF · $count encontrados'
        : count == 0
        ? AppLocalizations.of(context)!.noSearchMatches
        : AppLocalizations.of(context)!.occurrenceCounter(current, count);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
      child: Row(
        children: [
          const Icon(Icons.search, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message, style: Theme.of(context).textTheme.bodySmall),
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
    final strings = _appStrings(context);
    final controller = TextEditingController(text: activeSearchQuery);
    final query = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.searchInBook),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: strings.wordOrPhrase),
          onSubmitted: (value) => Navigator.pop(dialogContext, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: Text(strings.search),
          ),
        ],
      ),
    );
    final value = query?.trim() ?? '';
    if (value.isEmpty || !mounted) return;

    if (widget.book.ext == 'pdf') {
      if (!pdfController.isReady) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.pdfLoading)));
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
          .showSnackBar(SnackBar(content: Text(strings.bookHasNoText)));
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
          .showSnackBar(SnackBar(content: Text(strings.noSearchMatches)));
    } else {
      _goToTextMatch(0);
    }
  }
}
