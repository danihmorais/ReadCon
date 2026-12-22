part of 'main.dart';

class StudyTarget {
  StudyTarget(this.deck, this.cardId);
  final FlashcardDeck deck;
  final String cardId;
  BookFlashcard? get card =>
      deck.cards.where((c) => c.id == cardId).firstOrNull;
}

class StudyRun {
  StudyRun(this.queue);
  final List<StudyTarget> queue;
  List<int> grades = List.filled(4, 0);
  int completedMs = 0, elapsedMs = 0;
  bool paused = false, revealed = false;
  Map<String, dynamic> answers = {};
  static String _content(BookFlashcard? card) =>
      jsonEncode([card?.front, card?.back, card?.fields, card?.type]);

  String snapshot() {
    final versions = {
      for (final deck in queue.map((t) => t.deck).toSet())
        for (final card in deck.cards) (deck.id, card.id): card.reviewCount,
    };
    return jsonEncode({
      'queue': [
        for (final t in queue) [t.deck.id, t.cardId, versions[(t.deck.id, t.cardId)]],
      ],
      'content': _content(queue.firstOrNull?.card),
      'version': queue.firstOrNull?.card?.reviewCount,
      'grades': grades,
      'total': completedMs,
      'elapsed': elapsedMs,
      'paused': paused,
      'shown': revealed,
      'answers': answers,
    });
  }

  static StudyRun? restore(String? data, List<FlashcardDeck> decks) {
    if (data == null) return null;
    try {
      final m = jsonDecode(data);
      final index = {
        for (final d in decks)
          if (!d.folder && !d.archived) d.id: d,
      };
      final versions = {
        for (final d in index.values)
          d.id: {
            for (final c in d.cards)
              if (!c.suspended) c.id: c.reviewCount,
          },
      };
      final rows = m['queue'] as List;
      final targets = [
        for (final row in rows)
          if (versions[row[0]]?.containsKey(row[1]) == true &&
              (row.length < 3 || versions[row[0]]![row[1]] == row[2]))
            StudyTarget(index[row[0]]!, row[1]),
      ];
      if (targets.isEmpty) return null;
      final first = targets.first;
      final same =
          rows.first[0] == first.deck.id && rows.first[1] == first.cardId;
      if (same && first.card!.reviewCount != m['version']) targets.removeAt(0);
      if (targets.isEmpty) return null;
      final run = StudyRun(targets)
        ..grades = List<int>.from(m['grades'])
        ..completedMs = m['total'];
      if (same && targets.first == first && m['content'] == _content(first.card)) {
        run
          ..elapsedMs = m['elapsed']
          ..paused = m['paused']
          ..revealed = m['shown']
          ..answers = m['answers'];
      }
      return run;
    } catch (_) {
      return null;
    }
  }
}

Future<bool?> launchStudy(
  BuildContext context,
  List<FlashcardDeck> decks,
  List<StudyTarget> queue,
  String id,
  Future<void> Function() save, {
  Future<void> Function(FlashcardDeck)? onReview,
  Future<void> Function()? finish,
  Future<void> Function()? undoFinish,
}) async {
  final prefs = await PreferencesStore.getInstance();
  final key = 'study.run.$id';
  var previous = StudyRun.restore(prefs.getString(key), decks);
  if (!context.mounted) return null;
  if (previous != null) {
    final resume = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Revisão em andamento'),
        content: Text('Retomar ${previous!.queue.length} cartões pendentes ou iniciar uma nova fila com os filtros atuais (${queue.length})?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Usar filtros atuais')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Retomar')),
        ],
      ),
    );
    if (resume == null || !context.mounted) return null;
    if (!resume) {
      previous = null;
      await prefs.remove(key);
    }
  }
  if (!context.mounted) return null;
  if (previous == null &&
      queue.isNotEmpty &&
      prefs.getBool('study.help') != true) {
    final start = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_appStrings(ctx).firstStudyTitle),
        content: Text(_appStrings(ctx).firstStudyHelp),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(_appStrings(ctx).startSession),
          ),
        ],
      ),
    );
    if (start != true) return null;
    await prefs.setBool('study.help', true);
  }
  if (!context.mounted) return null;
  final run = previous ?? StudyRun(queue);
  return Navigator.push<bool>(
    context,
    MaterialPageRoute(
      builder: (_) => StudyPage(
        deck: run.queue.firstOrNull?.deck ?? decks.first,
        onSave: save,
        onReview: onReview,
        onFinish: finish,
        undoFinish: undoFinish,
        run: run,
        checkpoint: (s) =>
            s == null ? prefs.remove(key) : prefs.setString(key, s),
      ),
    ),
  );
}
