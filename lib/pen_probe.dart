import 'dart:async';

class PenHoverButton {
  PenHoverButton(
    this.enabled,
    this.onChange, {
    required this.onDrag,
    this.onWarning,
  });

  final bool Function() enabled;
  final void Function(bool) onChange;
  final bool Function(String phase, double x, double y) onDrag;
  bool _dragging = false;
  bool _contact = false;
  bool get tracking => _dragging;
  double _x = 0, _y = 0;
  Timer? _timeout;
  Timer? _warning;
  final void Function(bool)? onWarning;
  void _clearTimers() {
    _timeout?.cancel();
    _warning?.cancel();
    onWarning?.call(false);
  }

  void reset() {
    _contact = false;
    _finish('cancel');
  }

  void finish() {
    _contact = false;
    _finish('up');
  }

  void _finish(String phase) {
    _clearTimers();
    if (!_dragging) return;
    _dragging = false;
    onChange(false);
    onDrag(phase, _x, _y);
  }

  void observe(
    String type,
    int button,
    int buttons,
    double? pressure,
    double x,
    double y,
  ) {
    if (type == 'pointercancel') {
      reset();
      return;
    }
    final mouse = type == 'mousemove';
    if (mouse && !_dragging) return;
    final move = type == 'pointermove' || type == 'pointerrawupdate';
    if (type == 'pointerup' || type == 'pointerout' || type == 'mouseup') {
      finish();
      return;
    }
    if ((pressure ?? 0) > 0) {
      _contact = true;
      _finish('up');
      return;
    }
    if (_contact) {
      if (buttons == 0 || buttons == 2) _contact = false;
      return;
    }
    final held = buttons == 1 || buttons == 2;
    final hover =
        move &&
        pressure == 0 &&
        (buttons == 2 || (buttons == 1 && button == -1));
    if (!hover && !(mouse && held)) {
      finish();
      return;
    }
    if (!_dragging) {
      if (!enabled() || !onDrag('down', x, y)) return;
      _dragging = true;
      onChange(true);
    } else if ((x != _x || y != _y) && !onDrag('move', x, y)) {
      reset();
      return;
    }
    _x = x;
    _y = y;
    _clearTimers();
    _warning = Timer(
      const Duration(milliseconds: 7500),
      () => onWarning?.call(true),
    );
    _timeout = Timer(const Duration(seconds: 8), finish);
  }
}
