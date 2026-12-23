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

void insertMarkup(
  TextEditingController c,
  String open,
  String close, {
  String placeholder = 'texto',
}) {
  final range = c.selection;
  final text = c.text;
  final start = range.isValid ? range.start : text.length;
  final end = range.isValid ? range.end : start;
  final raw = start == end ? placeholder : text.substring(start, end);
  final selected = open == '<pre><code>'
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
  'list' => s.editorList,
  'ordered' => s.editorNumbered,
  'camera' => s.editorCamera,
  'mic' => s.editorMic,
  _ => 'TeX',
};

class _CardEditor extends StatelessWidget {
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
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 12),
      Text(label, style: Theme.of(context).textTheme.titleSmall),
      Wrap(
        children: [
          for (final (id, icon, open, close) in [
            ('tex', Icons.functions, r'\(', r'\)'),
            ('code', Icons.code, '<pre><code>', '</code></pre>'),
            ('bold', Icons.format_bold, '<b>', '</b>'),
            ('italic', Icons.format_italic, '<i>', '</i>'),
            ('list', Icons.format_list_bulleted, '<ul><li>', '</li></ul>'),
            ('ordered', Icons.format_list_numbered, '<ol><li>', '</li></ol>'),
          ])
            if (barVisible(context, id))
              IconButton(
                tooltip: _editorLabel(_appStrings(context), id),
                icon: Icon(icon),
                onPressed: () => insertMarkup(controller, open, close),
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
                  insertMarkup(
                    controller,
                    photo ? '<img src="${item.name}">' : '[sound:${item.name}]',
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
                clearCardColors(controller);
              } else {
                insertMarkup(controller, '<font color="$color">', '</font>');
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
              final files = await FilePicker.pickFiles(type: FileType.image);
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
              insertMarkup(
                controller,
                '<img src="$name">',
                '',
                placeholder: '',
              );
              refresh();
            },
          ),
        ],
      ),
      TextField(
        controller: controller,
        minLines: 2,
        maxLines: 6,
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          helperText: helper,
        ),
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
  });
  final String source;
  final List<FlashcardMedia> media;
  final TextStyle? style;
  final TextAlign align;
  @override
  Widget build(BuildContext context) {
    final spans = <InlineSpan>[];
    InlineSpan block(String text, bool mathMode, TextStyle current) {
      if (!kIsWeb) {
        return TextSpan(
          text: text,
          style: current.copyWith(fontFamily: 'monospace'),
        );
      }
      final size = current.fontSize ?? 18;
      return WidgetSpan(
        child: SizedBox(
          width: double.infinity,
          height: mathMode
              ? 110
              : (text.split('\n').length * size * 1.6 + 40)
                    .clamp(85, 320)
                    .toDouble(),
          child: HtmlElementView.fromTagName(
            key: ValueKey((text, mathMode, size)),
            tagName: 'div',
            onElementCreated: (element) =>
                renderBlock(element, text, mathMode, size),
          ),
        ),
      );
    }

    // Um bloco começa em linha própria mesmo quando vem depois de texto solto.
    void breakLine() {
      final last = spans.lastOrNull;
      if (last == null) return;
      if (last is TextSpan && (last.text?.endsWith('\n') ?? false)) return;
      spans.add(const TextSpan(text: '\n'));
    }

    void render(dom.Node node, TextStyle current) {
      if (node is dom.Text) {
        final value = node.data.replaceAll(RegExp(r'\[sound:[^\]]+\]'), '');
        var start = 0;
        for (final m in texPattern.allMatches(value)) {
          spans.add(
            TextSpan(text: value.substring(start, m.start), style: current),
          );
          spans.add(
            block(m.group(1) ?? m.group(2) ?? m.group(3)!, true, current),
          );
          start = m.end;
        }
        spans.add(TextSpan(text: value.substring(start), style: current));
        return;
      }
      if (node is! dom.Element) return;
      final tag = node.localName;
      if (tag == 'pre' || tag == 'code') {
        spans.add(block(node.text, false, current));
        return;
      }
      if (['script', 'style', 'iframe', 'object'].contains(tag)) return;
      if (tag == 'img') {
        final item = media
            .where(
              (m) =>
                  m.name == node.attributes['src'] &&
                  m.mimeType.startsWith('image/'),
            )
            .firstOrNull;
        if (item != null) {
          spans.add(
            WidgetSpan(
              child: Image.memory(
                _imageBytes(item, () => base64Decode(item.data)),
                gaplessPlayback: true,
                height: 150,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
              ),
            ),
          );
        }
        return;
      }
      if (const [
        'div', 'p', 'ul', 'ol', 'li', 'table', 'tr', 'blockquote',
        'h1', 'h2', 'h3', 'h4', 'h5', 'h6',
      ].contains(tag)) {
        breakLine();
      }
      if (tag == 'br' || tag == 'hr') spans.add(const TextSpan(text: '\n'));
      if (tag == 'li') {
        final parent = node.parent;
        final marker = parent?.localName == 'ol'
            ? '${parent!.children.indexOf(node) + 1}. '
            : '• ';
        spans.add(TextSpan(text: marker));
      }
      final color = RegExp(r'#[a-fA-F0-9]{6}')
          .firstMatch(
            node.attributes['color'] ?? node.attributes['style'] ?? '',
          )
          ?.group(0);
      final next = current.copyWith(
        fontWeight: ['strong', 'b'].contains(tag) ? FontWeight.bold : null,
        fontStyle: ['i', 'em'].contains(tag) ? FontStyle.italic : null,
        color: color == null
            ? null
            : Color(0xff000000 | int.parse(color.substring(1), radix: 16)),
        fontFamily: tag == 'code' ? 'monospace' : null,
      );
      for (final child in node.nodes) {
        render(child, next);
      }
      if (const [
        'li', 'p', 'div', 'pre', 'tr',
        'h1', 'h2', 'h3', 'h4', 'h5', 'h6',
      ].contains(tag)) {
        spans.add(const TextSpan(text: '\n'));
      }
    }

    for (final node
        in html
            .parseFragment(
              _ankiFieldHtml(source).replaceAllMapped(
                RegExp(r'<pre>(.*?)</pre>', dotAll: true),
                (m) => m[0]!.replaceAll('<br>', '\n'),
              ),
            )
            .nodes) {
      render(node, style ?? DefaultTextStyle.of(context).style);
    }
    return Text.rich(TextSpan(children: spans), textAlign: align);
  }
}

final texPattern = RegExp(
  r'\\\((.*?)\\\)|\\\[(.*?)\\\]|\$\$(.*?)\$\$',
  dotAll: true,
);
