part of 'main.dart';

enum _BoardTool { move, pen, eraser }

class _NotebookBoard extends StatefulWidget {
  const _NotebookBoard({
    required this.page,
    required this.preferences,
    required this.shortcut,
    required this.observe,
    required this.block,
    required this.transform,
    required this.save,
  });
  final AppPreferences preferences;
  final ReaderTool? shortcut;
  final VoidCallback Function(PenHoverButton) observe;
  final _NoteNode page;
  final Widget Function(_NoteBlock) block;
  final TransformationController transform;
  final VoidCallback save;
  @override
  State<_NotebookBoard> createState() => _NotebookBoardState();
}

class _NotebookBoardState extends State<_NotebookBoard> {
  static const extent = 4096.0;
  _BoardTool tool = _BoardTool.move;
  int? pointer;
  InkStroke? stroke;
  List<VoidCallback> get history => widget.page.boardHistory;
  late int color = widget.preferences.readerMarkupColor;
  late double width = widget.preferences.readerMarkupWidth;
  bool hinted = false;
  void remember(VoidCallback restore) {
    history.add(restore);
    if (history.length > 32) history.removeAt(0);
  }

  List<InkStroke> get ink => widget.page.ink;
  String t(String pt, String en) => _noteText(context, pt, en);

  static const _hoverPointer = -71;
  final _viewport = GlobalKey();
  final _hits = Set<InkStroke>.identity();
  Offset? _previous;
  Offset? _cursor;
  late final PenHoverButton penHover;
  late final VoidCallback _stopPenHover;
  bool get _hasEraserShortcut =>
      widget.shortcut == ReaderTool.eraserSelect ||
      widget.shortcut == ReaderTool.eraser;

  @override
  void initState() {
    super.initState();
    penHover = PenHoverButton(
      () =>
          pointer == null &&
          tool != _BoardTool.move &&
          _hasEraserShortcut &&
          ModalRoute.of(context)?.isCurrent == true,
      (_) {},
      onDrag: _shortcutDrag,
    );
    _stopPenHover = widget.observe(penHover);
  }

  @override
  void dispose() {
    _stopPenHover();
    pointer = null;
    penHover.reset();
    super.dispose();
  }

  bool _shortcutDrag(String phase, double x, double y) {
    if (phase == 'cancel' || phase == 'up') {
      _finish(_hoverPointer, cancel: phase == 'cancel');
      return true;
    }
    final box = _viewport.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return false;
    final point = box.globalToLocal(Offset(x, y));
    if (!(Offset.zero & box.size).contains(point)) {
      if (phase == 'down') return false;
      // Never bridge two disjoint passes across the toolbar.
      setState(() {
        _previous = null;
        _cursor = null;
      });
      return true;
    }
    if (phase == 'down') pointer = _hoverPointer;
    _sample(point);
    return true;
  }

  bool _button(PointerEvent e) =>
      _hasEraserShortcut && isStylusButtonPressed(e.kind, e.buttons);

  void down(PointerDownEvent e) {
    if (pointer != null || tool == _BoardTool.move) return;
    pointer = e.pointer;
    if (tool == _BoardTool.pen && !_button(e)) {
      stroke = InkStroke(page: 0, points: [], color: color, width: width);
    }
    _sample(e.localPosition);
  }

  void trace(PointerMoveEvent e) {
    if (penHover.tracking) return;
    if (_button(e) && (pointer == null || pointer == e.pointer)) {
      pointer = e.pointer;
      stroke = null;
    }
    if (pointer == e.pointer) _sample(e.localPosition);
  }

  void _sample(Offset point) {
    final local = widget.transform.toScene(point) / extent;
    setState(() {
      if (stroke != null) {
        _cursor = null;
        stroke!.points.add(local);
        return;
      }
      _cursor = point;
      final segment = [?_previous, local];
      _previous = local;
      // The reader uses 2.5% of a page. Use the visible width, not the
      // entire 4096-unit board, and keep the cursor fixed under zoom.
      final width = _viewport.currentContext!.size!.width;
      final scale = widget.transform.value.getMaxScaleOnAxis();
      final tolerance = .025 * width / (extent * scale);
      for (final s in ink) {
        if (!_hits.contains(s) && _pathsAreNear(segment, s.points, tolerance)) {
          _hits.add(s);
        }
      }
    });
  }

  void _finish(int id, {bool cancel = false}) {
    if (pointer != id) return;
    final changed = !cancel && (_hits.isNotEmpty || stroke != null);
    setState(() {
      if (changed) {
        final list = ink;
        final previous = List.of(list);
        remember(
          () => list
            ..clear()
            ..addAll(previous),
        );
        ink.removeWhere(_hits.contains);
        if (stroke != null) ink.add(stroke!);
      }
      _hits.clear();
      pointer = null;
      stroke = null;
      _cursor = null;
      _previous = null;
    });
    if (changed) widget.save();
  }

  Widget _surface(Widget viewer) => Stack(
    key: _viewport,
    fit: StackFit.expand,
    children: [
      viewer,
      if (tool != _BoardTool.move)
        MouseRegion(
          onExit: (_) {
            if (pointer == null && mounted) setState(() => _cursor = null);
          },
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerHover: (e) {
              if (pointer == null) {
                setState(
                  () => _cursor =
                      e.kind == PointerDeviceKind.stylus ||
                          e.kind == PointerDeviceKind.invertedStylus
                      ? e.localPosition
                      : null,
                );
              }
            },
            onPointerDown: down,
            onPointerMove: trace,
            onPointerUp: (e) {
              if (pointer == e.pointer && stroke == null) {
                _sample(e.localPosition);
              }
              _finish(e.pointer);
            },
            onPointerCancel: (e) => _finish(e.pointer, cancel: true),
            child: CustomPaint(
              painter: _PenCursor(
                _cursor,
                ready: pointer != null && stroke == null,
                action: ReaderTool.eraserSelect.icon,
              ),
            ),
          ),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final moving = tool == _BoardTool.move;
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final item in _BoardTool.values)
                IconButton(
                  tooltip: [
                    t('Mover', 'Move'),
                    t('Caneta', 'Pen'),
                    t('Borracha', 'Eraser'),
                  ][item.index],
                  icon: Icon(
                    [
                      Icons.pan_tool_outlined,
                      Icons.draw_outlined,
                      ReaderTool.eraserSelect.icon,
                    ][item.index],
                  ),
                  isSelected: item == tool,
                  style: IconButton.styleFrom(
                    backgroundColor: item == tool
                        ? colors.secondaryContainer
                        : null,
                  ),
                  onPressed: () {
                    penHover.reset();
                    if (pointer != null) _finish(pointer!, cancel: true);
                    setState(() {
                      if (item != _BoardTool.move && !hinted) {
                        hinted = true;
                        ScaffoldMessenger.of(context).showTimedNotice(
                          SnackBar(
                            content: Text(
                              t(
                                'Use Mover para editar blocos de texto',
                                'Use Move to edit text blocks',
                              ),
                            ),
                          ),
                        );
                      }
                      tool = item;
                      _cursor = null;
                    });
                  },
                ),
              IconButton(
                tooltip: t('Desfazer', 'Undo'),
                icon: const Icon(Icons.undo),
                onPressed: history.isEmpty || pointer != null
                    ? null
                    : () {
                        setState(history.removeLast());
                        widget.save();
                      },
              ),
              IconButton(
                tooltip: t('Voltar à origem', 'Reset view'),
                icon: const Icon(Icons.center_focus_strong),
                onPressed: () => widget.transform.value = Matrix4.identity(),
              ),
              if (tool == _BoardTool.pen) ...[
                PopupMenuButton<int>(
                  tooltip: t('Cor', 'Color'),
                  icon: Icon(Icons.circle, color: Color(color)),
                  onSelected: (v) => setState(() => color = v),
                  itemBuilder: (_) => [
                    for (final c in {
                      widget.preferences.readerMarkupColor,
                      0xff185d9b,
                      0xffc62828,
                      0xff2e7d32,
                      0xff6a1b9a,
                      0xff202020,
                      0xffffffff,
                    })
                      PopupMenuItem(
                        value: c,
                        child: Icon(Icons.circle, color: Color(c)),
                      ),
                  ],
                ),
                PopupMenuButton<double>(
                  tooltip: t('Espessura', 'Width'),
                  icon: const Icon(Icons.line_weight),
                  onSelected: (v) => setState(() => width = v),
                  itemBuilder: (_) => [
                    for (final w in [1.0, 2.0, 3.0, 5.0, 8.0])
                      PopupMenuItem(value: w, child: Text('${w.round()} px')),
                  ],
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: _surface(
            InteractiveViewer(
              transformationController: widget.transform,
              constrained: false,
              panEnabled: moving,
              scaleEnabled: moving,
              minScale: .3,
              maxScale: 4,
              child: SizedBox.square(
                dimension: extent,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ColoredBox(color: colors.surfaceContainerLow),
                    ),
                    for (final b in widget.page.blocks)
                      Positioned(
                        key: ObjectKey(b),
                        left: b.position.dx,
                        top: b.position.dy,
                        width: 264,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Column(
                              children: [
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  dragStartBehavior: DragStartBehavior.down,
                                  onPanStart: (_) {
                                    final old = b.position;
                                    remember(() => b.position = old);
                                  },
                                  onPanUpdate: (d) => setState(() {
                                    final next = b.position + d.delta;
                                    b.position = Offset(
                                      next.dx.clamp(0.0, extent - 264),
                                      next.dy.clamp(0.0, extent - 220),
                                    );
                                  }),
                                  onPanEnd: (_) => widget.save(),
                                  onPanCancel: widget.save,
                                  child: const SizedBox(
                                    width: double.infinity,
                                    height: 36,
                                    child: Icon(Icons.drag_handle),
                                  ),
                                ),
                                widget.block(b),
                              ],
                            ),
                          ),
                        ),
                      ),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _InkPainter(
                            strokes: _hits.isEmpty
                                ? ink
                                : ink.where((s) => !_hits.contains(s)).toList(),
                            active: stroke,
                            page: 0,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
