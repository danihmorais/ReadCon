import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:readcon/main.dart';

class _Page extends Fake implements PdfPage {
  _Page(this.width, this.height);

  @override
  final double width;
  @override
  final double height;
}

void main() {
  test('horizontal PDF navigation keeps pairs and the last odd page', () {
    for (final size in [const Size(1100, 700), const Size(700, 1100)]) {
      final context = PdfPageLayoutContext(
        pages: [
          _Page(600, 800),
          _Page(800, 600),
          _Page(600, 800),
          _Page(600, 800),
          _Page(600, 800),
        ],
        viewport: size,
        paged: true,
      );
      final layout = const HorizontalPdfSpreads().resolve(context);
      expect(layout.effectivePrimaryAxis, Axis.horizontal);
      expect(layout.spreads.length, 3);
      expect(layout.spreadIndexOf(1), 0);
      expect(layout.spreadIndexOf(2), 0);
      expect(layout.spreadIndexOf(3), 1);
      expect(layout.spreadIndexOf(4), 1);
      expect(layout.spreadIndexOf(5), 2);
      expect(layout.pageLayouts.first.right, lessThan(layout.pageLayouts[1].left));
      for (final (i, bounds) in layout.spreadBounds.indexed) {
        expect(bounds.left, greaterThanOrEqualTo(i * size.width));
        expect(bounds.right, lessThanOrEqualTo((i + 1) * size.width));
        expect(bounds.center.dy, closeTo(size.height / 2, .001));
      }
    }
  });
}
