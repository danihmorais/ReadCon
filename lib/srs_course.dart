part of 'main.dart';

class StudySection {
  StudySection(this.title, this.deckId, [this.tag = '']);
  String title, deckId, tag;
  Map<String, String> toJson() => {'title': title, 'deck': deckId, 'tag': tag};
  List<StudyTarget> queue(List<FlashcardDeck> decks) => [
    for (final d in decks)
      if (d.id == deckId && !d.folder && !d.archived)
        for (final c in d.cards)
          if (!c.suspended &&
              (tag.isEmpty ||
                  c.tags.any((t) => t.toLowerCase() == tag.toLowerCase())))
            StudyTarget(d, c.id),
  ];
}

class StudyCourse {
  StudyCourse(this.title, this.sections, [this.position = 0]);
  final String title;
  final List<StudySection> sections;
  final int position;
  bool get done => position >= sections.length;
  StudyCourse advance(int index) => index == position && !done
      ? StudyCourse(title, sections, position + 1)
      : this;
  Map<String, dynamic> toJson() => {
    'title': title,
    'sections': [for (final s in sections) s.toJson()],
    'position': position,
  };
  factory StudyCourse.read(Map m) => StudyCourse(m['title'], [
    for (final s in m['sections'])
      StudySection(s['title'], s['deck'], s['tag']),
  ], m['position']);
}

Future<StudyCourse?> _createCourse(
  BuildContext context,
  List<FlashcardDeck> decks,
) {
  final available = decks.where((d) => !d.folder && !d.archived).toList();
  final form = GlobalKey<FormState>();
  var name = '';
  final sections = <StudySection>[];
  void add() => sections.add(
    StudySection(
      _appStrings(context).uiTopic(sections.length + 1),
      available[sections.length % available.length].id,
    ),
  );
  for (int i = 0; i < 3; i++) {
    add();
  }
  return showDialog<StudyCourse>(
    barrierDismissible: false,
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (context, update) => AlertDialog(
        title: Text(_appStrings(context).createCourseLabel),
        content: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  decoration: InputDecoration(
                    labelText: _appStrings(context).uiCourseName,
                  ),
                  onChanged: (v) => name = v.trim(),
                  validator: (_) =>
                      name.isEmpty ? _appStrings(context).uiEnterAName : null,
                ),
                for (final s in sections)
                  Column(
                    key: ObjectKey(s),
                    children: [
                      const Divider(),
                      TextFormField(
                        initialValue: s.title,
                        decoration: InputDecoration(
                          labelText: _appStrings(context).uiSection,
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.remove_circle_outline),
                            onPressed: sections.length <= 1
                                ? null
                                : () => update(() => sections.remove(s)),
                          ),
                        ),
                        onChanged: (v) => s.title = v.trim(),
                        validator: (_) => s.title.isEmpty
                            ? _appStrings(context).uiEnterATopic
                            : null,
                      ),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: s.deckId,
                        items: [
                          for (final d in available)
                            DropdownMenuItem(
                              value: d.id,
                              child: Text(
                                _trail(context, d, decks),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (v) => update(() => s.deckId = v!),
                      ),
                      TextFormField(
                        decoration: InputDecoration(
                          labelText: _appStrings(context).uiOptionalTag,
                        ),
                        onChanged: (v) => s.tag = v.trim(),
                        validator: (_) => s.queue(decks).isEmpty
                            ? _appStrings(context).uiNoActiveCardsInThisSection
                            : null,
                      ),
                    ],
                  ),
                TextButton(
                  onPressed: () => update(add),
                  child: Text(_appStrings(context).uiAddSection),
                ),
              ],
            ),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(ctx, StudyCourse(name, sections));
              }
            },
            child: Text(_appStrings(context).uiCreateCourse),
          ),
        ],
      ),
    ),
  );
}
