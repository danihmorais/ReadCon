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
      var remaining = deck.remainingNew(now);
      for (final c in deck.cards) {
        if (!c.isDue(now) ||
            wanted.isNotEmpty &&
                !c.tags.any((t) => wanted.contains(t.toLowerCase()))) {
          continue;
        }
        if (c.isNew) {
          if (remaining == 0) continue;
          remaining--;
          fresh.add(StudyTarget(deck, c.id));
        } else {
          due.add(StudyTarget(deck, c.id));
        }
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
      return due.followedBy(fresh).take(limit).toList();
    }
    return [...due, ...fresh];
  }
}

class _StudyLibrary extends StatefulWidget {
  const _StudyLibrary(this.decks, this.save, this.onReview);
  final Future<void> Function(FlashcardDeck, int)? onReview;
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
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(content: Text(_appStrings(context).flashcardSaveError(errorText(e)))),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> nameFilter(StudyFilter filter) async {
    final s = _appStrings(context);
    final saved = records('savedReviews');
    final key = GlobalKey<FormState>();
    var name = '';
    final result = await showDialog<String>(
      barrierDismissible: false,
      context: context,
      builder: (ctx) {
        void submit() {
          if (key.currentState!.validate()) Navigator.pop(ctx, name);
        }

        return AlertDialog(
          title: Text(s.saveReviewName),
          content: Form(
            key: key,
            child: TextFormField(
              autofocus: true,
              decoration: InputDecoration(labelText: s.reviewName),
              onChanged: (v) => name = v.trim(),
              onFieldSubmitted: (_) => submit(),
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: (_) =>
                  name.isEmpty ||
                      saved.keys.any(
                        (k) => k.toLowerCase() == name.toLowerCase(),
                      )
                  ? s.uniqueReview
                  : null,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(s.cancel),
            ),
            FilledButton(onPressed: submit, child: Text(s.saveButton)),
          ],
        );
      },
    );
    if (!mounted || result == null) return;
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
    final progressError = _appStrings(context).uiProgressNotSaved;
    final queue = course.sections[index].queue(widget.decks);
    if (queue.isEmpty && index == course.position) {
      final skip = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(_appStrings(ctx).sectionEmpty),
          content: Text(_appStrings(ctx).skipSectionPrompt),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(_appStrings(ctx).cancel)),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(_appStrings(ctx).uiSkipSection)),
          ],
        ),
      );
      if (skip == true && mounted) {
        await write('courses', records('courses')..[id] = course.advance(index).toJson());
      }
      return;
    }
    if (queue.isEmpty) {
      ScaffoldMessenger.of(context).showTimedNotice(
        SnackBar(content: Text(_appStrings(context).sectionEmpty)),
      );
      return;
    }
    await launchStudy(
      context,
      widget.decks,
      queue,
      'course.$id.$index',
      widget.save,
      onReview: widget.onReview,
      undoFinish: () async {
        if (!await write(
          'courses',
          records('courses')..[id] = course.toJson(),
        )) {
          throw StateError(progressError);
        }
      },
      finish: () async {
        final next = course.advance(index);
        if (next == course) {
          await widget.save();
          return;
        }
        if (!await write('courses', records('courses')..[id] = next.toJson())) {
          throw StateError(progressError);
        }
      },
    );
    if (mounted) setState(() {});
  }

  Widget courseView(String id, StudyCourse course) => ExpansionTile(
    title: Text(course.title),
    subtitle: Text(
      course.done
          ? _appStrings(context).courseDone
          : '${_appStrings(context).courseSections} · ${course.position}/${course.sections.length}',
    ),
    children: [
      for (final (i, s) in course.sections.indexed)
        ListTile(
          title: Text(s.title),
          subtitle: Text(
            [
              widget.decks.where((d) => d.id == s.deckId).firstOrNull?.name ??
                  _appStrings(context).missingDeck,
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
      onReview: widget.onReview,
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = _appStrings(context);
    final filter = StudyFilter(Set.of(selected), tags.text, limit);
    final count = quick && limit <= 0
        ? 0
        : filter.select(widget.decks, DateTime.now()).length;
    final hierarchy = _DeckIndex(widget.decks);
    final children = <String?, List<FlashcardDeck>>{};
    final descendants = <String, Set<String>>{};
    for (final deck in orderedDecks(widget.decks)) {
      if (deck.archived) continue;
      final parent = hierarchy.folders[deck.parentId];
      (children[parent?.id] ??= []).add(deck);
      if (deck.folder) continue;
      for (final folder in hierarchy.ancestorsOf(deck)) {
        (descendants[folder.id] ??= <String>{}).add(deck.id);
      }
    }
    Widget branch(FlashcardDeck d) {
      if (!d.folder) {
        return CheckboxListTile(
          value: selected.contains(d.id),
          title: Text(d._displayName(context)),
          subtitle: Text(
            s.reviewQueueCounts(d.dueCount(DateTime.now()), d.newCount),
          ),
          onChanged: (v) => setState(() {
            if (v == true) {
              selected.add(d.id);
            } else {
              selected.remove(d.id);
            }
          }),
        );
      }
      final ids = descendants[d.id] ?? const <String>{};
      final marked = ids.intersection(selected).length;
      return ExpansionTile(
        key: PageStorageKey(d.id),
        tilePadding: EdgeInsets.zero,
        leading: Checkbox(
          tristate: true,
          value: marked == 0
              ? false
              : marked == ids.length
              ? true
              : null,
          onChanged: ids.isEmpty
              ? null
              : (_) => setState(() {
                  if (marked == ids.length) {
                    selected.removeAll(ids);
                  } else {
                    selected.addAll(ids);
                  }
                }),
        ),
        title: Text(d._displayName(context)),
        subtitle: Text('$marked / ${ids.length}'),
        children: [
          for (final child in children[d.id] ?? const <FlashcardDeck>[])
            Builder(builder: (_) => branch(child)),
        ],
      );
    }

    String details(StudyFilter f) => [
      s.deckCount(active.where((d) => f.ids.contains(d.id)).length),
      if (f.limit > 0) '${s.sessionLimit} · ${f.limit}',
      if (f.tags.isNotEmpty) f.tags,
    ].join(' · ');

    final saved = records('savedReviews');
    return Scaffold(
      appBar: AppBar(actions: _infoActions(context), title: Text(s.studyHub)),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            onPressed: saving || count == 0 ? null : () => start(filter),
            child: Text('${s.studyAction} ($count)'),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextButton(
            onPressed: () => setState(() {
              if (selected.isEmpty) {
                selected.addAll(active.map((d) => d.id));
              } else {
                selected.clear();
              }
            }),
            child: Text(selected.isEmpty ? s.selectEvery : s.clearSelected),
          ),
          for (final d in children[null] ?? const <FlashcardDeck>[]) branch(d),
          const Divider(),
          TextField(
            controller: tags,
            decoration: InputDecoration(labelText: s.tagList),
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
            child: Text(s.saveReviewName),
          ),
          for (final entry in saved.entries)
            ListTile(
              title: Text(entry.key),
              subtitle: Text(details(StudyFilter.read(entry.value))),
              leading: const Icon(Icons.play_arrow),
              onTap: saving ? null : () => start(StudyFilter.read(entry.value)),
              trailing: IconButton(
                tooltip: s.deleteButton,
                icon: const Icon(Icons.delete_outline),
                onPressed: saving
                    ? null
                    : () async {
                        final ok = await write(
                          'savedReviews',
                          saved..remove(entry.key),
                        );
                        if (!ok || !context.mounted) return;
                        _offerUndo(context, s.reviewDeleted, () async {
                          if (!mounted) return;
                          final now = records('savedReviews');
                          if (!now.containsKey(entry.key)) {
                            await write(
                              'savedReviews',
                              now..[entry.key] = entry.value,
                            );
                          }
                        });
                      },
              ),
            ),
          ListTile(
            leading: const Icon(Icons.insights),
            title: Text(s.statistics),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => StudyDashboard(widget.decks)),
            ),
          ),
          ExpansionTile(
            leading: const Icon(Icons.school),
            title: Text(s.coursePlans),
            children: [
              Text(s.courseHint),
              for (final entry in records('courses').entries)
                courseView(entry.key, StudyCourse.read(entry.value)),
              OutlinedButton(
                onPressed: saving || active.isEmpty ? null : createCourse,
                child: Text(s.createCourseLabel),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
