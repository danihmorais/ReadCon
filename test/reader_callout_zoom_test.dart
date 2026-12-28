import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart' show calloutPageDelta;

void main() {
  testWidgets('callout drag follows page zoom and ignores label rotation', (
    tester,
  ) async {
    const key = ValueKey('callout');
    for (final zoom in [1.0, 3.0, 5.0]) {
      await tester.pumpWidget(
        Transform.scale(
          scale: zoom,
          child: Transform.rotate(
            angle: math.pi / 2,
            child: Transform.rotate(
              key: key,
              angle: math.pi / 4,
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );
      final box = tester.renderObject<RenderBox>(find.byKey(key));
      final delta = calloutPageDelta(
        box,
        const Offset(120, 100),
        const Offset(150, 115),
      );
      expect(delta.dx, closeTo(15 / zoom, 1e-8));
      expect(delta.dy, closeTo(-30 / zoom, 1e-8));
    }
  });
}
