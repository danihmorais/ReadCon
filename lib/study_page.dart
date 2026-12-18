// ignore_for_file: curly_braces_in_flow_control_structures

part of 'main.dart';

class StudyPage extends StatefulWidget {
  const StudyPage({super.key, required this.deck, required this.onSave});
  final FlashcardDeck deck;
  final Future<void> Function() onSave;

  @override
  State<StudyPage> createState() => _StudyPageState();
}

class _StudyPageState extends State<StudyPage> {
  Timer? _ticker;
  List<String> _queue = [];
  final _timer = Stopwatch();
  bool _saving = false;
  int _index = 0;
  bool _revealed = false;
  int _reviewedThisSession = 0;
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    if (widget.deck.settings['timer'] == true) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
    _refreshQueue();
  }

  void _refreshQueue() {
    _timer
      ..reset()
      ..start();
    final now = DateTime.now();
    setState(() {
      _queue = widget.deck.session(now);
      _index = 0;
      _revealed = false;
      _reviewedThisSession = 0;
    });
  }

  BookFlashcard? get _currentCard {
    if (_index >= _queue.length) return null;
    final id = _queue[_index];
    return widget.deck.cards.where((card) => card.id == id).firstOrNull;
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
    if (card == null || _saving) return;
    final cardIndex = widget.deck.cards.indexOf(card);
    final before = BookFlashcard.fromJson(card.toJson());
    setState(() => _saving = true);
    _timer.stop();
    widget.deck.review(card, rating, DateTime.now(), duration: _timer.elapsed);
    try {
      await widget.onSave();
      if (!mounted) return;
      setState(() {
        _saving = false;
        _timer
          ..reset()
          ..start();
        if (rating == FlashcardRating.again &&
            widget.deck.settings['repeat'] == true) {
          _queue.add(card.id);
        }
        _index++;
        _revealed = false;
        _reviewedThisSession++;
      });
    } catch (error) {
      widget.deck.cards[cardIndex] = before;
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

  Future<void> _playAudio(FlashcardMedia media) async {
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
          style: FilledButton.styleFrom(backgroundColor: color),
          onPressed: _saving ? null : () => unawaited(_rate(rating)),
          child: Text(label),
        ),
      );

  @override
  void dispose() {
    _ticker?.cancel();
    unawaited(_audioPlayer.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layout = widget.deck.layout(_revealed);
    final bg = widget.deck.option('background');
    final goal = widget.deck.option('goal');
    final strings = AppLocalizations.of(context)!;
    final card = _currentCard;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.deck.name),
        actions: [
          if (card != null)
            IconButton(
              tooltip: 'Informações do cartão',
              icon: const Icon(Icons.info_outline),
              onPressed: () => showMemory(context, widget.deck, card),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: Text(
                strings.progressCounter(
                  math.min(_index + 1, _queue.length),
                  _queue.length,
                ),
              ),
            ),
          ),
        ],
      ),
      body: card == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.check_circle_outline, size: 56),
                    const SizedBox(height: 12),
                    Text(
                      _reviewedThisSession > 0
                          ? strings.flashcardSessionComplete(
                              _reviewedThisSession,
                            )
                          : strings.noCardsToReview,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: _refreshQueue,
                      icon: const Icon(Icons.refresh),
                      label: Text(strings.refreshReviewQueue),
                    ),
                  ],
                ),
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  if (goal > 0 || _ticker != null)
                    Text(
                      [
                        if (goal > 0)
                          'Meta: ${widget.deck.todayReviews(DateTime.now())}/$goal',
                        if (_ticker != null) '${_timer.elapsed.inSeconds} s',
                      ].join(' · '),
                    ),
                  Text(
                    strings.reviewQueueCounts(
                      widget.deck.dueCount(DateTime.now()),
                      widget.deck.newCount,
                    ),
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _revealed = !_revealed),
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
                                          ? widget.deck.backTemplate
                                          : widget.deck.frontTemplate,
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
                                              widget.deck.option('size', 24) *
                                              (layout == 'large' ? 1.5 : 1.0),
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
                                _cardMedia(card),
                                if (card.tags.isNotEmpty) ...[
                                  const SizedBox(height: 16),
                                  Wrap(
                                    spacing: 6,
                                    children: [
                                      for (final tag in card.tags)
                                        Chip(label: Text(tag)),
                                    ],
                                  ),
                                ],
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
                  const SizedBox(height: 12),
                  if (_revealed)
                    Row(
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
                      onPressed: () => setState(() => _revealed = true),
                      icon: const Icon(Icons.visibility_outlined),
                      label: Text(strings.showAnswer),
                    ),
                ],
              ),
            ),
    );
  }
}
