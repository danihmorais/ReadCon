part of 'main.dart';

const _awards = {
  'r1': 'Primeira revisão',
  'r10000': '10 mil revisões',
  'r100000': '100 mil revisões',
  's7': '7 dias seguidos',
  's30': '30 dias seguidos',
  's365': '365 dias seguidos',
};

Map<String, dynamic> studyAwards(FlashcardDeck deck, DateTime now) {
  final earned = Map<String, dynamic>.from(
    deck.settings['awards'] as Map? ?? {},
  );
  if (_awards.keys.every(earned.containsKey)) return earned;
  final stats = StudyStats([deck], now);
  int reviews = 0, streak = 0;
  DateTime? previous;
  for (final day in stats.days.keys.toList()..sort()) {
    reviews += stats.days[day]!.reviews;
    streak = previous != null && day.difference(previous).inDays == 1
        ? streak + 1
        : 1;
    previous = day;
    for (final id in _awards.keys) {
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
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      actions: _infoActions(context),
      title: const Text('Conquistas'),
    ),
    body: ListView(
      children: [
        for (final deck in decks.where((d) => !d.folder))
          Builder(
            builder: (_) {
              final earned = studyAwards(deck, DateTime.now());
              return ExpansionTile(
                title: Text(deck.pathIn(decks)),
                initiallyExpanded: decks.length == 1,
                subtitle: Text('${earned.length} de ${_awards.length}'),
                children: [
                  for (final entry in _awards.entries)
                    ListTile(
                      leading: Icon(
                        earned.containsKey(entry.key)
                            ? Icons.emoji_events
                            : Icons.lock_outline,
                      ),
                      title: Text(entry.value),
                      subtitle: Text(earned[entry.key] ?? 'Pendente'),
                    ),
                ],
              );
            },
          ),
      ],
    ),
  );
}
