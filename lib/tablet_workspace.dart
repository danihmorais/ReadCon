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
  String _paneName(int index) => switch (index) {
    0 => _noteText(context, 'Leitor', 'Reader'),
    1 => _noteText(context, 'Flashcards', 'Flashcards'),
    _ => _noteText(context, 'Cadernos', 'Notebooks'),
  };

  Future<void> _choosePane() async {
    if (_split || loading || tab == 2) return;
    final selected = await showDialog<int>(
      context: context,
      builder: (dialog) => SimpleDialog(
        title: Text(_noteText(context, 'Dividir tela', 'Split screen')),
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
    if (!mounted || selected == null || selected == tab || _split) return;
    _updateWorkspace(() {
      _secondTab = selected;
      _activePane = _primary;
      _reversePanes = false;
    });
  }

  void _returnFirst() {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(_noteText(
        context,
        'Volte à tela inicial do painel que deseja fechar.',
        'Go back to the start of the pane you want to close.',
      )),
    ));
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
    final axis = wide ? Axis.horizontal : Axis.vertical;
    return PopScope(
      canPop: !_split,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _split) _backInWorkspace();
      },
      child: Material(
        child: Column(
          children: [
            if (_split)
              SafeArea(
                bottom: false,
                child: Row(
                  children: [
                    _expandButton(first),
                    IconButton(
                      tooltip: _noteText(context, 'Trocar posições', 'Swap panes'),
                      icon: Icon(wide ? Icons.swap_horiz : Icons.swap_vert),
                      onPressed: () => _updateWorkspace(() => _reversePanes = !_reversePanes),
                    ),
                    _expandButton(second),
                  ],
                ),
              ),
            Expanded(
              key: const ValueKey('workspace'),
              child: Flex(
                direction: axis,
                children: [
                  _pane(first),
                  if (_split) ...[
                    if (wide)
                      const VerticalDivider(width: 2, thickness: 2)
                    else
                      const Divider(height: 2, thickness: 2),
                    _pane(second),
                  ],
                ],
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
        key: ValueKey('expand-${_area(id)}'),
        icon: const Icon(Icons.open_in_full, size: 18),
        label: Text(
          _noteText(context, 'Ampliar $name', 'Expand $name'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        onPressed: () => _expandPane(id),
      ),
    );
  }

  Widget _pane(int id) {
    final area = _area(id);
    return Expanded(
      key: ValueKey('pane-$id'),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final media = MediaQuery.of(context);
          final size = constraints.biggest;
          final upper = _split && size.width == media.size.width &&
              id == (_reversePanes ? 1 - _primary : _primary);
          final inset = math.max(0.0, media.viewInsets.bottom -
              (upper ? size.height + 2 : 0));
          return MediaQuery(
            data: media.copyWith(
              size: size,
              viewInsets: media.viewInsets.copyWith(bottom: inset),
              padding: _split ? media.padding.copyWith(top: 0) : media.padding,
            ),
            child: ClipRect(
              child: Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: (_) => _activePane = id,
                child: _PaneScope(
                  home: (context) => _home(context, area),
                  splitReader: !_split && area == 0 ? _choosePane : null,
                  isActive: () => (!_split || _activePane == id) &&
                      (ModalRoute.of(this.context)?.isCurrent ?? true),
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
                          builder: (context) => _PaneScope.maybeOf(context)!.home(context),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
