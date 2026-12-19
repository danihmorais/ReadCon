part of 'main.dart';

enum _BoardTool { move, pen, eraser }

class _NotebookBoard extends StatefulWidget {
  const _NotebookBoard({
    required this.page,
    required this.block,
    required this.transform,
    required this.save,
  });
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
  final history = <List<InkStroke>>[];
  List<InkStroke> get ink => widget.page.ink;
  String t(String pt, String en) => _noteText(context, pt, en);

  Offset normalized(Offset p) => p / extent;
  void down(PointerDownEvent e) {
    if (pointer != null || tool == _BoardTool.move) return;
    pointer = e.pointer;
    history.add([...ink]);
    if (history.length > 32) history.removeAt(0);
    if (tool == _BoardTool.pen) {
      stroke = InkStroke(
        page: 0,
        points: [],
        color: Theme.of(context).colorScheme.primary.toARGB32(),
        width: 2,
      );
      ink.add(stroke!);
    }
    trace(e);
  }

  bool hit(InkStroke s, Offset p) {
    if (s.points.isEmpty) return false;
    var a = s.points.first * extent;
    if ((a - p).distance <= 12) return true;
    for (final point in s.points.skip(1)) {
      final b = point * extent;
      final d = b - a;
      if (d.distanceSquared > 0) {
        final u =
            (((p.dx - a.dx) * d.dx + (p.dy - a.dy) * d.dy) / d.distanceSquared)
                .clamp(0.0, 1.0);
        if ((a + d * u - p).distance <= 12) return true;
      }
      a = b;
    }
    return false;
  }

  void trace(PointerEvent e) {
    if (pointer != e.pointer) return;
    setState(() {
      if (stroke != null) {
        stroke!.points.add(normalized(e.localPosition));
      } else {
        ink.removeWhere((s) => hit(s, e.localPosition));
      }
    });
  }

  void finish(PointerEvent e) {
    if (pointer != e.pointer) return;
    pointer = null;
    stroke = null;
    widget.save();
  }

  @override
  Widget build(BuildContext context) {
    final moving = tool == _BoardTool.move;
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        Row(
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
                    Icons.auto_fix_normal,
                  ][item.index],
                ),
                isSelected: item == tool,
                style: IconButton.styleFrom(
                  backgroundColor: item == tool
                      ? colors.secondaryContainer
                      : null,
                ),
                onPressed: () => setState(() => tool = item),
              ),
            IconButton(
              tooltip: t('Desfazer', 'Undo'),
              icon: const Icon(Icons.undo),
              onPressed: history.isEmpty || pointer != null
                  ? null
                  : () {
                      ink
                        ..clear()
                        ..addAll(history.removeLast());
                      widget.save();
                    },
            ),
            IconButton(
              tooltip: t('Voltar à origem', 'Reset view'),
              icon: const Icon(Icons.center_focus_strong),
              onPressed: () => widget.transform.value = Matrix4.identity(),
            ),
          ],
        ),
        Expanded(
          child: InteractiveViewer(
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
                      ignoring: moving,
                      child: Listener(
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: down,
                        onPointerMove: trace,
                        onPointerUp: finish,
                        onPointerCancel: finish,
                        child: CustomPaint(
                          painter: _InkPainter(strokes: ink, page: 0),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
