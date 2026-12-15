// ignore_for_file: curly_braces_in_flow_control_structures

part of 'main.dart';

class StudyPage extends StatefulWidget {
  const StudyPage({super.key, required this.book, required this.onSave});
  final Book book;
  final Future<void> Function() onSave;
  @override
  State<StudyPage> createState() => _StudyPageState();
}

class _StudyPageState extends State<StudyPage> {
  int index = 0;
  bool reveal = false;
  @override
  Widget build(BuildContext context) {
    final cards = widget.book.flashcards;
    if (cards.isEmpty)
      return Scaffold(
        appBar: AppBar(title: Text('Flashcards · ${widget.book.name}')),
        body: const Center(
          child: Text(
            'Selecione um trecho no leitor e crie seu primeiro flashcard.',
          ),
        ),
      );
    return Scaffold(
      appBar: AppBar(title: Text('Flashcards · ${widget.book.name}')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text('${index + 1} de ${cards.length}'),
            const SizedBox(height: 20),
            Expanded(
              child: InkWell(
                onTap: () => setState(() => reveal = !reveal),
                child: Card(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Text(
                        reveal ? cards[index].back : cards[index].front,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(reveal ? 'Resposta' : 'Toque no cartão para ver a resposta'),
            const SizedBox(height: 18),
            Row(
              children: [
                IconButton(
                  tooltip: 'Excluir cartão',
                  onPressed: () async {
                    setState(() {
                      cards.removeAt(index);
                      if (cards.isNotEmpty) {
                        index %= cards.length;
                      } else {
                        index = 0;
                      }
                      reveal = false;
                    });
                    await widget.onSave();
                  },
                  icon: const Icon(Icons.delete_outline),
                ),
                const Spacer(),
                if (cards.length > 1)
                  FilledButton.icon(
                    onPressed: () => setState(() {
                      index = (index + 1) % cards.length;
                      reveal = false;
                    }),
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Próximo'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
