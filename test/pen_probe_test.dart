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
}
