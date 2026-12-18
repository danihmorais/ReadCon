// Positions are used for hit testing only. They never enter the report.
typedef PenObserver = bool Function(
  double x,
  double y,
  String type,
  String kind,
  int button,
  int buttons,
  double? pressure,
);

class PenProbe {
  final _clock = Stopwatch()..start();
  final _last = <String, String>{};
  final _events = <String>[];
  final penButtons = <int>{};
  final flutterButtons = <int>{};
  final signals = <String>{};
  int omitted = 0;
  bool get isEmpty => _events.isEmpty;

  void add(
    String type,
    String kind,
    int? button,
    int buttons,
    double? pressure, {
    bool flutter = false,
  }) {
    final pen = kind == 'pen' || kind == 'stylus' || kind == 'invertedStylus';
    if (pen) {
      (flutter ? flutterButtons : penButtons).add(buttons);
      if (buttons & 2 != 0 || button == 2) signals.add('pen:2');
      if (buttons == 1 &&
          pressure == 0 &&
          const {'pointermove', 'pointerrawupdate', 'hover'}.contains(type)) {
        signals.add('1+p0');
      }
    }
    if (type == 'contextmenu') signals.add('contextmenu');
    if (kind == 'mouse' && (button == 2 || buttons & 2 != 0)) {
      signals.add('mouse:2');
    }

    // Collapse repeated movement per stream, retaining zero-pressure transitions.
    final stream =
        '${flutter ? "Flutter" : "Web"} $kind '
        '${type == "pointerrawupdate" ? "raw" : "normal"}';
    final state = '$type/$button/$buttons/${pressure == 0}';
    if (const {
          'move',
          'hover',
          'mousemove',
          'pointermove',
          'pointerrawupdate',
        }.contains(type) &&
        _last[stream] == state) {
      return;
    }
    _last[stream] = state;
    if (_events.length == 120) {
      _events.removeAt(0);
      omitted++;
    }
    _events.add(
      '${_clock.elapsedMilliseconds} ${flutter ? "F" : "W"} $kind $type '
      '${button ?? "-"} $buttons ${pressure?.toStringAsFixed(4) ?? "-"}',
    );
  }

  String get recent => _events.reversed.take(3).toList().reversed.join('\n');
  String report(String label) => [
    '$label · signals: ${signals.join(", ")}',
    'Web buttons: ${penButtons.join(", ")} | Flutter buttons: ${flutterButtons.join(", ")}',
    if (omitted > 0) '... +$omitted',
    ..._events,
  ].join('\n');
}
