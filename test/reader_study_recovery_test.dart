import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart';
import 'package:readcon/preferences_store_native.dart' as native;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('notebooks import highlights even before the book is opened', () async {
    final book = Book(
      name: 'Test', storageId: 'a', ext: 'txt', note: 'Intro',
      highlights: [BookHighlight(start: 0, end: 5, quote: 'First', note: 'Note')],
    );
    final layers = <String, Object?>{};
    final row = BookPages.of(book).prepare(
      book, layers, AnnotationDigests(), paged: true,
    ).row;
    final json = jsonDecode(row);
    final restored = Book.fromJson(json);
    BookPages.of(restored).attach(restored, row, json['readconPages']);
    expect(restored.highlights, isEmpty);
    var reads = 0;
    Future<String?> read(String key) async {
      reads++;
      return layers[key] as String?;
    }
    final expected = await notebookBookHighlights(book);
    expect(expected.map((entry) => entry.text), ['Intro', 'First', 'Note']);
    expect(await notebookBookHighlights(restored, readLayer: read), expected);
    expect(await notebookBookHighlights(restored, readLayer: read), expected);
    expect(reads, 1);
  });

  test('a malformed position leaves the last complete book state intact', () {
    final book = Book(name: 'A', storageId: 'a', ext: 'txt');
    expect(book.restorePosition('[2,15,0.25]'), isTrue);
    for (final invalid in ['[', '[]', '[3,"x",0.4]', '[0,1]', '[3,-2,1]',
      '[3,1.1]', '[3,1e999]', '[3,null,null,1]']) {
      expect(book.restorePosition(invalid), isFalse, reason: invalid);
      expect((book.currentPage, book.textOffset, book.progress), (2, 15, 0.25));
    }
    expect(book.restorePosition('[3,0.5]'), isTrue);
    expect((book.currentPage, book.textOffset, book.progress), (3, null, 0.5));
  });

  test('only a complete, normalized image marker is restored', () {
    FieldDraft read(String x, String? y) => CardNote.read({
      '@type:photo': 'image',
      '@x:photo': x,
      if (y != null) '@y:photo': y,
    }).fields.single;
    expect(read('0.2', null).x, isNull);
    expect(read('NaN', '0.3').x, isNull);
    expect(read('0.2', 'Infinity').y, isNull);
    expect(read('0.2', '1.1').x, isNull);
    expect(read('0', '1').y, 1);
  });

  test('invalid reminders cannot break the settings dialog', () {
    final plan = {'start': 540, 'end': 1080, 'interval': 30, 'days': '135'};
    expect(decodeStudyPlan(jsonEncode(plan))?['pause'], 0);
    for (final change in <Map<String, Object>>[
      {'days':'0'}, {'days':'x'}, {'interval':-1}, {'start':1440},
      {'end':545}, {'pause':'tomorrow'}, {'pause':-1},
    ]) {
      expect(decodeStudyPlan(jsonEncode({...plan, ...change})), isNull);
    }
  });

  test('invalid counters never reach the study summary', () {
    final card = BookFlashcard(front: 'Q', back: 'A');
    final deck = FlashcardDeck(name: 'D', cards: [card]);
    final run = StudyRun([StudyTarget(deck, card.id)])..elapsedMs = 500;
    final saved = run.snapshot(checkpointId: 'a');
    for (final clock in ['a|-5', 'a|200', 'a|bad']) {
      expect(StudyRun.restore(saved, [deck], clock: clock)!.elapsedMs, 500);
    }
    final data = jsonDecode(saved) as Map;
    for (final grades in [[1], [0, -1, 0, 0]]) {
      data['grades'] = grades;
      expect(StudyRun.restore(jsonEncode(data), [deck]), isNull);
    }
  });

  test('failed native batches roll back earlier writes', () async {
    SharedPreferences.setMockInitialValues({'page':'before', 'enabled':true});
    final prefs = await native.PreferencesStore.getInstance();
    await expectLater(prefs.writeBatch({
      'page':'after', 'enabled':false, 'invalid':Object(),
    }), throwsArgumentError);
    expect(prefs.getString('page'), 'before');
    expect(prefs.getBool('enabled'), isTrue);
    expect(prefs.getString('invalid'), isNull);
  });
}
