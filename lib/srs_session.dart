part of 'main.dart';

class StudyTarget {
  StudyTarget(this.deck, this.cardId);
  final FlashcardDeck deck;
  final String cardId;
  int? position;
  BookFlashcard? get card {
    final index = position;
    final cards = deck.cards;
    if (index != null && index < cards.length && cards[index].id == cardId) {
      return cards[index];
    }
    final found = cards.indexWhere((c) => c.id == cardId);
    if (found < 0) return null;
    position = found;
    return cards[found];
  }
}

class StudyRun {
  StudyRun(this.queue) {
    final positions = <FlashcardDeck,Map<String,int>>{};
    for (final target in queue) {
      final deck = target.deck;
      final index = positions.putIfAbsent(deck, () => {
        for (final (i,card) in deck.cards.indexed) card.id:i,
      });
      target.position = index[target.cardId];
    }
  }
  final List<StudyTarget> queue;
  final againCounts = <StudyTarget, int>{};
  List<int> grades = List.filled(4, 0);
  int completedMs = 0, elapsedMs = 0;
  bool paused = false, revealed = false;
  Map<String, dynamic> answers = {};
  static String _content(BookFlashcard? card) =>
      jsonEncode([card?.front, card?.back, card?.fields, card?.type]);

  String snapshot({String? checkpointId}) {
    return jsonEncode({
      'checkpointId': ?checkpointId,
      'queue': [
        for (final t in queue) [t.deck.id, t.cardId, t.card?.reviewCount],
      ],
      'content': _content(queue.firstOrNull?.card),
      'version': queue.firstOrNull?.card?.reviewCount,
      'again': [
        for (final e in againCounts.entries)
          [e.key.deck.id, e.key.cardId, e.key.card?.reviewCount, e.value],
      ],
      'grades': grades,
      'total': completedMs,
      'elapsed': elapsedMs,
      'paused': paused,
      'shown': revealed,
      'answers': answers,
    });
  }

  static StudyRun? restore(String? data, List<FlashcardDeck> decks, {String? clock}) {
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
      final grades = List<int>.from(m['grades']);
      if (grades.length != FlashcardRating.values.length ||
          grades.any((n) => n < 0) || m['total'] is! int || m['total'] < 0) {
        return null;
      }
      final run = StudyRun(targets)
        ..grades = grades
        ..completedMs = m['total'];
      if (m['again'] is List) {
        final byId = {for (final t in targets) (t.deck.id, t.cardId): t};
        for (final row in m['again'] as List) {
          if (row is! List || row.length != 4 || row[0] is! String ||
              row[1] is! String || row[2] is! int || row[3] is! int ||
              row[3] <= 0 || versions[row[0]]?[row[1]] != row[2]) {
            continue;
          }
          final target = byId[(row[0], row[1])] ??
              StudyTarget(index[row[0]]!, row[1]);
          run.againCounts[target] = row[3];
        }
      }
      if (same && targets.first == first && m['content'] == _content(first.card)) {
        run
          ..elapsedMs = m['elapsed'] is int && m['elapsed'] >= 0 ? m['elapsed'] : 0
          ..paused = m['paused']
          ..revealed = m['shown']
          ..answers = m['answers'];
        if (clock != null && m['checkpointId'] is String) {
          final parts = clock.split('|');
          if (parts.length == 2 && parts.first == m['checkpointId']) {
            final saved = int.tryParse(parts.last);
            if (saved != null && saved > run.elapsedMs) run.elapsedMs = saved;
          }
        }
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
  Future<void> Function(FlashcardDeck, int)? onReview,
  Future<void> Function()? finish,
  Future<void> Function()? undoFinish,
}) async {
  final prefs = await PreferencesStore.getInstance();
  final key = 'study.run.$id';
  final clockKey = 'study.clock.$id';
  final writes = SerialTasks();
  var previous = StudyRun.restore(prefs.getString(key), decks, clock: prefs.getString(clockKey));
  if (!context.mounted) return null;
  if (previous != null) {
    final resume = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_appStrings(ctx).uiReviewInProgress),
        content: Text(_appStrings(ctx).resumeReviewPrompt(previous!.queue.length, queue.length)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(_appStrings(ctx).uiUseCurrentFilters)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(_appStrings(ctx).studyResume)),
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
  if (previous == null && queue.isEmpty && decks.isEmpty) return null;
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
        checkpoint: (s) => writes.run(() => prefs.writeBatch({key:s, clockKey:null})),
        saveClock: (value) => writes.run(() => prefs.setString(clockKey, value)),
      ),
    ),
  );
}
