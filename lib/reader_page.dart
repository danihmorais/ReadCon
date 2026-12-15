// ignore_for_file: curly_braces_in_flow_control_structures

part of 'main.dart';

class ReaderPage extends StatefulWidget {
  const ReaderPage({
    super.key,
    required this.book,
    required this.onSave,
    this.preferences = const AppPreferences(),
    this.onPreferencesChanged = _ignoreAppearancePreferenceChange,
    required this.onMinute,
  });
  final Book book;
  final Future<void> Function() onSave;
  final AppPreferences preferences;
  final Future<void> Function(AppPreferences) onPreferencesChanged;
  final VoidCallback onMinute;
  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> with WidgetsBindingObserver {
  bool stylusMode = false;
  bool insertTextMode = false;
  bool isSpeaking = false;
  ReaderTool? activeTool;
  final GlobalKey _snapshotBoundaryKey = GlobalKey();
  int pdfRevision = 0;
  Future<void>? _pdfRebuildInFlight;
  bool _pdfRebuildRequested = false;
  final tts = ReadConTts();
  late Uint8List bytes;
  late String text;
  late List<ArchiveFile> comicPages;
  final scroll = ScrollController();
  final comicController = PageController();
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
  int comicPageIndex = 0;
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
  int? selectedMarkupIndex;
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
    WidgetsBinding.instance.addObserver(this);
    SharedPreferences.getInstance().then((prefs) {
      if (mounted)
        setState(
          () =>
              stylusMode = prefs.getBool('readcon_stylus_highlighter') ?? false,
        );
    });
    pdfController = PdfViewerController();
    pdfTextSearcher = PdfTextSearcher(pdfController)
      ..addListener(_onPdfSearchChanged);
    readingTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => widget.onMinute(),
    );
    bytes = base64Decode(widget.book.data);
    text = utf8.decode(bytes, allowMalformed: true);
    comicPages = [];
    if (widget.book.ext == 'epub' || widget.book.ext == 'cbz') {
      try {
        final archive = ZipDecoder().decodeBytes(bytes);
        if (widget.book.ext == 'cbz') {
          comicPages =
              archive.files
                  .where(
                    (f) =>
                        f.isFile &&
                        RegExp(
                          r'\.(png|jpe?g|webp|gif)$',
                          caseSensitive: false,
                        ).hasMatch(f.name),
                  )
                  .toList()
                ..sort((a, b) => a.name.compareTo(b.name));
        } else {
          text = archive.files
              .where(
                (f) =>
                    f.isFile &&
                    (f.name.endsWith('.xhtml') || f.name.endsWith('.html')),
              )
              .map(
                (f) =>
                    utf8.decode(f.content as List<int>, allowMalformed: true),
              )
              .join('\n');
        }
      } catch (_) {}
    }
    text = text
        .replaceAll(
          RegExp(r'<(script|style)[^>]*>[\s\S]*?</\1>', caseSensitive: false),
          ' ',
        )
        .replaceAll(RegExp(r'<[^>]+>'), ' ')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final position = _readerScrollPosition;
      if (position != null) {
        scroll.jumpTo(position.maxScrollExtent * widget.book.progress);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    readingTimer?.cancel();
    sleepTimer?.cancel();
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
    if (state != AppLifecycleState.resumed && _isRecordingAudio) {
      unawaited(_stopAudioRecording());
    }
  }

  void _setReaderState(VoidCallback update) => setState(update);

  String? get _readerFontFamily =>
      widget.preferences.readerFontFamily == 'system'
      ? null
      : widget.preferences.readerFontFamily;

  Future<void> _updateReaderPreferences(AppPreferences value) async {
    try {
      await widget.onPreferencesChanged(value);
    } catch (error) {
      if (mounted) {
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
      preferences: widget.preferences,
      onChanged: widget.onPreferencesChanged,
    ),
  );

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

  void _clearTextSelection() {
    selectedText = '';
    selectionStart = null;
    selectionEnd = null;
    selectedPdfBoxes = [];
    selectedTextIsOcr = false;
  }

  Future<void> _toggleStylusMode() async {
    setState(() {
      activeTool = null;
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
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('readcon_stylus_highlighter', stylusMode);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            stylusMode
                ? 'Escrita livre ativada. Use a S Pen sobre a página; toque com o dedo para virar.'
                : 'Escrita livre desativada.',
          ),
        ),
      );
    }
  }

  Future<void> _toggleTextInsertionMode() async {
    setState(() {
      activeTool = null;
      activeMarkupPoints = null;
      activeMarkupPage = null;
      insertTextMode = !insertTextMode;
      if (insertTextMode) {
        stylusMode = false;
        _clearTextSelection();
      }
      activeInkPoints = null;
      inkPointerId = null;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('readcon_stylus_highlighter', stylusMode);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            insertTextMode
                ? 'Toque no local da página em que deseja inserir o texto.'
                : 'Inserção de texto desativada.',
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
          SnackBar(content: Text('Não foi possível desfazer o traço: $error')),
        );
      }
    }
  }

  ScrollPosition? get _readerScrollPosition =>
      scroll.hasClients ? scroll.positions.first : null;

  int _currentInkPage(Size size) {
    if (widget.book.ext == 'cbz') return comicPageIndex;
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
    final documentY = (_readerScrollPosition?.pixels ?? 0.0) + position.dy;
    return area.height > 0 ? (documentY / area.height).floor() : 0;
  }

  double _virtualPageY(Offset position, Size area, int page) {
    final documentY = (_readerScrollPosition?.pixels ?? 0.0) + position.dy;
    return (documentY - page * area.height).clamp(0.0, area.height).toDouble();
  }

  bool _isStylus(PointerEvent event) =>
      event.kind == PointerDeviceKind.stylus ||
      event.kind == PointerDeviceKind.invertedStylus;

  void _pointerDown(PointerDownEvent event, Size area, {int? pageNumber}) {
    if (activeTool != null && _usesMarkupGestures(activeTool!)) {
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
    if (stylusMode && _isStylus(event)) {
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
    if (activeTool != null &&
        _usesMarkupGestures(activeTool!) &&
        activeMarkupPoints != null) {
      final point = _normalizedMarkupPoint(event.localPosition, area);
      if (activeTool == ReaderTool.ink ||
          activeTool == ReaderTool.highlighter ||
          activeTool == ReaderTool.signature ||
          activeTool == ReaderTool.polyLine ||
          activeTool == ReaderTool.lassoSelect) {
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
    if (event.pointer == fingerPointerId &&
        fingerDownPosition != null &&
        (event.localPosition - fingerDownPosition!).distance > 12) {
      fingerPointerId = null;
      fingerDownPosition = null;
    }
  }

  void _pointerUp(PointerUpEvent event, Size area, {int? pageNumber}) {
    if (activeTool != null &&
        _usesMarkupGestures(activeTool!) &&
        activeMarkupPoints != null) {
      final points = List<Offset>.of(activeMarkupPoints!);
      final tool = activeTool!;
      final page = activeMarkupPage;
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
        _isStylus(event) &&
        event.pointer == inkPointerId &&
        activeInkPoints != null) {
      final modeler = InkStrokeModeler();
      for (final point in activeInkPoints!) {
        modeler.addPoint(point);
      }
      final stroke = InkStroke(page: inkPage, points: modeler.optimizedPath);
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
        } catch (error) {
          widget.book.inkStrokes.remove(stroke);
          if (mounted) {
            setState(() {});
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Não foi possível salvar a escrita: $error'),
              ),
            );
          }
        }
      }();
      return;
    }

    if (event.kind == PointerDeviceKind.touch &&
        event.pointer == fingerPointerId &&
        fingerDownPosition != null &&
        (event.localPosition - fingerDownPosition!).distance <= 12) {
      _turnPageByFinger(event.localPosition, area);
    }
    fingerPointerId = null;
    fingerDownPosition = null;
  }

  void _pointerCancel(PointerCancelEvent event) {
    activeMarkupPoints = null;
    activeMarkupPage = null;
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
    ReaderTool.eraser,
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

  Future<void> _activateTool(ReaderTool tool) async {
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
              content: Text('Não foi possível salvar o marcador: $error'),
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
                  ? 'Marcador adicionado à página ${page + (widget.book.ext == 'pdf' ? 0 : 1)}.'
                  : 'Marcador removido.',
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
          SnackBar(
            content: Text(
              'A inserção de imagem está disponível em páginas PDF.',
            ),
          ),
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
      _deactivateMarkupTool();
      await _toggleTextInsertionMode();
      return;
    }
    if ({
      ReaderTool.textHighlight,
      ReaderTool.textUnderline,
      ReaderTool.textSquiggly,
      ReaderTool.textStrike,
    }.contains(tool)) {
      _deactivateMarkupTool();
      await _addTextMarkup(tool);
      return;
    }
    if (tool == ReaderTool.textCleaner) {
      _deactivateMarkupTool();
      await _clearCurrentTextMarkups();
      return;
    }
    setState(() {
      activeTool = tool == ReaderTool.pan ? null : tool;
      stylusMode = false;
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
                    ReaderTool.eraser,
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
                    ReaderTool.text,
                    ReaderTool.callout,
                    ReaderTool.textHighlight,
                    ReaderTool.textUnderline,
                    ReaderTool.textSquiggly,
                    ReaderTool.textStrike,
                    ReaderTool.textCleaner,
                    ReaderTool.note,
                    ReaderTool.pin,
                    ReaderTool.markupLibrary,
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
                    ReaderTool.signature,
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

  void _turnPageByFinger(Offset tap, Size area) {
    final step = tap.dx < area.width * .35 ? -1 : 1;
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
    return Scaffold(
      backgroundColor: widget.preferences.readerBackground.color,
      appBar: AppBar(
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
            tooltip: _appStrings(context).decreaseText,
            onPressed: () => unawaited(
              _updateReaderPreferences(
                widget.preferences.copyWith(
                  readerFontSize: (widget.preferences.readerFontSize - 1)
                      .clamp(14, 34)
                      .toDouble(),
                ),
              ),
            ),
            icon: const Icon(Icons.text_decrease),
          ),
          IconButton(
            tooltip: _appStrings(context).increaseText,
            onPressed: () => unawaited(
              _updateReaderPreferences(
                widget.preferences.copyWith(
                  readerFontSize: (widget.preferences.readerFontSize + 1)
                      .clamp(14, 34)
                      .toDouble(),
                ),
              ),
            ),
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
                    const Text('Escrever à mão livre'),
                  ],
                ),
              ),
              if (stylusMode)
                const PopupMenuItem(
                  value: 'undo-ink',
                  child: Text('Desfazer último traço'),
                ),
              if (isSpeaking)
                const PopupMenuItem(
                  value: 'stop',
                  child: Text('Parar leitura'),
                ),
              const PopupMenuItem(value: 'tts', child: Text('Ler em voz alta')),
              const PopupMenuItem(
                value: 'voice',
                child: Text('Velocidade da voz'),
              ),
              const PopupMenuItem(
                value: 'sleep',
                child: Text('Temporizador de leitura'),
              ),
              const PopupMenuItem(
                value: 'note',
                child: Text('Anotação do livro'),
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
                    title: const Text('Anotação do livro'),
                    content: TextField(controller: c, maxLines: 5),
                    actions: [
                      FilledButton(
                        onPressed: () async {
                          widget.book.note = c.text;
                          await widget.onSave();
                          if (d.mounted) Navigator.pop(d);
                        },
                        child: const Text('Salvar'),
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
      body: LayoutBuilder(
        builder: (context, constraints) {
          final reader = isPdf
              ? PdfViewer.data(
                  bytes,
                  key: ValueKey<int>(pdfRevision),
                  sourceName: widget.book.name,
                  controller: pdfController,
                  params: PdfViewerParams(
                    pagePaintCallbacks: [
                      pdfTextSearcher.pageTextMatchPaintCallback,
                    ],
                    pageOverlaysBuilder: (overlayContext, pageRect, page) {
                      final pageHasMarkups = widget.book.markups.any(
                        (markup) => markup.page == page.pageNumber,
                      );
                      final acceptsPointerInput =
                          stylusMode ||
                          insertTextMode ||
                          (activeTool != null &&
                              _usesMarkupGestures(activeTool!));
                      if (!acceptsPointerInput && !pageHasMarkups)
                        return const [];
                      final area = pageRect.size;
                      return [
                        Positioned.fill(
                          child: Stack(
                            children: [
                              IgnorePointer(
                                child: CustomPaint(
                                  painter: _InkPainter(
                                    strokes: const [],
                                    page: page.pageNumber,
                                    active:
                                        activeInkPoints == null ||
                                            inkPage != page.pageNumber
                                        ? null
                                        : InkStroke(
                                            page: inkPage,
                                            points: activeInkPoints!,
                                          ),
                                  ),
                                ),
                              ),
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: CustomPaint(
                                    painter: _MarkupPainter(
                                      markups: widget.book.markups,
                                      page: page.pageNumber,
                                      active:
                                          activeMarkupPoints == null ||
                                              activeMarkupPage !=
                                                  page.pageNumber
                                          ? null
                                          : BookMarkup(
                                              page: page.pageNumber,
                                              kind: activeTool?.name ?? 'ink',
                                              points: activeMarkupPoints!,
                                              color:
                                                  activeTool ==
                                                      ReaderTool.highlighter
                                                  ? 0x66ffeb3b
                                                  : 0xff185d9b,
                                            ),
                                    ),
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
                            ],
                          ),
                        ),
                      ];
                    },
                    textSelectionParams: PdfTextSelectionParams(
                      onTextSelectionChange: (selection) async {
                        if (!selection.hasSelectedText) {
                          if (mounted) {
                            setState(() {
                              selectedText = '';
                              selectedPdfBoxes = [];
                              selectedTextIsOcr = false;
                            });
                          }
                          return;
                        }
                        final quote = (await selection.getSelectedText())
                            .trim();
                        final ranges = await selection.getSelectedTextRanges();
                        final boxes = <PdfHighlightBox>[];
                        for (final range in ranges) {
                          if (range.pageNumber < 1 ||
                              range.pageNumber > pdfController.pages.length)
                            continue;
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
                        if (mounted) {
                          setState(() {
                            selectedText = quote;
                            selectedPdfBoxes = boxes;
                            selectedTextIsOcr = false;
                          });
                        }
                      },
                    ),
                  ),
                )
              : widget.book.ext == 'cbz'
              ? PageView.builder(
                  controller: comicController,
                  physics: stylusMode || insertTextMode
                      ? const NeverScrollableScrollPhysics()
                      : null,
                  itemCount: comicPages.length,
                  itemBuilder: (pageContext, index) => LayoutBuilder(
                    builder: (pageContext, pageConstraints) {
                      final area = Size(
                        pageConstraints.maxWidth,
                        pageConstraints.maxHeight,
                      );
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
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          if (stylusMode ||
                              insertTextMode ||
                              (activeTool != null &&
                                  _usesMarkupGestures(activeTool!)))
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
                                          kind: activeTool?.name ?? 'ink',
                                          points: activeMarkupPoints!,
                                          color:
                                              activeTool ==
                                                  ReaderTool.highlighter
                                              ? 0x66ffeb3b
                                              : 0xff185d9b,
                                        ),
                                ),
                              ),
                            ),
                          ),
                          ...pageNotes.map(
                            (annotation) =>
                                _positionTextAnnotation(annotation, area),
                          ),
                          if (stylusMode ||
                              insertTextMode ||
                              (activeTool != null &&
                                  _usesMarkupGestures(activeTool!)))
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
                                onPointerUp: (event) =>
                                    _pointerUp(event, area, pageNumber: index),
                                onPointerCancel: _pointerCancel,
                                child: const SizedBox.expand(),
                              ),
                            ),
                        ],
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
                      widget.book.progress = (index + 1) / comicPages.length;
                      widget.onSave();
                    }
                  },
                )
              : NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (notification.metrics.maxScrollExtent > 0) {
                      widget.book.progress =
                          (notification.metrics.pixels /
                                  notification.metrics.maxScrollExtent)
                              .clamp(0.0, 1.0);
                      if (notification is ScrollEndNotification)
                        widget.onSave();
                    }
                    return false;
                  },
                  child: ListView(
                    controller: scroll,
                    physics: stylusMode || insertTextMode
                        ? const NeverScrollableScrollPhysics()
                        : null,
                    padding: const EdgeInsets.fromLTRB(26, 28, 26, 100),
                    children: [
                      Text(
                        widget.book.name.replaceAll(RegExp(r'\.[^.]+$'), ''),
                        style: TextStyle(
                          fontSize: widget.preferences.readerFontSize + 8,
                          fontFamily: _readerFontFamily,
                          color: widget.preferences.readerBackground.foreground,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 26),
                      SelectableText.rich(
                        TextSpan(
                          style: TextStyle(
                            fontSize: widget.preferences.readerFontSize,
                            height: widget.preferences.readerLineSpacing,
                            fontFamily: _readerFontFamily,
                            color:
                                widget.preferences.readerBackground.foreground,
                          ),
                          children: _textSpans(),
                        ),
                        onSelectionChanged: (selection, cause) {
                          if (selection.isValid &&
                              !selection.isCollapsed &&
                              selection.start >= 0 &&
                              selection.end <= text.length) {
                            setState(() {
                              selectionStart = selection.start;
                              selectionEnd = selection.end;
                              selectedText = text
                                  .substring(selection.start, selection.end)
                                  .trim();
                              selectedTextIsOcr = false;
                            });
                          }
                        },
                      ),
                    ],
                  ),
                );

          if (isPdf || widget.book.ext == 'cbz') {
            return RepaintBoundary(key: _snapshotBoundaryKey, child: reader);
          }

          final area = constraints.biggest;
          return RepaintBoundary(
            key: _snapshotBoundaryKey,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (stylusMode ||
                    insertTextMode ||
                    (activeTool != null && _usesMarkupGestures(activeTool!)))
                  IgnorePointer(child: reader)
                else
                  reader,
                Positioned.fill(
                  child: IgnorePointer(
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
                        final visibleNotes = widget.book.textAnnotations.where(
                          (annotation) =>
                              annotation.page >= firstPage - 1 &&
                              annotation.page <= firstPage + 2,
                        );
                        return Stack(
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _VirtualPageInkPainter(
                                  strokes: widget.book.inkStrokes,
                                  active: activeInkPoints == null
                                      ? null
                                      : InkStroke(
                                          page: inkPage,
                                          points: activeInkPoints!,
                                        ),
                                  firstPage: firstPage,
                                  pageHeight: area.height,
                                  pageOffset: pageOffset,
                                ),
                              ),
                            ),
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _VirtualPageMarkupPainter(
                                  markups: widget.book.markups,
                                  active:
                                      activeMarkupPoints == null ||
                                          activeMarkupPage == null
                                      ? null
                                      : BookMarkup(
                                          page: activeMarkupPage ?? inkPage,
                                          kind: activeTool?.name ?? 'ink',
                                          points: activeMarkupPoints!,
                                          color:
                                              activeTool ==
                                                  ReaderTool.highlighter
                                              ? 0x66ffeb3b
                                              : 0xff185d9b,
                                        ),
                                  firstPage: firstPage,
                                  pageHeight: area.height,
                                  pageOffset: pageOffset,
                                ),
                              ),
                            ),
                            ...visibleNotes.map(
                              (annotation) => _positionTextAnnotation(
                                annotation,
                                area,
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
                ),
                if (stylusMode ||
                    insertTextMode ||
                    (activeTool != null && _usesMarkupGestures(activeTool!)))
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
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (activeSearchQuery.isNotEmpty) _searchStatusBar(isPdf),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
                          activeTool?.localizedLabel(strings) ?? strings.tools,
                        ),
                      ),
                    ),
                    for (final tool in ReaderTool.values)
                      if (widget.preferences.favoriteReaderTools.contains(
                        tool.name,
                      ))
                        IconButton(
                          tooltip: tool.localizedLabel(strings),
                          onPressed: () => _activateTool(tool),
                          color: activeTool == tool
                              ? Theme.of(context).colorScheme.primary
                              : null,
                          icon: Icon(tool.icon),
                        ),
                    if (_canHighlightSelection)
                      TextButton.icon(
                        onPressed: _addHighlight,
                        icon: const Icon(Icons.edit_note),
                        label: Text(strings.highlight),
                      ),
                    if (selectedText.isNotEmpty)
                      IconButton(
                        tooltip: strings.translateWord,
                        onPressed: _translateSelection,
                        icon: const Icon(Icons.translate),
                      ),
                    if (selectedText.isNotEmpty)
                      IconButton(
                        tooltip: strings.dictionaryLookup,
                        onPressed: _lookupTerm,
                        icon: const Icon(Icons.menu_book_outlined),
                      ),
                    if (selectedText.isNotEmpty)
                      IconButton(
                        tooltip: 'Criar flashcard com o trecho',
                        onPressed: _addFlashcard,
                        icon: const Icon(Icons.style_outlined),
                      ),
                    TextButton.icon(
                      onPressed: _toggleStylusMode,
                      icon: Icon(
                        stylusMode ? Icons.edit_off : Icons.draw_outlined,
                      ),
                      label: Text(
                        stylusMode ? strings.finishWriting : strings.write,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _toggleTextInsertionMode,
                      icon: Icon(
                        insertTextMode ? Icons.close : Icons.text_fields,
                      ),
                      label: Text(
                        insertTextMode
                            ? strings.cancelText
                            : strings.insertText,
                      ),
                    ),
                    IconButton(
                      tooltip: strings.stopReading,
                      onPressed: isSpeaking ? _stopSpeaking : null,
                      icon: const Icon(Icons.stop_circle_outlined),
                    ),
                    IconButton(
                      tooltip: strings.readSelectionOrPage,
                      onPressed: _speak,
                      icon: const Icon(Icons.volume_up_outlined),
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
    );
  }

  List<InlineSpan> _textSpans() {
    final marks = [...widget.book.highlights]
      ..sort((a, b) => a.start.compareTo(b.start));
    final boundaries = <int>{0, text.length};
    for (final mark in marks) {
      boundaries.add(mark.start.clamp(0, text.length));
      boundaries.add(mark.end.clamp(0, text.length));
    }
    for (final match in textSearchMatches) {
      boundaries.add(match.clamp(0, text.length));
      boundaries.add((match + activeSearchQuery.length).clamp(0, text.length));
    }

    final positions = boundaries.toList()..sort();
    final spans = <InlineSpan>[];
    for (var i = 0; i < positions.length - 1; i++) {
      final start = positions[i];
      final end = positions[i + 1];
      if (end <= start) continue;

      BookHighlight? savedMark;
      for (final mark in marks) {
        if (mark.start <= start && mark.end >= end && mark.end > mark.start) {
          savedMark = mark;
        }
      }
      final matchIndex = textSearchMatches.indexWhere(
        (match) => match <= start && match + activeSearchQuery.length >= end,
      );
      final isCurrentMatch = matchIndex >= 0 && matchIndex == textSearchIndex;
      final searchColor = isCurrentMatch
          ? const Color(0xffffab91)
          : const Color(0xffffe082);
      spans.add(
        TextSpan(
          text: text.substring(start, end),
          style: TextStyle(
            backgroundColor: isCurrentMatch
                ? searchColor
                : matchIndex >= 0
                ? searchColor
                : savedMark == null
                ? null
                : Color(savedMark.color),
            decoration: savedMark == null ? null : TextDecoration.underline,
            decorationColor: savedMark == null ? null : Color(savedMark.color),
            decorationThickness: savedMark == null ? null : 3,
          ),
        ),
      );
    }
    if (spans.isEmpty) spans.add(TextSpan(text: text));
    return spans;
  }

  Future<void> _insertTextAt(
    Offset position,
    Size area, {
    int? pageNumber,
  }) async {
    final controller = TextEditingController();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Inserir texto na página'),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 2,
          maxLines: 6,
          decoration: InputDecoration(
            hintText: 'Digite o texto que deseja inserir',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Inserir'),
          ),
        ],
      ),
    );
    final value = controller.text.trim();
    controller.dispose();
    if (accepted != true || value.isEmpty || !mounted) return;

    late final BookTextAnnotation annotation;
    if (widget.book.ext == 'pdf') {
      final number = (pageNumber ?? pdfController.pageNumber ?? 1)
          .clamp(1, pdfController.pages.length)
          .toInt();
      final page = pdfController.pages[number - 1];
      annotation = BookTextAnnotation(
        page: number,
        pageWidth: page.width,
        pageHeight: page.height,
        x: (position.dx / area.width * page.width)
            .clamp(0.0, page.width)
            .toDouble(),
        y: (position.dy / area.height * page.height)
            .clamp(0.0, page.height)
            .toDouble(),
        width: (page.width * .58).clamp(80.0, page.width).toDouble(),
        fontSize: 16,
        text: value,
      );
    } else {
      final isComic = widget.book.ext == 'cbz';
      final number = isComic
          ? (pageNumber ?? comicPageIndex)
          : _virtualPageAt(position, area);
      final y = isComic ? position.dy : _virtualPageY(position, area, number);
      annotation = BookTextAnnotation(
        page: number,
        pageWidth: area.width,
        pageHeight: area.height,
        x: position.dx.clamp(0.0, area.width).toDouble(),
        y: y.clamp(0.0, area.height).toDouble(),
        width: area.width * .58,
        fontSize: 18,
        text: value,
      );
    }

    widget.book.textAnnotations.add(annotation);
    try {
      if (widget.book.ext == 'pdf') {
        await _rebuildPdf();
      } else {
        await widget.onSave();
      }
      if (mounted) setState(() {});
    } catch (error) {
      widget.book.textAnnotations.remove(annotation);
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível inserir o texto: $error')),
        );
      }
    }
  }

  Widget _positionTextAnnotation(
    BookTextAnnotation annotation,
    Size area, {
    double topOffset = 0,
  }) {
    final scaleX = area.width / annotation.pageWidth;
    final scaleY = area.height / annotation.pageHeight;
    return Positioned(
      left: annotation.x * scaleX,
      top: annotation.y * scaleY + topOffset,
      width: (annotation.width * scaleX).clamp(40.0, area.width).toDouble(),
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0x22ffeb3b),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: Text(
              annotation.text,
              style: TextStyle(
                color: Color(annotation.color),
                fontSize: (annotation.fontSize * scaleY)
                    .clamp(10.0, 32.0)
                    .toDouble(),
                height: 1.2,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _addFlashcard() async {
    if (selectedText.isEmpty) return;
    final question = TextEditingController();
    final answer = TextEditingController(text: selectedText);
    final accepted = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Novo flashcard'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: question,
              decoration: const InputDecoration(labelText: 'Pergunta'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: answer,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Resposta'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    if (accepted != true ||
        question.text.trim().isEmpty ||
        answer.text.trim().isEmpty)
      return;
    widget.book.flashcards.add(
      BookFlashcard(front: question.text.trim(), back: answer.text.trim()),
    );
    await widget.onSave();
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Flashcard adicionado ao livro.')),
      );
  }

  String _translationLanguageName(TranslateLanguage language) {
    final strings = _appStrings(context);
    final names = strings.localeName == 'en'
        ? const <String, String>{
            'arabic': 'Arabic',
            'chinese': 'Chinese',
            'dutch': 'Dutch',
            'english': 'English',
            'french': 'French',
            'german': 'German',
            'greek': 'Greek',
            'hindi': 'Hindi',
            'indonesian': 'Indonesian',
            'italian': 'Italian',
            'japanese': 'Japanese',
            'korean': 'Korean',
            'polish': 'Polish',
            'portuguese': 'Portuguese',
            'russian': 'Russian',
            'spanish': 'Spanish',
            'swedish': 'Swedish',
            'thai': 'Thai',
            'turkish': 'Turkish',
            'ukrainian': 'Ukrainian',
            'vietnamese': 'Vietnamese',
          }
        : const <String, String>{
            'arabic': 'Árabe',
            'chinese': 'Chinês',
            'dutch': 'Holandês',
            'english': 'Inglês',
            'french': 'Francês',
            'german': 'Alemão',
            'greek': 'Grego',
            'hindi': 'Hindi',
            'indonesian': 'Indonésio',
            'italian': 'Italiano',
            'japanese': 'Japonês',
            'korean': 'Coreano',
            'polish': 'Polonês',
            'portuguese': 'Português',
            'russian': 'Russo',
            'spanish': 'Espanhol',
            'swedish': 'Sueco',
            'thai': 'Tailandês',
            'turkish': 'Turco',
            'ukrainian': 'Ucraniano',
            'vietnamese': 'Vietnamita',
          };
    final label = language.name;
    return names[label] ?? '${label[0].toUpperCase()}${label.substring(1)}';
  }

  Future<void> _translateSelection() async {
    final strings = _appStrings(context);
    final original = selectedText.trim();
    if (original.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.selectionRequired)));
      return;
    }

    var sourceLanguage = TranslateLanguage.english;
    var targetLanguage = TranslateLanguage.portuguese;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(strings.translateWord),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<TranslateLanguage>(
                initialValue: sourceLanguage,
                isExpanded: true,
                decoration: InputDecoration(labelText: strings.sourceLanguage),
                items: _availableTranslationLanguages()
                    .map(
                      (language) => DropdownMenuItem(
                        value: language,
                        child: Text(_translationLanguageName(language)),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null)
                    setDialogState(() => sourceLanguage = value);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<TranslateLanguage>(
                initialValue: targetLanguage,
                isExpanded: true,
                decoration: InputDecoration(labelText: strings.targetLanguage),
                items: _availableTranslationLanguages()
                    .map(
                      (language) => DropdownMenuItem(
                        value: language,
                        child: Text(_translationLanguageName(language)),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null)
                    setDialogState(() => targetLanguage = value);
                },
              ),
              const SizedBox(height: 12),
              Text(strings.onDeviceTranslationHint),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(strings.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(strings.translate),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    if (sourceLanguage == targetLanguage) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(strings.chooseDifferentLanguages)));
      return;
    }

    final usesGitHubModel =
        (sourceLanguage == TranslateLanguage.english &&
            targetLanguage == TranslateLanguage.portuguese) ||
        (sourceLanguage == TranslateLanguage.portuguese &&
            targetLanguage == TranslateLanguage.english);
    if (Platform.isWindows && !usesGitHubModel) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.windowsTranslationUnavailable)),
      );
      return;
    }

    OnDeviceTranslator? translator;
    try {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.preparingTranslation)));
      final translated = usesGitHubModel
          ? await TranslationModelStore.instance.translate(
              source: sourceLanguage == TranslateLanguage.english ? 'en' : 'pt',
              target: targetLanguage == TranslateLanguage.english ? 'en' : 'pt',
              text: original,
            )
          : await _translateWithMlKit(
              sourceLanguage,
              targetLanguage,
              original,
              (value) => translator = value,
            );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            strings.translatedFromTo(
              _translationLanguageName(sourceLanguage),
              _translationLanguageName(targetLanguage),
            ),
          ),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(child: SelectableText(translated)),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Clipboard.setData(ClipboardData(text: translated)),
              child: const Text('Copiar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(strings.close),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.translationError(e.toString()))),
        );
    } finally {
      await translator?.close();
    }
  }

  List<TranslateLanguage> _availableTranslationLanguages() => Platform.isWindows
      ? const [TranslateLanguage.english, TranslateLanguage.portuguese]
      : TranslateLanguage.values;

  Future<String> _translateWithMlKit(
    TranslateLanguage sourceLanguage,
    TranslateLanguage targetLanguage,
    String text,
    void Function(OnDeviceTranslator) onCreated,
  ) async {
    final translator = OnDeviceTranslator(
      sourceLanguage: sourceLanguage,
      targetLanguage: targetLanguage,
    );
    onCreated(translator);
    return translator.translateText(text);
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pesquise uma palavra ou expressão curta.'),
          ),
        );
      return;
    }

    if (!RegExp(r"^[A-Za-z][A-Za-z' -]*$").hasMatch(query)) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Informe um termo em inglês usando letras, espaços ou hífen.',
            ),
          ),
        );
      return;
    }

    final client = HttpClient();
    try {
      final uri = Uri.https(
        'api.dictionaryapi.dev',
        '/api/v2/entries/en/$query',
      );
      final request = await client
          .getUrl(uri)
          .timeout(const Duration(seconds: 12));
      final response = await request.close().timeout(
        const Duration(seconds: 12),
      );
      final body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 12));
      if (response.statusCode == 404) {
        if (mounted) {
          await showDialog<void>(
            context: context,
            builder: (d) => AlertDialog(
              title: Text(query),
              content: const Text(
                'Nenhuma definição foi encontrada no dicionário inglês. Verifique a grafia ou tente pesquisar uma palavra isolada.',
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
        return;
      }
      if (response.statusCode != 200)
        throw HttpException('O dicionário respondeu ${response.statusCode}.');
      final decoded = jsonDecode(body);
      final entries = decoded is List ? decoded : const [];
      final definitions = <String>[];
      for (final entry in entries) {
        final phonetic = entry['phonetic']?.toString();
        if (phonetic != null && phonetic.isNotEmpty)
          definitions.add('Pronúncia: $phonetic');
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
          ? 'Nenhuma definição disponível para este termo.'
          : definitions.join('\n\n');
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (d) => AlertDialog(
          title: Text('Dicionário inglês · $query'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SelectableText(result),
                  const SizedBox(height: 10),
                  const Text(
                    'Fonte: Free Dictionary API',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(d),
              child: const Text('Fechar'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Não foi possível consultar o dicionário. Verifique a conexão com a internet. ($e)',
            ),
          ),
        );
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _ocrComicPage() async {
    if (comicPages.isEmpty) return;
    final script = Platform.isWindows
        ? null
        : await showModalBottomSheet<TextRecognitionScript>(
            context: context,
            builder: (c) => SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const ListTile(title: Text('Idioma do texto da página')),
                  ...<TextRecognitionScript, String>{
                    TextRecognitionScript.latin: 'Latino',
                    TextRecognitionScript.chinese: 'Chinês',
                    TextRecognitionScript.japanese: 'Japonês',
                    TextRecognitionScript.korean: 'Coreano',
                    TextRecognitionScript.devanagiri: 'Devanágari',
                  }.entries.map(
                    (e) => ListTile(
                      title: Text(e.value),
                      onTap: () => Navigator.pop(c, e.key),
                    ),
                  ),
                ],
              ),
            ),
          );
    if (!Platform.isWindows && script == null) return;
    final entry = comicPages[comicPageIndex];
    File? file;
    TextRecognizer? recognizer;
    try {
      late final String recognizedText;
      if (Platform.isWindows) {
        final codec = await ui.instantiateImageCodec(
          Uint8List.fromList(entry.content as List<int>),
        );
        final frame = await codec.getNextFrame();
        ByteData? png;
        try {
          png = await frame.image.toByteData(format: ui.ImageByteFormat.png);
        } finally {
          frame.image.dispose();
          codec.dispose();
        }
        if (png == null) {
          throw const FormatException('Could not decode the comic page image.');
        }
        recognizedText =
            await const MethodChannel('app.readcon.reader/ocr')
                .invokeMethod<String>(
                  'recognize',
                  png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
                ) ??
            '';
      } else {
        final ext =
            RegExp(
              r'\.(png|jpe?g|webp)$',
              caseSensitive: false,
            ).firstMatch(entry.name)?.group(1) ??
            'png';
        file = File(
          '${Directory.systemTemp.path}${Platform.pathSeparator}readcon-ocr-${DateTime.now().microsecondsSinceEpoch}.$ext',
        );
        await file.writeAsBytes(entry.content as List<int>, flush: true);
        recognizer = TextRecognizer(script: script!);
        final result = await recognizer.processImage(
          InputImage.fromFilePath(file.path),
        );
        recognizedText = result.text;
      }
      if (!mounted) return;
      setState(() {
        recognizedComicText = recognizedText.trim();
        selectedText = recognizedComicText;
        selectedTextIsOcr = recognizedComicText.isNotEmpty;
      });
      await showDialog<void>(
        context: context,
        builder: (d) => AlertDialog(
          title: const Text('Texto reconhecido'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: SelectableText(
                recognizedText.isEmpty
                    ? 'Nenhum texto reconhecido nesta página.'
                    : recognizedText,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(d),
              child: const Text('Fechar'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não consegui reconhecer esta página: $e')),
        );
    } finally {
      await recognizer?.close();
      if (file != null && await file.exists()) await file.delete();
    }
  }

  void _showHighlights() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * .72,
        child: ListView(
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
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Ainda não há marcações, escrita ou marcadores salvos.',
                ),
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
                trailing: IconButton(
                  tooltip: 'Excluir marcação salva',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    final removed = widget.book.highlights.removeAt(entry.key);
                    if (mounted) setState(() {});
                    try {
                      if (widget.book.ext == 'pdf') {
                        await _rebuildPdf();
                      } else {
                        await widget.onSave();
                      }
                      if (sheetContext.mounted) Navigator.pop(sheetContext);
                    } catch (error) {
                      widget.book.highlights.insert(entry.key, removed);
                      if (mounted) {
                        setState(() {});
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Não foi possível excluir a marcação: $error',
                            ),
                          ),
                        );
                      }
                    }
                  },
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
                                .where((tool) => tool.name == entry.value.kind)
                                .firstOrNull
                                ?.label ??
                            entry.value.kind)
                      : entry.value.text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  'Marcação · página ${entry.value.page + (widget.book.ext == "pdf" ? 0 : 1)}'
                  '${entry.value.author.isEmpty ? '' : ' · ${entry.value.author}'}'
                  '${entry.value.replies.isEmpty ? '' : ' · ${entry.value.replies.length} respostas'}',
                ),
                onTap: () => unawaited(_editMarkup(entry.value)),
                trailing: IconButton(
                  tooltip: 'Excluir marcação salva',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    final removed = widget.book.markups.removeAt(entry.key);
                    if (mounted) setState(() {});
                    try {
                      await _persistReaderChanges();
                      if (sheetContext.mounted) Navigator.pop(sheetContext);
                    } catch (error) {
                      widget.book.markups.insert(entry.key, removed);
                      if (mounted) {
                        setState(() {});
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Não foi possível excluir a marcação: $error',
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),
              ),
            ),
            ...widget.book.audioNotes.map(
              (note) => ListTile(
                leading: const Icon(Icons.headphones),
                title: Text(note.name),
                subtitle: Text(
                  'Nota de áudio · página ${note.page + (widget.book.ext == 'pdf' ? 0 : 1)} · ${(note.durationMs / 1000).round()} s',
                ),
                trailing: IconButton(
                  tooltip: 'Reproduzir nota de áudio',
                  onPressed: () => unawaited(_playAudioNote(note)),
                  icon: const Icon(Icons.play_arrow),
                ),
              ),
            ),
            ...widget.book.bookmarks.map(
              (page) => ListTile(
                leading: const Icon(Icons.bookmark_outline),
                title: Text(
                  'Marcador · página ${page + (widget.book.ext == "pdf" ? 0 : 1)}',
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
                title: const Text('Escrita à mão livre'),
                subtitle: Text(
                  'Página ${entry.value.page + (widget.book.ext == "pdf" ? 0 : 1)}',
                ),
                trailing: IconButton(
                  tooltip: 'Excluir escrita salva',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    final removed = widget.book.inkStrokes.removeAt(entry.key);
                    if (mounted) setState(() {});
                    try {
                      if (widget.book.ext == 'pdf') {
                        await _rebuildPdf();
                      } else {
                        await widget.onSave();
                      }
                      if (sheetContext.mounted) Navigator.pop(sheetContext);
                    } catch (error) {
                      widget.book.inkStrokes.insert(entry.key, removed);
                      if (mounted) {
                        setState(() {});
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Não foi possível excluir a escrita: $error',
                            ),
                          ),
                        );
                      }
                    }
                  },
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
                  'Texto inserido · página ${entry.value.page + (widget.book.ext == "pdf" ? 0 : 1)}',
                ),
                trailing: IconButton(
                  tooltip: 'Excluir texto salvo',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    final removed = widget.book.textAnnotations.removeAt(
                      entry.key,
                    );
                    if (mounted) setState(() {});
                    try {
                      if (widget.book.ext == 'pdf') {
                        await _rebuildPdf();
                      } else {
                        await widget.onSave();
                      }
                      if (sheetContext.mounted) Navigator.pop(sheetContext);
                    } catch (error) {
                      widget.book.textAnnotations.insert(entry.key, removed);
                      if (mounted) {
                        setState(() {});
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Não foi possível excluir o texto: $error',
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),
              ),
            ),
          ],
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
    await tts.stop();
    if (mounted) setState(() => isSpeaking = false);
  }

  Future<void> _speak() async {
    if (isSpeaking) {
      await _stopSpeaking();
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
            ? 'Execute o OCR da página para disponibilizar o texto para leitura em voz alta.'
            : 'Não foi encontrado texto legível nesta página ou documento.';
        if (mounted)
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(message)));
        return;
      }

      stopReadingRequested = false;
      if (mounted) setState(() => isSpeaking = true);
      await tts.setSpeechRate(speechRate);
      await tts.awaitSpeakCompletion(true);
      for (final chunk in _speechChunks(content)) {
        if (stopReadingRequested) break;
        await tts.speak(chunk);
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Não foi possível iniciar a leitura em voz alta: $e'),
          ),
        );
    } finally {
      if (mounted) setState(() => isSpeaking = false);
    }
  }

  Future<void> _voiceSettings() async {
    double value = speechRate;
    await showDialog<void>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, setDialog) => AlertDialog(
          title: const Text('Velocidade da leitura em voz alta'),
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
              Text('${(value * 100).round()}% da velocidade normal'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(d),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                setState(() => speechRate = value);
                Navigator.pop(d);
              },
              child: const Text('Salvar'),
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
            const ListTile(title: Text('Parar a voz após')),
            for (final m in [15, 30, 60])
              ListTile(
                title: Text('$m minutos'),
                onTap: () => Navigator.pop(c, m),
              ),
            ListTile(
              title: const Text('Desativar temporizador'),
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
          const SnackBar(content: Text('Temporizador desativado.')),
        );
      return;
    }
    sleepTimer = Timer(Duration(minutes: mins), () {
      _stopSpeaking();
    });
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('A voz vai parar em $mins minutos.')),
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
        ? 'Nenhuma ocorrência encontrada'
        : '$current de $count ocorrências';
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
            tooltip: 'Ocorrência anterior',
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
            tooltip: 'Próxima ocorrência',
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
            tooltip: 'Fechar pesquisa',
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
