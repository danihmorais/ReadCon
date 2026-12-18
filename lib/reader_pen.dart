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

class _PenSurface extends StatefulWidget {
  const _PenSurface({required this.reader, required this.area, this.page});
  final _ReaderPageState reader;
  final Size area;
  final int? page;

  @override
  State<_PenSurface> createState() => _PenSurfaceState();
}

class _PenSurfaceState extends State<_PenSurface> {
  Offset? hover;

  void _cursor(Offset? point) {
    if (point != hover) setState(() => hover = point);
  }

  @override
  Widget build(BuildContext context) {
    final reader = widget.reader;
    final selection = isNativeTextSelectionTool(reader.activeTool);
    final behavior = selection
        ? HitTestBehavior.translucent
        : HitTestBehavior.opaque;
    return RawGestureDetector(
      behavior: behavior,
      gestures: {
        _PenGesture: GestureRecognizerFactoryWithHandlers<_PenGesture>(
          _PenGesture.new,
          (gesture) =>
              gesture.accepts = (event) =>
                  reader._isStylus(event) ||
                  reader._rejectPalm(event) ||
                  (!reader.stylusMode && reader.activeTool == ReaderTool.ink),
        ),
      },
      child: MouseRegion(
        opaque: false,
        hitTestBehavior: behavior,
        onExit: (_) => _cursor(null),
        child: Listener(
          behavior: behavior,
          onPointerHover: (event) =>
              _cursor(reader._isStylus(event) ? event.localPosition : null),
          onPointerDown: (event) {
            _cursor(null);
            if (!selection || reader._isStylus(event)) {
              reader._pointerDown(event, widget.area, pageNumber: widget.page);
            }
          },
          onPointerMove: (event) => reader._pointerMove(event, widget.area),
          onPointerUp: (event) =>
              reader._pointerUp(event, widget.area, pageNumber: widget.page),
          onPointerCancel: reader._pointerCancel,
          child: IgnorePointer(child: CustomPaint(painter: _PenCursor(hover))),
        ),
      ),
    );
  }
}

class _PenCursor extends CustomPainter {
  const _PenCursor(this.point);
  final Offset? point;
  @override
  void paint(Canvas canvas, Size size) {
    if (point == null) return;
    final paint = Paint()..style = PaintingStyle.stroke;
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
  bool shouldRepaint(_PenCursor oldDelegate) => point != oldDelegate.point;
}

class _PenDiagnostics extends StatefulWidget {
  const _PenDiagnostics();
  @override
  State<_PenDiagnostics> createState() => _PenDiagnosticsState();
}

class _PenDiagnosticsState extends State<_PenDiagnostics> {
  bool offerFallback = false;
  String sample = '';
  String last = '';

  void _record(String phase, PointerEvent event) {
    setState(() {
      if (event is PointerDownEvent) {
        offerFallback =
            event.kind == PointerDeviceKind.touch ||
            event.kind == PointerDeviceKind.mouse;
      }
      last = '${event.kind.name} · $phase';
      if (event is PointerDownEvent ||
          event is PointerMoveEvent ||
          (event is PointerHoverEvent && sample.isEmpty)) {
        sample =
            '${event.kind.name} · buttons=${event.buttons}\n'
            'pressure=${event.pressure.toStringAsFixed(3)} · '
            'tilt=${(event.tilt * 180 / math.pi).toStringAsFixed(1)}°';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = _appStrings(context);
    return AlertDialog(
      title: Text(strings.penDiagnostics),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(strings.penDiagnosticsHint),
            const SizedBox(height: 12),
            Listener(
              behavior: HitTestBehavior.opaque,
              onPointerHover: (e) => _record('hover', e),
              onPointerDown: (e) => _record('down', e),
              onPointerMove: (e) => _record('move', e),
              onPointerUp: (e) => _record('up', e),
              onPointerCancel: (e) => _record('cancel', e),
              child: Container(
                key: const ValueKey('pen-test'),
                height: 140,
                width: 300,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                child: Text('$last\n$sample', textAlign: TextAlign.center),
              ),
            ),
          ],
        ),
      ),
      actions: [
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
