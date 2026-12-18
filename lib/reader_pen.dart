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
  void _hoverAt(Offset global) {
    for (final surface in _penSurfaces) {
      final box = surface.context.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) continue;
      final local = box.globalToLocal(global);
      surface._cursor(box.size.contains(local) ? local : null);
    }
  }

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
        _pointerDown(
          PointerDownEvent(pointer: id, kind: kind, position: local),
          area,
          pageNumber: page,
        );
        if (_activeMarkupPointerId != id) {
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
    // Leave the entire contact sequence to SelectableText or pdfrx.
    // The cursor observes hover without entering the gesture arena.
    if (isNativeTextSelectionTool(reader.activeTool)) {
      return MouseRegion(
        opaque: false,
        hitTestBehavior: HitTestBehavior.translucent,
        onExit: (_) => _cursor(null),
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerHover: (event) =>
              _cursor(reader._isStylus(event) ? event.localPosition : null),
          onPointerDown: (_) => _cursor(null),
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
          onPointerMove: (event) => reader._pointerMove(event, widget.area),
          onPointerUp: (event) =>
              reader._pointerUp(event, widget.area, pageNumber: widget.page),
          onPointerCancel: reader._pointerCancel,
          child: IgnorePointer(
            child: ValueListenableBuilder<bool>(
              valueListenable: reader._hoverReady,
              builder: (_, ready, _) =>
                  CustomPaint(painter: _PenCursor(hover, ready: ready)),
            ),
          ),
        ),
      ),
    );
  }
}

class _PenCursor extends CustomPainter {
  const _PenCursor(this.point, {this.ready = false});
  final bool ready;
  final Offset? point;
  @override
  void paint(Canvas canvas, Size size) {
    if (point == null) return;
    final paint = Paint()..style = PaintingStyle.stroke;
    if (ready) {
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
      point != oldDelegate.point || ready != oldDelegate.ready;
}

class _PenDiagnostics extends StatefulWidget {
  const _PenDiagnostics();
  @override
  State<_PenDiagnostics> createState() => _PenDiagnosticsState();
}

class _PenDiagnosticsState extends State<_PenDiagnostics> {
  bool offerFallback = false;
  final _box = GlobalKey();
  final _tests = [PenProbe(), PenProbe()];
  int _step = 0;
  PenProbe get _probe => _tests[_step];
  late final void Function() _stopListening;
  bool _copied = false;

  @override
  void initState() {
    super.initState();
    _stopListening = observePenEvents((
      x,
      y,
      type,
      kind,
      button,
      buttons,
      pressure,
    ) {
      final box = _box.currentContext?.findRenderObject();
      if (!mounted ||
          box is! RenderBox ||
          !box.hasSize ||
          !box.size.contains(box.globalToLocal(Offset(x, y)))) {
        return false;
      }
      _probe.add(type, kind, button, buttons, pressure);
      if (type != 'pointerrawupdate' || buttons != 0) {
        setState(() => _copied = false);
      }
      return true;
    });
  }

  void _switch(int step, {bool reset = false}) {
    setState(() {
      if (reset) {
        _tests[0] = PenProbe();
        _tests[1] = PenProbe();
      }
      _step = step;
      last = sample = '';
      _copied = false;
      offerFallback = false;
    });
  }

  Future<void> _copy() async {
    final strings = _appStrings(context);
    final report = [
      'ReadCon PWA · W=Web F=Flutter',
      'ms source kind event button buttons pressure',
      _tests[0].report(strings.penBaseline),
      _tests[1].report(strings.penPressed),
    ].join('\n');
    try {
      await keys.Clipboard.setData(keys.ClipboardData(text: report));
      if (mounted) setState(() => _copied = true);
    } catch (_) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(strings.penManualCopy),
          content: SingleChildScrollView(child: SelectableText(report)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(strings.close),
            ),
          ],
        ),
      );
    }
  }

  @override
  void dispose() {
    _stopListening();
    super.dispose();
  }

  String sample = '';
  String last = '';

  void _record(String phase, PointerEvent event) {
    setState(() {
      if (event is PointerDownEvent) {
        offerFallback =
            event.kind == PointerDeviceKind.touch ||
            event.kind == PointerDeviceKind.mouse;
      }
      _probe.add(
        phase,
        event.kind.name,
        null,
        event.buttons,
        event.pressure,
        flutter: true,
      );
      _copied = false;
      last = '${event.kind.name} · $phase · buttons=${event.buttons}';
      sample =
          'pressure=${event.pressure.toStringAsFixed(3)} · '
          'tilt=${(event.tilt * 180 / math.pi).toStringAsFixed(1)}°';
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = _appStrings(context);
    final extra = _tests[1].signals.difference(_tests[0].signals);
    final comparison = _tests.any((t) => t.isEmpty)
        ? strings.penCompare
        : extra.isEmpty
        ? strings.penNoDifference
        : '${strings.penDifference} · ${extra.join(", ")}';
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      title: Row(
        children: [
          Expanded(child: Text(strings.penDiagnostics)),
          IconButton(
            tooltip: strings.penReset,
            onPressed: () => _switch(0, reset: true),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(strings.penDiagnosticsHint),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                for (var i = 0; i < 2; i++)
                  ChoiceChip(
                    label: Text(
                      i == 0 ? strings.penBaseline : strings.penPressed,
                    ),
                    selected: _step == i,
                    onSelected: (_) => _switch(i),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Listener(
              key: _box,
              behavior: HitTestBehavior.opaque,
              onPointerHover: (e) => _record('hover', e),
              onPointerDown: (e) => _record('down', e),
              onPointerMove: (e) => _record('move', e),
              onPointerUp: (e) => _record('up', e),
              onPointerCancel: (e) => _record('cancel', e),
              child: Container(
                key: const ValueKey('pen-test'),
                constraints: const BoxConstraints(minHeight: 140),
                width: 370,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                child: Text(
                  [
                    last,
                    sample,
                    if (kIsWeb)
                      'Web · buttons: ${_probe.penButtons.isEmpty ? "—" : _probe.penButtons.join(", ")}',
                    'Flutter · buttons: ${_probe.flutterButtons.isEmpty ? "—" : _probe.flutterButtons.join(", ")}',
                  ].join('\n'),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${strings.penSignals} · ${_probe.signals.isEmpty ? "—" : _probe.signals.join(", ")}',
            ),
            Text(
              comparison,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            if (_probe.recent.isNotEmpty)
              Text(
                _probe.recent,
                style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _tests.every((t) => t.isEmpty) ? null : _copy,
          child: Text(_copied ? strings.penCopied : strings.penCopy),
        ),
        if (offerFallback)
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.penFallback),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(strings.close),
        ),
      ],
    );
  }
}
