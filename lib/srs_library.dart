part of 'main.dart';

class StudyFilter {
  StudyFilter(this.ids, this.tags, [this.limit = 0]);
  final int limit;
  factory StudyFilter.read(Map data) => StudyFilter(
    Set<String>.from(data['ids']),
    data['tags'],
    data['limit'] ?? 0,
  );
  final Set<String> ids;
  final String tags;
  Map<String, dynamic> toJson() => {
    'ids': ids.toList()..sort(),
    'tags': tags,
    'limit': limit,
  };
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
                !c.tags.any((t) => wanted.contains(t.toLowerCase()))) {
          continue;
        }
        (c.isNew ? fresh : due).add(StudyTarget(deck, c.id));
      }
    }
    if (limit > 0) {
      final dates = {
        for (final d in decks)
          for (final c in d.cards) (d.id, c.id): c.dueAt ?? now,
      };
      due.sort(
        (a, b) => dates[(a.deck.id, a.cardId)]!.compareTo(
          dates[(b.deck.id, b.cardId)]!,
        ),
      );
      return due.take(limit).toList();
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
  int limit = 0;
  bool quick = false;
  bool saving = false;
  FlashcardDeck? get inbox => widget.decks.where((d) => d.inbox).firstOrNull;
  Map<String, dynamic> records(String key) =>
      Map<String, dynamic>.from(inbox?.settings[key] as Map? ?? {});
  Future<bool> write(String key, Map<String, dynamic> values) async {
    if (saving) return false;
    final existing = inbox;
    final deck = existing ?? FlashcardDeck(name: 'Inbox', id: 'readcon-inbox');
    if (existing == null) widget.decks.insert(0, deck);
    final old = deck.settings;
    deck.settings = {...old, key: values};
    setState(() => saving = true);
    try {
      await widget.save();
      return true;
    } catch (e) {
      deck.settings = old;
      if (existing == null) widget.decks.remove(deck);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Erro ao salvar: $e')));
      }
      return false;
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> nameFilter(StudyFilter filter) async {
    var name = '';
    final saved = records('savedReviews');
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Salvar revisão'),
        content: TextField(
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nome da revisão'),
          onChanged: (s) => name = s.trim(),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx, name),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    if (!mounted || result == null) return;
    if (result.isEmpty || saved.containsKey(result)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Escolha um nome novo.')));
      return;
    }
    await write('savedReviews', saved..[result] = filter.toJson());
  }

  final tags = TextEditingController();
  @override
  void dispose() {
    tags.dispose();
    super.dispose();
  }

  Future<void> createCourse() async {
    final course = await _createCourse(context, widget.decks);
    if (course != null && mounted) {
      await write(
        'courses',
        records('courses')..[_newFlashcardId()] = course.toJson(),
      );
    }
  }

  Future<void> studySection(String id, StudyCourse course, int index) async {
    final queue = course.sections[index].queue(widget.decks);
    if (queue.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Seção sem cartões disponíveis. Verifique o baralho e a tag.',
          ),
        ),
      );
      return;
    }
    await launchStudy(
      context,
      widget.decks,
      queue,
      'course.$id.$index',
      widget.save,
      undoFinish: () async {
        if (!await write(
          'courses',
          records('courses')..[id] = course.toJson(),
        )) {
          throw StateError('Progresso não salvo');
        }
      },
      finish: () async {
        final next = course.advance(index);
        if (next == course) {
          await widget.save();
          return;
        }
        if (!await write('courses', records('courses')..[id] = next.toJson())) {
          throw StateError('Progresso não salvo');
        }
      },
    );
    if (mounted) setState(() {});
  }

  Widget courseView(String id, StudyCourse course) => ExpansionTile(
    title: Text(course.title),
    subtitle: Text(
      course.done
          ? 'Concluído'
          : '${course.position} de ${course.sections.length} seções concluídas',
    ),
    children: [
      for (final (i, s) in course.sections.indexed)
        ListTile(
          title: Text(s.title),
          subtitle: Text(
            [
              widget.decks.where((d) => d.id == s.deckId).firstOrNull?.name ??
                  'Baralho ausente',
              if (s.tag.isNotEmpty) s.tag,
            ].join(' · '),
          ),
          leading: Icon(
            i < course.position
                ? Icons.check_circle
                : i == course.position
                ? Icons.play_circle
                : Icons.lock_outline,
          ),
          onTap: i > course.position || saving
              ? null
              : () => studySection(id, course, i),
        ),
    ],
  );

  Future<void> start(StudyFilter filter) async {
    await launchStudy(
      context,
      widget.decks,
      filter.select(widget.decks, DateTime.now()),
      'mix.${sha1.convert(utf8.encode(jsonEncode(filter)))}',
      widget.save,
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final filter = StudyFilter(selected, tags.text, limit);
    final saved = records('savedReviews');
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
          ExpansionTile(
            leading: const Icon(Icons.school),
            title: const Text('Planos de estudo e cursos'),
            children: [
              const Text(
                'Estude todos os cartões ativos da seção, inclusive os que ainda não venceram. Cada nota atualiza o agendamento.',
              ),
              for (final entry in records('courses').entries)
                courseView(entry.key, StudyCourse.read(entry.value)),
              OutlinedButton(
                onPressed: saving || active.isEmpty ? null : createCourse,
                child: const Text('Novo curso'),
              ),
            ],
          ),
          TextField(
            controller: tags,
            decoration: const InputDecoration(
              labelText: 'Qualquer tag (separe por vírgulas)',
            ),
            onChanged: (_) => setState(() {}),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: quick,
            title: Text(AppLocalizations.of(context)!.quickReview),
            subtitle: quick
                ? null
                : Text(AppLocalizations.of(context)!.allEligible),
            onChanged: (v) => setState(() {
              quick = v;
              limit = v ? 20 : 0;
            }),
          ),
          if (quick)
            TextFormField(
              initialValue: '20',
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context)!.sessionLimit,
                helperText: AppLocalizations.of(context)!.quickReview,
                errorText: limit <= 0 ? '≥ 1' : null,
              ),
              onChanged: (v) => setState(() => limit = int.tryParse(v) ?? 0),
            ),
          OutlinedButton(
            onPressed: saving || quick && limit <= 0 || selected.isEmpty
                ? null
                : () => nameFilter(filter),
            child: const Text('Salvar revisão'),
          ),
          for (final entry in saved.entries)
            ListTile(
              title: Text(entry.key),
              subtitle: Text(StudyFilter.read(entry.value).tags),
              leading: const Icon(Icons.play_arrow),
              onTap: () => start(StudyFilter.read(entry.value)),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: saving
                    ? null
                    : () => write('savedReviews', saved..remove(entry.key)),
              ),
            ),
          FilledButton(
            onPressed: selected.isEmpty || quick && limit <= 0
                ? null
                : () => start(filter),
            child: Text(
              'Revisar (${quick && limit <= 0 ? 0 : filter.select(widget.decks, DateTime.now()).length})',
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
              subtitle: Text(StudyStats([d], DateTime.now()).summary),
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
