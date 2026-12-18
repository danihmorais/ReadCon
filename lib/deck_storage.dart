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
  late Future<int> cache = cardCache(false);
  late final sizes = {
    for (final d in widget.decks)
      if (!d.folder) d: deckBytes(d),
  };
  Future<void> clear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Limpar cache do ReadCon?'),
        content: const Text(
          'Os cartões e livros serão mantidos. Conecte-se à internet para voltar a carregar os recursos da PWA.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Limpar cache'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) setState(() => cache = cardCache(true));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Armazenamento')),
    body: ListView(
      children: [
        FutureBuilder<int>(
          future: cache,
          builder: (context, snap) => ListTile(
            leading: const Icon(Icons.cached),
            title: const Text('Cache compartilhado da PWA'),
            subtitle: Text(
              snap.hasError
                  ? 'Cache indisponível'
                  : snap.hasData
                  ? '${snap.data} bytes'
                  : 'Calculando…',
            ),
            trailing: IconButton(
              tooltip: 'Limpar cache',
              icon: const Icon(Icons.delete_outline),
              onPressed: (snap.data ?? 0) > 0 ? clear : null,
            ),
          ),
        ),
        const Divider(),
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text('Baralhos · JSON em UTF-8, incluindo mídia e revisões'),
        ),
        for (final e in sizes.entries)
          ListTile(
            title: Text(e.key.pathIn(widget.decks)),
            subtitle: Text('${e.value} bytes'),
            leading: const Icon(Icons.style_outlined),
          ),
      ],
    ),
  );
}
