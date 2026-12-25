part of 'main.dart';

final _notebookWordPattern = RegExp(r'\S+');

class NotebookSummary {
  const NotebookSummary({
    required this.name,
    required this.sections,
    required this.pages,
    required this.words,
    required this.favorites,
  });

  final String name;
  final int sections;
  final int pages;
  final int words;
  final int favorites;
}

class NotebookStats {
  const NotebookStats({
    this.notebooks = 0,
    this.sections = 0,
    this.pages = 0,
    this.words = 0,
    this.characters = 0,
    this.favorites = 0,
    this.bookPages = 0,
    this.links = 0,
    this.versions = 0,
    this.byNotebook = const [],
  });

  final int notebooks;
  final int sections;
  final int pages;
  final int words;
  final int characters;
  final int favorites;
  final int bookPages;
  final int links;
  final int versions;
  final List<NotebookSummary> byNotebook;

  factory NotebookStats._fromRoot(_NoteNode? root) {
    if (root == null) return const NotebookStats();
    var sections = 0;
    var pages = 0;
    var words = 0;
    var characters = 0;
    var favorites = 0;
    var bookPages = 0;
    var links = 0;
    var versions = 0;
    final byNotebook = <NotebookSummary>[];
    for (final notebook in root.children) {
      var notebookSections = 0;
      var notebookPages = 0;
      var notebookWords = 0;
      var notebookFavorites = 0;
      void visit(_NoteNode node, int depth) {
        if (node.favorite) {
          favorites++;
          notebookFavorites++;
        }
        links += node.links.length;
        versions += node.versions.length;
        if (depth == 1) {
          sections++;
          notebookSections++;
        } else if (depth >= 2) {
          pages++;
          notebookPages++;
          final content = node.content;
          final count = _notebookWordPattern.allMatches(content).length;
          words += count;
          notebookWords += count;
          final trimmed = content.trim();
          if (trimmed.isNotEmpty) characters += trimmed.runes.length;
          if (node.book?.isNotEmpty == true) bookPages++;
        }
        for (final child in node.children) {
          visit(child, depth + 1);
        }
      }

      visit(notebook, 0);
      byNotebook.add(
        NotebookSummary(
          name: notebook.name,
          sections: notebookSections,
          pages: notebookPages,
          words: notebookWords,
          favorites: notebookFavorites,
        ),
      );
    }
    return NotebookStats(
      notebooks: root.children.length,
      sections: sections,
      pages: pages,
      words: words,
      characters: characters,
      favorites: favorites,
      bookPages: bookPages,
      links: links,
      versions: versions,
      byNotebook: byNotebook,
    );
  }
}

Future<NotebookStats> loadNotebookStats(PreferencesStore prefs) async {
  final raw = await _NotebooksPageState.expanded(prefs);
  if (raw == null) return const NotebookStats();
  return NotebookStats._fromRoot(_NoteNode.read(raw, onInvalid: () {}));
}

class NotebookStatsPage extends StatelessWidget {
  const NotebookStatsPage(this.stats, {super.key});

  final NotebookStats stats;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final format = MaterialLocalizations.of(context).formatDecimal;
    final summary = [
      (strings.uiNotebooks, stats.notebooks, Icons.menu_book_outlined),
      (strings.notebookStatsSections, stats.sections, Icons.folder_outlined),
      (strings.notebookStatsPages, stats.pages, Icons.description_outlined),
      (strings.notebookStatsWords, stats.words, Icons.short_text),
    ];
    final content = [
      (strings.notebookStatsCharacters, stats.characters, Icons.text_fields),
      (strings.notebookStatsFavorites, stats.favorites, Icons.star_outline),
      (strings.notebookStatsBookPages, stats.bookPages, Icons.book_outlined),
      (strings.notebookStatsLinks, stats.links, Icons.link),
      (strings.notebookStatsVersions, stats.versions, Icons.history),
    ];
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.notebookStatisticsTitle),
        actions: _infoActions(context),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          LayoutBuilder(
            builder: (ctx, box) => Wrap(
              children: [
                for (final (label, value, icon) in summary)
                  SizedBox(
                    width: box.maxWidth / (box.maxWidth >= 540 ? 4 : 2),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          children: [
                            Icon(icon, size: 20),
                            const SizedBox(height: 4),
                            Text(
                              format(value),
                              style: theme.textTheme.headlineSmall,
                            ),
                            Text(label, textAlign: TextAlign.center),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            strings.notebookStatsContent,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (final (i, metric) in content.indexed) ...[
                  if (i > 0) const Divider(height: 1),
                  ListTile(
                    leading: Icon(metric.$3),
                    title: Text(metric.$1),
                    trailing: Text(
                      format(metric.$2),
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            strings.notebookStatsByNotebook,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (stats.byNotebook.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(strings.notebookStatsEmpty),
            )
          else
            for (final notebook in stats.byNotebook)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.menu_book_outlined),
                  title: Text(notebook.name),
                  subtitle: Text(
                    strings.notebookStatsBreakdown(
                      format(notebook.sections),
                      format(notebook.pages),
                      format(notebook.words),
                      format(notebook.favorites),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
