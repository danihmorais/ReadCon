part of 'main.dart';

const defaultStudyKeys = [' ', '1', '2', '3', '4'];
List<String> studyKeys(Map<String, Object?> settings) {
  final raw = settings['shortcuts'];
  if (raw is! List || raw.length != 5) return defaultStudyKeys;
  final keys = raw.map((k) => k.toString().toUpperCase()).toList();
  return keys.toSet().length == 5 && keys.every((k) => k.length == 1)
      ? keys
      : defaultStudyKeys;
}

Future<void> _configureKeys(
  BuildContext context,
  Map<String, Object?> draft,
) async {
  final values = studyKeys(draft).toList();
  final form = GlobalKey<FormState>();
  final strings = AppLocalizations.of(context)!;
  final labels = [
    strings.showAnswer,
    strings.again,
    strings.hard,
    strings.good,
    strings.easy,
  ];
  await showDialog<void>(
    barrierDismissible: false,
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Atalhos de teclado'),
      content: SingleChildScrollView(
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Digite um caractere por ação. Deixe vazio para usar espaço.',
              ),
              for (final (i, label) in labels.indexed)
                TextFormField(
                  initialValue: values[i].trim(),
                  maxLength: 1,
                  decoration: InputDecoration(
                    labelText: label,
                    hintText: 'Espaço',
                  ),
                  onChanged: (v) =>
                      values[i] = v.isEmpty ? ' ' : v.toUpperCase(),
                  validator: (_) =>
                      values[i].length != 1 ||
                          values.where((v) => v == values[i]).length > 1
                      ? 'Escolha uma tecla única'
                      : null,
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            draft.remove('shortcuts');
            Navigator.pop(ctx);
          },
          child: const Text('Restaurar padrão'),
        ),
        FilledButton(
          onPressed: () {
            if (form.currentState!.validate()) {
              draft['shortcuts'] = values;
              Navigator.pop(ctx);
            }
          },
          child: const Text('Aplicar'),
        ),
      ],
    ),
  );
}

Duration prediction(
  FlashcardDeck deck,
  BookFlashcard card,
  FlashcardRating rating,
  DateTime now,
) {
  final copy = BookFlashcard(
    front: '',
    back: '',
    id: card.id,
    createdAt: card.createdAt,
    reviewCount: card.reviewCount,
    intervalDays: card.intervalDays,
    easeFactor: card.easeFactor,
    lastReviewedAt: card.lastReviewedAt,
    dueAt: card.dueAt,
    fsrsState: card.fsrsState,
  );
  deck.review(copy, rating, now);
  return copy.dueAt!.difference(now);
}

String _delayLabel(Duration d) => d.inDays > 0
    ? '${d.inDays} d'
    : d.inHours > 0
    ? '${d.inHours} h'
    : '${d.inMinutes} min';
