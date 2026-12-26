import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/pen_probe.dart';

void main() {
  testWidgets('stationary clicks renew the guard without drawing', (
    tester,
  ) async {
    final changes = <bool>[];
    final pen = PenHoverButton(
      () => true,
      changes.add,
      minimumPress: const Duration(seconds: 2),
      onDrag: (_, x, y) => fail('unexpected drag'),
    );
    for (var i = 0; i < 2; i++) {
      pen.observe('pointerdown', 2, 2, 0, 10, 10);
      pen.observe('pointerup', 2, 0, 0, 10, 10);
      await tester.pump(const Duration(milliseconds: 1500));
      expect(pen.pressed, isTrue);
      expect(pen.tracking, isFalse);
    }
    await tester.pump(const Duration(milliseconds: 500));
    expect(changes, [true, false]);
  });

  testWidgets(
    'A short button press guards the menu for two seconds without erasing after release',
    (tester) async {
      final phases = <String>[];
      final pen = PenHoverButton(
        () => true,
        (_) {},
        minimumPress: const Duration(seconds: 2),
        onDrag: (phase, x, y) {
          phases.add(phase);
          return true;
        },
      );
      pen.observe('pointermove', -1, 2, 0, 20, 10);
      await tester.pump(const Duration(milliseconds: 200));
      pen.observe('pointerup', 0, 0, 0, 20, 10);
      pen.observe('pointermove', -1, 0, 0, 50, 10);
      expect(pen.pressed, isTrue);
      expect(pen.tracking, isFalse);
      expect(phases, ['down', 'up']);
      await tester.pump(const Duration(milliseconds: 1800));
      expect(pen.pressed, isFalse);
    },
  );

  test('hover starts, moves and releases without contact', () {
    for (final buttons in [1, 2]) {
      final phases = <String>[];
      final changes = <bool>[];
      final pen = PenHoverButton(
        () => phases.isEmpty,
        changes.add,
        onDrag: (phase, x, y) {
          phases.add('$phase $x');
          return true;
        },
      );
      pen.observe('pointerrawupdate', -1, buttons, 0, 10, 12);
      pen.observe('pointermove', -1, buttons, 0, 10, 12);
      pen.observe('pointermove', -1, buttons, 0, 40, 12);
      expect(phases, ['down 10.0', 'move 40.0']);
      pen.observe('pointermove', -1, 0, 0, 80, 12);
      pen.observe('pointerup', 0, 0, 0, 80, 12);
      expect(phases, ['down 10.0', 'move 40.0', 'up 40.0']);
      expect(changes, [true, false]);
    }
  });

  test('ordinary hover, mouse, contact and disabled tools cannot start', () {
    var enabled = true;
    final pen = PenHoverButton(
      () => enabled,
      (_) {},
      onDrag: (_, x, y) => fail('unexpected shortcut'),
    );
    pen.observe('pointermove', -1, 0, 0, 10, 10);
    pen.observe('mousemove', 0, 1, null, 10, 10);
    pen.observe('pointerdown', 0, 1, .3, 10, 10);
    pen.observe('pointermove', -1, 1, .4, 12, 10);
    pen.observe('pointermove', -1, 1, 0, 12, 10);
    pen.observe('pointerup', 0, 0, 0, 12, 10);
    enabled = false;
    pen.observe('pointermove', -1, 1, 0, 12, 10);
    expect(pen.tracking, isFalse);
  });

  testWidgets('loss of signal finishes once and cancellation clears the ring', (
    tester,
  ) async {
    final phases = <String>[];
    var warning = false;
    final pen = PenHoverButton(
      () => true,
      (_) {},
      onWarning: (v) => warning = v,
      onDrag: (phase, x, y) {
        phases.add(phase);
        return true;
      },
    );
    pen.observe('pointermove', -1, 1, 0, 10, 12);
    pen.observe('mousemove', 0, 1, null, 20, 12);
    await tester.pump(const Duration(seconds: 3));
    expect(pen.tracking, isTrue);
    await tester.pump(const Duration(milliseconds: 4500));
    expect(warning, isTrue);
    await tester.pump(const Duration(milliseconds: 500));
    expect(warning, isFalse);
    expect(pen.tracking, isFalse);
    pen.observe('pointermove', -1, 1, 0, 10, 12);
    pen.observe('pointercancel', 0, 0, 0, 10, 12);
    expect(pen.tracking, isFalse);
    expect(phases, ['down', 'move', 'up', 'down', 'cancel']);
  });
}
