import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:html/parser.dart' as html;
import 'package:html/dom.dart' as dom;
import 'package:xml/xml.dart' as xml;

import 'document_storage.dart';

int compareComicPaths(String a, String b) {
  final parts = RegExp(r'\d+|\D+');
  final left = parts.allMatches(a.toLowerCase()).iterator;
  final right = parts.allMatches(b.toLowerCase()).iterator;
  while (left.moveNext()) {
    if (!right.moveNext()) return 1;
    final x = left.current[0]!, y = right.current[0]!;
    final i = int.tryParse(x), j = int.tryParse(y);
    final order = i != null && j != null ? i.compareTo(j) : x.compareTo(y);
    if (order != 0) return order;
  }
  return right.moveNext() ? -1 : a.compareTo(b);
}

String readerHtmlText(String source) {
  final body = html.parse(source).body;
  if (body == null) return '';
  return _bodyText(body);
}

String _bodyText(dom.Element body, [void Function(dom.Element, int)? mark]) {
  for (final node in body.querySelectorAll('style,script')) {
    node.remove();
  }
  const blocks = {
    'p',
    'div',
    'li',
    'h1',
    'h2',
    'h3',
    'h4',
    'h5',
    'h6',
    'br',
    'tr',
  };
  final result = StringBuffer();
  var separator = '';
  final tokens = RegExp(r'\s+|\S+');
  void visit(dom.Node node) {
    if (node is dom.Text) {
      for (final m in tokens.allMatches(node.data)) {
        final value = m[0]!;
        if (value.trim().isEmpty) {
          if (separator.isEmpty) separator = ' ';
        } else {
          if (result.isNotEmpty) result.write(separator);
          separator = '';
          result.write(value);
        }
      }
    } else if (node is dom.Element) {
      mark?.call(node, result.length + (result.isEmpty ? 0 : separator.length));
      for (final child in node.nodes) {
        visit(child);
      }
      if (blocks.contains(node.localName)) separator = '\n';
    }
  }

  visit(body);
  return result.toString();
}

String epubReadingText(Archive archive) {
  String read(String path) {
    final file = archive.findFile(path);
    if (file == null) throw FormatException('EPUB: $path');
    return utf8.decode(file.content, allowMalformed: true);
  }

  return epubChapters(
    archive.files.where((f) => f.isFile).map((f) => f.name),
    read,
  ).map((p) => readerHtmlText(read(p))).join('\n');
}

List<String> epubChapters(
  Iterable<String> names,
  String Function(String) read,
) {
  Iterable<xml.XmlElement> elements(xml.XmlDocument doc, String name) => doc
      .descendants
      .whereType<xml.XmlElement>()
      .where((e) => e.name.local == name);
  final chapters = <String>[];
  if (names.contains('META-INF/container.xml')) {
    final container = xml.XmlDocument.parse(read('META-INF/container.xml'));
    final path = elements(
      container,
      'rootfile',
    ).first.getAttribute('full-path')!;
    final package = xml.XmlDocument.parse(read(path));
    final base = Uri(path: path);
    final items = {
      for (final e in elements(package, 'item')) e.getAttribute('id'): e,
    };
    for (final ref in elements(package, 'itemref')) {
      final item = items[ref.getAttribute('idref')];
      final href = item?.getAttribute('href');
      if (href == null) throw const FormatException('EPUB: spine');
      chapters.add(base.resolve(href).pathSegments.join('/'));
    }
  }
  if (chapters.isEmpty) {
    chapters.addAll(
      names.where(RegExp(r'\.x?html?$', caseSensitive: false).hasMatch),
    );
  }
  return chapters;
}

// The central directory is enough to list pages. Leave ZIP64, prefixed
// archives and non-standard trailers to the full compatibility decoder.
class ReaderArchive {
  ReaderArchive(this.id);
  final String id;
  final _headers = <String, ZipFileHeader>{};
  Archive? _full;
  late int _length;
  String? _revision;
  late int _directory;
  Iterable<String> get names =>
      _full?.files.where((f) => f.isFile).map((f) => f.name) ?? _headers.keys;

  Future<Uint8List> _range(
    int start,
    int size,
    Future<int> Function(Uint8List, int, int) read,
  ) async {
    if (start < 0 || size < 0 || start > _length - size) {
      throw const FormatException('ZIP: invalid range');
    }
    final bytes = Uint8List(size);
    if (await read(bytes, start, size) != size) {
      throw const FormatException('ZIP: incomplete');
    }
    return bytes;
  }

  Future<void> open() async {
    final range = await DocumentStorage.rangeReader(id);
    _length = range.length;
    _revision = range.revision;
    if (!await _index(range.read)) {
      _headers.clear();
      _full = ZipDecoder().decodeBytes(await DocumentStorage.readAll(id));
    }
  }

  Future<bool> _index(Future<int> Function(Uint8List, int, int) read) async {
    final start = math.max(0, _length - 65557);
    final tail = ByteData.sublistView(
      await _range(start, _length - start, read),
    );
    for (var i = tail.lengthInBytes - 22; i >= 0; i--) {
      if (tail.getUint32(i, Endian.little) != ZipDirectory.eocdSignature ||
          i + 22 + tail.getUint16(i + 20, Endian.little) !=
              tail.lengthInBytes) {
        continue;
      }
      final count = tail.getUint16(i + 10, Endian.little);
      final size = tail.getUint32(i + 12, Endian.little);
      _directory = tail.getUint32(i + 16, Endian.little);
      if (_directory + size != start + i || count == 65535) return false;
      final stream = InputMemoryStream(await _range(_directory, size, read));
      for (var n = 0; n < count; n++) {
        if (stream.length < 46 ||
            stream.readUint32() != ZipFileHeader.signature) {
          return false;
        }
        final header = ZipFileHeader()..read(stream);
        if (!header.filename.endsWith('/')) _headers[header.filename] = header;
      }
      return stream.isEOS;
    }
    return false;
  }

  Future<Uint8List> bytes(String name) async {
    if (_full != null) return _full!.findFile(name)!.content;
    final header = _headers[name];
    if (header == null) throw FormatException('ZIP: $name');
    final range = await DocumentStorage.rangeReader(id);
    if (range.length != _length || range.revision != _revision) {
      throw const FormatException('ZIP: incomplete');
    }
    final offset = header.localHeaderOffset;
    final local = ByteData.sublistView(await _range(offset, 30, range.read));
    final length =
        30 +
        local.getUint16(26, Endian.little) +
        local.getUint16(28, Endian.little) +
        header.compressedSize;
    if (offset + length > _directory) throw FormatException('ZIP: $name');
    final data = await _range(offset, length, range.read);
    final file = ZipFile(header)..read(InputMemoryStream(data), verify: true);
    return file.getStream().toUint8List();
  }

  List<String> comics() =>
      names
          .where(
            RegExp(r'\.(png|jpe?g|webp|gif)$', caseSensitive: false).hasMatch,
          )
          .toList()
        ..sort(compareComicPaths);

  Future<String> epub() async => (await epubBook()).text;

  Future<EpubBook> epubBook() async {
    Future<String> read(String path) async =>
        utf8.decode(await bytes(path), allowMalformed: true);
    const container = 'META-INF/container.xml';
    final metadata = <String, String>{};
    if (names.contains(container)) {
      final source = metadata[container] = await read(container);
      final path = xml.XmlDocument.parse(source).descendants
          .whereType<xml.XmlElement>()
          .firstWhere((e) => e.name.local == 'rootfile')
          .getAttribute('full-path')!;
      metadata[path] = await read(path);
    }
    final chapters = epubChapters(names, (path) => metadata[path]!);
    return readEpubBook(chapters, metadata, read);
  }
}

typedef EpubSection = ({String title, int offset, int depth});

class EpubBook {
  EpubBook(this.text, this.sections);
  final String text;
  final List<EpubSection> sections;

  String encode() => jsonEncode([
    text,
    for (final c in sections) [c.title, c.offset, c.depth],
  ]);

  factory EpubBook.decode(String source) {
    final rows = jsonDecode(source) as List;
    return EpubBook(rows.first, [
      for (final row in rows.skip(1))
        (title: row[0] as String, offset: row[1] as int, depth: row[2] as int),
    ]);
  }
}

typedef _Link = ({String title, String path, String fragment, int depth});

Future<List<_Link>> _epubLinks(
  Map<String, String> metadata,
  Future<String> Function(String) read,
) async {
  final links = <_Link>[];
  if (metadata.isEmpty) return links;
  final package = metadata.keys.last;
  final items = xml.XmlDocument.parse(metadata[package]!).descendants
      .whereType<xml.XmlElement>()
      .where((e) => e.name.local == 'item');
  final nav = items
      .where(
        (e) =>
            e
                .getAttribute('properties')
                ?.split(RegExp(r'\s+'))
                .contains('nav') ==
            true,
      )
      .firstOrNull;
  final ncx = items
      .where((e) => e.getAttribute('media-type') == 'application/x-dtbncx+xml')
      .firstOrNull;
  for (final item in [nav, ncx]) {
    if (item == null) continue;
    try {
      final base = Uri(path: package).resolve(item.getAttribute('href')!);
      final source = await read(base.pathSegments.join('/'));
      void add(String title, String? href, int depth) {
        if (href == null || title.trim().isEmpty) return;
        final uri = base.resolve(href);
        if (uri.hasScheme || uri.hasAuthority) return;
        links.add((
          title: title.trim(),
          path: uri.pathSegments.join('/'),
          fragment: Uri.decodeComponent(uri.fragment),
          depth: depth,
        ));
      }

      if (item == nav) {
        final menus = html.parse(source).querySelectorAll('nav');
        final toc =
            menus
                .where(
                  (e) =>
                      e.attributes['epub:type'] == 'toc' ||
                      e.attributes['role'] == 'doc-toc',
                )
                .firstOrNull ??
            menus.firstOrNull;
        if (toc == null) continue;
        for (final a in toc.querySelectorAll('a[href]')) {
          var depth = 0;
          for (var p = a.parent; p != null && p != toc; p = p.parent) {
            if (p.localName == 'li') depth++;
          }
          add(a.text, a.attributes['href'], math.max(0, depth - 1));
        }
      } else {
        for (final point
            in xml.XmlDocument.parse(source).descendants
                .whereType<xml.XmlElement>()
                .where((e) => e.name.local == 'navPoint')) {
          final label = point.childElements
              .where((e) => e.name.local == 'navLabel')
              .firstOrNull;
          final dest = point.childElements
              .where((e) => e.name.local == 'content')
              .firstOrNull;
          final depth = point.ancestors
              .whereType<xml.XmlElement>()
              .where((e) => e.name.local == 'navPoint')
              .length;
          add(label?.innerText ?? '', dest?.getAttribute('src'), depth);
        }
      }
      if (links.isNotEmpty) break;
    } catch (_) {
      continue;
    }
  }
  return links;
}

Future<EpubBook> readEpubBook(
  List<String> paths,
  Map<String, String> metadata,
  Future<String> Function(String) read,
) async {
  final links = await _epubLinks(metadata, read);
  final sections = <EpubSection>[];
  final result = StringBuffer();
  for (var i = 0; i < paths.length; i++) {
    final path = paths[i];
    final source = await read(path);
    if (i > 0) result.writeln();
    final start = result.length;
    final body = html.parse(source).body;
    if (body == null) continue;
    final offsets = <String, int>{};
    final headings = <EpubSection>[];
    final content = _bodyText(body, (node, offset) {
      if (node.id.isNotEmpty) offsets[node.id] = offset;
      final tag = node.localName ?? '';
      if (RegExp(r'^h[1-6]$').hasMatch(tag) && node.text.trim().isNotEmpty) {
        headings.add((
          title: node.text.trim(),
          offset: start + offset,
          depth: int.parse(tag[1]) - 1,
        ));
      }
    });
    result.write(content);
    if (content.isEmpty) continue;
    final entries = links.where(
      (link) =>
          link.path == path &&
          (link.fragment.isEmpty || offsets.containsKey(link.fragment)),
    );
    if (entries.isNotEmpty) {
      for (final link in entries) {
        sections.add((
          title: link.title,
          offset: start + (offsets[link.fragment] ?? 0),
          depth: link.depth,
        ));
      }
    } else if (headings.isNotEmpty) {
      sections.addAll(headings);
    } else if (links.isEmpty) {
      sections.add((title: path.split('/').last, offset: start, depth: 0));
    }
  }
  return EpubBook(result.toString(), sections);
}
