import 'dart:async';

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

// A Samsung browser may report the side button as primary contact with zero
// pressure in hover, then lose it on contact. Latch only the next nearby down.
class PenHoverButton {
  PenHoverButton(this.enabled, this.onChange, {this.onDrag, this.onHover});

  final bool Function(String phase, double x, double y)? onDrag;
  final void Function(double x, double y)? onHover;
  bool _dragging = false;
  bool _implicit = false;
  bool get tracking => _armed || _dragging;

  final bool Function() enabled;
  final void Function(bool) onChange;
  bool _contact = false;
  bool _armed = false;
  bool _pending = false;
  double _x = 0, _y = 0;
  Timer? _timeout;

  void _arm(bool next) {
    if (_armed == next) return;
    _armed = next;
    onChange(next);
  }

  void reset() {
    _timeout?.cancel();
    if (_dragging) onDrag?.call('cancel', _x, _y);
    _contact = _pending = _dragging = _implicit = false;
    _arm(false);
  }

  void observe(
    String type,
    int button,
    int buttons,
    double? pressure,
    double x,
    double y,
  ) {
    if (type == 'pointercancel' || type == 'pointerout') {
      reset();
      return;
    }
    // Mouse compatibility events can continue a pen stream, never start one.
    final mouse = type.startsWith('mouse');
    if (mouse && !tracking) return;
    final move =
        type == 'pointermove' ||
        type == 'pointerrawupdate' ||
        type == 'mousemove';
    final up = type == 'pointerup' || type == 'mouseup';
    if (_dragging) {
      // A browser may report contact as pressure changes on an existing move.
      if (up ||
          (move && ((buttons & 1) == 0 || (_implicit && pressure == 0)))) {
        _dragging = false;
        onDrag?.call(
          'up',
          type == 'pointerup' ? x : _x,
          type == 'pointerup' ? y : _y,
        );
        reset();
      } else if (move && (x != _x || y != _y)) {
        _x = x;
        _y = y;
        onDrag?.call('move', x, y);
      } else if (type == 'pointerdown') {
        _implicit = false;
      }
      return;
    }
    if (up) {
      reset();
      return;
    }
    // With another button already held, a tip press can arrive as a
    // pointermove whose changed button is 0. A MouseEvent also reports 0
    // on every move, so it cannot supply this evidence.
    final tipPressed = move && !mouse && button == 0 && (buttons & 1) != 0;
    final contactFromMove =
        move && _armed && !mouse && ((pressure ?? 0) > 0 || tipPressed);
    final mouseDown = type == 'mousedown' && button == 0;
    if (mouseDown &&
        ((buttons & 1) == 0 || (x - _x).abs() > 48 || (y - _y).abs() > 48)) {
      return;
    }
    if (type == 'pointerdown' || contactFromMove || mouseDown) {
      _pending =
          !_contact &&
          _armed &&
          enabled() &&
          (buttons == 1 || buttons == 3) &&
          (x - _x).abs() <= 48 &&
          (y - _y).abs() <= 48;
      _contact = !mouseDown;
      _timeout?.cancel();
      if (_pending && onDrag != null) {
        _x = x;
        _y = y;
        _implicit = contactFromMove && !tipPressed;
        _dragging = onDrag!('down', x, y);
        _contact = _dragging || !mouseDown;
        _pending = false;
      }
      _arm(_dragging);
      return;
    }
    if (_contact || !move) {
      return;
    }
    if (buttons != 1 ||
        (!mouse && (button != -1 || pressure != 0)) ||
        !enabled()) {
      reset();
      return;
    }
    _x = x;
    _y = y;
    _arm(true);
    onHover?.call(x, y);
    _timeout?.cancel();
    _timeout = Timer(const Duration(seconds: 2), reset);
  }

  bool consume() {
    final active = _pending && enabled();
    _pending = false;
    return active;
  }
}
