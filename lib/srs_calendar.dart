part of 'main.dart';

List<DateTime?> calendarCells(int year, [int? month]) {
  final start = DateTime.utc(year, month ?? 1);
  final end = month == null
      ? DateTime.utc(year + 1)
      : DateTime.utc(year, month + 1);
  return [
    for (int i = 1 - start.weekday; i < end.difference(start).inDays; i++)
      i < 0 ? null : start.add(Duration(days: i)),
  ];
}

class _Calendar extends StatefulWidget {
  const _Calendar(this.stats);
  final StudyStats stats;
  @override
  State<_Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<_Calendar> {
  late DateTime month = widget.stats.today;
  void shift(int delta) =>
      setState(() => month = DateTime.utc(month.year, month.month + delta));
  Widget day(DateTime? date, bool annual) {
    if (date == null) return const SizedBox.shrink();
    final n = widget.stats.days[date]?.reviews ?? 0;
    final colors = Theme.of(context).colorScheme;
    final color = n == 0
        ? colors.surfaceContainerHighest
        : Color.lerp(
            colors.primaryContainer,
            colors.primary,
            math.min(1, n / 20),
          )!;
    return Tooltip(
      message: _appStrings(context).uiReviews(_dateLabel(context, date), n),
      child: Container(
        margin: const EdgeInsets.all(1),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
          border: n > 0 ? Border.all(color: colors.primary) : null,
        ),
        child: annual
            ? null
            : Text(
                '${date.day}',
                style: TextStyle(
                  color: color.computeLuminance() > .35
                      ? Colors.black
                      : Colors.white,
                  fontWeight: n > 0 ? FontWeight.bold : FontWeight.normal,
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cells = calendarCells(month.year, month.month);
    final year = calendarCells(month.year);
    return ExpansionTile(
      title: Text(_appStrings(context).uiReviewCalendar),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              tooltip: _appStrings(context).uiPreviousMonth,
              onPressed: () => shift(-1),
              icon: const Icon(Icons.chevron_left),
            ),
            Flexible(
              child: Text(
                DateFormat.yMMMM(_appStrings(context).localeName).format(month),
                textAlign: TextAlign.center,
              ),
            ),
            IconButton(
              tooltip: _appStrings(context).uiNextMonth,
              onPressed: () => shift(1),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        Row(
          children: [
            for (final label in _studyDays(context).map((d) => d[0]))
              Expanded(child: Center(child: Text(label))),
          ],
        ),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 7,
          mainAxisSpacing: 2,
          childAspectRatio: 1.4,
          children: [for (final d in cells) day(d, false)],
        ),
        Text(
          _appStrings(context).uiActivityInDays(
            month.year,
            year.where(widget.stats.days.containsKey).length,
          ),
        ),
        Text(_appStrings(context).uiDarkerColorsIndicateMoreReviews),
        SizedBox(
          height: 126,
          child: GridView.count(
            scrollDirection: Axis.horizontal,
            crossAxisCount: 7,
            children: [for (final d in year) day(d, true)],
          ),
        ),
      ],
    );
  }
}
