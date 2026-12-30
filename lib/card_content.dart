part of 'main.dart';

// Media and archive entries have immutable content. Keep only the most
// recent byte buffers, so paging through a large archive cannot pin it all.
final _imageBuffers = <Object, Uint8List>{};
Uint8List _imageBytes(Object owner, Uint8List Function() decode) {
  final bytes = _imageBuffers.remove(owner) ?? decode();
  _imageBuffers[owner] = bytes;
  while (_imageBuffers.length > 1 &&
      (_imageBuffers.length > 32 ||
       _imageBuffers.values.fold<int>(0, (n, b) => n + b.length) > 24 * 1024 * 1024)) {
    _imageBuffers.remove(_imageBuffers.keys.first);
  }
  return bytes;
}

Widget _cardImage(FlashcardMedia item, {double? width, double? height}) {
  Widget broken() => SizedBox(
    width: width,
    height: height,
    child: const Icon(Icons.broken_image),
  );
  try {
    final bytes = _imageBytes(item, () => base64Decode(item.data));
    if (bytes.isEmpty) return broken();
    return Image.memory(
      bytes,
      width: width,
      height: height,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => broken(),
    );
  } on FormatException {
    return broken();
  }
}

void insertMarkup(
  TextEditingController c,
  String open,
  String close, {
  String? placeholder,
}) {
  final range = c.selection;
  final text = c.text;
  final start = range.isValid ? range.start : text.length;
  final end = range.isValid ? range.end : start;
  final raw = start == end ? (placeholder ?? appMessages.cardPlaceholder) : text.substring(start, end);
  final selected = open == '<pre><code>' || open == '<code>'
      ? const HtmlEscape(HtmlEscapeMode.element).convert(raw)
      : raw;
  c.value = TextEditingValue(
    text: text.replaceRange(start, end, '$open$selected$close'),
    selection: TextSelection(
      baseOffset: start + open.length,
      extentOffset: start + open.length + selected.length,
    ),
  );
}

void clearCardColors(TextEditingController controller) {
  final text = controller.text;
  final selection = controller.selection;
  final start = selection.isValid && !selection.isCollapsed
      ? selection.start
      : 0;
  final end = selection.isValid && !selection.isCollapsed
      ? selection.end
      : text.length;
  final color = RegExp(
    r'<font color="#[a-f0-9]{6}">((?:(?!<font\b).)*?)</font>',
    caseSensitive: false,
    dotAll: true,
  );
  final changed = text.replaceAllMapped(
    color,
    (m) => m.start < end && m.end > start ? m[1]! : m[0]!,
  );
  if (text != changed) {
    controller.value = TextEditingValue(
      text: changed,
      selection: TextSelection.collapsed(
        offset: math.min(start, changed.length),
      ),
    );
  }
}

String _editorLabel(AppLocalizations s, String key) => switch (key) {
  'code' => s.editorCode,
  'bold' => s.editorBold,
  'italic' => s.editorItalic,
  'underline' => s.toolUnderlineText,
  'strike' => s.toolStrikethroughText,
  'highlight' => s.highlighterNoteKind,
  'inlineCode' => s.editorInlineCode,
  'list' => s.editorList,
  'ordered' => s.editorNumbered,
  'camera' => s.editorCamera,
  'mic' => s.editorMic,
  _ => 'TeX',
};

class _CardEditor extends StatefulWidget {
  const _CardEditor(
    this.controller,
    this.label,
    this.media,
    this.side,
    this.refresh, {
    this.helper,
  });
  final TextEditingController controller;
  final String label, side;
  final String? helper;
  final List<FlashcardMedia> media;
  final VoidCallback refresh;

  @override
  State<_CardEditor> createState() => _CardEditorState();
}

class _CardEditorState extends State<_CardEditor> {
  TextEditingController get controller => widget.controller;
  String get label => widget.label;
  String get side => widget.side;
  String? get helper => widget.helper;
  List<FlashcardMedia> get media => widget.media;
  VoidCallback get refresh => widget.refresh;
  Object? host;
  bool receiving = false;

  void sync() {
    if (!receiving && host != null) {
      card_editor.updateCardEditor(host!, controller.text);
    }
  }

  @override
  void initState() {
    super.initState();
    controller.addListener(sync);
  }

  @override
  void didUpdateWidget(_CardEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (controller != oldWidget.controller) {
      oldWidget.controller.removeListener(sync);
      controller.addListener(sync);
      sync();
    }
  }

  @override
  void dispose() {
    controller.removeListener(sync);
    super.dispose();
  }

  late ColorScheme _scheme;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scheme = Theme.of(context).colorScheme;
    _applyColors();
  }

  void _applyColors() {
    if (host == null) return;
    String css(Color color) => '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
    card_editor.themeCardEditor(host!, css(_scheme.onSurface), css(_scheme.surface));
  }

  void attach(Object element) {
    host = element;
    card_editor.renderCardEditor(element, controller.text, (value) {
      if (!mounted || host != element || controller.text == value) return;
      receiving = true;
      try {
        controller.text = value;
      } finally {
        receiving = false;
      }
      refresh();
    });
    _applyColors();
  }

  void insert(String open, String close, {String? placeholder}) {
    if (host != null) {
      card_editor.command(host!, open, close);
    } else {
      insertMarkup(controller, open, close, placeholder: placeholder ?? _appStrings(context).cardPlaceholder);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 12),
      Text(label, style: Theme.of(context).textTheme.titleSmall),
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: Text(_appStrings(context).advancedTemplateEditor),
        children: [
          Wrap(
            children: [
              for (final (id, icon, open, close) in [
                ('tex', Icons.functions, r'\(', r'\)'),
                ('code', Icons.code, '<pre><code>', '</code></pre>'),
                ('bold', Icons.format_bold, '<b>', '</b>'),
                ('italic', Icons.format_italic, '<i>', '</i>'),
                ('underline', Icons.format_underlined, '<u>', '</u>'),
                ('strike', Icons.format_strikethrough, '<s>', '</s>'),
                (
                  'highlight',
                  Icons.highlight,
                  '<span style="background-color:#fde68a;color:#202124">',
                  '</span>',
                ),
                ('inlineCode', Icons.data_object, '<code>', '</code>'),
                ('list', Icons.format_list_bulleted, '<ul><li>', '</li></ul>'),
                (
                  'ordered',
                  Icons.format_list_numbered,
                  '<ol><li>',
                  '</li></ol>',
                ),
              ])
                if (barVisible(context, id))
                  IconButton(
                    tooltip: _editorLabel(_appStrings(context), id),
                    icon: Icon(icon),
                    onPressed: () => insert(open, close),
                  ),
              for (final photo in [
                true,
                false,
              ].where((p) => barVisible(context, p ? 'camera' : 'mic')))
                IconButton(
                  tooltip: _editorLabel(
                    _appStrings(context),
                    photo ? 'camera' : 'mic',
                  ),
                  icon: Icon(photo ? Icons.photo_camera : Icons.mic),
                  onPressed: () async {
                    try {
                      final FlashcardMedia? item;
                      if (photo) {
                        final bytes = await takeCardPhoto();
                        if (bytes.isEmpty) return;
                        item = FlashcardMedia(
                          name: '${_newFlashcardId()}.jpg',
                          data: bytes,
                          mimeType: 'image/jpeg',
                          side: side,
                        );
                      } else {
                        item = await recordCardAudio(context, side);
                      }
                      if (!context.mounted || item == null) return;
                      media.add(item);
                      insert(
                        photo
                            ? '<img src="${item.name}">'
                            : '[sound:${item.name}]',
                        '',
                        placeholder: '',
                      );
                      refresh();
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showTimedNotice(
                          SnackBar(
                            content: Text(_appStrings(context).captureFailed),
                          ),
                        );
                      }
                    }
                  },
                ),
              PopupMenuButton<String>(
                tooltip: _appStrings(context).colorLabel,
                icon: const Icon(Icons.format_color_text),
                onSelected: (color) {
                  if (color.isEmpty) {
                    if (host != null) {
                      card_editor.command(host!, 'clearColor', '');
                    } else {
                      clearCardColors(controller);
                    }
                  } else {
                    insert('<font color="$color">', '</font>');
                  }
                },
                itemBuilder: (_) => [
                  for (final (c, label) in [
                    ('#dc2626', _appStrings(context).swatchRed),
                    ('#2563eb', _appStrings(context).swatchBlue),
                    ('#059669', _appStrings(context).swatchGreen),
                    ('#9333ea', _appStrings(context).swatchPurple),
                  ])
                    _action(
                      c,
                      Icons.circle,
                      label,
                      Color(int.parse(c.substring(1), radix: 16) | 0xff000000),
                    ),
                  _action(
                    '',
                    Icons.format_color_reset,
                    _appStrings(context).clearColor,
                  ),
                ],
              ),
              IconButton(
                tooltip: _appStrings(context).inlineImage,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                onPressed: () async {
                  final files = await FilePicker.pickFiles(
                    type: FileType.image,
                  );
                  if (files.isEmpty) return;
                  final file = files.first;
                  final data = await file.readAsBytes();
                  if (!context.mounted) return;
                  final ext = file.extension?.toLowerCase() ?? 'jpg';
                  final name = '${_newFlashcardId()}.$ext';
                  media.add(
                    FlashcardMedia(
                      name: name,
                      data: base64Encode(data),
                      mimeType: ext == 'jpg' ? 'image/jpeg' : 'image/$ext',
                      side: side,
                    ),
                  );
                  insert('<img src="$name">', '', placeholder: '');
                  refresh();
                },
              ),
            ],
          ),
        ],
      ),
      Container(
        decoration: BoxDecoration(
          color: _scheme.surface,
          border: Border.all(color: Theme.of(context).colorScheme.outline),
          borderRadius: BorderRadius.circular(4),
        ),
        height: kIsWeb ? 148 : null,
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 112),

        child: kIsWeb
            ? HtmlElementView.fromTagName(
                key: const ValueKey('readcon-card-rich-editor'),
                tagName: 'div',
                onElementCreated: attach,
              )
            : TextField(
                controller: controller,
                minLines: 2,
                maxLines: 6,
                decoration: const InputDecoration(border: InputBorder.none),
              ),
      ),
      if (helper != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(helper!, style: Theme.of(context).textTheme.bodySmall),
        ),
      ValueListenableBuilder(
        valueListenable: controller,
        builder: (context, value, _) => value.text.isEmpty
            ? const SizedBox.shrink()
            : Card(
                color: Theme.of(context).colorScheme.surfaceContainerHigh,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _appStrings(context).previewLabel,
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      CardContent(value.text, media),
                    ],
                  ),
                ),
              ),
      ),
    ],
  );
}
class CardContent extends StatelessWidget {
  const CardContent(
    this.source,
    this.media, {
    super.key,
    this.style,
    this.align = TextAlign.start,
    this.onHtmlSelection,
  });

  final ValueChanged<String>? onHtmlSelection;

  final String source;
  final List<FlashcardMedia> media;
  final TextStyle? style;
  final TextAlign align;

  static const _inlineTags = {
    'a', 'b', 'code', 'del', 'em', 'font', 'i', 'kbd', 'mark', 's', 'span',
    'strike', 'strong', 'sub', 'sup', 'u',
  };

  @override
  Widget build(BuildContext context) {
    final sourceHtml = _ankiFieldHtml(source).replaceAllMapped(
      RegExp(r'<pre>(.*?)</pre>', dotAll: true),
      (match) => match[0]!.replaceAll('<br>', '\n'),
    );
    final nodes = html.parseFragment(sourceHtml).nodes;
    final baseStyle = style ?? DefaultTextStyle.of(context).style;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: _renderNodes(context, nodes, baseStyle, align),
    );
  }

  List<Widget> _renderNodes(
    BuildContext context,
    List<dom.Node> nodes,
    TextStyle inherited,
    TextAlign textAlign,
  ) {
    final widgets = <Widget>[];
    final spans = <InlineSpan>[];

    void flush() {
      if (spans.isEmpty) return;
      widgets.add(
        RichText(
          selectionRegistrar: SelectionContainer.maybeOf(context),
          selectionColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
          text: TextSpan(style: inherited, children: List.of(spans)),
          textAlign: textAlign,
        ),
      );
      spans.clear();
    }

    for (final node in nodes) {
      if (node is dom.Text) {
        _appendText(context, node.data, inherited, spans);
        continue;
      }
      if (node is! dom.Element) continue;
      final tag = node.localName ?? '';
      if (const {'script', 'style', 'iframe', 'object', 'embed'}.contains(tag)) {
        continue;
      }
      if (tag == 'br') {
        spans.add(const TextSpan(text: '\n'));
        continue;
      }
      if (tag == 'hr') {
        flush();
        widgets.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Divider(color: Theme.of(context).colorScheme.outlineVariant),
          ),
        );
        continue;
      }
      if (tag == 'img') {
        flush();
        final image = _imageFor(node);
        if (image != null) {
          widgets.add(
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Align(alignment: Alignment.center, child: image),
            ),
          );
        }
        continue;
      }
      if (tag == 'pre') {
        flush();
        widgets.add(_codeBlock(context, node.text, inherited));
        continue;
      }
      if (!_inlineTags.contains(tag)) {
        flush();
        final nextStyle = _styleFor(context, node, inherited);
        final nextAlign = _textAlignment(node) ?? textAlign;
        final children = _renderNodes(
          context,
          node.nodes,
          nextStyle,
          nextAlign,
        );
        widgets.add(_block(context, node, children, nextStyle));
        continue;
      }
      final nextStyle = _styleFor(context, node, inherited);
      final nextAlign = _textAlignment(node) ?? textAlign;
      if (_hasBlockDescendant(node)) {
        flush();
        final children = _renderNodes(
          context,
          node.nodes,
          nextStyle,
          nextAlign,
        );
        if (children.isNotEmpty) {
          widgets.add(
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          );
        }
      } else {
        _appendInline(context, node, inherited, spans);
      }
    }

    flush();
    return widgets;
  }

  bool _hasBlockDescendant(dom.Element node) {
    for (final child in node.children) {
      final tag = child.localName ?? '';
      if (tag == 'pre' ||
          tag == 'hr' ||
          (!_inlineTags.contains(tag) &&
              !const {
                'br',
                'img',
                'script',
                'style',
                'iframe',
                'object',
                'embed',
              }.contains(tag)) ||
          _hasBlockDescendant(child)) {
        return true;
      }
    }
    return false;
  }

  void _appendText(
    BuildContext context,
    String source,
    TextStyle current,
    List<InlineSpan> spans,
  ) {
    final value = source.replaceAll(RegExp(r'\[sound:[^\]]+\]'), '');
    var start = 0;
    for (final match in texPattern.allMatches(value)) {
      if (match.start > start) {
        spans.add(TextSpan(text: value.substring(start, match.start), style: current));
      }
      final expression = match.group(1) ?? match.group(2) ?? match.group(3)!;
      spans.add(_mathSpan(expression, current, inline: match.group(1) != null));
      start = match.end;
    }
    if (start < value.length) {
      spans.add(TextSpan(text: value.substring(start), style: current));
    }
  }

  void _appendInline(
    BuildContext context,
    dom.Element node,
    TextStyle inherited,
    List<InlineSpan> spans,
  ) {
    final tag = node.localName ?? '';
    if (tag == 'br') {
      spans.add(const TextSpan(text: '\n'));
      return;
    }
    if (tag == 'img') {
      final image = _imageFor(node);
      if (image != null) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
              child: image,
            ),
          ),
        );
      }
      return;
    }
    if (tag == 'hr') {
      spans.add(const TextSpan(text: '\n────────────────\n'));
      return;
    }
    if (const {'script', 'style', 'iframe', 'object', 'embed'}.contains(tag)) {
      return;
    }
    final next = _styleFor(context, node, inherited);
    for (final child in node.nodes) {
      if (child is dom.Text) {
        _appendText(context, child.data, next, spans);
      } else if (child is dom.Element) {
        _appendInline(context, child, next, spans);
      }
    }
  }

  InlineSpan _mathSpan(String expression, TextStyle current, {required bool inline}) {
    if (!kIsWeb) {
      return TextSpan(
        text: expression,
        style: current.copyWith(fontFamily: 'monospace'),
      );
    }
    final size = current.fontSize ?? 18;
    if (inline) {
      return WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: _InlineFormula(expression, size, current.color, onHtmlSelection),
      );
    }
    return WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: SizedBox(
        width: double.infinity,
        height: 110,
        child: HtmlElementView.fromTagName(
          key: ValueKey((expression, true, size)),
          tagName: 'div',
          onElementCreated: (element) {
            watchCardSelection(element, onHtmlSelection);
            renderBlock(element, expression, true, size);
          },
        ),
      ),
    );
  }

  Widget _codeBlock(BuildContext context, String text, TextStyle current) {
    if (kIsWeb) {
      final size = current.fontSize ?? 18;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: SizedBox(
          width: double.infinity,
          height: (text.split('\n').length * size * 1.6 + 28)
              .clamp(72, 320)
              .toDouble(),
          child: HtmlElementView.fromTagName(
            key: ValueKey((text, false, size)),
            tagName: 'div',
            onElementCreated: (element) {
              watchCardSelection(element, onHtmlSelection);
              renderBlock(element, text, false, size);
            },
          ),
        ),
      );
    }
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(8),
      ),
      child: SelectableText(
        text,
        style: current.copyWith(fontFamily: 'monospace'),
      ),
    );
  }

  Widget? _imageFor(dom.Element node) {
    final source = node.attributes['src'];
    String? decoded;
    if (source != null && source.contains('%')) {
      try {
        decoded = Uri.decodeComponent(source);
      } on FormatException {
        // A literal percent sign is valid in a media name.
      } on ArgumentError {
        // A truncated percent escape is also a possible file name.
      }
    }
    final item = media
        .where(
          (entry) =>
              entry.name == source && entry.mimeType.startsWith('image/'),
        )
        .firstOrNull;
    final resolved = item ?? (decoded == null ? null : media.where((entry) =>
        entry.name == decoded && entry.mimeType.startsWith('image/')).firstOrNull);
    if (resolved == null) {
      final alt = node.attributes['alt']?.trim();
      return alt == null || alt.isEmpty ? null : Text(alt);
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320, maxHeight: 220),
      child: _cardImage(resolved),
    );
  }

  TextStyle _styleFor(
    BuildContext context,
    dom.Element node,
    TextStyle parent,
  ) {
    final tag = node.localName ?? '';
    final css = <String, String>{};
    for (final declaration in (node.attributes['style'] ?? '').split(';')) {
      final colon = declaration.indexOf(':');
      if (colon < 0) continue;
      css[declaration.substring(0, colon).trim().toLowerCase()] =
          declaration.substring(colon + 1).trim();
    }
    final rawColor = css['color'] ?? node.attributes['color'];
    final color = _cssColor(rawColor);
    final background = _cssColor(css['background-color']);
    final headingScale = switch (tag) {
      'h1' => 1.8,
      'h2' => 1.55,
      'h3' => 1.3,
      'h4' => 1.15,
      _ => null,
    };
    final size = _cssFontSize(css['font-size'], parent.fontSize) ??
        (tag == 'small'
            ? (parent.fontSize ?? 14) * .82
            : tag == 'big'
            ? (parent.fontSize ?? 14) * 1.2
            : headingScale == null
            ? null
            : (parent.fontSize ?? 14) * headingScale);
    final fontWeight = ['b', 'strong'].contains(tag) ||
            (css['font-weight']?.toLowerCase() == 'bold') ||
            (int.tryParse(css['font-weight'] ?? '') ?? 0) >= 600
        ? FontWeight.bold
        : null;
    final fontStyle = ['i', 'em'].contains(tag) ||
            css['font-style']?.toLowerCase() == 'italic'
        ? FontStyle.italic
        : null;
    final lines = (css['text-decoration-line'] ?? css['text-decoration'] ?? '').toLowerCase();
    final decorations = [
      if (tag == 'u' || lines.contains('underline')) TextDecoration.underline,
      if (['s', 'strike', 'del'].contains(tag) || lines.contains('line-through'))
        TextDecoration.lineThrough,
    ];
    final decoration = decorations.isEmpty ? null : TextDecoration.combine(decorations);
    final fontFamily = tag == 'code' || tag == 'kbd'
        ? 'monospace'
        : css['font-family']?.replaceAll('"', '').replaceAll("'", '').split(',').first.trim();
    final existingDecoration = parent.decoration;
    final combinedDecoration = decoration == null
        ? existingDecoration
        : existingDecoration == null
        ? decoration
        : TextDecoration.combine([existingDecoration, decoration]);
    return parent.copyWith(
      fontSize: size,
      fontWeight: fontWeight,
      fontStyle: fontStyle,
      fontFamily: fontFamily?.isEmpty == true ? null : fontFamily,
      color: color,
      backgroundColor: background,
      decoration: combinedDecoration,
    );
  }

  double? _cssFontSize(String? raw, double? inherited) {
    if (raw == null || raw.isEmpty) return null;
    final value = raw.trim().toLowerCase();
    final parent = inherited ?? 14;
    if (value == 'small' || value == 'x-small') return parent * .82;
    if (value == 'large') return parent * 1.2;
    if (value == 'x-large') return parent * 1.4;
    if (value.endsWith('%')) {
      return double.tryParse(value.substring(0, value.length - 1)) == null
          ? null
          : parent * double.parse(value.substring(0, value.length - 1)) / 100;
    }
    if (value.endsWith('em')) {
      final amount = double.tryParse(value.substring(0, value.length - 2));
      return amount == null ? null : parent * amount;
    }
    return double.tryParse(value.replaceAll('px', '').replaceAll('pt', ''));
  }

  Color? _cssColor(String? raw) {
    if (raw == null) return null;
    final value = raw.trim().toLowerCase();
    const named = {
      'black': Colors.black,
      'white': Colors.white,
      'red': Colors.red,
      'blue': Colors.blue,
      'green': Colors.green,
      'yellow': Colors.yellow,
      'gray': Colors.grey,
      'grey': Colors.grey,
      'transparent': Colors.transparent,
    };
    if (named.containsKey(value)) return named[value];
    final rgb = RegExp(r'^rgba?\(([^)]+)\)$').firstMatch(value);
    if (rgb != null) {
      final parts = rgb[1]!.split(',').map((v) => v.trim()).toList();
      if (parts.length != 3 && parts.length != 4) return null;
      final channels = <int>[];
      for (final part in parts) {
        final percent = part.endsWith('%');
        final n = double.tryParse(percent ? part.substring(0, part.length - 1) : part);
        if (n == null || !n.isFinite) return null;
        final max = percent ? 100.0 : channels.length == 3 ? 1.0 : 255.0;
        channels.add((n.clamp(0.0, max) / max * 255).round());
      }
      return Color.fromARGB(channels.length == 4 ? channels.last : 255,
          channels[0], channels[1], channels[2]);
    }
    if (!RegExp(r'^#(?:[0-9a-f]{3,4}|[0-9a-f]{6}|[0-9a-f]{8})$').hasMatch(value)) {
      return null;
    }
    var hex = value.substring(1);
    if (hex.length <= 4) hex = hex.split('').map((part) => '$part$part').join();
    // CSS stores alpha last, Flutter stores it first.
    hex = hex.length == 6 ? 'ff$hex' : hex.substring(6) + hex.substring(0, 6);
    return Color(int.parse(hex, radix: 16));
  }

  TextAlign? _textAlignment(dom.Element node) {
    final value = RegExp(
      r'text-align\s*:\s*(left|right|center|justify)',
      caseSensitive: false,
    ).firstMatch(node.attributes['style'] ?? '')?.group(1)?.toLowerCase();
    return switch (value) {
      'left' => TextAlign.left,
      'right' => TextAlign.right,
      'center' => TextAlign.center,
      'justify' => TextAlign.justify,
      _ => null,
    };
  }

  Widget _block(
    BuildContext context,
    dom.Element node,
    List<Widget> children,
    TextStyle current,
  ) {
    final tag = node.localName ?? '';
    final classes = (node.attributes['class'] ?? '').toLowerCase().split(RegExp(r'\s+'));
    final isAffirmation = classes.contains('affirm');
    final css = node.attributes['style'] ?? '';
    final background = _cssColor(
      RegExp(r'background-color\s*:\s*([^;]+)', caseSensitive: false)
          .firstMatch(css)
          ?.group(1),
    );
    final padding = RegExp(r'padding\s*:\s*([\d.]+)px', caseSensitive: false)
        .firstMatch(css)
        ?.group(1);
    final paddingValue = double.tryParse(padding ?? '') ?? 10.0;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );

    if (tag == 'li') {
      final parent = node.parent;
      final ordered = parent is dom.Element && parent.localName == 'ol';
      final index = parent is dom.Element
          ? parent.children.indexOf(node) + 1
          : 1;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            child: Text(ordered ? '$index.' : '•', style: current),
          ),
          Expanded(child: content),
        ],
      );
    }

    if (tag == 'tr') {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [for (final child in children) Expanded(child: child)],
      );
    }

    if (tag == 'td' || tag == 'th') {
      return Padding(
        padding: const EdgeInsets.all(5),
        child: DefaultTextStyle.merge(
          style: tag == 'th' ? const TextStyle(fontWeight: FontWeight.bold) : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      );
    }

    if (tag == 'blockquote') {
      return Container(
        padding: const EdgeInsetsDirectional.only(start: 12),
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(
              color: Theme.of(context).colorScheme.outline,
              width: 3,
            ),
          ),
        ),
        child: content,
      );
    }

    if (isAffirmation || background != null) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: EdgeInsets.all(isAffirmation ? 12 : paddingValue),
        decoration: BoxDecoration(
          color: background ?? Theme.of(context).colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        child: content,
      );
    }

    if (tag.startsWith('h') && tag.length == 2) {
      return DefaultTextStyle.merge(
        style: current.copyWith(fontWeight: FontWeight.bold),
        child: content,
      );
    }

    return content;
  }
}

final texPattern = RegExp(
  r'\\\((.*?)\\\)|\\\[(.*?)\\\]|\$\$(.*?)\$\$',
  dotAll: true,
);

class _InlineFormula extends StatefulWidget {
  const _InlineFormula(this.expression, this.size, this.color, this.onSelection);
  final ValueChanged<String>? onSelection;
  final String expression;
  final double size;
  final Color? color;

  @override
  State<_InlineFormula> createState() => _InlineFormulaState();
}

class _InlineFormulaState extends State<_InlineFormula> {
  Size? measured;

  @override
  void didUpdateWidget(_InlineFormula oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.expression != oldWidget.expression || widget.size != oldWidget.size) {
      measured = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final expression = widget.expression;
    final size = widget.size;
    final color = widget.color ?? DefaultTextStyle.of(context).style.color ?? Colors.black;
    return SizedBox(
      width: measured?.width ?? size,
      height: measured?.height ?? size * 1.3,
      child: HtmlElementView.fromTagName(
        key: ValueKey((expression, size, color)),
        tagName: 'span',
        onElementCreated: (element) {
          watchCardSelection(element, widget.onSelection);
          renderInlineFormula(element, expression, size, color.toARGB32(), (w, h) {
            if (!mounted || widget.expression != expression || widget.size != size) return;
            final next = Size(w, h);
            if (next != measured) setState(() => measured = next);
          });
        },
      ),
    );
  }
}
