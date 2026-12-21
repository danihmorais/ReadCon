part of 'main.dart';

int deckBytes(FlashcardDeck deck) =>
    utf8.encode(jsonEncode(deck.toJson())).length;

class _StoragePage extends StatefulWidget {
  const _StoragePage(this.decks);
  final List<FlashcardDeck> decks;
  @override
  State<_StoragePage> createState() => _StoragePageState();
}

class _StoragePageState extends State<_StoragePage> {
  late final sizes = {
    for (final d in widget.decks)
      if (!d.folder) d: deckBytes(d),
  };
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Armazenamento')),
    body: ListView(
      children: [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Espaço usado pelos baralhos, incluindo mídia e revisões',
          ),
        ),
        for (final e in sizes.entries)
          ListTile(
            title: Text(e.key.pathIn(widget.decks)),
            subtitle: Text(
              e.value < 1048576
                  ? '${(e.value / 1024).ceil()} KB'
                  : '${(e.value / 1048576).toStringAsFixed(1)} MB',
            ),
            leading: const Icon(Icons.style_outlined),
          ),
      ],
    ),
  );
}
