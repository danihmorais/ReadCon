import 'dart:async';

class PenHoverButton {
  PenHoverButton(
    this.enabled,
    this.onChange, {
    required this.onDrag,
    this.onWarning,
    this.minimumPress = Duration.zero,
  });

  final bool Function() enabled;
  final void Function(bool) onChange;
  final bool Function(String phase, double x, double y) onDrag;
  final Duration minimumPress;
  Timer? _release;
  bool _pressed = false;
  bool get pressed => _pressed || _dragging;
  void hold() {
    if (minimumPress == Duration.zero) return;
    _release?.cancel();
    final notify = !pressed;
    _pressed = true;
    if (notify) onChange(true);
    _release = Timer(minimumPress, () {
      _pressed = false;
      if (!_dragging) onChange(false);
    });
  }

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
    _release?.cancel();
    if (_pressed && !_dragging) onChange(false);
    _pressed = false;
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
    if (!_pressed) onChange(false);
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
      _contact = false;
      _finish('cancel');
      return;
    }
    final mouse = type == 'mousemove';
    if (mouse && !_dragging) return;
    final move = type == 'pointermove' || type == 'pointerrawupdate';
    if (type == 'pointerup' || type == 'pointerout' || type == 'mouseup') {
      finish();
      return;
    }
    final buttonDown =
        type == 'pointerdown' && button == 2 ||
        (buttons & 2) != 0 && (type == 'pointerdown' || button == 2);
    if (buttonDown && enabled()) {
      hold();
    }
    final continuing = _dragging && (buttons & 3) != 0;
    if (!continuing && (pressure ?? 0) > 0) {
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
    if (!continuing && !hover && !(mouse && held)) {
      finish();
      return;
    }
    if (!_dragging) {
      if (!enabled() || !onDrag('down', x, y)) return;
      final wasPressed = pressed;
      _dragging = true;
      hold();
      if (!wasPressed) onChange(true);
    } else if ((x != _x || y != _y) && !onDrag('move', x, y)) {
      _finish('cancel');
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
