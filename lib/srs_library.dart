part of 'main.dart';

class StudyFilter {
  StudyFilter(this.ids, this.tags);
  final Set<String> ids;
  final String tags;
  Map<String, dynamic> toJson() => {'ids': ids.toList()..sort(), 'tags': tags};
  List<StudyTarget> select(List<FlashcardDeck> decks, DateTime now) {
    final wanted = tags
        .toLowerCase()
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toSet();
    final due = <StudyTarget>[], fresh = <StudyTarget>[];
    for (final deck in decks) {
      if (deck.archived || deck.folder || !ids.contains(deck.id)) continue;
      for (final c in deck.cards) {
        if (!c.isDue(now) ||
            wanted.isNotEmpty &&
                !c.tags.any((t) => wanted.contains(t.toLowerCase())))
          continue;
        (c.isNew ? fresh : due).add(StudyTarget(deck, c.id));
      }
    }
    return [...due, ...fresh];
  }
}

class _StudyLibrary extends StatefulWidget {
  const _StudyLibrary(this.decks, this.save);
  final List<FlashcardDeck> decks;
  final Future<void> Function() save;
  @override
  State<_StudyLibrary> createState() => _StudyLibraryState();
}

class _StudyLibraryState extends State<_StudyLibrary> {
  Iterable<FlashcardDeck> get active =>
      widget.decks.where((d) => !d.folder && !d.archived);
  late final selected = active.map((d) => d.id).toSet();
  final tags = TextEditingController();
  @override
  void dispose() {
    tags.dispose();
    super.dispose();
  }

  Future<void> start(StudyFilter filter) async {
    await launchStudy(
      context,
      widget.decks,
      filter.select(widget.decks, DateTime.now()),
      'mix.' + sha1.convert(utf8.encode(jsonEncode(filter))).toString(),
      widget.save,
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final filter = StudyFilter(selected, tags.text);
    return Scaffold(
      appBar: AppBar(title: const Text('Revisão combinada')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            leading: const Icon(Icons.insights),
            title: const Text('Estatísticas de estudo'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => StudyDashboard(widget.decks)),
            ),
          ),
          TextField(
            controller: tags,
            decoration: const InputDecoration(
              labelText: 'Qualquer tag (separe por vírgulas)',
            ),
            onChanged: (_) => setState(() {}),
          ),
          FilledButton(
            onPressed: selected.isEmpty ? null : () => start(filter),
            child: Text(
              'Revisar (${filter.select(widget.decks, DateTime.now()).length})',
            ),
          ),
          TextButton(
            onPressed: () => setState(() {
              if (selected.isEmpty) {
                selected.addAll(active.map((d) => d.id));
              } else {
                selected.clear();
              }
            }),
            child: Text(
              selected.isEmpty ? 'Selecionar todos' : 'Limpar seleção',
            ),
          ),
          for (final d in active)
            CheckboxListTile(
              value: selected.contains(d.id),
              title: Text(d.pathIn(widget.decks)),
              onChanged: (v) => setState(() {
                if (v == true) {
                  selected.add(d.id);
                } else {
                  selected.remove(d.id);
                }
              }),
            ),
        ],
      ),
    );
  }
}
