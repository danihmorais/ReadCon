part of 'main.dart';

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
            (
              'ordered',
              Icons.format_list_numbered,
              '<ol><li>',
              '</li></ol>',
            ),
          ])
            if (barVisible(context, id))
              IconButton(
                tooltip: editorLabels[id],
                icon: Icon(icon),
                onPressed: () => insertMarkup(controller, open, close),
              ),
          for (final photo in [true, false].where(
            (p) => barVisible(context, p ? 'camera' : 'mic'),
          ))
            IconButton(
              tooltip: editorLabels[photo ? 'camera' : 'mic'],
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
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Captura indisponível: $e')),
                    );
                  }
                }
              },
            ),
          PopupMenuButton<String>(
            tooltip: 'Cor',
            icon: const Icon(Icons.format_color_text),
            onSelected: (color) =>
                insertMarkup(controller, '<font color="$color">', '</font>'),
            itemBuilder: (_) => [
              for (final c in ['#dc2626', '#2563eb', '#059669', '#9333ea'])
                PopupMenuItem(
                  value: c,
                  child: Icon(
                    Icons.circle,
                    color: Color(
                      int.parse(c.substring(1), radix: 16) | 0xff000000,
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            tooltip: 'Imagem no texto',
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
            : Padding(
                padding: const EdgeInsets.all(10),
                child: CardContent(value.text, media),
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
                base64Decode(item.data),
                height: 150,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
              ),
            ),
          );
        }
        return;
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
      if (['li', 'p', 'div', 'pre'].contains(tag)) {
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
