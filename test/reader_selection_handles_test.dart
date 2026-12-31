import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:readcon/main.dart';

class _Page extends Fake implements PdfPage {
  @override
  double get width => 600;

  @override
  double get height => 800;

  @override
  PdfPageRotation get rotation => PdfPageRotation.none;
}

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
      final pages = [_Page(), _Page()];
      final range = PdfTextSelectionRange.fromPoints(
        const PdfTextSelectionPoint(text, 1),
        const PdfTextSelectionPoint(text, 0),
      );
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
            pdfSelectionHandleOffset(anchor, range, pages, [Rect.zero, page], zoom);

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

  test('first handle paint can follow a spread resize', () {
    final pages = [_Page(), _Page()];
    List<Rect> layout(double height) => const HorizontalPdfSpreads()
        .resolve(PdfPageLayoutContext(
          pages: pages,
          viewport: Size(1200, height),
          paged: true,
        ))
        .pageLayouts;

    final before = layout(500);
    final after = layout(700);
    final range = PdfTextSelectionRange.fromPoints(
      const PdfTextSelectionPoint(text, 0),
      const PdfTextSelectionPoint(text, 1),
    );
    Rect firstLetter(List<Rect> rects) => text.charRects.first.toRectInDocument(
      page: pages.last,
      pageRect: rects.last,
    );

    final anchor = PdfTextSelectionAnchor(
      firstLetter(before),
      PdfTextDirection.ltr,
      PdfTextSelectionAnchorType.a,
      text,
      0,
    );
    final offset = pdfSelectionHandleOffset(anchor, range, pages, after, 1);
    expect(offset, isNot(Offset.zero));
    expect((anchor.anchorPoint + offset - firstLetter(after).topLeft).distance,
        lessThan(.001));
  });
}
