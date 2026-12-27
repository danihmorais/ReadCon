import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart';

Book book(String id, int page) => Book(
  name: 'PDF', ext: 'pdf', storageId: id, currentPage: page, progress: page / 10,
);

void main() {
  test('merge only changed positions and add only the local minute increment', () {
    final a = book('a', 2);
    final b = book('b', 3);
    final base = ReadingSnapshot([a, b], {'day': 10}).encode(5);
    a.currentPage = 1;
    a.progress = .1;
    final delta = ReadingSnapshot([a, b], {'day': 12, 'today': 1})
        .changes(base, 5, 4, 7)!;
    final remoteA = Book.fromJson(book('a', 5).toJson()
      ..['storageId'] = 'new-local-file'
      ..['note'] = 'remote edit');
    final remoteB = book('b', 7);
    final daily = {'day': 13};
    final dates = ['day'];
    expect(delta.apply([remoteB, remoteA], daily, dates), 3);
    expect(remoteA.currentPage, 1);
    expect(remoteA.progress, .1);
    expect(remoteA.note, 'remote edit');
    expect(remoteB.currentPage, 7);
    expect(daily, {'day': 15, 'today': 1});
    expect(dates, ['day', 'today']);
  });

  test('content edits and unsafe baselines keep conflict protection', () {
    final state = ReadingSnapshot([book('a', 1)], {'day': 3});
    final base = state.encode(5);
    expect(state.changes(base, 5, 6, 7), isNull);
    expect(state.changes(base, 4, 4, 7), isNull);
    expect(state.changes(null, 5, 4, 7), isNull);
    expect(state.changes('{', 5, 4, 7), isNull);
    expect(state.changes(base, 5, 4, 5), isNull);
    expect(ReadingSnapshot([book('a', 1)], {}).changes(base, 5, 4, 7), isNull);
    expect(ReadingSnapshot([book('a', 1), book('a', 2)], {'day': 3})
        .changes(base, 5, 4, 7), isNull);
  });

  test('a reading edit cannot restore a deleted book', () {
    final books = [book('b', 3)];
    ReadingDelta({'a': '[2,0.2]'}, {}).apply(books, {}, []);
    expect(books.single.currentPage, 3);
  });

  test('only a committed snapshot updates the stored position', () {
    final a = book('a', 2);
    final pages = BookPages.of(a);
    pages.attach(a, '{}', null);
    final before = a.encodedPosition;
    a.currentPage = 3;
    final pending = pages.prepare(a, {}, AnnotationDigests());
    expect(pages.savedPosition, before);
    pending.commit();
    expect(pages.savedPosition, a.encodedPosition);
  });
}
