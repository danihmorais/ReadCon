part of 'main.dart';

class ReaderChapter {
  ReaderChapter(
    this.title,
    this.position,
    this.depth, {
    this.dest,
    this.manual = false,
  });
  final String title;
  final int position, depth;
  final PdfDest? dest;
  final bool manual;

  static List<ReaderChapter> fromOutline(
    List<PdfOutlineNode> roots,
    int pageCount,
  ) {
    final result = <ReaderChapter>[];
    int? visit(PdfOutlineNode node, int depth) {
      if (depth > 64) return null;
      final index = result.length;
      final page = node.dest?.pageNumber;
      int? target = page != null && page > 0 && page <= pageCount
          ? page - 1
          : null;
      final direct = target != null;
      for (final child in node.children) {
        final first = visit(child, depth + 1);
        target ??= first;
      }
      if (target != null && node.title.trim().isNotEmpty) {
        result.insert(
          index,
          ReaderChapter(
            node.title.trim(),
            target,
            depth,
            dest: direct ? node.dest : null,
          ),
        );
      }
      return target;
    }

    for (final node in roots) {
      visit(node, 0);
    }
    return result;
  }
}

int readerMinutes(
  int remaining, {
  required bool flowing,
  int advanced = 0,
  int seconds = 0,
}) {
  if (remaining <= 0) return 0;
  final initial = flowing ? 1320.0 : 1.0;
  final rate = seconds >= 60 && advanced > 0
      ? (advanced * 60 / seconds).clamp(initial / 5, initial * 5)
      : initial;
  return (remaining / rate).ceil();
}

extension _ReaderNavigation on _ReaderPageState {
  Map<String, dynamic> get _options => widget.book.readingOptions;
  double _number(String key, double fallback, double min, double max) {
    final value = _options[key];
    return value is num && value.isFinite
        ? value.clamp(min, max).toDouble()
        : fallback;
  }

  double get _sides => _number('margin', 26, 0, 48);
  double get _trim => _spread ? 0 : _number('trim', 0, 0, 25);
  bool get _justify => _options['justify'] == true;
  bool get _hyphens => _options['hyphens'] == true;
  int get _place => _flowing ? _visibleOffset() : _readingPageIndex;
  int get _length => _flowing ? text.length : _readingPageCount;

  Future<void> _readOutline(PdfDocument document) async {
    late final List<ReaderChapter> result;
    try {
      result = ReaderChapter.fromOutline(
        await document.loadOutline(),
        document.pages.length,
      );
    } catch (_) {
      return;
    }
    if (mounted &&
        pdfController.isReady &&
        pdfController.document == document) {
      _chapters = result;
    }
  }

  List<ReaderChapter> get _allChapters {
    final raw = _options['chapters'];
    final entries = [..._chapters];
    if (raw is List) {
      for (final item in raw.whereType<Map>()) {
        final title = item['title'], at = item['at'];
        if (title is String && at is int && at >= 0 && at < _length) {
          entries.add(ReaderChapter(title, at, 0, manual: true));
        }
      }
    }
    final indexed = entries.indexed.toList()
      ..sort((a, b) {
        final order = a.$2.position.compareTo(b.$2.position);
        return order == 0 ? a.$1.compareTo(b.$1) : order;
      });
    return indexed.map((e) => e.$2).toList();
  }

  Future<bool> _saveOptions(Map<String, dynamic> changes) async {
    final old = Map<String, dynamic>.of(_options);
    _options.addAll(changes);
    try {
      await widget.onSave();
      return true;
    } catch (_) {
      _options
        ..clear()
        ..addAll(old);
      if (mounted) {
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(content: Text(_appStrings(context).readerSaveFailure)),
        );
      }
      return false;
    }
  }

  Future<void> _jumpChapter(int target, {PdfDest? dest}) async {
    _clearObjectSelection();
    _clearTextSelection();
    if (_flowing) {
      await _goToOffset(target);
    } else if (dest == null || !await pdfController.goToDest(dest)) {
      if (mounted) await _navigateToPage(target);
    }
    if (mounted) {
      _paceStart = _place;
      _paceSeconds = _readingClock.elapsed.inSeconds;
    }
  }

  Future<bool> _editChapter(
    List<ReaderChapter> entries,
    int current, [
    ReaderChapter? old,
  ]) async {
    final s = _appStrings(context);
    var title = old?.title ?? '';
    var here = old == null;
    final action = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(
          title: Text(old == null ? s.readerAdd : s.readerChange),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: title,
                  autofocus: true,
                  maxLength: 180,
                  decoration: InputDecoration(labelText: s.readerChapter),
                  onChanged: (v) => update(() => title = v),
                ),
                if (old != null)
                  CheckboxListTile(
                    title: Text(s.readerHere),
                    value: here,
                    onChanged: (v) => update(() => here = v == true),
                  ),
              ],
            ),
          ),
          actions: [
            if (old != null)
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(s.deleteButton),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: title.trim().isEmpty
                  ? null
                  : () => Navigator.pop(ctx, true),
              child: Text(s.saveButton),
            ),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return false;
    return _saveOptions({
      'chapters': [
        for (final c in entries)
          if (c.manual && c != old) {'title': c.title, 'at': c.position},
        if (action)
          {'title': title.trim(), 'at': here ? current : old!.position},
      ],
    });
  }

  Future<void> _contents() async {
    await _outlineReady;
    if (!mounted || _length == 0) return;
    final s = _appStrings(context);
    final current = _place;
    var entries = _allChapters;
    var query = '';
    final hidden = <ReaderChapter>{};
    final choice = await showModalBottomSheet<ReaderChapter>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheet) => StatefulBuilder(
        builder: (ctx, update) {
          final active = entries.where((e) => e.position <= current).lastOrNull;
          final rows = <(ReaderChapter, bool)>[];
          int? collapsed;
          for (final (i, c) in entries.indexed) {
            if (query.isNotEmpty) {
              if (foldReaderSearch(c.title).contains(query)) {
                rows.add((c, false));
              }
              continue;
            }
            if (collapsed != null && c.depth > collapsed) continue;
            collapsed = hidden.contains(c) ? c.depth : null;
            rows.add((
              c,
              (entries.elementAtOrNull(i + 1)?.depth ?? 0) > c.depth,
            ));
          }
          Future<void> edit([ReaderChapter? c]) async {
            if (await _editChapter(entries, current, c) && ctx.mounted) {
              update(() => entries = _allChapters);
            }
          }

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(ctx).bottom,
            ),
            child: FractionallySizedBox(
              heightFactor: .86,
              child: Column(
                children: [
                  ListTile(
                    title: Text(
                      s.readerContents,
                      style: Theme.of(ctx).textTheme.titleLarge,
                    ),
                    trailing: IconButton(
                      tooltip: s.readerAdd,
                      icon: const Icon(Icons.add),
                      onPressed: () => edit(),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search),
                        hintText: s.search,
                      ),
                      onChanged: (v) =>
                          update(() => query = foldReaderSearch(v.trim())),
                    ),
                  ),
                  if (rows.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(s.readerEmpty),
                    ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: rows.length,
                      itemBuilder: (_, i) {
                        final (c, expandable) = rows[i];
                        return ListTile(
                          contentPadding: EdgeInsets.only(
                            left: 16.0 + math.min(c.depth, 6) * 12,
                            right: 12,
                          ),
                          selected: c == active,
                          leading: expandable
                              ? IconButton(
                                  icon: Icon(
                                    hidden.contains(c)
                                        ? Icons.chevron_right
                                        : Icons.expand_more,
                                  ),
                                  onPressed: () => update(() {
                                    if (!hidden.remove(c)) hidden.add(c);
                                  }),
                                )
                              : null,
                          title: Text(c.title),
                          trailing: c.manual
                              ? IconButton(
                                  tooltip: s.readerChange,
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () => edit(c),
                                )
                              : _flowing
                              ? null
                              : Text((c.position + 1).toString()),
                          onTap: () => Navigator.pop(ctx, c),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (!mounted || choice == null) return;
    _setReaderState(() => _previousPlace = current);
    await _jumpChapter(choice.position, dest: choice.dest);
  }

  Future<void> _applyTrim(int page, {bool reset = false}) async {
    if (!mounted ||
        !pdfController.isReady ||
        _spread ||
        page < 1 ||
        page > pdfController.pageCount ||
        (_trim == 0 && !reset)) {
      return;
    }
    if (reset && _trim == 0) {
      await pdfController.goToPage(pageNumber: page, duration: Duration.zero);
      return;
    }
    final rect = pdfController.layout.pageLayouts[page - 1];
    final view = pdfController.viewSize;
    final zoom = (view.width / (rect.width * (1 - _trim / 50)))
        .clamp(pdfController.minScale, pdfController.maxScale)
        .toDouble();
    final center = rect.topCenter.translate(
      0,
      math.min(rect.height, view.height / zoom) / 2,
    );
    await pdfController.goTo(
      pdfController.calcMatrixFor(center, zoom: zoom),
      duration: Duration.zero,
    );
  }

  Future<void> _comfort() async {
    final s = _appStrings(context);
    var sides = _sides, trim = _trim, justify = _justify, hyphens = _hyphens;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(
          title: Text(s.readerComfort),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_flowing && _hasDrawing)
                  Text(s.fixedBookLayoutHint)
                else if (_flowing) ...[
                  Text('${s.readerSides} · ${sides.round()}'),
                  Slider(
                    value: sides,
                    max: 48,
                    divisions: 24,
                    onChanged: (v) => update(() => sides = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.readerJustified),
                    value: justify,
                    onChanged: (v) => update(() => justify = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.readerHyphens),
                    value: hyphens,
                    onChanged: (v) => update(() => hyphens = v),
                  ),
                ] else if (_spread)
                  Text(s.readerSpreadsHint)
                else ...[
                  Text('${s.readerTrim} · ${trim.round()}%'),
                  Slider(
                    value: trim,
                    max: 25,
                    divisions: 25,
                    onChanged: (v) => update(() => trim = v),
                  ),
                  Text(s.readerTrimHint),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(s.cancel),
            ),
            if (_flowing ? !_hasDrawing : !_spread)
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(s.saveButton),
              ),
          ],
        ),
      ),
    );
    if (!mounted || saved != true) return;
    final current = _place;
    final ok = await _saveOptions(
      _flowing
          ? {'margin': sides, 'justify': justify, 'hyphens': hyphens}
          : {'trim': trim},
    );
    if (!ok || !mounted) return;
    if (!_flowing) {
      await _applyTrim(current + 1, reset: true);
      return;
    }
    _setReaderState(() {
      widget.book.textOffset = current;
      _measuredPages.clear();
      _spanPages.clear();
      _clearTextSelection();
      _resetPageFlow();
    });
  }

  Future<void> _showReadingEstimate() async {
    await _outlineReady;
    if (!mounted) return;
    final s = _appStrings(context);
    final at = _place;
    final chapters = _allChapters;
    final section = chapters.where((e) => e.position <= at).lastOrNull;
    final end =
        chapters.where((e) => e.position > at).firstOrNull?.position ?? _length;
    String estimate(int until) => s.minutesValue(
      readerMinutes(
        until - at,
        flowing: _flowing,
        advanced: at - _paceStart,
        seconds: _readingClock.elapsed.inSeconds - _paceSeconds,
      ),
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.readerEta),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (section != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(section.title),
                  subtitle: Text('${s.readerSectionTime} · ${estimate(end)}'),
                ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.readerBookTime),
                subtitle: Text(estimate(_length)),
              ),
              Text(
                s.readerEstimateHint,
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.close)),
        ],
      ),
    );
  }

  void _stopScroll() {
    _autoTimer?.cancel();
    _autoTimer = null;
  }

  Future<void> _autoScroll() async {
    if (_autoTimer != null) {
      _stopScroll();
      return;
    }
    final s = _appStrings(context);
    var seconds = _number('seconds', 30, 5, 120);
    final start = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(
          title: Text(s.readerScroll),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${s.readerSpeed} · ${seconds.round()}'),
                Slider(
                  value: seconds,
                  min: 5,
                  max: 120,
                  divisions: 23,
                  onChanged: (v) => update(() => seconds = v),
                ),
                Text(s.readerScrollHint),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Icon(Icons.play_arrow),
            ),
          ],
        ),
      ),
    );
    if (!mounted ||
        start != true ||
        !await _saveOptions({'seconds': seconds}) ||
        !mounted) {
      return;
    }
    final continuous = _flowing && !_usesPaginatedText;
    final pdf =
        widget.book.ext == 'pdf' && _pageAxis == Axis.vertical && !_spread;
    final interval = continuous || pdf ? 32 : (seconds * 1000).round();
    _autoTimer = Timer.periodic(Duration(milliseconds: interval), (_) {
      if (!mounted ||
          !_readingClock.isRunning ||
          _touchLocked ||
          _readerMenuOpen ||
          _capturesMarkupPointers ||
          _showSelectionActions ||
          _choosingWord ||
          _PaneScope.maybeOf(context, listen: false)?.isActive() == false) {
        _stopScroll();
        return;
      }
      final step = interval / (seconds * 1000);
      if (continuous) {
        final position = _readerScrollPosition;
        if (position == null || position.extentAfter <= 0) return _stopScroll();
        position.jumpTo(
          math.min(
            position.maxScrollExtent,
            position.pixels + step * position.viewportDimension,
          ),
        );
      } else if (pdf) {
        if (!pdfController.isReady) return _stopScroll();
        final view = pdfController.visibleRect;
        if (view.bottom >= pdfController.documentSize.height - .1) {
          return _stopScroll();
        }
        pdfController.value = pdfController.calcMatrixFor(
          view.center.translate(0, step * view.height),
        );
      } else {
        final next = _firstPage(_readingPageIndex) + _stride;
        if (next >= _readingPageCount) return _stopScroll();
        unawaited(_navigateToPage(next));
      }
    });
  }
}

class ReaderHyphens {
  ReaderHyphens(String source) {
    final words = RegExp(r'[a-záàâãéêíóôõúüç]{6,}', caseSensitive: false);
    final breaks = RegExp(
      r'[aáàâãeéêiíoóôõuúü](?=(?:[bcdfgjlmnpstvxz]|[bcdfgptv][lr]|[cln]h|[qg]u)[aáàâãeéêiíoóôõuúü])',
    );
    for (final word in words.allMatches(source)) {
      final lower = word[0]!.toLowerCase();
      for (final part in breaks.allMatches(lower)) {
        if (part.end >= 2 &&
            part.end <= lower.length - 2 &&
            !lower.substring(0, part.end).endsWith('qu') &&
            !lower.substring(0, part.end).endsWith('gu')) {
          _points.add(word.start + part.end);
        }
      }
    }
  }

  final _points = <int>[];
  int _count(int original) {
    var low = 0, high = _points.length;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      if (_points[mid] <= original) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low;
  }

  int display(int original) => original + _count(original);

  int original(int shown) {
    var low = 0, high = _points.length;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      if (_points[mid] + mid < shown) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return shown - low;
  }

  String slice(String source, int start, int end) {
    final out = StringBuffer();
    for (var i = _count(start); i < _points.length && _points[i] <= end; i++) {
      out.write(source.substring(start, _points[i]));
      out.write('\u00ad');
      start = _points[i];
    }
    out.write(source.substring(start, end));
    return out.toString();
  }
}

List<String> portugueseDefinitions(String source) {
  final body = html.parseFragment(source);
  var inside = false;
  final results = <String>[];
  for (final element in body.querySelectorAll('h1,ol')) {
    if (element.localName == 'h1') {
      if (inside) break;
      inside = element.id == 'Português' || element.text.trim() == 'Português';
      continue;
    }
    if (!inside) continue;
    for (final li in element.children.where((e) => e.localName == 'li')) {
      for (final note in li.querySelectorAll('ul,dl,sup,style,table')) {
        note.remove();
      }
      final value = li.text.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (value.isNotEmpty && !results.contains(value)) results.add(value);
      if (results.length == 8) return results;
    }
  }
  return results;
}

extension _ReaderDictionary on _ReaderPageState {
  Future<void> _portugueseLookup(String query) async {
    final s = _appStrings(context);
    final uri = Uri.https('pt.wiktionary.org', '/w/api.php', {
      'action': 'parse',
      'format': 'json',
      'origin': '*',
      'page': query,
      'prop': 'text',
      'formatversion': '2',
      'redirects': '1',
    });
    final source = Uri.https('pt.wiktionary.org', '/wiki/$query');
    final result = http.get(uri).timeout(const Duration(seconds: 12)).then((
      response,
    ) {
      if (response.statusCode != 200) {
        throw FormatException(s.dictionaryResponseError(response.statusCode));
      }
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      return portugueseDefinitions(data['parse']?['text'] ?? '');
    });
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(query),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: FutureBuilder<List<String>>(
              future: result,
              builder: (_, snapshot) {
                if (snapshot.hasError) {
                  return Text(
                    s.dictionaryLookupError(errorText(snapshot.error!)),
                  );
                }
                if (!snapshot.hasData) return const LinearProgressIndicator();
                final lines = snapshot.data!;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SelectableText(
                      lines.isEmpty
                          ? s.dictionaryNoDefinitionForTerm
                          : lines.join('\n\n'),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      s.readerWikiSource,
                      style: Theme.of(ctx).textTheme.bodySmall,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => launchUrl(source),
            child: Text(s.readerWiki),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.close)),
        ],
      ),
    );
  }
}
