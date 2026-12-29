part of 'main.dart';

// A Navigator keeps its initial route. Rebuild that route with current library
// data without replacing the reader, editor or review routes above it.
class _PaneScope extends InheritedWidget {
  const _PaneScope({
    required this.home,
    required this.splitReader,
    required this.isActive,
    required super.child,
  });

  final WidgetBuilder home;
  final VoidCallback? splitReader;
  final bool Function() isActive;

  static _PaneScope? maybeOf(BuildContext context, {bool listen = true}) =>
      listen
      ? context.dependOnInheritedWidgetOfExactType<_PaneScope>()
      : context.getInheritedWidgetOfExactType<_PaneScope>();

  @override
  bool updateShouldNotify(_PaneScope oldWidget) => true;
}

extension _TabletWorkspace on _LibraryPageState {
  static const _layoutKey = 'readcon_tablet_workspace_v1';
  static const _areas = [
    'reader',
    'flashcards',
    'discover',
    'notebooks',
    'gemini',
  ];

  void _saveWorkspace() {
    if (_usesWorkspace != true || loading || _libraryLoadFailed) return;
    // Snapshot before queueing so rapid swaps cannot overwrite a newer layout.
    final snapshot = jsonEncode({
      'primary': _areas[tab],
      if (_secondTab case final other?) 'secondary': _areas[other],
      'reversed': _reversePanes,
      if (_openBookId != null) 'book': _openBookId,
    });
    unawaited(
      _workspaceWrites
          .run(() async {
            final prefs = await PreferencesStore.getInstance();
            await prefs.setString(_layoutKey, snapshot);
          })
          .catchError((Object error) {
            debugPrint('Could not save tablet workspace: $error');
          }),
    );
  }

  void _restoreWorkspace(PreferencesStore prefs) {
    try {
      final raw = prefs.getString(_layoutKey);
      if (raw == null) return;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      var primary = _areas.indexOf(data['primary'] as String);
      final secondary = data['secondary'] as String?;
      var other = secondary == null ? null : _areas.indexOf(secondary);
      // Old workspaces may still reference the former Discover tab.
      if (primary == 2) primary = 0;
      if (other == 2) other = null;
      final reversed = other != null && data['reversed'] as bool;
      if (primary == 4 && !widget.preferences.geminiVisible) return;
      if (primary < 0 || (other == null && reversed)) return;
      if (other != null &&
          (other < 0 ||
              other == primary ||
              primary == 4 ||
              other == 4)) {
        return;
      }
      tab = primary;
      _secondTab = other;
      _reversePanes = reversed;

      final bookId = data['book'];
      if (bookId is! String || (primary != 0 && other != 0)) return;
      final book = books.where((b) => b.storageId == bookId).firstOrNull;
      if (book == null) return;
      // The secondary navigator is mounted only after this build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || tab != primary || _secondTab != other || _paneBusy) {
          return;
        }
        _open(book);
      });
    } catch (error) {
      debugPrint('Ignoring invalid tablet workspace: $error');
    }
  }

  String _paneName(int index) => switch (index) {
    0 => _appStrings(context).uiReader,
    1 => _appStrings(context).flashcardLibraryTitle,
    _ => _appStrings(context).uiNotebooks,
  };

  Future<void> _choosePane() async {
    if (!_canSplit || _split || loading || tab == 4) return;
    final selected = await showDialog<int>(
      context: context,
      builder: (dialog) => SimpleDialog(
        title: Text(_appStrings(context).uiSplitScreen),
        children: [
          for (final (index, icon) in const [
            (0, Icons.menu_book_outlined),
            (1, Icons.style_outlined),
            (3, Icons.auto_stories_outlined),
          ])
            if (index != tab)
              ListTile(
                leading: Icon(icon),
                title: Text(_paneName(index)),
                onTap: () => Navigator.pop(dialog, index),
              ),
        ],
      ),
    );
    if (!mounted ||
        !_canSplit ||
        selected == null ||
        selected == tab ||
        _split) {
      return;
    }
    _updateWorkspace(() {
      _secondTab = selected;
      _activePane = _primary;
      _reversePanes = false;
    });
  }

  void _returnFirst() {
    _messages.showTimedNotice(
      SnackBar(
        content: Text(
          _appStrings(context).returnToStartHint,
        ),
      ),
    );
  }

  Future<void> _closePane(int id) async {
    final area = _area(id);
    final navigator = _paneKeys[id].currentState;
    if (navigator != null && navigator.canPop()) {
      await navigator.maybePop();
      if (!mounted || !_split || _area(id) != area || navigator.canPop()) {
        return;
      }
    }
    _expandPane(1 - id);
  }

  void _expandPane(int keep) {
    if (!_split) return;
    if (_paneKeys[1 - keep].currentState?.canPop() == true) {
      _returnFirst();
      return;
    }
    final closing = keep == _primary ? _secondTab : tab;
    if (closing == 3) {
      final notes = _notebookKey.currentState;
      if (notes?.canLeaveEditor() == false) return;
      notes?.flush();
    }
    _updateWorkspace(() {
      if (keep != _primary) tab = _secondTab!;
      _activePane = _primary = keep;
      _secondTab = null;
      _reversePanes = false;
    });
  }

  void _backInWorkspace() {
    if (!_split) return;
    for (final id in [_activePane, 1 - _activePane]) {
      final navigator = _paneKeys[id].currentState;
      if (navigator != null && navigator.canPop()) {
        navigator.maybePop();
        return;
      }
    }
    _expandPane(_primary);
  }

  Widget _workspace(BuildContext context) {
    final wide = MediaQuery.orientationOf(context) == Orientation.landscape;
    final first = _reversePanes ? 1 - _primary : _primary;
    final second = 1 - first;
    return PopScope(
      canPop: !_split,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _split) _backInWorkspace();
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: Column(
          children: [
            if (_split)
              SafeArea(
                bottom: false,
                child: Row(
                  children: [
                    _expandButton(first),
                    IconButton(
                      tooltip: _appStrings(context).uiSwapPanes,
                      icon: Icon(wide ? Icons.swap_horiz : Icons.swap_vert),
                      onPressed: () => _updateWorkspace(
                        () => _reversePanes = !_reversePanes,
                      ),
                    ),
                    _expandButton(second),
                  ],
                ),
              ),
            Expanded(
              key: const ValueKey('workspace'),
              child: _ResizablePanes(
                wide: wide,
                first: first,
                split: _split,
                pane: _pane,
              ),
            ),
          ],
        ),
      ),
    );
  }

  int _area(int id) => id == _primary ? tab : _secondTab!;

  Widget _expandButton(int id) {
    final name = _paneName(_area(id));
    return Expanded(
      child: TextButton.icon(
        key: ValueKey('close-${_area(id)}'),
        icon: const Icon(Icons.close, size: 18),
        label: Text(
          _appStrings(context).closePane(name),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        onPressed: () => _closePane(id),
      ),
    );
  }

  Widget _pane(int id, Size size, double below) {
    final area = _area(id);
    final media = MediaQuery.of(context);
    final inset = (media.viewInsets.bottom - below)
        .clamp(0.0, size.height)
        .toDouble();
    final bottom = math.max(0.0, media.viewPadding.bottom - below);
    return SizedBox.fromSize(
      key: ValueKey('pane-$id'),
      size: size,
      child: MediaQuery(
        data: media.copyWith(
          size: size,
          viewInsets: media.viewInsets.copyWith(bottom: inset),
          viewPadding: _split
              ? media.viewPadding.copyWith(top: 0, bottom: bottom)
              : media.viewPadding,
          padding: _split
              ? media.padding.copyWith(
                  top: 0,
                  bottom: math.max(0.0, bottom - inset),
                )
              : media.padding,
        ),
        child: ClipRect(
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (_) => _activePane = id,
            child: _PaneScope(
              home: (context) => _home(context, area),
              splitReader: _canSplit && !_split && area == 0
                  ? _choosePane
                  : null,
              isActive: () =>
                  (!_split || _activePane == id) &&
                  (ModalRoute.of(context)?.isCurrent ?? true),
              child: ScaffoldMessenger(
                key: _paneMessages[id],
                child: HeroControllerScope.none(
                  child: NavigatorPopHandler<Object?>(
                    enabled: !_split,
                    onPopWithResult: (_) {
                      if (!_split) _paneKeys[id].currentState?.maybePop();
                    },
                    child: Navigator(
                      key: _paneKeys[id],
                      onGenerateRoute: (settings) => MaterialPageRoute<void>(
                        settings: settings,
                        builder: (context) =>
                            _PaneScope.maybeOf(context)!.home(context),
                      ),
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

// Resize only the workspace. Each navigator stays keyed to its area.
class _ResizablePanes extends StatefulWidget {
  const _ResizablePanes({
    required this.wide,
    required this.first,
    required this.split,
    required this.pane,
  });

  final bool wide;
  final int first;
  final bool split;
  final Widget Function(int, Size, double) pane;

  @override
  State<_ResizablePanes> createState() => _ResizablePanesState();
}

class _ResizablePanesState extends State<_ResizablePanes> {
  static const _shareKey = 'readcon_tablet_split_share';
  final _writes = SerialTasks();
  double _share = 0.5;
  bool _adjusted = false;

  @override
  void initState() {
    super.initState();
    unawaited(_restoreShare());
  }

  Future<void> _restoreShare() async {
    try {
      final prefs = await PreferencesStore.getInstance();
      final saved = double.tryParse(prefs.getString(_shareKey) ?? '');
      if (!mounted ||
          _adjusted ||
          saved == null ||
          !saved.isFinite ||
          saved <= 0 ||
          saved >= 1) {
        return;
      }
      setState(() => _share = saved);
    } catch (error) {
      debugPrint('Could not restore tablet split: $error');
    }
  }

  // Save the chosen ratio, never the size imposed by a smaller viewport.
  void _saveShare() {
    final value = _share.toString();
    unawaited(
      _writes
          .run(() async {
            final prefs = await PreferencesStore.getInstance();
            await prefs.setString(_shareKey, value);
          })
          .catchError((Object error) {
            debugPrint('Could not save tablet split: $error');
          }),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      final wide = widget.wide;
      final axis = wide ? Axis.horizontal : Axis.vertical;
      final extent = wide ? size.width : size.height;
      final gap = math.min(24.0, extent);
      final available = extent - gap;
      // Keep the toolbar and navigation usable even on a small tablet.
      final minimum = math.min(wide ? 320.0 : 260.0, available / 2);
      final keyboard = wide || !widget.split
          ? 0.0
          : MediaQuery.viewInsetsOf(context).bottom;
      final maximum = math.max(minimum, available - minimum - keyboard);
      double position() =>
          (_share * available).clamp(minimum, maximum).toDouble();
      final leading = position();
      final trailing = available - leading;
      Size panel(double length) =>
          wide ? Size(length, size.height) : Size(size.width, length);

      void resize(double length) {
        if (available <= 0) return;
        _adjusted = true;
        final next = length.clamp(minimum, maximum) / available;
        if (_share != next) setState(() => _share = next);
      }

      return Flex(
        direction: axis,
        children: [
          widget.pane(
            widget.first,
            widget.split ? panel(leading) : size,
            widget.split && !wide ? trailing + gap : 0,
          ),
          if (widget.split) ...[
            _divider(
              context,
              panel(gap),
              available == 0 ? 50 : (100 * leading / available).round(),
              (delta) => resize(position() + delta),
              () => resize(available / 2),
            ),
            widget.pane(1 - widget.first, panel(trailing), 0),
          ],
        ],
      );
    },
  );

  Widget _divider(
    BuildContext context,
    Size size,
    int percent,
    ValueChanged<double> move,
    VoidCallback reset,
  ) {
    final wide = widget.wide;
    final colors = Theme.of(context).colorScheme;
    void drag(DragUpdateDetails event) => move(event.primaryDelta!);
    void step(double delta) {
      move(delta);
      _saveShare();
    }

    return Semantics(
      label: _appStrings(context).uiResizePanes,
      value: '$percent% / ${100 - percent}%',
      onIncrease: () => step(32),
      onDecrease: () => step(-32),
      child: MouseRegion(
        cursor: wide
            ? SystemMouseCursors.resizeColumn
            : SystemMouseCursors.resizeRow,
        child: GestureDetector(
          key: const ValueKey('pane-divider'),
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down,
          onHorizontalDragUpdate: wide ? drag : null,
          onVerticalDragUpdate: wide ? null : drag,
          onHorizontalDragEnd: wide ? (_) => _saveShare() : null,
          onVerticalDragEnd: wide ? null : (_) => _saveShare(),
          onDoubleTap: () {
            reset();
            _saveShare();
          },
          child: SizedBox.fromSize(
            size: size,
            child: ColoredBox(
              color: colors.surfaceContainerHighest,
              child: Center(
                child: Container(
                  width: wide ? 5 : 48,
                  height: wide ? 48 : 5,
                  decoration: BoxDecoration(
                    color: colors.onSurfaceVariant,
                    borderRadius: BorderRadius.circular(6),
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

mixin _UndoOwner<T extends StatefulWidget> on State<T> {
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _pendingUndo;
  ScaffoldMessengerState? _undoMessenger;

  void _trackUndo(ScaffoldFeatureController<SnackBar, SnackBarClosedReason> notice) {
    _undoMessenger = ScaffoldMessenger.of(context);
    _pendingUndo = notice;
    unawaited(notice.closed.then((_) {
      if (_pendingUndo == notice) _pendingUndo = null;
    }));
  }

  @override
  void dispose() {
    // Wait for the tree to unlock and for any replaced notice to finish.
    if (_pendingUndo != null) {
      scheduleMicrotask(() {
        if (_undoMessenger?.mounted == true) _pendingUndo?.close();
      });
    }
    super.dispose();
  }
}

extension _TimedNotices on ScaffoldMessengerState {
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showTimedNotice(
    SnackBar message,
  ) {
    clearSnackBars();
    return showSnackBar(
      SnackBar(
        persist: false,
        duration: const Duration(seconds: 5),
        action: message.action,
        content: Row(
          children: [
            Expanded(child: message.content),
            const SizedBox(width: 8),
            const _NoticeCountdown(),
          ],
        ),
      ),
    );
  }
}

class _NoticeCountdown extends StatefulWidget {
  const _NoticeCountdown();
  @override
  State<_NoticeCountdown> createState() => _NoticeCountdownState();
}

class _NoticeCountdownState extends State<_NoticeCountdown> {
  int remaining = 5;
  late final Timer timer;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (tick) {
      if (tick.tick >= 5) {
        tick.cancel();
        return;
      }
      setState(() => remaining = 5 - tick.tick);
    });
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text(_appStrings(context).shortSeconds(remaining));
}
