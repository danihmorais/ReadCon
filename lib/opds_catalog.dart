import 'dart:convert';

import 'package:xml/xml.dart';

import 'l10n/active_messages.dart';

class OpdsCatalogEntry {
  const OpdsCatalogEntry({
    required this.title,
    required this.uri,
    required this.type,
    required this.isCatalog,
    this.isExternal = false,
  });

  final String title;
  final Uri uri;
  final String type;
  final bool isCatalog;
  final bool isExternal;
}

class OpdsCatalogParser {
  static Uri catalogUri(String raw) {
    final address = raw.trim();
    final uri = Uri.tryParse(address);
    if (uri == null || !_webAddress(uri) || address.contains('\\')) {
      throw FormatException(appMessages.invalidArticleUrl);
    }
    return uri;
  }

  static bool _webAddress(Uri uri) {
    final host = uri.host;
    return (uri.scheme == 'http' || uri.scheme == 'https') &&
        host.isNotEmpty && !host.contains('%') && !host.startsWith('.') &&
        !host.contains('..') && uri.port > 0 && uri.port <= 65535;
  }

  static Stream<List<int>> bookStream(
    Stream<List<int>> stream, String extension, String contentType,
  ) async* {
    final type = _mimeType(contentType);
    if ((type == 'text/html' || type == 'application/xhtml+xml') &&
        extension != 'html' && extension != 'htm') {
      throw FormatException(appMessages.errorInvalidFile);
    }
    var received = false;
    await for (final chunk in stream.timeout(const Duration(seconds: 30))) {
      if (chunk.isEmpty) continue;
      received = true;
      yield chunk;
    }
    if (!received) throw FormatException(appMessages.emptyDocument);
  }

  static List<OpdsCatalogEntry> parse({
    required Uri baseUri,
    required List<int> bodyBytes,
    required String contentType,
    String? fallbackBookTitle,
    String? nextPageTitle,
  }) {
    fallbackBookTitle ??= appMessages.bookSingular;
    nextPageTitle ??= appMessages.nextPage;
    var document = utf8.decode(bodyBytes);
    if (document.startsWith('\uFEFF')) {
      document = document.substring(1);
    }

    final trimmed = document.trimLeft();
    final mimeType = _mimeType(contentType);
    final isJson = mimeType == 'application/json' ||
        mimeType.endsWith('+json') ||
        trimmed.startsWith('{');

    if (isJson) {
      final decoded = jsonDecode(document);
      if (decoded is! Map) {
        throw FormatException(appMessages.invalidJsonCatalog);
      }
      return _parseJson(
        baseUri,
        Map<String, dynamic>.from(decoded),
        fallbackBookTitle,
        nextPageTitle,
      );
    }

    return _parseXml(baseUri, XmlDocument.parse(document), fallbackBookTitle, nextPageTitle);
  }

  static List<OpdsCatalogEntry> _parseJson(
    Uri baseUri,
    Map<String, dynamic> feed,
    String fallbackBookTitle,
    String nextPageTitle,
  ) {
    const collectionNames = ['navigation', 'publications', 'groups', 'facets'];
    if (!collectionNames.any((name) => feed[name] is List)) {
      throw FormatException(appMessages.notOpds);
    }

    final entries = <OpdsCatalogEntry>[];

    void addNavigation(Object? value) {
      for (final link in _maps(value)) {
        if (link['templated'] == true) continue;
        final title = _string(link['title']);
        final uri = _resolve(baseUri, link['href']);
        if (title.isEmpty || uri == null) continue;

        final type = _string(link['type']);
        final relations = _relations(link['rel']);
        final isCatalog = _isCatalogType(type) ||
            relations.contains('subsection') ||
            _hasCatalogExtension(uri);
        entries.add(
          OpdsCatalogEntry(
            title: title,
            uri: uri,
            type: type,
            isCatalog: isCatalog,
            isExternal: !isCatalog,
          ),
        );
      }
    }

    void addPublications(Object? value) {
      for (final publication in _maps(value)) {
        final metadata = _asMap(publication['metadata']);
        final rawTitle = _string(metadata?['title']);
        final title = rawTitle.isEmpty ? fallbackBookTitle : rawTitle;
        final links = _maps(publication['links']);
        Map<String, dynamic>? selectedLink;

        for (final link in links) {
          if (_isAcquisitionLink(link) && _isDirectBookLink(baseUri, link)) {
            selectedLink = link;
            break;
          }
        }

        if (selectedLink == null) {
          for (final link in _maps(publication['readingOrder'])) {
            if (_isDirectBookLink(baseUri, link)) {
              selectedLink = link;
              break;
            }
          }
        }

        if (selectedLink == null) continue;
        final uri = _resolve(baseUri, selectedLink['href']);
        if (uri == null) continue;
        entries.add(
          OpdsCatalogEntry(
            title: title,
            uri: uri,
            type: _string(selectedLink['type']),
            isCatalog: false,
          ),
        );
      }
    }

    addNavigation(feed['navigation']);
    addPublications(feed['publications']);

    for (final group in _maps(feed['groups'])) {
      addNavigation(group['navigation']);
      addPublications(group['publications']);
      for (final facet in _maps(group['facets'])) {
        addNavigation(facet['links']);
      }
    }

    for (final facet in _maps(feed['facets'])) {
      addNavigation(facet['links']);
    }

    for (final link in _maps(feed['links'])) {
      if (link['templated'] == true || !_relations(link['rel']).contains('next')) continue;
      final uri = _resolve(baseUri, link['href']);
      if (uri == null) continue;
      final title = _string(link['title']);
      entries.add(
        OpdsCatalogEntry(
          title: title.isEmpty ? nextPageTitle : title,
          uri: uri,
          type: _string(link['type']),
          isCatalog: true,
        ),
      );
    }

    return entries;
  }

  static List<OpdsCatalogEntry> _parseXml(
    Uri baseUri,
    XmlDocument xml,
    String fallbackBookTitle,
    String nextPageTitle,
  ) {
    final root = xml.rootElement;
    final prefix = root.name.prefix;
    final namespace = root.getAttribute(prefix == null ? 'xmlns' : 'xmlns:$prefix');
    if (root.name.local != 'feed' ||
        (namespace != null && namespace.isNotEmpty &&
            namespace != 'http://www.w3.org/2005/Atom')) {
      throw FormatException(appMessages.errorInvalidFile);
    }
    Iterable<XmlElement> children(XmlElement parent, String name) =>
        parent.childElements.where((child) => child.name.local == name);
    final entries = <OpdsCatalogEntry>[];

    for (final entry in children(root, 'entry')) {
      final title = children(entry, 'title').firstOrNull?.innerText.trim() ?? '';
      final links = children(entry, 'link');
      XmlElement? acquisitionLink;
      XmlElement? catalogLink;

      for (final link in links) {
        final resolved = _resolve(baseUri, link.getAttribute('href'));
        if (resolved == null) continue;
        final type = _mimeType(link.getAttribute('type') ?? '');
        if (acquisitionLink == null &&
            type != 'text/html' && type != 'application/xhtml+xml' &&
            !link.childElements.any((e) => e.name.local == 'indirectAcquisition') &&
            bookExtension(resolved, type) != null &&
            (link.getAttribute('rel') ?? '').toLowerCase().contains('acquisition') &&
            !_isXmlCatalogLink(link)) {
          acquisitionLink = link;
        }
        if (catalogLink == null && _isXmlCatalogLink(link)) {
          catalogLink = link;
        }
      }

      final selectedLink = acquisitionLink ?? catalogLink;
      if (selectedLink == null) continue;
      final href = selectedLink.getAttribute('href');
      final uri = _resolve(baseUri, href);
      if (uri == null) continue;

      entries.add(
        OpdsCatalogEntry(
          title: title.isEmpty ? fallbackBookTitle : title,
          uri: uri,
          type: selectedLink.getAttribute('type') ?? '',
          isCatalog: acquisitionLink == null,
        ),
      );
    }

    for (final link in children(root, 'link')) {
      if (link.getAttribute('rel')?.toLowerCase() != 'next') continue;
      final uri = _resolve(baseUri, link.getAttribute('href'));
      if (uri == null) continue;
      entries.add(OpdsCatalogEntry(
        title: link.getAttribute('title') ?? nextPageTitle,
        uri: uri,
        type: link.getAttribute('type') ?? 'application/atom+xml',
        isCatalog: true,
      ));
    }
    return entries;
  }

  static bool _isXmlCatalogLink(XmlElement link) {
    final relation = (link.getAttribute('rel') ?? '').toLowerCase();
    final type = (link.getAttribute('type') ?? '').toLowerCase();
    return relation.contains('subsection') ||
        type.contains('application/atom+xml') ||
        type.contains('application/opds+json');
  }

  static bool _isAcquisitionLink(Map<String, dynamic> link) {
    return _relations(link['rel']).any((relation) {
      return relation == 'acquisition' ||
          relation == 'borrow' ||
          relation == 'buy' ||
          relation == 'download' ||
          relation == 'preview' ||
          relation == 'subscribe' ||
          relation == 'http://opds-spec.org/acquisition' ||
          relation.startsWith('http://opds-spec.org/acquisition/') ||
          relation == 'https://opds-spec.org/acquisition' ||
          relation.startsWith('https://opds-spec.org/acquisition/');
    });
  }

  static String? bookExtension(Uri uri, String mediaType) {
    final mimeType = mediaType.split(';').first.trim().toLowerCase();
    const mimeExtensions = {
      'application/epub+zip': 'epub',
      'application/pdf': 'pdf',
      'application/x-mobipocket-ebook': 'mobi',
      'application/vnd.amazon.ebook': 'azw',
      'text/plain': 'txt',
      'text/markdown': 'md',
      'text/html': 'html',
      'application/xhtml+xml': 'html',
      'application/rtf': 'rtf',
      'text/rtf': 'rtf',
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document':
          'docx',
      'application/vnd.comicbook+zip': 'cbz',
    };
    final fromType = mimeExtensions[mimeType];
    if (fromType != null) return fromType;
    final pathExtension = uri.pathSegments.isEmpty
        ? ''
        : uri.pathSegments.last.split('.').last.toLowerCase();
    const supportedExtensions = {
      'epub',
      'pdf',
      'txt',
      'md',
      'html',
      'htm',
      'mobi',
      'azw',
      'azw3',
      'fb2',
      'docx',
      'odt',
      'rtf',
      'cbz',
    };
    if (supportedExtensions.contains(pathExtension)) return pathExtension;
    return null;
  }

  static bool _isDirectBookLink(Uri base, Map<String, dynamic> link) {
    final uri = _resolve(base, link['href']);
    if (uri == null || link['templated'] == true || bookExtension(uri, _string(link['type'])) == null) return false;
    final properties = _asMap(link['properties']);
    final indirect = properties?['indirectAcquisition'];
    if (indirect is List && indirect.isNotEmpty) return false;

    final type = _mimeType(_string(link['type']));
    return type != 'text/html' &&
        type != 'application/xhtml+xml' &&
        type != 'application/opds+json' &&
        type != 'application/opds-publication+json' &&
        type != 'application/atom+xml';
  }

  static bool _isCatalogType(String type) {
    final mime = _mimeType(type);
    return mime == 'application/opds+json' ||
        mime == 'application/atom+xml' ||
        mime == 'application/atom+xml;profile=opds-catalog';
  }

  static bool _hasCatalogExtension(Uri uri) {
    final path = uri.path.toLowerCase();
    return path.endsWith('.atom') || path.endsWith('.opds.json');
  }

  static Uri? _resolve(Uri baseUri, Object? hrefValue) {
    final href = _string(hrefValue);
    if (href.isEmpty) return null;
    try {
      final resolved = baseUri.resolve(href);
      if (!_webAddress(resolved)) {
        return null;
      }
      return resolved;
    } on FormatException {
      return null;
    }
  }

  static Map<String, dynamic>? _asMap(Object? value) {
    if (value is! Map) return null;
    return Map<String, dynamic>.from(value);
  }

  static List<Map<String, dynamic>> _maps(Object? value) {
    if (value is! List) return const [];
    return value.whereType<Map>().map(Map<String, dynamic>.from).toList();
  }

  static Set<String> _relations(Object? value) {
    if (value is String) return {value.toLowerCase()};
    if (value is List) {
      return value.whereType<String>().map((rel) => rel.toLowerCase()).toSet();
    }
    return const {};
  }

  static String _mimeType(String value) {
    return value.split(';').first.trim().toLowerCase();
  }

  static String _string(Object? value) {
    return value is String ? value.trim() : '';
  }
}
