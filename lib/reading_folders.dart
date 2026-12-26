part of 'main.dart';

/// Virtual folders never change the underlying document storage key.
abstract final class ReadingFolders {
  static String normalize(Object? raw) => raw is String
      ? raw.split('/').map((s) => s.trim()).where((s) => s.isNotEmpty).join('/')
      : '';

  static String parent(String path) {
    final slash = path.lastIndexOf('/');
    return slash < 0 ? '' : path.substring(0, slash);
  }

  static String join(String base, String name) =>
      base.isEmpty ? name : '$base/$name';

  static bool inside(String path, String base) =>
      base.isEmpty || path == base || path.startsWith('$base/');

  static Set<String> restore(Iterable<String> saved, Iterable<Book> books) {
    final folders = <String>{};
    for (final value in saved.followedBy(books.map((b) => b.folderPath))) {
      var path = normalize(value);
      while (path.isNotEmpty && folders.add(path)) {
        path = parent(path);
      }
    }
    return folders;
  }

  static String relocate(String path, String from, String to) {
    if (from.isEmpty || !inside(path, from)) return path;
    if (path == from) return to;
    return join(to, path.substring(from.length + 1));
  }
}

extension _ReadingLibrary on _LibraryPageState {
  Future<void> _changeFolders(VoidCallback change) async {
    if (_editingFolders || _libraryLoadFailed || !mounted) return;
    final before = {..._readingFolders};
    final paths = {for (final book in books) book: book.folderPath};
    _refreshFolders(() {
      _editingFolders = true;
      change();
    });
    try {
      await _save();
    } catch (error) {
      if (!mounted) return;
      _readingFolders
        ..clear()
        ..addAll(before);
      paths.forEach((book, path) => book.folderPath = path);
      _messages.showTimedNotice(SnackBar(content: Text(errorText(error))));
    } finally {
      if (mounted) _refreshFolders(() => _editingFolders = false);
    }
  }

  Future<String?> _folderName(String base, {String? original}) {
    final s = _appStrings(context);
    var name = original?.split('/').last ?? '';
    return showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, update) {
        final path = ReadingFolders.join(base, name);
        final taken = _readingFolders.any((p) =>
            p != original && p.toLowerCase() == path.toLowerCase());
        final invalid = name.contains('/') || name == '.' || name == '..';
        final valid = name.isNotEmpty && !invalid && !taken && path != original;
        return AlertDialog(
          scrollable: true,
          title: Text(original != null ? s.renameFolder : s.newFolder),
          content: TextFormField(
            initialValue: original?.split('/').last,
            autofocus: true,
            onChanged: (value) => update(() => name = value.trim()),
            onFieldSubmitted: (_) { if (valid) Navigator.pop(ctx, path); },
            decoration: InputDecoration(
              labelText: _appStrings(ctx).uiFolderName,
              errorText: taken
                  ? _appStrings(ctx).uiFolderAlreadyExists
                  : invalid
                  ? _appStrings(ctx).uiInvalidName
                  : null,
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
            FilledButton(
              onPressed: valid ? () => Navigator.pop(ctx, path) : null,
              child: Text(s.saveButton),
            ),
          ],
        );
      }),
    );
  }

  Future<void> _createReadingFolder() async {
    final base = _readingPath;
    final path = await _folderName(base);
    if (path == null || !mounted || base != _readingPath) return;
    await _changeFolders(() => _readingFolders.add(path));
  }

  Future<String?> _destination(String current, {String? exclude}) {
    final s = _appStrings(context);
    final paths = ['', ...(_readingFolders.toList()..sort())];
    return showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        children: [
          ListTile(title: Text(s.moveTo, style: Theme.of(ctx).textTheme.titleLarge)),
          if (exclude == null)
            ListTile(
              leading: const Icon(Icons.create_new_folder_outlined),
              title: Text(s.newFolderHere),
              onTap: () async {
                final created = await _folderName(_readingPath);
                if (created != null && ctx.mounted) Navigator.pop(ctx, created);
              },
            ),
          for (final path in paths)
            if (exclude == null || !ReadingFolders.inside(path, exclude))
              ListTile(
                enabled: path != current,
                leading: Icon(path.isEmpty ? Icons.home_outlined : Icons.folder_outlined),
                title: Text(path.isEmpty ? s.rootFolder : path),
                trailing: path == current ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(ctx, path),
              ),
        ],
      ),
    );
  }

  Future<void> _moveReadingBook(Book book) async {
    final path = await _destination(book.folderPath);
    if (!mounted || path == null || !books.contains(book)) return;
    await _changeFolders(() {
      if (path.isNotEmpty) _readingFolders.add(path);
      book.folderPath = path;
    });
  }

  Future<void> _editReadingFolder(String path, String action) async {
    final base = ReadingFolders.parent(path);
    final s = _appStrings(context);
    final deleting = action == 'delete';
    String? next;
    if (deleting) {
      final destination = base.isEmpty ? s.rootFolder : base;
      final yes = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          scrollable: true,
          title: Text(s.deleteFolder),
          content: Text(_appStrings(ctx).folderDeleteConfirmation(path, destination)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.deleteFolder)),
          ],
        ),
      );
      if (yes != true) return;
      next = base;
    } else if (action == 'move') {
      final destination = await _destination(base, exclude: path);
      if (destination == null) return;
      next = ReadingFolders.join(destination, path.split('/').last);
    } else {
      next = await _folderName(base, original: path);
    }
    if (!mounted || next == null || !_readingFolders.contains(path)) return;
    final target = next;
    final outside = _readingFolders.where((p) => !ReadingFolders.inside(p, path)).toSet();
    final occupied = outside.map((p) => p.toLowerCase()).toSet();
    final moved = {
      for (final p in _readingFolders)
        if (ReadingFolders.inside(p, path) && (!deleting || p != path))
          ReadingFolders.relocate(p, path, target),
    };
    if (moved.any((p) => occupied.contains(p.toLowerCase()))) {
      _messages.showTimedNotice(SnackBar(content: Text(
        _appStrings(context).folderDestinationConflict,
      )));
      return;
    }
    await _changeFolders(() {
      for (final book in books) {
        book.folderPath = ReadingFolders.relocate(book.folderPath, path, target);
      }
      _readingFolders
        ..clear()
        ..addAll(outside)
        ..addAll(moved);
    });
  }

  List<Widget> _folderControls(BuildContext context, List<String> children) {
    final s = _appStrings(context);
    final enabled = !_editingFolders && !_libraryLoadFailed;
    return [
      Row(children: [
        if (_readingPath.isNotEmpty)
          IconButton(
            tooltip: _appStrings(context).uiParentFolder,
            icon: const Icon(Icons.arrow_back),
            onPressed: () => _refreshFolders(() =>
                _readingPath = ReadingFolders.parent(_readingPath)),
          ),
        Expanded(child: Text(
          _readingPath.isEmpty ? _appStrings(context).uiFolders : _readingPath.replaceAll('/', ' › '),
          style: Theme.of(context).textTheme.titleMedium,
        )),
        TextButton.icon(
          style: TextButton.styleFrom(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 4, 8),
          ),
          onPressed: enabled ? _createReadingFolder : null,
          icon: const Icon(Icons.create_new_folder_outlined),
          label: Text(s.newFolder),
        ),
      ]),
      for (final path in children)
        Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 4),
            leading: const Icon(Icons.folder_outlined),
            title: Text(path.split('/').last),
            onTap: _editingFolders ? null : () => _refreshFolders(() => _readingPath = path),
            trailing: PopupMenuButton<String>(
              enabled: enabled,
              onSelected: (action) => _editReadingFolder(path, action),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'rename',
                  child: Row(
                    children: [
                      const Icon(Icons.drive_file_rename_outline),
                      const SizedBox(width: 12),
                      Text(s.renameFolder),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'move',
                  child: Row(
                    children: [
                      const Icon(Icons.drive_file_move_outline),
                      const SizedBox(width: 12),
                      Text(s.moveTo),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      const Icon(Icons.delete_outline),
                      const SizedBox(width: 12),
                      Text(s.deleteFolder),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      if (children.isEmpty) const SizedBox(height: 8),
    ];
  }
}
