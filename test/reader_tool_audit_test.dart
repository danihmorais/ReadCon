import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readcon/main.dart';

void main() {
  test('wide lines respect the reference cap at any zoom', () {
    final line = BookMarkup(page: 1, kind: 'line', points: [], width: 40);
    for (final w in [300.0, 595.0, 1190.0]) {
      expect(readerStrokeWidth(line, w), closeTo(40 * w / 595, .001));
    }
  });

  test('rotated and oversize callouts fit all four corners', () {
    const page = Size(595, 842);
    for (final x in [0.0, 1.0]) {
      for (final y in [0.0, 1.0]) {
        for (final r in [0.0, math.pi / 2, -math.pi / 4]) {
          final mark = BookMarkup(
            page: 1,
            kind: 'callout',
            points: [Offset(x, y)],
            rotation: r,
          );
          final layout = readerCalloutLayout(mark, page, const Size(320, 1800));
          final bounds = Offset.zero & layout.box;
          for (final p in [
            bounds.topLeft,
            bounds.topRight,
            bounds.bottomLeft,
            bounds.bottomRight,
          ]) {
            final point =
                layout.anchor +
                Offset(
                      p.dx * math.cos(r) - p.dy * math.sin(r),
                      p.dx * math.sin(r) + p.dy * math.cos(r),
                    ) *
                    layout.factor;
            expect((Offset.zero & page).contains(point), isTrue);
          }
        }
      }
    }
  });

  test('measurement survives edits and serialization', () {
    final m = BookMarkup(
      page: 1,
      kind: 'volume',
      points: [],
      measurement: const SavedMeasurement(15, 'cm', .5, 3, '15 cm³'),
    );
    final saved = BookMarkup.fromJson(m.copyWith(text: 'custom').toJson());
    expect(saved.measurement?.depth, 3);
    expect(saved.measurement?.scale, .5);
    expect(saved.measurement?.label, '15 cm³');
  });

  test('volume preview identifies the base before entering depth', () {
    final pt = lookupAppLocalizations(const Locale('pt'));
    final en = lookupAppLocalizations(const Locale('en'));
    String preview(ReaderTool tool, AppLocalizations strings) =>
        readerMeasurePreview(tool, '12', 'cm', strings);
    expect(preview(ReaderTool.volume, pt), 'Área da base · 12 cm²');
    expect(preview(ReaderTool.volume, en), 'Base area · 12 cm²');
    expect(preview(ReaderTool.rectangleArea, pt), '12 cm²');
    expect(preview(ReaderTool.length, en), '12 cm');
  });

  test('rectangular selection needs a drag in both axes', () {
    bool accepts(Offset end) => readerGestureHasExtent(
      ReaderTool.lassoSelect,
      [const Offset(.5, .5), end],
      const Size(400, 800),
    );
    expect(accepts(const Offset(.5, .5)), isFalse);
    expect(accepts(const Offset(.505, .501)), isFalse);
    expect(accepts(const Offset(.1, .5)), isFalse);
    expect(accepts(const Offset(.5, .9)), isFalse);
    expect(accepts(const Offset(.4, .4)), isTrue);
    expect(accepts(const Offset(.7, .9)), isTrue);
  });

  test('flat shapes are rejected without dropping dots and straight lines', () {
    const size = Size(595, 842);
    const horizontal = [Offset.zero, Offset(.2, 0)];
    const dot = [Offset.zero, Offset.zero];
    expect(
      readerGestureHasExtent(ReaderTool.rectangle, horizontal, size),
      isFalse,
    );
    expect(readerGestureHasExtent(ReaderTool.ellipse, dot, size), isFalse);
    expect(readerGestureHasExtent(ReaderTool.line, horizontal, size), isTrue);
    expect(readerGestureHasExtent(ReaderTool.line, dot, size), isFalse);
    expect(readerGestureHasExtent(ReaderTool.ink, dot, size), isTrue);
  });

  test('ellipse and legacy triangle bounds are not painted corners', () {
    const corner = Rect.fromLTWH(.09, .09, .05, .05);
    const all = Rect.fromLTWH(0, 0, 1, 1);
    for (final kind in ['ellipse', 'polygon', 'rectangle']) {
      final mark = BookMarkup(
        page: 1, kind: kind, points: const [Offset(.1, .1), Offset(.9, .9)],
      );
      expect(readerOutlineInside(mark, corner.contains), kind == 'rectangle');
      expect(readerOutlineInside(mark, all.contains), isTrue);
    }
  });

  test('mixed selection expands only matching visible, editable lines', () {
    BookMarkup line(int page, [int flags = 0]) => BookMarkup(
      page: page, kind: 'textUnderline', points: const [],
      selectionId: 'group', flags: flags,
    );
    final first = line(1), second = line(1), other = Object();
    final marks = [
      first, second, line(2), line(1, PdfMarkupOperations.flagLocked),
      line(1, PdfMarkupOperations.flagHidden),
    ];
    expect(expandReaderSelection({first, other}, marks),
        unorderedEquals([first, second, other]));
  });

  test('PDF overlays retain interleaved colors per page', () {
    BookHighlight mark(int page, int color) => BookHighlight(
      start: 0, end: 1, quote: 'A', color: color,
      pdfBoxes: [
        PdfHighlightBox(page: page, pageWidth: 100, pageHeight: 100,
            left: 10, right: 70, bottom: 20, top: 40),
      ],
    );
    final pages = pdfHighlightLayers([
      mark(1, 1), mark(2, 3), mark(1, 2), mark(1, 1),
    ]);
    expect(pages[1]!.map((entry) => entry.$2), [1, 2, 1]);
    expect(pages[2]!.single.$2, 3);
  });

  test('PDF images require a supported signature for direct stamps', () {
    expect(canStampImageBytes(Uint8List.fromList(
        [137, 80, 78, 71, 13, 10, 26, 10])), isTrue);
    expect(canStampImageBytes(Uint8List.fromList('RIFFxxxxWEBP'.codeUnits)), isFalse);
    expect(canStampImageBytes(Uint8List(0)), isFalse);
  });

  test('reader speed survives a device preference round trip', () {
    for (final rate in [.25, .95, 1.0, 1.5]) {
      expect(readerSpeechRate(rate.toString()), rate);
    }
    for (final invalid in ['', 'NaN', 'Infinity', 'invalid']) {
      expect(readerSpeechRate(invalid), 1);
    }
    expect(readerSpeechRate('-3'), .25);
    expect(readerSpeechRate('42'), 1.5);
  });

  test('paged search retains overlapping matches across a page boundary', () {
    final cursor = TextOccurrenceCursor([0, 2, 4, 8], 3, 1);
    expect(cursor.seekPage(3), 1);
    expect(cursor.match(3, 4), 2);
    expect(cursor.match(4, 5), 2);
    expect(cursor.match(5, 7), 1);
    expect(cursor.match(7, 8), 0);
    expect(cursor.seekPage(11), 4);
    expect(cursor.seekPage(0), 0);
    expect(cursor.match(0, 2), 1);
    expect(TextOccurrenceCursor([], 0, -1).seekPage(0), 0);
  });

  test('empty selection IDs stay independent even alongside grouped lines', () {
    BookMarkup mark(String id, String group) => BookMarkup(
      id: id, selectionId: group, page: 1, kind: 'textUnderline', points: const [],
    );
    final groups = readerMarkupGroups([
      mark('one', ''), mark('two', ''), mark('three', 'one'), mark('four', 'one'),
    ]);
    expect(groups.map((g) => g.length), [1, 1, 2]);
  });

  test('filtered bulk actions cannot remove hidden results or locked items', () {
    final visible = Object(), filtered = Object();
    final locked = BookMarkup(page: 1, kind: 'line', points: const [],
        flags: PdfMarkupOperations.flagLocked);
    final selected = {visible, filtered, locked};
    retainVisibleAnnotations(selected, [visible, locked]);
    expect(selected, {visible});
    retainVisibleAnnotations(selected, []);
    expect(selected, isEmpty);
  });
}
