import 'dart:math' as math;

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
}
