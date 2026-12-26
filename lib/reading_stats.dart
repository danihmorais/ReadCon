part of 'main.dart';

class _StatsSummary extends StatelessWidget {
  const _StatsSummary(this.summary);

  final List<(String, int, IconData)> summary;

  @override
  Widget build(BuildContext context) {
    final format = MaterialLocalizations.of(context).formatDecimal;
    final theme = Theme.of(context);
    return LayoutBuilder(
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
    );
  }
}

class ReadingStatsPage extends StatelessWidget {
  const ReadingStatsPage({
    super.key,
    required this.books,
    required this.minutes,
    required this.dailyGoal,
    required this.days,
    required this.dailyMinutes,
    required this.today,
  });

  final List<Book> books;
  final int minutes;
  final int dailyGoal;
  final Set<String> days;
  final Map<String, int> dailyMinutes;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final strings = _appStrings(context);
    final locale = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    DateTime date(int offset) =>
        DateTime(today.year, today.month, today.day - offset);
    String keyFor(int offset) => date(offset).toIso8601String().substring(0, 10);
    int recorded(int offset) => dailyMinutes[keyFor(offset)] ?? 0;
    final start = days.contains(keyFor(0)) ? 0 : 1;
    var streak = 0;
    while (days.contains(keyFor(start + streak))) {
      streak++;
    }
    final finished = books.where((book) => book.progress >= 1).length;
    final reading = books
        .where((book) => book.progress > 0 && book.progress < 1)
        .length;
    final notStarted = books.length - reading - finished;
    final highlights = books.fold<int>(0, (n, b) => n + (BookPages.of(b).pending ? BookPages.of(b).highlightCount : b.highlights.length));
    final week = List.generate(7, recorded);
    final total = week.fold<int>(0, (sum, value) => sum + value);
    return Scaffold(
      appBar: AppBar(title: Text(strings.readingStatisticsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _StatsSummary([
            (strings.minutesMetric, minutes, Icons.timer_outlined),
            (strings.streakMetric, streak, Icons.local_fire_department_outlined),
            (strings.readingNow, reading, Icons.menu_book_outlined),
            (strings.finishedBooks, finished, Icons.check_circle_outline),
          ]),
          const SizedBox(height: 16),
          Text(strings.minutesAndGoal(week.first, dailyGoal)),
          const SizedBox(height: 16),
          Text(
            '${strings.weekly} · ${locale.formatDecimal(total)} min',
            style: theme.textTheme.titleMedium,
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  for (final (i, value) in week.indexed)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Flexible(child: Text(locale.formatShortDate(date(i)))),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: LinearProgressIndicator(
                              value: (value / dailyGoal).clamp(0.0, 1.0),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text('${locale.formatDecimal(value)} min'),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(strings.myLibrary, style: theme.textTheme.titleMedium),
          Card(
            child: Column(
              children: [
                ListTile(title: Text(strings.libraryBooksCount(books.length))),
                ListTile(
                  title: Text(strings.notStarted),
                  trailing: Text(locale.formatDecimal(notStarted)),
                ),
                ListTile(title: Text(strings.highlightsCount(highlights))),
                ListTile(title: Text(strings.readingDaysCount(days.length))),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(strings.readingTimeExplanation),
        ],
      ),
    );
  }
}
