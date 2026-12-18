import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/pen_probe.dart';

void main() {
  test('pen contact alone is not evidence of a side button', () {
    final a = PenProbe()
      ..add('pointermove', 'pen', -1, 0, 0)
      ..add('pointerdown', 'pen', 0, 1, .2)
      ..add('pointermove', 'pen', -1, 1, .4)
      ..add('pointerup', 'pen', 0, 0, 0);
    expect(a.penButtons, {0, 1});
    expect(a.signals, isEmpty);
    final b = PenProbe()
      ..add('pointerrawupdate', 'pen', -1, 1, 0)
      ..add('contextmenu', 'mouse', 2, 0, null)
      ..add('pointermove', 'pen', 2, 1, .5);
    expect(b.signals, {'1+p0', 'contextmenu', 'mouse:2', 'pen:2'});
    expect(b.report('B'), contains('mouse contextmenu 2 0 -'));
    expect(b.report('B'), contains('pen pointermove 2 1 0.5000'));
  });

  test('motion bursts retain button transitions and bound memory', () {
    final probe = PenProbe();
    for (var i = 0; i < 500; i++) {
      probe.add('pointermove', 'pen', -1, 1, .1);
    }
    expect(probe.omitted, 0);
    probe.add('pointermove', 'pen', -1, 1, 0);
    expect(probe.recent.split('\n'), hasLength(2));
    for (var i = 0; i < 120; i++) {
      probe.add('mousemove', 'mouse', 0, i % 2, null);
    }
    expect(probe.omitted, 2);
    expect(probe.signals, contains('1+p0'));
    expect(probe.penButtons, {1});
  });

  testWidgets('S Pen hover is consumed once and never armed during contact', (
    tester,
  ) async {
    final changes = <bool>[];
    final pen = PenHoverButton(() => true, changes.add);
    pen.observe('pointerrawupdate', -1, 1, 0, 10, 20);
    pen.observe('pointermove', -1, 1, 0, 10, 20);
    expect(changes, [true]);
    pen.observe('pointerdown', 0, 1, .4, 12, 20);
    expect(pen.consume(), isTrue);
    expect(pen.consume(), isFalse);
    pen.observe('pointermove', -1, 1, 0, 12, 20);
    expect(changes, [true, false]);
    pen.observe('pointerup', 0, 0, 0, 12, 20);
    pen.observe('pointerdown', 0, 1, .4, 12, 20);
    expect(pen.consume(), isFalse);
    pen.reset();
  });

  testWidgets(
    'hover release, expiry, cancellation and ordinary ink do not erase',
    (tester) async {
      var enabled = true;
      final pen = PenHoverButton(() => enabled, (_) {});
      void hover() => pen.observe('pointermove', -1, 1, 0, 10, 20);
      void expectInk([double x = 10]) {
        pen.observe('pointerdown', 0, 1, 0, x, 20);
        expect(pen.consume(), isFalse);
        pen.observe('pointerup', 0, 0, 0, x, 20);
      }

      expectInk();
      for (final type in [
        'pointercancel',
        'pointerout',
        'pointermove',
        'pointerrawupdate',
      ]) {
        hover();
        pen.observe(type, -1, 0, 0, 10, 20);
        expectInk();
      }
      hover();
      await tester.pump(const Duration(seconds: 3));
      expectInk();
      hover();
      expectInk(200);
      pen.observe('pointermove', -1, 1, .2, 10, 20);
      expectInk();
      enabled = false;
      hover();
      enabled = true;
      expectInk();
    },
  );

  test('pressure-only pen stream tracks the eraser and ends on lift', () {
    final phases = <String>[];
    final pen = PenHoverButton(
      () => true,
      (_) {},
      onDrag: (phase, x, y) {
        phases.add('$phase $x');
        return true;
      },
    );
    pen.observe('pointerrawupdate', -1, 1, 0, 10, 12);
    pen.observe('pointermove', -1, 1, 0, 14, 12);
    expect(phases, isEmpty);
    pen.observe('pointerrawupdate', -1, 1, .3, 16, 12);
    pen.observe('pointermove', -1, 1, .3, 60, 12);
    pen.observe('pointermove', -1, 1, 0, 61, 12);
    expect(phases, ['down 16.0', 'move 60.0', 'up 60.0']);
    expect(pen.tracking, isFalse);
  });

  test('hover never erases even across large mouse and pen moves', () {
    final phases = <String>[];
    final hover = <double>[];
    final pen = PenHoverButton(
      () => true,
      (_) {},
      onHover: (x, y) => hover.add(x),
      onDrag: (phase, x, y) {
        phases.add('$phase $x');
        return true;
      },
    );
    pen.observe('mousemove', 0, 1, null, 1, 10);
    expect(hover, isEmpty);
    pen.observe('pointerrawupdate', -1, 1, 0, 10, 10);
    pen.observe('pointermove', -1, 1, 0, 100, 10);
    pen.observe('mousemove', 0, 1, null, 200, 10);
    expect(hover, [10, 100, 200]);
    expect(phases, isEmpty);
    pen.observe('pointermove', 0, 3, 0, 201, 10);
    pen.observe('mousemove', 0, 3, null, 215, 10);
    pen.observe('pointermove', -1, 3, 0, 215, 10);
    pen.observe('pointermove', 0, 2, 0, 216, 10);
    expect(phases, ['down 201.0', 'move 215.0', 'up 215.0']);
    expect(pen.tracking, isFalse);
  });

  test('nearby primary mouse contact continues armed pen hover once', () {
    final phases = <String>[];
    final pen = PenHoverButton(
      () => true,
      (_) {},
      onDrag: (phase, x, y) {
        phases.add('$phase $x');
        return true;
      },
    );
    pen.observe('mousedown', 0, 1, null, 10, 10);
    pen.observe('pointermove', -1, 1, 0, 10, 10);
    pen.observe('mousedown', 2, 2, null, 10, 10);
    pen.observe('mousedown', 0, 1, null, 120, 10);
    pen.observe('mousemove', 0, 1, null, 11, 10);
    expect(phases, isEmpty);
    pen.observe('mousedown', 0, 1, null, 12, 10);
    pen.observe('pointerdown', 0, 1, .3, 12, 10);
    pen.observe('mousemove', 0, 1, null, 30, 10);
    pen.observe('pointermove', -1, 1, .5, 30, 10);
    pen.observe('mouseup', 0, 0, null, 30, 10);
    pen.observe('pointerup', 0, 0, 0, 30, 10);
    expect(phases, ['down 12.0', 'move 30.0', 'up 30.0']);
    expect(pen.tracking, isFalse);
  });
}
