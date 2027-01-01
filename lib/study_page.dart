// ignore_for_file: curly_braces_in_flow_control_structures

part of 'main.dart';

final _reviewsInProgress = <_StudyPageState>{};

bool get _reviewing => _reviewsInProgress.any((state) =>
    state.mounted && !state.run.paused && state._currentCard != null);

const _gradeIcons = [
  Icons.replay,
  Icons.priority_high,
  Icons.check,
  Icons.done_all,
];
List<Color> _gradeColors(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const [
        Color(0xffffab91),
        Color(0xffffe082),
        Color(0xff90caf9),
        Color(0xff80cbc4),
      ]
    : const [
        Color(0xffad3616),
        Color(0xff805800),
        Color(0xff1558a6),
        Color(0xff00695c),
      ];

String _studyDuration(BuildContext context, Duration duration) {
  final minutes = duration.inMinutes;
  final seconds = duration.inSeconds.remainder(60);
  final strings = _appStrings(context);
  final remainder = strings.shortSeconds(seconds);
  return minutes == 0 ? remainder : '${strings.shortMinutes(minutes)} $remainder';
}

String studyCardText(String template, BookFlashcard card, {required bool revealed}) {
  final front = card.displayFront(
    reveal: revealed && card.isCloze && card.back.isNotEmpty,
  );
  final values = {
    'Front': front,
    'FrontSide': front,
    'Back': card.isCloze && card.back.trim().isEmpty
        ? card.displayFront(reveal: true)
        : card.back,
    'Tags': card.tags.map(_displayCardTag).join(' '),
  };
  // The ReadCon APKG answer already includes the revealed cloze.
  if (revealed && card.isCloze &&
      template == '{{FrontSide}}<hr>{{Back}}' &&
      card.back.startsWith('$front<hr id="answer">')) {
    return card.back.trim();
  }
  return template.replaceAllMapped(
    RegExp(r'\{\{(Front|FrontSide|Back|Tags)\}\}'),
    (match) => values[match[1]]!,
  ).trim();
}

Set<String> inlineCardImages(BookFlashcard card) => {
  for (final side in [card.front, card.back])
    for (final img in html.parseFragment(side).querySelectorAll('img[src]'))
      img.attributes['src']!,
};

class StudyPage extends StatefulWidget {
  const StudyPage({
    super.key,
    required this.deck,
    required this.onSave,
    this.onReview,
    this.onFinish,
    this.undoFinish,
    this.voices = installedVoices,
    this.run,
    this.checkpoint,
    this.saveClock,
  });
  final Future<void> Function()? onFinish, undoFinish;
  final List<CardVoice> Function() voices;
  final StudyRun? run;
  final Future<void> Function(String?)? checkpoint;
  final Future<void> Function(String)? saveClock;
  final FlashcardDeck deck;
  final Future<void> Function() onSave;
  final Future<void> Function(FlashcardDeck, int)? onReview;

  @override
  State<StudyPage> createState() => _StudyPageState();
}

class _StudyPageState extends State<StudyPage> {
  Timer? _ticker;
  late final StudyRun run;
  FlashcardDeck get _deck => run.queue.firstOrNull?.deck ?? widget.deck;
  final _timer = Stopwatch();
  Duration get elapsed =>
      _timer.elapsed + Duration(milliseconds: run.elapsedMs);
  bool _saving = false;
  String _searchSelection = '';
  String? _pressedSelection;
  int _selectionEpoch = 0;

  void _resetSearch() {
    _selectionEpoch++;
    _pressedSelection = null;
    _searchSelection = '';
  }

  Widget _searchButton(ReaderTool tool, {required bool compact}) {
    final strings = _appStrings(context);
    final label = tool.localizedLabel(strings);
    void search() {
      final query = _pressedSelection ?? _searchSelection;
      _pressedSelection = null;
      if (query.isEmpty) {
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(content: Text(strings.emptySearchQuery)),
        );
        return;
      }
      unawaited(_launchExternalTextSearch(context, tool, query));
    }

    return TextFieldTapRegion(
      child: Listener(
        // Browser focus can collapse a native selection before the click.
        onPointerDown: (_) => _pressedSelection = _searchSelection,
        onPointerCancel: (_) => _pressedSelection = null,
        onPointerUp: (_) => scheduleMicrotask(() => _pressedSelection = null),
        child: compact
            ? IconButton(tooltip: label, icon: Icon(tool.icon), onPressed: search)
            : TextButton.icon(
                icon: Icon(tool.icon, size: 18),
                label: Text(label, textAlign: TextAlign.center),
                onPressed: search,
              ),
      ),
    );
  }

  final _drag = ValueNotifier<double>(0);
  final _seconds = ValueNotifier<int>(0);
  Timer? _editTimer;

  void _scheduleEdit() {
    _editTimer?.cancel();
    _editTimer = Timer(const Duration(milliseconds: 400), () => _persist());
  }
  final List<Future<void> Function()> _undoHistory = [];
  Map<StudyTarget, int> get _againCounts => run.againCounts;
  Iterable<StudyTarget> get _againTargets => _againCounts.keys;
  bool _invite = false;
  bool get _revealed => run.revealed;
  int get _index => run.grades.fold(0, (a, b) => a + b);
  late final _speech = CardSpeech(() {
    if (!mounted || !_revealed || run.paused) return;
    ScaffoldMessenger.of(context).showTimedNotice(
      SnackBar(
        content: Text(
          _appStrings(context).uiCouldNotReadAloudCheckTheLocal,
        ),
      ),
    );
  }, voices: widget.voices);

  BookFlashcard? _spokenCard;
  String _spokenText = '';

  String _speechText(BookFlashcard card) {
    if (!identical(_spokenCard, card)) {
      _spokenCard = card;
      _spokenText = CardSpeechOptions(_deck.settings).text(card);
    }
    return _spokenText;
  }

  void _readCard() {
    final card = _currentCard;
    if (card == null || _saving || run.paused || !_revealed) return;
    final options = CardSpeechOptions(_deck.settings);
    final text = _speechText(card);
    if (text.isEmpty) return;
    unawaited(_audioPlayer?.stop());
    unawaited(_speech.play(options, text));
  }

  AudioPlayer? _audioPlayer;
  BookFlashcard? get _currentCard => run.queue.firstOrNull?.card;
  late final AppLifecycleListener listener;
  @override
  void initState() {
    super.initState();
    _reviewsInProgress.add(this);
    keys.HardwareKeyboard.instance.addHandler(_shortcut);
    run =
        widget.run ??
        StudyRun([
          for (final id in widget.deck.session(DateTime.now()))
            StudyTarget(widget.deck, id),
        ]);
    listener = AppLifecycleListener(
      onHide: () {
        if (!run.paused && (_saving || _currentCard != null)) _pause();
      },
    );
    if (!run.paused) _timer.start();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_timer.isRunning || _currentCard == null) return;
      if (_deck.settings['timer'] == true) _seconds.value = elapsed.inSeconds;
      if (_timer.elapsed.inSeconds % 5 == 0) _persist(tick: true);
    });
    _persist();
  }

  bool _replaced = false;
  String? _checkpointId;

  void _persist({bool tick = false}) {
    final save = widget.checkpoint;
    if (_replaced || save == null || _saving) return;
    if (!tick) {
      _editTimer?.cancel();
      _editTimer = null;
    }
    final offset = run.elapsedMs;
    run.elapsedMs = elapsed.inMilliseconds;
    final clock = widget.saveClock;
    final onlyClock = tick && clock != null && _checkpointId != null;
    if (!onlyClock) _checkpointId = DocumentStorage.createId();
    final data = onlyClock || run.queue.isEmpty ? null : run.snapshot(checkpointId:_checkpointId);
    run.elapsedMs = offset;
    unawaited(
      (onlyClock ? clock('$_checkpointId|${elapsed.inMilliseconds}') : save(data)).catchError((Object e) {
        _checkpointId = null;
        if (mounted)
          ScaffoldMessenger.of(
            context,
          ).showTimedNotice(SnackBar(content: Text(_appStrings(context).uiErrorSavingSession(errorText(e)))));
      }),
    );
  }

  // The app can be hidden while a review, undo or favorite is being saved.
  void _finishSave() {
    setState(() {
      _saving = false;
      if (run.queue.isEmpty) {
        run.paused = false;
        _timer.stop();
      } else if (!run.paused) {
        _timer.start();
      }
    });
    _persist();
  }

  Future<void> _visit(Future<void> Function() open) async {
    final resume = _timer.isRunning;
    _timer.stop();
    try {
      await open();
    } finally {
      if (mounted && resume && !run.paused && !_saving && _currentCard != null) {
        _timer.start();
      }
    }
  }

  void _pause() {
    _resetSearch();
    setState(() => run.paused = !run.paused);
    if (run.paused) {
      _timer.stop();
      unawaited(_speech.stop());
      unawaited(_audioPlayer?.stop());
    } else {
      _timer.start();
    }
    _persist();
  }

  bool _shortcut(keys.KeyEvent event) {
    final keyboard = keys.HardwareKeyboard.instance;
    if (event is! keys.KeyDownEvent ||
        _saving ||
        run.paused ||
        _currentCard == null ||
        ModalRoute.of(context)?.isCurrent != true ||
        _PaneScope.maybeOf(context, listen: false)?.isActive() == false ||
        keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isMetaPressed ||
        FocusManager.instance.primaryFocus?.context
                ?.findAncestorWidgetOfExactType<EditableText>() !=
            null)
      return false;
    final action = studyKeys(_deck.settings)
        .indexOf((event.character ?? event.logicalKey.keyLabel).toUpperCase());
    if (action < 0) return false;
    if (action == 0) {
      _flip();
    } else if (_revealed) {
      unawaited(_rate(FlashcardRating.values[action - 1]));
    }
    return true;
  }

  void _flip() {
    if (_saving || run.paused) return;
    _resetSearch();
    setState(() => run.revealed = !run.revealed);
    if (_revealed) {
      _readCard();
    } else {
      unawaited(_speech.stop());
    }
    _persist();
  }

  Future<void> _rate(FlashcardRating rating) async {
    final card = _currentCard;
    if (card == null || _saving || run.paused || !_revealed) return;
    unawaited(_speech.stop());
    unawaited(_audioPlayer?.stop());
    final cardIndex = _deck.cards.indexOf(card);
    if (cardIndex < 0) return;
    final before = card._scheduleSnapshot();
    setState(() => _saving = true);
    _timer.stop();
    final deck = _deck;
    final old = deck.settings;
    final now = DateTime.now();
    try {
      deck.review(card, rating, now, duration: elapsed);
      final review = card.reviews.last;
      final awards = studyAwards(deck, now);
      deck.settings = {...old, 'awards': awards};
      final repeat =
          rating == FlashcardRating.again && deck.settings['repeat'] == true;
      final finishing =
          run.queue.length == 1 && !repeat && widget.onFinish != null;
      if (finishing) {
        await widget.onFinish!();
      } else {
        await (widget.onReview?.call(deck, cardIndex) ?? widget.onSave());
      }
      if (!mounted) return;
      vibrateReview();
      setState(() {
        final spent = elapsed.inMilliseconds;
        final answers = run.answers;
        run.completedMs += spent;
        run.elapsedMs = 0;
        _seconds.value = 0;
        _timer.reset();
        _resetSearch();
        final target = run.queue.removeAt(0);
        if (rating == FlashcardRating.again) {
          final count = (_againCounts[target] ?? 0) + 1;
          _againCounts[target] = count;
        }
        if (repeat) {
          run.queue.add(target);
        }
        run.grades[rating.index]++;
        _invite = recordDeviceReview(run.queue.isEmpty);
        run.revealed = false;
        run.answers = {};
        _drag.value = 0;
        if (!(finishing && widget.undoFinish == null)) {
          _undoHistory.add(() async {
                if (_saving || run.paused) return;
                final index = deck.cards.indexWhere((c) => c.id == target.cardId);
                final current = index < 0 ? null : deck.cards[index];
                if (current == null || current.reviews.lastOrNull != review) {
                  setState(() => _undoHistory.removeLast());
                  return;
                }
                setState(() => _saving = true);
                _timer.stop();
                unawaited(_speech.stop());
                unawaited(_audioPlayer?.stop());
                final after = current._scheduleSnapshot();
                current.reviews.removeLast();
                before(current);
                final settings = deck.settings;
                if (identical(settings['awards'], awards)) {
                  deck.settings = {...settings}..remove('awards');
                  if (old.containsKey('awards')) deck.settings['awards'] = old['awards'];
                }
                try {
                  if (finishing) {
                    await widget.undoFinish!();
                  } else {
                    await (widget.onReview?.call(deck, index) ?? widget.onSave());
                  }
                  if (!mounted) return;
                  if (repeat) {
                    final repeated = run.queue.lastIndexOf(target);
                    if (repeated >= 0) run.queue.removeAt(repeated);
                  }
                  _resetSearch();
                  run.queue.insert(0, target);
                  if (rating == FlashcardRating.again) {
                    final count = _againCounts[target] ?? 0;
                    if (count <= 1) {
                      _againCounts.remove(target);
                    } else {
                      _againCounts[target] = count - 1;
                    }
                  }
                  run.grades[rating.index]--;
                  run.completedMs -= spent;
                  run.elapsedMs = spent;
                  run.answers = answers;
                  run.revealed = true;
                  _invite = false;
                  if (_undoHistory.isNotEmpty) _undoHistory.removeLast();
                  _timer.reset();
                } catch (e) {
                  after(current);
                  current.reviews.add(review);
                  deck.settings = {...deck.settings, 'awards': settings['awards']};
                  if (mounted)
                    ScaffoldMessenger.of(context).showTimedNotice(
                      SnackBar(
                        content: Text(
                          AppLocalizations.of(context)!.flashcardSaveError(errorText(e)),
                        ),
                      ),
                    );
                } finally {
                  if (mounted) _finishSave();
                }
          });
        }
      });
      _finishSave();
    } catch (error) {
      deck.settings = {...deck.settings}..remove('awards');
      if (old.containsKey('awards')) deck.settings['awards'] = old['awards'];
      if (card.reviews.lastOrNull?.reviewedAt == now) card.reviews.removeLast();
      before(card);
      if (mounted) {
        _finishSave();
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.flashcardSaveError(errorText(error)),
            ),
          ),
        );
      }
    }
  }

  void _reviewMistakes() {
    if (_againTargets.isEmpty || !mounted) return;
    _replaced = true;
    final targets = List<StudyTarget>.of(_againTargets);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => StudyPage(
          deck: targets.first.deck,
          onSave: widget.onSave,
          onReview: widget.onReview,
          voices: widget.voices,
          run: StudyRun(targets),
          checkpoint: widget.checkpoint,
          saveClock: widget.saveClock,
        ),
      ),
    );
  }

  Future<void> _openRepository() async {
    setState(() => _invite = false);
    try {
      if (await openLibraryLink(
        Uri.https('github.com', '/danihmorais/ReadCon'),
      ))
        return;
    } catch (error) {
      debugPrint('GitHub: $error');
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showTimedNotice(
      SnackBar(content: Text(_appStrings(context).uiCouldNotOpenGitHub)),
    );
  }

  Future<void> _playAudio(FlashcardMedia media) async {
    final card = _currentCard;
    await _speech.stop();
    if (!mounted || run.paused || _saving || card != _currentCard) return;
    try {
      await (_audioPlayer ??= AudioPlayer()).play(
        BytesSource(base64Decode(media.data), mimeType: media.mimeType),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.mediaPlayError(errorText(error)),
            ),
          ),
        );
      }
    }
  }

  Widget _cardMedia(BookFlashcard card) {
    if (card.media.isEmpty) return const SizedBox.shrink();
    final inline = inlineCardImages(card);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        for (final item in card.media.where(
          (m) => m.side == 'both' || m.side == (_revealed ? 'back' : 'front'),
        ))
          if (item.data.isNotEmpty &&
              item.mimeType.startsWith('image/') &&
              !inline.contains(item.name))
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: _cardImage(item, height: 160),
            )
          else if (item.data.isNotEmpty && item.mimeType.startsWith('audio/'))
            ActionChip(
              avatar: const Icon(Icons.volume_up_outlined, size: 18),
              label: Text(item.name),
              onPressed: () => unawaited(_playAudio(item)),
            ),
      ],
    );
  }

  Widget _ratingButton(FlashcardRating rating, String label, Color color) {
    final buttonHeight = _deck.settings['largeButtons'] == true ? 88.0 : 72.0;
    return Expanded(
      child: SizedBox(
        height: buttonHeight,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: color,
            foregroundColor: _inkFor(color),
            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
            minimumSize: Size(0, buttonHeight),
          ),
          onPressed: _saving ? null : () => unawaited(_rate(rating)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(_gradeIcons[rating.index], size: 18),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
              if (_deck.settings['intervals'] != false)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _delayLabel(
                      _appStrings(context),
                      prediction(_deck, _currentCard!, rating, DateTime.now()),
                    ),
                    maxLines: 1,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _reviewsInProgress.remove(this);
    keys.HardwareKeyboard.instance.removeHandler(_shortcut);
    listener.dispose();
    _persist();
    _editTimer?.cancel();
    _ticker?.cancel();
    _drag.dispose();
    _seconds.dispose();
    unawaited(_speech.dispose());
    unawaited(_audioPlayer?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final [againColor, hardColor, goodColor, easyColor] = _gradeColors(context);
    final revealColor = Theme.of(context).colorScheme.primary;
    final reversed = _deck.settings['reverse'] == true;
    bool isAgain(double distance) => (distance < 0) != reversed;
    final layout = _deck.layout(_revealed);
    final bg = _deck.option('background');
    final strings = AppLocalizations.of(context)!;
    final card = _currentCard;
    final viewport = MediaQuery.sizeOf(context);
    final compactSearch = viewport.width >= 360 &&
        (viewport.height < 500 || MediaQuery.textScalerOf(context).scale(14) > 20);
    final epoch = _selectionEpoch;
    void selectText(String value) {
      if (mounted && epoch == _selectionEpoch) {
        _searchSelection = value.replaceAll('\uFFFC', '').trim();
      }
    }
    final pauseControl = card == null
        ? null
        : IconButton(
            tooltip: run.paused ? strings.studyResume : strings.studyPause,
            onPressed: _saving ? null : _pause,
            icon: Icon(run.paused ? Icons.play_arrow : Icons.pause),
          );
    final detailsControl = card == null || run.paused
        ? null
        : IconButton(
            tooltip: strings.cardDetails,
            icon: const Icon(Icons.info_outline),
            onPressed: _saving ? null : () => _visit(() => showMemory(context, _deck, card)),
          );
    final total = _index + run.queue.length;
    final progress = strings.progressCounter(math.min(_index + 1, total), total);
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_deck._displayName(context)),
          actions: [
            IconButton(
              tooltip: strings.statistics,
              icon: const Icon(Icons.insights_outlined, size: 20),
              onPressed: _saving ? null : () => _visit(() => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => StudyDashboard(
                    [_deck],
                    title: _deck._displayName(context),
                  ),
                ),
              )),
            ),
            ..._infoActions(context, includeStatistics: false, includeEditorInfo: false),
          ],
          // Título sozinho na primeira linha; controles e posição na segunda.
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(48),
            child: SizedBox(
              height: 48,
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.center,
                    child: Row(
                      key: const ValueKey('study-progress-controls'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ?pauseControl,
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: math.max(0.0, viewport.width - (compactSearch ? 248 : 216)),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                progress,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (card != null && !run.paused)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _FavoriteButton(
                            card.favorite,
                            _saving ? null : () async {
                              setState(() => _saving = true);
                              try {
                                await _toggleCardFavorite(
                                  context, card, _deck, widget.onSave, widget.onReview,
                                );
                              } finally {
                                if (mounted) {
                                  setState(() => _saving = false);
                                  if (run.paused || _editTimer?.isActive == false) _persist();
                                }
                              }
                            },
                          ),
                          if (compactSearch)
                            _searchButton(ReaderTool.searchGoogle, compact: true),
                        ],
                      ),
                    ),
                  if (detailsControl != null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (compactSearch)
                            _searchButton(ReaderTool.searchChatGpt, compact: true),
                          detailsControl,
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        body: run.paused
            ? Center(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        strings.studyPaused,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(_studyDuration(context, elapsed)),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _saving ? null : _pause,
                        child: Text(strings.studyResume),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _saving ? null : () => Navigator.pop(context, _index > 0),
                        child: Text(strings.close),
                      ),
                    ],
                  ),
                ),
              )
            : card == null
            ? Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ExcludeSemantics(child: const Icon(Icons.check_circle_outline, size: 56)),
                      const SizedBox(height: 12),
                      Text(
                        _index > 0
                            ? strings.flashcardSessionComplete(_index)
                            : strings.noCardsToReview,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      if (_index > 0) ...[
                        if (_undoHistory.isNotEmpty)
                          Tooltip(
                            message: strings.undo,
                            child: TextButton.icon(
                              onPressed: _saving || run.paused ? null : _undoHistory.last,
                              icon: const Icon(Icons.undo),
                              label: Text(strings.undo),
                            ),
                          ),
                        Text(_studyDuration(context, Duration(milliseconds: run.completedMs))),
                        if (_againTargets.isNotEmpty)
                          FilledButton.tonalIcon(
                            onPressed: _saving ? null : _reviewMistakes,
                            icon: const Icon(Icons.replay),
                            label: Text(strings.reviewMistakes),
                          ),
                        for (final (i, label) in [
                          strings.gradeAgain,
                          strings.hard,
                          strings.good,
                          strings.easy,
                        ].indexed)
                          ListTile(
                            leading: Icon(
                              _gradeIcons[i],
                              color: _gradeColors(context)[i],
                            ),
                            title: Text(label),
                            subtitle: LinearProgressIndicator(
                              value: run.grades[i] / _index,
                              color: _gradeColors(context)[i],
                            ),
                            trailing: Text('${run.grades[i]}'),
                          ),
                        Text(
                          strings.secondsPerAnswer(
                            _decimal(context).format(run.completedMs / 1000 / _index),
                          ),
                        ),
                      ],
                      if (_invite)
                        Wrap(
                          alignment: WrapAlignment.center,
                          children: [
                            TextButton.icon(
                              icon: const Icon(Icons.star_border),
                              label: Text(strings.rateApp),
                              onPressed: _openRepository,
                            ),
                            TextButton(
                              onPressed: () => setState(() => _invite = false),
                              child: Text(strings.dismissInvite),
                            ),
                          ],
                        ),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.pop(context, _index > 0),
                        icon: const Icon(Icons.done),
                        label: Text(strings.close),
                      ),
                    ],
                  ),
                ),
              )
            : SafeArea(
                minimum: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    if (_deck.settings['timer'] == true)
                      ValueListenableBuilder<int>(
                        valueListenable: _seconds,
                        builder: (context, _, _) => Text(_studyDuration(context, elapsed)),
                      ),
                    LinearProgressIndicator(
                      value: _index / (_index + run.queue.length),
                      semanticsLabel: strings.progressCounter(
                        math.min(_index + 1, total),
                        total,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: GestureDetector(
                        onHorizontalDragStart: (_) => _drag.value = 0,
                        onHorizontalDragUpdate: (e) {
                          if (!_saving) _drag.value += e.delta.dx;
                        },
                        onHorizontalDragCancel: () => _drag.value = 0,
                        onHorizontalDragEnd: (e) {
                          final distance = _drag.value;
                          _drag.value = 0;
                          final width = MediaQuery.sizeOf(context).width;
                          if (distance.abs() < math.min(120, width * 0.22))
                            return;
                          if (distance.abs() < math.min(200, width * 0.38) &&
                              (e.primaryVelocity ?? 0) * distance.sign < 180)
                            return;
                          if (!_revealed) {
                            _flip();
                            return;
                          }
                          unawaited(
                            _rate(
                              isAgain(distance)
                                  ? FlashcardRating.again
                                  : FlashcardRating.good,
                            ),
                          );
                        },
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Positioned.fill(
                              child: InkWell(
                                onTap: _revealed ? null : _flip,
                                borderRadius: BorderRadius.circular(20),
                                child: Card(
                                  // Mesma largura do progresso e dos botões.
                                  margin: EdgeInsets.zero,
                                  color: bg != 0
                                      ? Color(bg)
                                      : Theme.of(context)
                                            .colorScheme
                                            .surfaceContainerHighest,
                                  child: SizedBox(
                                    width: double.infinity,
                                    child: LayoutBuilder(
                                      builder: (context, viewport) =>
                                          SingleChildScrollView(
                                        padding: const EdgeInsets.all(28),
                                        child: ConstrainedBox(
                                          constraints: BoxConstraints(
                                            minHeight: math.max(
                                              0.0,
                                              viewport.maxHeight - 56,
                                            ),
                                          ),
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                        children: [
                                          SizedBox(
                                            width: double.infinity,
                                            child: SelectionArea(
                                              key: ValueKey((card.id, _index, _revealed)),
                                              onSelectionChanged: (content) {
                                                selectText(content?.plainText ?? '');
                                              },
                                              child: CardContent(
                                                studyCardText(
                                                  _revealed
                                                      ? _deck.backTemplate
                                                      : _deck.frontTemplate,
                                                  card,
                                                  revealed: _revealed,
                                                ),
                                                card.media,
                                                onHtmlSelection: selectText,
                                                align:
                                                    [
                                                          'code',
                                                          'left',
                                                        ].contains(layout) ||
                                                        // Listas centralizadas são difíceis de ler.
                                                        RegExp(r'<li\b|•').hasMatch(
                                                          _revealed
                                                              ? card.back
                                                              : card.front,
                                                        )
                                                    ? TextAlign.start
                                                    : TextAlign.center,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .headlineSmall
                                                    ?.copyWith(
                                                      fontSize:
                                                          _deck.option(
                                                            'size',
                                                            24,
                                                          ) *
                                                          (layout == 'large'
                                                              ? 1.5
                                                              : 1.0),
                                                      fontFamily: layout == 'code'
                                                          ? 'monospace'
                                                          : null,
                                                      fontWeight:
                                                          layout == 'large'
                                                          ? FontWeight.bold
                                                          : null,
                                                      color: bg == 0
                                                          ? null
                                                          : _inkFor(Color(bg)),
                                                    ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 20),
                                          if (card.templateId == 'fields-v1')
                                            for (final field in CardNote.read(
                                              card.fields,
                                            ).fields) ...[
                                              if (field.interactive)
                                                _Exercise(
                                                  field,
                                                  _revealed,
                                                  drafts: run.answers,
                                                  onEdit: _scheduleEdit,
                                                  onSelection: selectText,
                                                  key: ValueKey((
                                                    card.id,
                                                    _index,
                                                    field.name,
                                                  )),
                                                ),
                                              if (field.kind == 'image' &&
                                                  field.x != null)
                                                for (final m
                                                    in card.media.where(
                                                      (m) =>
                                                          m.name == field.value &&
                                                          (_revealed || m.side != 'back'),
                                                    ))
                                                  SelectionArea(
                                                    onSelectionChanged: (content) =>
                                                        selectText(content?.plainText ?? ''),
                                                    child: _MarkedImage(
                                                      m,
                                                      field,
                                                      revealed: _revealed,
                                                    ),
                                                  ),
                                            ],
                                          if (_revealed &&
                                              _speechText(card).isNotEmpty)
                                            TextButton.icon(
                                              onPressed: _saving
                                                  ? null
                                                  : _readCard,
                                              icon: const Icon(
                                                Icons.volume_up_outlined,
                                              ),
                                              label: Text(strings.listenAgain),
                                            ),
                                          _cardMedia(card),
                                          if (_revealed)
                                            TextButton.icon(
                                              style: TextButton.styleFrom(
                                                foregroundColor: bg == 0
                                                    ? Theme.of(context)
                                                          .colorScheme
                                                          .primary
                                                    : _inkFor(Color(bg)),
                                              ),
                                              onPressed: _saving ? null : _flip,
                                              icon: const Icon(
                                                Icons.visibility_off_outlined,
                                              ),
                                              label: Text(strings.hideAnswer),
                                            ),

                                        ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            ValueListenableBuilder<double>(
                              valueListenable: _drag,
                              builder: (context, distance, _) {
                                if (distance.abs() <= 8) return const SizedBox.shrink();
                                final again = isAgain(distance);
                                final color = !_revealed
                                    ? revealColor
                                    : again ? againColor : goodColor;
                                final ink = _inkFor(color);
                                return IgnorePointer(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(16),
                                      color: color.withValues(alpha: 0.14),
                                    ),
                                    alignment: Alignment.topCenter,
                                    child: Chip(
                                      backgroundColor: color,
                                      avatar: Icon(
                                        !_revealed ? Icons.visibility : again ? Icons.replay : Icons.check,
                                        color: ink,
                                      ),
                                      label: Text(
                                        !_revealed ? strings.showAnswer : again ? strings.gradeAgain : strings.good,
                                        style: TextStyle(color: ink),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (!compactSearch)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (final tool in externalSearchActions)
                            Flexible(child: _searchButton(tool, compact: false)),
                        ],
                      ),
                    if ((_index == 0 || reversed) &&
                        MediaQuery.sizeOf(context).height >= 500)
                      Visibility(
                        visible: _revealed,
                        maintainSize: true,
                        maintainAnimation: true,
                        maintainState: true,
                        child: Text(
                          '${strings.swipeLabel}   ← ${reversed ? strings.good : strings.gradeAgain}    ${reversed ? strings.gradeAgain : strings.good} →',
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ),
                    if (_undoHistory.isNotEmpty)
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: Tooltip(
                          message: strings.undo,
                          child: TextButton.icon(
                            onPressed: _saving || run.paused ? null : _undoHistory.last,
                            icon: const Icon(Icons.undo),
                            label: Text(strings.undo),
                          ),
                        ),
                      ),
                    IndexedStack(
                      index: _revealed ? 1 : 0,
                      sizing: StackFit.loose,
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              minimumSize: Size(
                                0,
                                _deck.settings['largeButtons'] == true
                                    ? 76
                                    : 60,
                              ),
                            ),
                            onPressed: _flip,
                            icon: const Icon(Icons.visibility_outlined),
                            label: Text(strings.showAnswer),
                          ),
                        ),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final buttons = [
                              _ratingButton(
                                FlashcardRating.again,
                                strings.gradeAgain,
                                againColor,
                              ),
                              _ratingButton(
                                FlashcardRating.hard,
                                strings.hard,
                                hardColor,
                              ),
                              _ratingButton(
                                FlashcardRating.good,
                                strings.good,
                                goodColor,
                              ),
                              _ratingButton(
                                FlashcardRating.easy,
                                strings.easy,
                                easyColor,
                              ),
                            ];
                            final direction = reversed
                                ? TextDirection.rtl
                                : TextDirection.ltr;
                            if (constraints.maxWidth < 390) {
                              return Column(
                                children: [
                                  Row(
                                    textDirection: direction,
                                    children: [
                                      buttons[0],
                                      const SizedBox(width: 6),
                                      buttons[1],
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    textDirection: direction,
                                    children: [
                                      buttons[2],
                                      const SizedBox(width: 6),
                                      buttons[3],
                                    ],
                                  ),
                                ],
                              );
                            }
                            return Row(
                              textDirection: direction,
                              children: [
                                buttons[0],
                                const SizedBox(width: 6),
                                buttons[1],
                                const SizedBox(width: 6),
                                buttons[2],
                                const SizedBox(width: 6),
                                buttons[3],
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
