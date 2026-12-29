part of 'main.dart';

/// Per-provider snapshot. Only reading edits can be replayed on a newer backup.
class ReadingSnapshot {
  ReadingSnapshot(List<Book> books, Map<String, int> daily)
      : positions = {for (final b in books) b.readingId: b.encodedPosition},
        days = Map.of(daily),
        unique = books.map((b) => b.readingId).toSet().length == books.length;

  final Map<String, String> positions;
  final Map<String, int> days;
  final bool unique;

  String encode(int revision) => jsonEncode({
    'revision': revision, 'positions': positions, 'days': days, 'unique': unique,
  });

  ReadingDelta? changes(String? base, int? synced, int? content, int current) {
    if (base == null || synced == null || synced >= current ||
        (content ?? 0) > synced || !unique) {
      return null;
    }
    try {
      final saved = jsonDecode(base) as Map;
      if (saved['revision'] != synced || saved['unique'] != true) return null;
      final previous = Map<String, String>.from(saved['positions'] as Map);
      final totals = Map<String, int>.from(saved['days'] as Map);
      if (previous.length != positions.length ||
          !previous.keys.every(positions.containsKey) ||
          totals.keys.any((day) => (days[day] ?? 0) < totals[day]!)) {
        return null;
      }
      return ReadingDelta({
        for (final e in positions.entries)
          if (previous[e.key] != e.value) e.key: e.value,
      }, {
        for (final e in days.entries)
          if (e.value > (totals[e.key] ?? 0)) e.key: e.value - (totals[e.key] ?? 0),
      });
    } catch (_) {
      // A missing or corrupt baseline must never bypass conflict resolution.
      return null;
    }
  }
}

class ReadingDelta {
  ReadingDelta(this.positions, this.days);
  final Map<String, String> positions;
  final Map<String, int> days;

  int apply(List<Book> books, Map<String, int> daily, List<String> dates) {
    // A deleted book stays deleted. For simultaneous navigation on the same
    // book, resume at the position on the device receiving the backup.
    for (final book in books) {
      final position = positions[book.readingId];
      if (position != null) book.restorePosition(position);
    }
    var added = 0;
    for (final e in days.entries) {
      daily[e.key] = (daily[e.key] ?? 0) + e.value;
      if (!dates.contains(e.key)) dates.add(e.key);
      added += e.value;
    }
    return added;
  }
}
