// ignore_for_file: curly_braces_in_flow_control_structures

part of 'main.dart';

class StudyPage extends StatefulWidget {
  const StudyPage({
    super.key,
    required this.deck,
    required this.onSave,
    this.onFinish,
    this.voices = installedVoices,
    this.run,
    this.checkpoint,
  });
  final Future<void> Function()? onFinish;
  final List<CardVoice> Function() voices;
  final StudyRun? run;
  final Future<void> Function(String?)? checkpoint;
  final FlashcardDeck deck;
  final Future<void> Function() onSave;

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
  bool _invite = false;
  bool get _revealed => run.revealed;
  int get _index => run.grades.fold(0, (a, b) => a + b);
  late final _speech = CardSpeech(() {
    if (!mounted || !_revealed || run.paused) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Não foi possível falar. Confira a voz local em Configurar estudo.',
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
    unawaited(_audioPlayer.stop());
    unawaited(_speech.play(options, text));
  }

  final AudioPlayer _audioPlayer = AudioPlayer();
  BookFlashcard? get _currentCard => run.queue.firstOrNull?.card;
  late final AppLifecycleListener listener;
  @override
  void initState() {
    super.initState();
    keys.HardwareKeyboard.instance.addHandler(_shortcut);
    run =
        widget.run ??
        StudyRun([
          for (final id in widget.deck.session(DateTime.now()))
            StudyTarget(widget.deck, id),
        ]);
    listener = AppLifecycleListener(
      onHide: () {
        if (!run.paused && !_saving && _currentCard != null) _pause();
      },
    );
    if (!run.paused) _timer.start();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || run.paused || _saving || _currentCard == null) return;
      if (_deck.settings['timer'] == true) setState(() {});
      if (_timer.elapsed.inSeconds % 5 == 0) _persist();
    });
    _persist();
  }

  void _persist() {
    final save = widget.checkpoint;
    if (save == null || _saving) return;
    final offset = run.elapsedMs;
    run.elapsedMs = elapsed.inMilliseconds;
    final data = run.queue.isEmpty ? null : run.snapshot();
    run.elapsedMs = offset;
    unawaited(
      save(data).catchError((Object e) {
        if (mounted)
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Erro ao salvar sessão: $e')));
      }),
    );
  }

  void _pause() {
    setState(() => run.paused = !run.paused);
    if (run.paused) {
      _timer.stop();
      unawaited(_speech.stop());
      unawaited(_audioPlayer.stop());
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
    setState(() => run.revealed = !run.revealed);
    if (_revealed) {
      _readCard();
    } else {
      unawaited(_speech.stop());
    }
    _persist();
  }

  String _applyTemplate(String template, BookFlashcard card) {
    final front = card.displayFront(
      reveal: _revealed && card.isCloze && card.back.isNotEmpty,
    );
    final back = card.isCloze && card.back.trim().isEmpty
        ? card.displayFront(reveal: true)
        : card.back;
    final values = <String, String>{
      'Front': front,
      'FrontSide': front,
      'Back': back,
      'Tags': card.tags.join(' '),
    };
    var result = template;
    for (final entry in values.entries) {
      result = result.replaceAll('{{${entry.key}}}', entry.value);
    }
    return result.trim();
  }

  Future<void> _rate(FlashcardRating rating) async {
    final card = _currentCard;
    if (card == null || _saving || run.paused || !_revealed) return;
    unawaited(_speech.stop());
    final cardIndex = _deck.cards.indexOf(card);
    final before = BookFlashcard.fromJson(card.toJson());
    setState(() => _saving = true);
    _timer.stop();
    final deck = _deck;
    final old = deck.settings;
    final now = DateTime.now();
    try {
      deck.review(card, rating, now, duration: elapsed);
      deck.settings = {...old, 'awards': studyAwards(deck, now)};
      final repeat =
          rating == FlashcardRating.again && deck.settings['repeat'] == true;
      if (run.queue.length == 1 && !repeat && widget.onFinish != null) {
        await widget.onFinish!();
      } else {
        await widget.onSave();
      }
      if (!mounted) return;
      vibrateReview();
      setState(() {
        _saving = false;
        run.completedMs += elapsed.inMilliseconds;
        run.elapsedMs = 0;
        _timer
          ..reset()
          ..start();
        final target = run.queue.removeAt(0);
        if (repeat) {
          run.queue.add(target);
        }
        run.grades[rating.index]++;
        _invite = recordDeviceReview(run.queue.isEmpty);
        run.revealed = false;
        run.answers = {};
      });
      _persist();
    } catch (error) {
      deck.settings = old;
      deck.cards[cardIndex] = before;
      if (mounted) {
        _timer.start();
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.flashcardSaveError(error),
            ),
          ),
        );
      }
    }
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
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Não foi possível abrir o GitHub.')),
    );
  }

  Future<void> _playAudio(FlashcardMedia media) async {
    await _speech.stop();
    if (!mounted) return;
    try {
      await _audioPlayer.play(
        BytesSource(base64Decode(media.data), mimeType: media.mimeType),
      );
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
    }
  }

  Widget _cardMedia(BookFlashcard card) {
    if (card.media.isEmpty) return const SizedBox.shrink();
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
              !card.front.contains(item.name) &&
              !card.back.contains(item.name))
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.memory(
                base64Decode(item.data),
                height: 160,
                fit: BoxFit.contain,
              ),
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

  Widget _ratingButton(FlashcardRating rating, String label, Color color) =>
      Expanded(
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: color,
            padding: const EdgeInsets.symmetric(horizontal: 3),
            minimumSize: Size(
              0,
              _deck.settings["largeButtons"] == true ? 76 : 52,
            ),
          ),
          onPressed: _saving ? null : () => unawaited(_rate(rating)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(child: Text(label)),
              if (_deck.settings['intervals'] == true)
                FittedBox(
                  child: Text(
                    _delayLabel(
                      prediction(_deck, _currentCard!, rating, DateTime.now()),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );

  @override
  void dispose() {
    keys.HardwareKeyboard.instance.removeHandler(_shortcut);
    listener.dispose();
    _persist();
    _ticker?.cancel();
    unawaited(_speech.dispose());
    unawaited(_audioPlayer.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layout = _deck.layout(_revealed);
    final bg = _deck.option('background');
    final goal = _deck.option('goal');
    final strings = AppLocalizations.of(context)!;
    final card = _currentCard;
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_deck.name),
          actions: [
            if (card != null)
              IconButton(
                onPressed: _saving ? null : _pause,
                icon: Icon(run.paused ? Icons.play_arrow : Icons.pause),
              ),
            if (card != null && !run.paused)
              IconButton(
                tooltip: 'Informações do cartão',
                icon: const Icon(Icons.info_outline),
                onPressed: () => showMemory(context, _deck, card),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: Text(
                  strings.progressCounter(
                    math.min(_index + 1, (_index + run.queue.length)),
                    (_index + run.queue.length),
                  ),
                ),
              ),
            ),
          ],
        ),
        body: run.paused
            ? Center(
                child: FilledButton(
                  onPressed: _pause,
                  child: const Text('Retomar'),
                ),
              )
            : card == null
            ? Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.check_circle_outline, size: 56),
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
                        Text('${run.completedMs ~/ 1000} s'),
                        for (final (i, label) in [
                          strings.again,
                          strings.hard,
                          strings.good,
                          strings.easy,
                        ].indexed)
                          Text('$label: ${run.grades[i]}'),
                      ],
                      if (_invite)
                        Wrap(
                          alignment: WrapAlignment.center,
                          children: [
                            TextButton.icon(
                              icon: const Icon(Icons.star_border),
                              label: const Text('Avaliar o ReadCon no GitHub'),
                              onPressed: _openRepository,
                            ),
                            TextButton(
                              onPressed: () => setState(() => _invite = false),
                              child: const Text('Dispensar'),
                            ),
                          ],
                        ),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.pop(context, _index > 0),
                        icon: const Icon(Icons.done),
                        label: const Text('Fechar'),
                      ),
                    ],
                  ),
                ),
              )
            : Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    if (goal > 0 || _deck.settings['timer'] == true)
                      Text(
                        [
                          if (goal > 0)
                            'Meta: ${_deck.studiedCards(DateTime.now())}/$goal',
                          if (_deck.settings['timer'] == true)
                            '${elapsed.inSeconds} s',
                        ].join(' · '),
                      ),
                    Text(
                      strings.reviewQueueCounts(
                        _deck.dueCount(DateTime.now()),
                        _deck.newCount,
                      ),
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    if (card.tags.isNotEmpty)
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final tag in card.tags)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                child: Chip(label: Text(tag)),
                              ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: GestureDetector(
                        onHorizontalDragEnd: (e) {
                          if ((e.primaryVelocity ?? 0).abs() < 180) return;
                          if (!_revealed) {
                            _flip();
                            return;
                          }
                          unawaited(
                            _rate(
                              e.primaryVelocity! < 0
                                  ? FlashcardRating.again
                                  : FlashcardRating.good,
                            ),
                          );
                        },
                        child: InkWell(
                          onTap: _flip,
                          borderRadius: BorderRadius.circular(20),
                          child: Card(
                            color: bg != 0
                                ? Color(bg)
                                : Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                            child: SizedBox(
                              width: double.infinity,
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.all(28),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: double.infinity,
                                      child: CardContent(
                                        _applyTemplate(
                                          _revealed
                                              ? _deck.backTemplate
                                              : _deck.frontTemplate,
                                          card,
                                        ),
                                        card.media,
                                        align: ['code', 'left'].contains(layout)
                                            ? TextAlign.start
                                            : TextAlign.center,
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineSmall
                                            ?.copyWith(
                                              fontSize:
                                                  _deck.option('size', 24) *
                                                  (layout == 'large'
                                                      ? 1.5
                                                      : 1.0),
                                              fontFamily: layout == 'code'
                                                  ? 'monospace'
                                                  : null,
                                              fontWeight: layout == 'large'
                                                  ? FontWeight.bold
                                                  : null,
                                              color: bg == 0
                                                  ? null
                                                  : Colors.black87,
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
                                            onEdit: _persist,
                                            key: ValueKey((
                                              card.id,
                                              _index,
                                              field.name,
                                            )),
                                          ),
                                        if (field.kind == 'image' &&
                                            field.x != null)
                                          for (final m in card.media.where(
                                            (m) => m.name == field.value,
                                          ))
                                            _MarkedImage(
                                              m,
                                              field,
                                              revealed: _revealed,
                                            ),
                                      ],
                                    if (_revealed &&
                                        _speechText(card).isNotEmpty)
                                      TextButton.icon(
                                        onPressed: _saving ? null : _readCard,
                                        icon: const Icon(
                                          Icons.volume_up_outlined,
                                        ),
                                        label: const Text('Ouvir novamente'),
                                      ),
                                    _cardMedia(card),
                                    if (!_revealed) ...[
                                      const SizedBox(height: 16),
                                      Text(strings.tapToRevealAnswer),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_revealed)
                      Row(
                        textDirection: _deck.settings['reverse'] == true
                            ? TextDirection.rtl
                            : TextDirection.ltr,
                        children: [
                          _ratingButton(
                            FlashcardRating.again,
                            strings.again,
                            Theme.of(context).colorScheme.error,
                          ),
                          const SizedBox(width: 6),
                          _ratingButton(
                            FlashcardRating.hard,
                            strings.hard,
                            Theme.of(context).colorScheme.tertiary,
                          ),
                          const SizedBox(width: 6),
                          _ratingButton(
                            FlashcardRating.good,
                            strings.good,
                            Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 6),
                          _ratingButton(
                            FlashcardRating.easy,
                            strings.easy,
                            Theme.of(context).colorScheme.secondary,
                          ),
                        ],
                      )
                    else
                      FilledButton.icon(
                        onPressed: _flip,
                        icon: const Icon(Icons.visibility_outlined),
                        label: Text(strings.showAnswer),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}
