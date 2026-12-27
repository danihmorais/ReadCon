import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Offset, PointerDeviceKind, Size;

import 'package:flutter/gestures.dart'
    show PointerMoveEvent, kPrimaryStylusButton, kSecondaryStylusButton;
import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart';

void main() {
  test('EXIF before JPEG scan triggers oriented export, invalid segments stop', () {
    final header = [255, 216, 255, 224, 0, 2];
    final exif = [255, 225, 0, 8, ...ascii.encode('Exif'), 0, 0];
    expect(jpegHasExif(Uint8List.fromList([...header, ...exif])), isTrue);
    expect(jpegHasExif(Uint8List.fromList([...header, 255, 218, ...exif])), isFalse);
    expect(jpegHasExif(Uint8List.fromList([...header, 255, 225, 0, 0])), isFalse);
  });

  test('measurement simplification removes jitter and keeps a corner', () {
    const points = [
      Offset(0, 0), Offset(.25, .003), Offset(.5, 0),
      Offset(.502, .25), Offset(.5, .5),
    ];
    expect(simplifyMarkupPoints(points, const Size(600, 800)),
        [points.first, points[2], points.last]);
  });

  test('marker proportions match between PDF and screen', () {
    expect(markupScale(595), 1);
    expect(18 * markupScale(1200) / 1200, closeTo(18 / 595, 1e-9));
  });

  test('arrow hit path and drawing share both wings in screen coordinates', () {
    const tip = Offset(100, 50);
    final head = readerArrowHead(const Offset(0, 50), tip);
    expect(head[1], tip);
    expect(head.first.dy, closeTo(57, .001));
    expect(head.last.dy, closeTo(43, .001));
    expect((head.first - tip).distance, closeTo(14, .001));
    expect(head.first.dx, lessThan(tip.dx));
  });

  test('Speech chunks preserve text, skip punctuation and avoid splitting surrogate pairs', () {
    final text = '${'a' * 139}📕 conteúdo. ' * 5;
    final chunks = speechChunks(text).toList();
    expect(
      chunks.every((s) => s.length <= 140 && utf8.decode(utf8.encode(s)) == s),
      isTrue,
    );
    expect(chunks.join().replaceAll(' ', ''), text.replaceAll(' ', ''));
    expect(speechChunks('... ---'), isEmpty);
  });

  test(
    'Study calendar starts on the next chosen weekday and includes an alarm',
    () {
      final calendar = studyCalendar('19:30', {
        '1',
        '3',
      }, DateTime(2026, 12, 21, 20));
      expect(calendar, contains('DTSTART:20261223T193000\r\n'));
      expect(calendar, contains('RRULE:FREQ=WEEKLY;BYDAY=MO,WE'));
      expect(calendar, contains('BEGIN:VALARM\r\nTRIGGER:PT0S'));
    },
  );

  test('findTextOccurrences finds all case-insensitive occurrences', () {
    expect(findTextOccurrences('Casa, casa e CASAMENTO', 'casa'), [0, 6, 13]);
  });

  test('findTextOccurrences uses original UTF-16 offsets and literal text', () {
    expect(findTextOccurrences('İ😀A.B İa.b', 'a.b'), [3, 8]);
    expect(findTextOccurrences('İaXb', 'a.b'), isEmpty);
    expect(findTextOccurrences('😀😀😀', '😀😀'), [0, 2]);
  });

  test('findTextOccurrences includes overlapping matches', () {
    expect(findTextOccurrences('banana banana', 'ana'), [1, 3, 8, 10]);
  });

  test('findTextOccurrences matches complete phrases case-insensitively', () {
    expect(
      findTextOccurrences(
        'Sincronize as preferências entre dispositivos',
        'PREFERÊNCIAS entre',
      ),
      [14],
    );
  });

  test('findTextOccurrences handles empty and missing queries', () {
    expect(findTextOccurrences('Texto para pesquisa', ''), isEmpty);
    expect(findTextOccurrences('Texto para pesquisa', 'ausente'), isEmpty);
  });
  test('compareSemanticVersions compares stable numeric components', () {
    expect(compareSemanticVersions('1.0.0', 'v1.0.1'), lessThan(0));
    expect(compareSemanticVersions('2.0.0', '1.99.99'), greaterThan(0));
    expect(compareSemanticVersions('1.2.3', 'v1.2.3'), 0);
    expect(compareSemanticVersions('1.2.3+4', '1.2.3+9'), 0);
  });

  test('compareSemanticVersions follows prerelease ordering', () {
    expect(compareSemanticVersions('1.0.0-alpha', '1.0.0-beta'), lessThan(0));
    expect(
      compareSemanticVersions('1.0.0-beta.2', '1.0.0-beta.10'),
      lessThan(0),
    );
    expect(compareSemanticVersions('1.0.0-rc.1', '1.0.0'), lessThan(0));
    expect(compareSemanticVersions('1.0.0', '1.0.0-rc.1'), greaterThan(0));
  });

  test(
    'compareSemanticVersions rejects tags outside semantic version format',
    () {
      expect(
        () => compareSemanticVersions('1.0', '1.0.1'),
        throwsFormatException,
      );
      expect(
        () => compareSemanticVersions('1.0.0', 'release-latest'),
        throwsFormatException,
      );
    },
  );
  test('text markup tools keep native text selection enabled', () {
    for (final tool in [
      ReaderTool.textHighlight,
      ReaderTool.textUnderline,
      ReaderTool.textSquiggly,
      ReaderTool.textStrike,
    ]) {
      expect(isTextMarkupTool(tool), isTrue);
    }
    expect(isTextMarkupTool(ReaderTool.textSelect), isFalse);
    expect(isTextMarkupTool(ReaderTool.rectangle), isFalse);
  });

  test('external searches are actions, not selection modes', () {
    expect(isExternalSearchTool(ReaderTool.searchGoogle), isTrue);
    expect(isExternalSearchTool(ReaderTool.searchChatGpt), isTrue);
    expect(isExternalSearchTool(ReaderTool.textHighlight), isFalse);
    expect(isNativeTextSelectionTool(ReaderTool.searchGoogle), isFalse);
    expect(isNativeTextSelectionTool(ReaderTool.searchChatGpt), isFalse);
    expect(isNativeTextSelectionTool(ReaderTool.textSelect), isTrue);
  });

  test('external search URLs preserve the selected text', () {
    const selected = 'Licitação pública: preço, prazo e "edital"?';
    final google = externalSearchUri(ReaderTool.searchGoogle, selected);
    final chatGpt = externalSearchUri(ReaderTool.searchChatGpt, selected);

    expect(google.scheme, 'https');
    expect(google.host, 'www.google.com');
    expect(google.path, '/search');
    expect(google.queryParameters['q'], selected);
    expect(chatGpt.scheme, 'https');
    expect(chatGpt.host, 'chatgpt.com');
    expect(chatGpt.queryParameters['q'], selected);
    expect(
      () => externalSearchUri(ReaderTool.searchGoogle, '   '),
      throwsArgumentError,
    );
  });

  test('measurement tools calculate without creating permanent markups', () {
    for (final tool in [
      ReaderTool.tape,
      ReaderTool.length,
      ReaderTool.perimeter,
      ReaderTool.polyLength,
      ReaderTool.area,
      ReaderTool.volume,
      ReaderTool.rectangleArea,
    ]) {
      expect(isTransientMeasurementTool(tool), isTrue);
    }
    expect(isTransientMeasurementTool(ReaderTool.rectangle), isFalse);
    expect(isTransientMeasurementTool(ReaderTool.line), isFalse);
  });

  test('text markup style is persisted', () {
    final markup = BookHighlight(
      start: 2,
      end: 8,
      quote: 'exemplo',
      color: 0xffc62828,
      style: ReaderTool.textSquiggly.name,
    );
    final restored = BookHighlight.fromJson(markup.toJson());
    expect(restored.style, ReaderTool.textSquiggly.name);
  });

  test('every reader tool uses a distinct icon', () {
    final icons = ReaderTool.values.map((tool) => tool.icon).toList();
    expect(icons.toSet(), hasLength(icons.length));
  });

  test('pen thickness reacts to pressure and tilt with a neutral fallback', () {
    double factor(double pressure, double tilt) => penWidthFactor(
      PointerMoveEvent(
        kind: PointerDeviceKind.stylus,
        pressureMin: 0,
        pressure: pressure,
        tilt: tilt,
      ),
    );
    expect(factor(0, 0), 1);
    expect(factor(.5, 0), 1);
    expect(factor(.8, 0), greaterThan(factor(.2, 0)));
    expect(factor(.5, -.6), greaterThan(factor(.5, 0)));
    final legacy = InkStroke.fromJson({
      'page': 1,
      'points': [
        [0, 0],
      ],
    });
    expect(legacy.widthFactors, isEmpty);
    expect(legacy.toJson(), isNot(contains('widthFactors')));
    final stroke = InkStroke(
      page: 2,
      points: const [Offset.zero, Offset(1, 1)],
      widthFactors: const [.75, 1.25],
    );
    expect(InkStroke.fromJson(stroke.toJson()).widthFactors, [.75, 1.25]);
  });

  test('S Pen mode keeps selected markup tools exclusive to the stylus', () {
    expect(
      shouldRouteMarkupToolPointer(PointerDeviceKind.touch, stylusMode: true),
      isFalse,
    );
    expect(
      shouldRouteMarkupToolPointer(PointerDeviceKind.mouse, stylusMode: true),
      isFalse,
    );
    expect(
      shouldRouteMarkupToolPointer(PointerDeviceKind.stylus, stylusMode: true),
      isTrue,
    );
    expect(
      shouldRouteMarkupToolPointer(
        PointerDeviceKind.invertedStylus,
        stylusMode: true,
      ),
      isTrue,
    );
    expect(
      shouldRouteMarkupToolPointer(PointerDeviceKind.touch, stylusMode: false),
      isTrue,
    );
  });

  test(
    'S Pen barrel and stylus buttons are recognized from pen events only',
    () {
      expect(isStylusButtonPressed(PointerDeviceKind.stylus, 1), isFalse);
      expect(
        isStylusButtonPressed(PointerDeviceKind.stylus, kPrimaryStylusButton),
        isTrue,
      );
      expect(
        isStylusButtonPressed(PointerDeviceKind.stylus, kSecondaryStylusButton),
        isTrue,
      );
      expect(
        isStylusButtonPressed(
          PointerDeviceKind.invertedStylus,
          kPrimaryStylusButton,
        ),
        isTrue,
      );
      expect(isStylusButtonPressed(PointerDeviceKind.stylus, 32), isFalse);
      expect(isStylusButtonPressed(PointerDeviceKind.stylus, 64), isFalse);
      expect(
        isStylusButtonPressed(PointerDeviceKind.touch, kPrimaryStylusButton),
        isFalse,
      );
      expect(
        isStylusButtonPressed(PointerDeviceKind.mouse, kPrimaryStylusButton),
        isFalse,
      );
    },
  );

  test('Book persists its current reading page', () {
    final book = Book(
      name: 'sample.txt',
      ext: 'txt',
      storageId: 'test-book',
      progress: .5,
      currentPage: 4,
    );
    expect(Book.fromJson(book.toJson()).currentPage, 4);
  });

  test(
    'flashcard reviews schedule next due date and preserve review history',
    () {
      final reviewedAt = DateTime(2026, 12, 16, 10);
      final card = BookFlashcard(front: 'Question', back: 'Answer');

      card.scheduleReview(FlashcardRating.good, reviewedAt);

      expect(card.dueAt, reviewedAt.add(const Duration(days: 1)));
      expect(card.intervalDays, 1);
      expect(card.reviewCount, 1);
      expect(card.reviews.single.rating, FlashcardRating.good);

      card.scheduleReview(
        FlashcardRating.again,
        reviewedAt.add(const Duration(days: 1)),
      );

      expect(card.dueAt, reviewedAt.add(const Duration(days: 2)));
      expect(card.lapses, 1);
      expect(card.easeFactor, 2.3);
      final restored = BookFlashcard.fromJson(card.toJson());
      expect(restored.dueAt, card.dueAt);
      expect(restored.reviews, hasLength(2));

      final learningCard = BookFlashcard(front: 'Learning', back: 'Step');
      learningCard.scheduleReview(FlashcardRating.again, reviewedAt);
      expect(learningCard.intervalDays, 0);
      expect(learningCard.dueAt, reviewedAt.add(const Duration(minutes: 1)));
      learningCard.scheduleReview(
        FlashcardRating.hard,
        reviewedAt.add(const Duration(minutes: 1)),
      );
      expect(learningCard.intervalDays, 0);
      expect(learningCard.dueAt, reviewedAt.add(const Duration(minutes: 11)));
    },
  );

  test('flashcard cloze cards hide answers and round-trip Anki TSV tags', () {
    final cloze = BookFlashcard(
      front: 'Water is {{c1::H2O}}.',
      back: '',
      type: 'cloze',
      tags: ['science', 'chemistry'],
    );
    expect(cloze.displayFront(reveal: false), 'Water is [...].');
    expect(cloze.displayFront(reveal: true), 'Water is H2O.');

    final imported = parseAnkiText(
      exportAnkiText(FlashcardDeck(name: 'Science', cards: [cloze])),
    );
    expect(imported, hasLength(1));
    expect(imported.single.front, cloze.front);
    expect(imported.single.tags, ['science', 'chemistry']);
    expect(imported.single.isCloze, isTrue);
  });

  test(
    'Anki APKG round-trips deck, scheduling, tags and attached media',
    () async {
      final now = DateTime.now();
      final deck = FlashcardDeck(
        name: 'Imported',
        cards: [
          BookFlashcard(
            front: 'Question',
            back: 'Answer',
            tags: ['science', 'chapter-1'],
            media: [
              FlashcardMedia(
                name: 'diagram.jpg',
                mimeType: 'image/jpeg',
                data: base64Encode([1, 2, 3]),
              ),
            ],
            dueAt: now.add(const Duration(days: 3)),
            intervalDays: 4,
            easeFactor: 2.3,
            reviewCount: 1,
            reviews: [
              FlashcardReview(
                rating: FlashcardRating.good,
                reviewedAt: now.subtract(const Duration(days: 1)),
                intervalSeconds: const Duration(days: 3).inSeconds,
              ),
            ],
          ),
        ],
      );

      deck.cards.addAll([
        BookFlashcard(
          front: 'Planet {{c1::Earth}}',
          back: 'Our home',
          type: 'cloze',
          tags: ['astronomy'],
        ),
        BookFlashcard(
          front: 'Learning card',
          back: 'Learning answer',
          dueAt: now.add(const Duration(minutes: 2)),
          intervalDays: 0,
          reviewCount: 1,
        ),
        BookFlashcard(
          front: 'Suspended learning card',
          back: 'Suspended answer',
          dueAt: now.add(const Duration(minutes: 5)),
          intervalDays: 0,
          reviewCount: 1,
          suspended: true,
        ),
      ]);

      final package = await buildAnkiApkg([deck]);
      final imported = await parseAnkiApkg(package);

      expect(imported, hasLength(1));
      expect(imported.single.name, 'Imported');
      expect(imported.single.cards, hasLength(4));
      final card = imported.single.cards.singleWhere(
        (item) => item.front.contains('Question'),
      );
      expect(card.front, startsWith('Question'));
      expect(card.front, contains('diagram.jpg'));
      expect(card.back, contains('Answer'));
      expect(card.tags, containsAll(['science', 'chapter-1']));
      expect(card.intervalDays, 4);
      expect(card.reviewCount, 1);
      expect(card.reviews.single.rating, FlashcardRating.good);
      expect(card.media.single.name, 'diagram.jpg');
      expect(card.media.single.mimeType, 'image/jpeg');
      expect(card.media.single.data, base64Encode([1, 2, 3]));
      final cloze = imported.single.cards.singleWhere((item) => item.isCloze);
      expect(cloze.front, contains('{{c1::Earth}}'));
      expect(cloze.back, contains('Earth'));

      final learning = imported.single.cards.singleWhere(
        (item) => item.front == 'Learning card',
      );
      expect(learning.intervalDays, 0);
      expect(learning.reviewCount, 1);
      expect(
        learning.dueAt?.millisecondsSinceEpoch,
        (now.add(const Duration(minutes: 2)).millisecondsSinceEpoch ~/ 1000) *
            1000,
      );

      final suspended = imported.single.cards.singleWhere(
        (item) => item.front == 'Suspended learning card',
      );
      expect(suspended.suspended, isTrue);
      expect(suspended.intervalDays, 0);
      expect(suspended.dueAt, isNotNull);
    },
  );

  test('Anki TSV import honors separator and tags column directives', () {
    final imported = parseAnkiText(
      '#separator:Semicolon\n#tags column:4\nQuestion;Answer;Extra;biology chapter-2',
    );
    expect(imported, hasLength(1));
    expect(imported.single.front, 'Question');
    expect(imported.single.back, 'Answer');
    expect(imported.single.tags, ['biology', 'chapter-2']);
  });

  test('Anki APKG import rejects data that is not a package', () async {
    await expectLater(
      parseAnkiApkg(Uint8List.fromList(utf8.encode('not a zip'))),
      throwsA(isA<FormatException>()),
    );
  });

  test('markup preferences persist current settings', () {
    const defaults = AppPreferences();
    expect(defaults.stylusButtonTool, 'eraserSelect');
    final restored = AppPreferences.fromJson(
      const AppPreferences(
        readerMarkupColor: 0xffc62828,
        readerMarkupWidth: 9,
        readerMarkerWidth: 23,
        readerEraserRadius: 17,
        stylusButtonTool: 'highlighter',
      ).toJson(),
    );
    expect(restored.readerMarkupColor, 0xffc62828);
    expect(restored.readerMarkupWidth, 9);
    expect(restored.readerMarkerWidth, 23);
    expect(restored.readerEraserRadius, 17);
    expect(restored.stylusButtonTool, 'highlighter');
  });

  test('readerToolFromName resolves tools and rejects unknown names', () {
    expect(readerToolFromName('eraser'), ReaderTool.eraser);
    expect(readerToolFromName('highlighter'), ReaderTool.highlighter);
    expect(readerToolFromName('unknown'), isNull);
  });

  test('lasso and point selection tools preserve selected markups', () {
    expect(ReaderTool.lassoSelect.isMarkupSelection, isTrue);
    expect(ReaderTool.select.isMarkupSelection, isTrue);
    expect(ReaderTool.eraserSelect.isMarkupSelection, isFalse);
  });
}
