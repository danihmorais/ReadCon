part of 'main.dart';

// Claim pen drags before a parent PDF viewer can pan or start a selection.
class _PenGesture extends EagerGestureRecognizer {
  late bool Function(PointerDownEvent) accepts;

  @override
  bool isPointerAllowed(PointerDownEvent event) =>
      accepts(event) && super.isPointerAllowed(event);
}

double penWidthFactor(PointerEvent event) {
  final range = event.pressureMax - event.pressureMin;
  final pressure = range > 0 && event.pressure > 0
      ? ((event.pressure - event.pressureMin) / range).clamp(0.0, 1.0)
      : .5;
  final tilt = event.tilt.abs().clamp(0.0, math.pi / 2);
  return (.5 + pressure) * (1 + .3 * math.sin(tilt));
}

// Route the latched pen directly to the page beneath the tip. Flutter can
// sanitize the browser's pressed hover into a sequence with no down event.
extension _PenRouting on _ReaderPageState {
  bool _shortcutDrag(String phase, double x, double y) {
    const id = -71;
    const kind = PointerDeviceKind.stylus;
    final global = Offset(x, y);
    if (phase == 'down') {
      final hit = BoxHitTestResult();
      final root = _snapshotBoundaryKey.currentContext?.findRenderObject();
      if (root is! RenderBox || !root.hasSize) return false;
      root.hitTest(hit, position: root.globalToLocal(global));
      _shortcutSurface = _penSurfaces
          .where(
            (s) => hit.path.any(
              (entry) =>
                  entry.target ==
                  s._listener.currentContext?.findRenderObject(),
            ),
          )
          .firstOrNull;
    }
    final surface = _shortcutSurface;
    if (surface == null) return false;
    final box = surface.mounted ? surface.context.findRenderObject() : null;
    if (phase == 'cancel' ||
        box is! RenderBox ||
        !box.attached ||
        !box.hasSize) {
      _shortcutSurface = null;
      if (surface.mounted) surface._cursor(null);
      _pointerCancel(const PointerCancelEvent(pointer: id, kind: kind));
      return false;
    }
    final local = box.globalToLocal(global);
    final area = surface.widget.area;
    final page = surface.widget.page;
    surface._cursor(phase == 'up' ? null : local);
    switch (phase) {
      case 'down':
        final started = _beginStylusButtonMarkup(
          PointerDownEvent(
            pointer: id,
            kind: kind,
            position: local,
            buttons: kPrimaryStylusButton,
          ),
          area,
          pageNumber: page,
        );
        if (!started) {
          surface._cursor(null);
          _shortcutSurface = null;
          return false;
        }
      case 'move':
        _pointerMove(
          PointerMoveEvent(pointer: id, kind: kind, position: local),
          area,
        );
      case 'up':
        _shortcutSurface = null;
        _pointerUp(
          PointerUpEvent(pointer: id, kind: kind, position: local),
          area,
          pageNumber: page,
        );
    }
    return true;
  }
}

class _PenSurface extends StatefulWidget {
  const _PenSurface({required this.reader, required this.area, this.page});
  final _ReaderPageState reader;
  final Size area;
  final int? page;

  @override
  State<_PenSurface> createState() => _PenSurfaceState();
}

class _PenSurfaceState extends State<_PenSurface> {
  final _listener = GlobalKey();
  Offset? hover;

  @override
  void initState() {
    super.initState();
    widget.reader._penSurfaces.add(this);
  }

  @override
  void dispose() {
    widget.reader._penSurfaces.remove(this);
    super.dispose();
  }

  void _cursor(Offset? point) {
    if (point != hover) setState(() => hover = point);
  }

  @override
  Widget build(BuildContext context) {
    final reader = widget.reader;
    if (!reader._capturesMarkupPointers) {
      return MouseRegion(
        opaque: false,
        hitTestBehavior: HitTestBehavior.translucent,
        onExit: (_) => _cursor(null),
        child: Listener(
          key: _listener,
          behavior: HitTestBehavior.translucent,
          onPointerHover: (event) =>
              _cursor(reader._isStylus(event) ? event.localPosition : null),
          onPointerDown: (event) {
            _cursor(null);
            if (reader._isStylusButtonPressed(event)) {
              reader._pointerDown(event, widget.area, pageNumber: widget.page);
            }
          },
          onPointerMove: (event) {
            if (reader._isStylusButtonPressed(event) ||
                reader._activeMarkupPointerId == event.pointer) {
              reader._pointerMove(event, widget.area, pageNumber: widget.page);
            }
          },
          onPointerUp: (event) {
            if (reader._activeMarkupPointerId == event.pointer) {
              reader._pointerUp(event, widget.area, pageNumber: widget.page);
            }
          },
          onPointerCancel: reader._pointerCancel,
          child: IgnorePointer(child: CustomPaint(painter: _PenCursor(hover))),
        ),
      );
    }
    const behavior = HitTestBehavior.opaque;
    return RawGestureDetector(
      behavior: behavior,
      gestures: {
        _PenGesture: GestureRecognizerFactoryWithHandlers<_PenGesture>(
          _PenGesture.new,
          (gesture) => gesture.accepts = (event) =>
              reader._isStylus(event) ||
              reader._rejectPalm(event) ||
              (!reader.stylusMode && reader.activeTool == ReaderTool.ink),
        ),
      },
      child: MouseRegion(
        opaque: false,
        hitTestBehavior: behavior,
        onExit: (_) {
          if (!reader.penHover.tracking) _cursor(null);
        },
        child: Listener(
          key: _listener,
          behavior: behavior,
          onPointerHover: (event) {
            if (!reader.penHover.tracking) {
              _cursor(reader._isStylus(event) ? event.localPosition : null);
            }
          },
          onPointerDown: (event) {
            if (!reader.penHover.tracking) _cursor(null);
            reader._pointerDown(event, widget.area, pageNumber: widget.page);
          },
          onPointerMove: (event) => reader._pointerMove(event, widget.area, pageNumber: widget.page),
          onPointerUp: (event) =>
              reader._pointerUp(event, widget.area, pageNumber: widget.page),
          onPointerCancel: reader._pointerCancel,
          child: IgnorePointer(
            child: ValueListenableBuilder<bool>(
              valueListenable: reader._hoverReady,
              builder: (_, ready, _) => ValueListenableBuilder<bool>(
                valueListenable: reader._hoverWarning,
                builder: (_, warning, _) => Opacity(
                  opacity: warning ? .35 : 1,
                  child: CustomPaint(
                    painter: _PenCursor(
                      hover,
                      ready: ready,
                      action: readerToolFromName(
                        reader._preferences.stylusButtonTool,
                      )?.icon,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PenCursor extends CustomPainter {
  const _PenCursor(this.point, {this.ready = false, this.action});
  final bool ready;
  final IconData? action;
  final Offset? point;
  @override
  void paint(Canvas canvas, Size size) {
    if (point == null) return;
    final paint = Paint()..style = PaintingStyle.stroke;
    if (ready) {
      final icon = action;
      if (icon != null) {
        final center =
            point! +
            Offset(
              point!.dx + 38 < size.width ? 24 : -24,
              point!.dy > 34 ? -20 : 20,
            );
        canvas.drawCircle(center, 13, Paint()..color = Colors.white);
        canvas.drawCircle(center, 12, Paint()..color = Colors.black);
        final label = TextPainter(
          textDirection: TextDirection.ltr,
          text: TextSpan(
            text: String.fromCharCode(icon.codePoint),
            style: TextStyle(
              fontFamily: icon.fontFamily,
              package: icon.fontPackage,
              fontSize: 16,
              color: Colors.white,
            ),
          ),
        )..layout();
        label.paint(canvas, center - Offset(label.width / 2, label.height / 2));
        label.dispose();
      }
      canvas.drawCircle(
        point!,
        11,
        paint
          ..color = const Color(0xffff7800)
          ..strokeWidth = 4,
      );
    }
    canvas.drawCircle(
      point!,
      6,
      paint
        ..color = Colors.white
        ..strokeWidth = 3,
    );
    canvas.drawCircle(
      point!,
      6,
      paint
        ..color = Colors.black
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_PenCursor oldDelegate) =>
      point != oldDelegate.point ||
      ready != oldDelegate.ready ||
      action != oldDelegate.action;
}

class _PenZoom extends StatefulWidget {
  const _PenZoom({required this.locked, required this.child});
  final bool locked;
  final Widget child;

  @override
  State<_PenZoom> createState() => _PenZoomState();
}

Offset penZoomTranslation(Offset translation, Offset before, Offset after, double ratio) =>
    after + (translation - before) * ratio;

class _PenZoomState extends State<_PenZoom> {
  final points = <int, Offset>{};
  double zoom = 1;
  double _startZoom = 1;
  double _startDistance = 0;
  Offset _startCenter = Offset.zero;
  Offset _startTranslation = Offset.zero;

  void _anchor() {
    _startDistance = 0;
    if (points.length != 2) return;
    _startZoom = zoom;
    _startTranslation = translation;
    _startCenter = (points.values.first + points.values.last) / 2;
    _startDistance = (points.values.first - points.values.last).distance;
  }

  void _remove(int pointer) {
    if (points.remove(pointer) != null) _anchor();
  }

  Offset translation = Offset.zero;

  @override
  void didUpdateWidget(_PenZoom oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.locked) {
      points.clear();
      zoom = 1;
      translation = Offset.zero;
    }
  }

  void move(PointerMoveEvent event) {
    final previous = points[event.pointer];
    if (previous == null) return;
    points[event.pointer] = event.localPosition;
    if (points.length != 2) return;
    if (_startDistance < 1) {
      _anchor();
      return;
    }
    final a = points.values.first, b = points.values.last;
    final next = (_startZoom * (a - b).distance / _startDistance)
        .clamp(1.0, 5.0).toDouble();
    final size = context.size!;
    final offset = penZoomTranslation(
      _startTranslation, _startCenter, (a + b) / 2, next / _startZoom,
    );
    setState(() {
      zoom = next;
      translation = Offset(
        offset.dx.clamp(size.width * (1 - next), 0.0).toDouble(),
        offset.dy.clamp(size.height * (1 - next), 0.0).toDouble(),
      );
    });
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (event) {
      if (widget.locked && event.kind == PointerDeviceKind.touch && event.radiusMajor < 30) {
        points[event.pointer] = event.localPosition;
        _anchor();
      }
    },
    onPointerMove: move,
    onPointerUp: (event) => _remove(event.pointer),
    onPointerCancel: (event) => _remove(event.pointer),
    child: ClipRect(
      child: Transform.translate(
        offset: translation,
        child: Transform.scale(
          scale: zoom,
          alignment: Alignment.topLeft,
          child: widget.child,
        ),
      ),
    ),
  );
}
