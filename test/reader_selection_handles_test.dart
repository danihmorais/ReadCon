import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:readcon/main.dart';

void main() {
  const text = PdfPageText(
    pageNumber: 2,
    fullText: 'AB',
    charRects: [PdfRect(40, 700, 50, 680), PdfRect(50, 700, 60, 680)],
    fragments: [],
  );
  const visible = Rect.fromLTWH(300, 20, 300, 400);
  const hidden = Rect.fromLTWH(400, 0, 600, 800);

  for (final (before, after) in [(visible, hidden), (hidden, visible)]) {
    test('PDF handles follow page height from ${before.height} to ${after.height}', () {
      final handles = PdfSelectionHandles();
      for (final type in PdfTextSelectionAnchorType.values) {
        Rect character(Rect page) {
          final scale = page.height / 800;
          return Rect.fromLTWH(
            page.left + (40 + type.index * 10) * scale,
            page.top + 100 * scale,
            10 * scale,
            20 * scale,
          );
        }

        final anchor = PdfTextSelectionAnchor(
          character(before),
          PdfTextDirection.ltr,
          type,
          text,
          type.index,
        );
        Offset correction(Rect page, double zoom) =>
            handles.offsetFor(anchor, [Rect.zero, page], zoom);

        expect(correction(before, 1), Offset.zero);
        final target = type == PdfTextSelectionAnchorType.a
            ? character(after).topLeft
            : character(after).bottomRight;
        for (final zoom in [1.0, 2.5]) {
          expect(anchor.anchorPoint * zoom + correction(after, zoom), target * zoom);
        }
        expect(correction(before, 2.5), Offset.zero);
      }
    });
  }
}
