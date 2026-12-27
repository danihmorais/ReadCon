part of 'main.dart';

const _awardIds = ['r1', 'r10000', 'r100000', 's7', 's30', 's365'];
Map<String, String> _awards(BuildContext context) => {
  'r1': _appStrings(context).firstStudyTitle,
  'r10000': _appStrings(context).ui10000Reviews,
  'r100000': _appStrings(context).ui100000Reviews,
  's7': _appStrings(context).ui7DaysInARow,
  's30': _appStrings(context).ui30DaysInARow,
  's365': _appStrings(context).ui365DaysInARow,
};

Map<String, dynamic> studyAwards(FlashcardDeck deck, DateTime now) {
  final earned = Map<String, dynamic>.from(
    deck.settings['awards'] as Map? ?? {},
  );
  if (_awardIds.every(earned.containsKey)) return earned;
  final stats = StudyStats([deck], now);
  int reviews = 0, streak = 0;
  DateTime? previous;
  for (final day in stats.days.keys.toList()..sort()) {
    reviews += stats.days[day]!.reviews;
    streak = previous != null && day.difference(previous).inDays == 1
        ? streak + 1
        : 1;
    previous = day;
    for (final id in _awardIds) {
      final count = id.startsWith('s') ? streak : reviews;
      if (count >= int.parse(id.substring(1))) {
        earned.putIfAbsent(id, () => day.toIso8601String().split('T').first);
      }
    }
  }
  return earned;
}

class _AwardsPage extends StatelessWidget {
  const _AwardsPage(this.decks);
  final List<FlashcardDeck> decks;
  @override
  Widget build(BuildContext context) {
    final hierarchy = _DeckIndex(decks);
    final strings = _appStrings(context);
    final dates = DateFormat.yMd(strings.localeName);
    String earnedDate(Object? value) {
      if (value == null) return strings.uiPending;
      final date = DateTime.tryParse(value.toString());
      return date == null ? value.toString() : dates.format(date);
    }

    return Scaffold(
      appBar: AppBar(
        actions: _infoActions(context),
        title: Text(_appStrings(context).awardsTitle),
      ),
      body: ListView(
        children: [
          for (final deck in decks.where((d) => !d.folder))
            Builder(
              builder: (_) {
                final earned = studyAwards(deck, DateTime.now());
                return ExpansionTile(
                  title: Text(_trail(context, deck, decks, hierarchy)),
                  initiallyExpanded: decks.length == 1,
                  subtitle: Text(
                    _appStrings(context)
                        .awardsProgress(earned.length, _awardIds.length),
                  ),
                  children: [
                    for (final entry in _awards(context).entries)
                      ListTile(
                        leading: Icon(
                          earned.containsKey(entry.key)
                              ? Icons.emoji_events
                              : Icons.lock_outline,
                        ),
                        title: Text(entry.value),
                        subtitle: Text(
                          earnedDate(earned[entry.key]),
                        ),
                      ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}
