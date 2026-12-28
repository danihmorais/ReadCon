import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/opds_catalog.dart';

List<int> _bytes(String value) => utf8.encode(value);

void main() {
  test('parses OPDS 2.0 navigation, publications and grouped collections', () {
    final feed = {
      'metadata': {'title': 'Example Catalog'},
      'links': [
        {
          'rel': 'self',
          'href': 'https://example.org/catalog.json',
          'type': 'application/opds+json',
        },
      ],
      'navigation': [
        {
          'title': 'Browse new books',
          'href': '/new.json',
          'type': 'application/opds+json',
        },
      ],
      'publications': [
        {
          'metadata': {'title': 'A PDF Book'},
          'links': [
            {
              'rel': 'self',
              'href': '/publication/1.json',
              'type': 'application/opds-publication+json',
            },
            {
              'rel': 'download',
              'href': '/books/book.pdf',
              'type': 'application/pdf',
            },
          ],
        },
      ],
      'groups': [
        {
          'metadata': {'title': 'More'},
          'navigation': [
            {
              'title': 'Popular books',
              'href': '/popular',
              'type': 'application/opds+json',
            },
          ],
        },
        {
          'metadata': {'title': 'Featured'},
          'publications': [
            {
              'metadata': {'title': 'An EPUB Book'},
              'links': [
                {
                  'rel': ['self'],
                  'href': '/publication/2.json',
                  'type': 'application/opds-publication+json',
                },
                {
                  'rel': ['http://opds-spec.org/acquisition/open-access'],
                  'href': '/books/book.epub',
                  'type': 'application/epub+zip',
                },
              ],
            },
          ],
        },
      ],
    };

    final entries = OpdsCatalogParser.parse(
      baseUri: Uri.parse('https://example.org/opds/root.json'),
      bodyBytes: _bytes(jsonEncode(feed)),
      contentType: 'application/opds+json; charset=utf-8',
    );

    expect(entries, hasLength(4));
    expect(entries[0].title, 'Browse new books');
    expect(entries[0].uri, Uri.parse('https://example.org/new.json'));
    expect(entries[0].isCatalog, isTrue);
    expect(entries[1].title, 'A PDF Book');
    expect(entries[1].uri, Uri.parse('https://example.org/books/book.pdf'));
    expect(entries[1].type, 'application/pdf');
    expect(entries[1].isCatalog, isFalse);
    expect(entries[2].title, 'Popular books');
    expect(entries[2].isCatalog, isTrue);
    expect(entries[3].title, 'An EPUB Book');
    expect(entries[3].uri, Uri.parse('https://example.org/books/book.epub'));
    expect(entries[3].type, 'application/epub+zip');
  });

  test('detects JSON feeds even when the server sends a generic content type', () {
    final entries = OpdsCatalogParser.parse(
      baseUri: Uri.parse('https://example.org/catalog'),
      bodyBytes: _bytes(
        jsonEncode({
          'metadata': {'title': 'Catalog'},
          'navigation': [
            {
              'title': 'Next',
              'href': 'next.json',
              'type': 'application/opds+json',
            },
          ],
        }),
      ),
      contentType: 'text/plain; charset=utf-8',
    );

    expect(entries, hasLength(1));
    expect(entries.single.uri, Uri.parse('https://example.org/next.json'));
    expect(entries.single.isCatalog, isTrue);
  });

  test('opens HTML navigation externally and supports publication readingOrder', () {
    final entries = OpdsCatalogParser.parse(
      baseUri: Uri.parse('https://example.org/catalog.json'),
      bodyBytes: _bytes(
        jsonEncode({
          'metadata': {'title': 'Catalog'},
          'navigation': [
            {
              'title': 'Publisher website',
              'href': '/about',
              'type': 'text/html',
            },
          ],
          'publications': [
            {
              'metadata': {'title': 'Web Publication'},
              'readingOrder': [
                {
                  'href': '/books/manifest.epub',
                  'type': 'application/epub+zip',
                },
              ],
            },
          ],
        }),
      ),
      contentType: 'application/opds+json',
    );

    expect(entries, hasLength(2));
    expect(entries.first.isExternal, isTrue);
    expect(entries.first.isCatalog, isFalse);
    expect(entries.last.uri, Uri.parse('https://example.org/books/manifest.epub'));
    expect(entries.last.isCatalog, isFalse);
  });

  test('does not treat indirect HTML acquisition pages as downloadable books', () {
    final entries = OpdsCatalogParser.parse(
      baseUri: Uri.parse('https://example.org/catalog.json'),
      bodyBytes: _bytes(
        jsonEncode({
          'metadata': {'title': 'Catalog'},
          'publications': [
            {
              'metadata': {'title': 'Book'},
              'links': [
                {
                  'rel': 'buy',
                  'href': '/checkout',
                  'type': 'text/html',
                  'properties': {
                    'indirectAcquisition': [
                      {'type': 'application/epub+zip'},
                    ],
                  },
                },
                {
                  'rel': 'download',
                  'href': '/book.epub',
                  'type': 'application/epub+zip',
                },
              ],
            },
          ],
        }),
      ),
      contentType: 'application/opds+json',
    );

    expect(entries, hasLength(1));
    expect(entries.single.uri, Uri.parse('https://example.org/book.epub'));
  });

  test('keeps OPDS 1.x Atom catalog parsing working', () {
    const atom = '''
      <?xml version="1.0" encoding="utf-8"?>
      <feed xmlns="http://www.w3.org/2005/Atom">
        <entry>
          <title>Legacy Book</title>
          <link rel="http://opds-spec.org/acquisition"
                href="books/legacy.epub" type="application/epub+zip"/>
        </entry>
        <entry>
          <title>Subcatalog</title>
          <link rel="subsection" href="subcatalog.atom"
                type="application/atom+xml;profile=opds-catalog"/>
        </entry>
      </feed>
    ''';

    final entries = OpdsCatalogParser.parse(
      baseUri: Uri.parse('https://example.org/catalog/root.atom'),
      bodyBytes: _bytes(atom),
      contentType: 'application/atom+xml; profile=opds-catalog',
    );

    expect(entries, hasLength(2));
    expect(entries[0].title, 'Legacy Book');
    expect(entries[0].uri, Uri.parse('https://example.org/catalog/books/legacy.epub'));
    expect(entries[0].isCatalog, isFalse);
    expect(entries[1].title, 'Subcatalog');
    expect(entries[1].uri, Uri.parse('https://example.org/catalog/subcatalog.atom'));
    expect(entries[1].isCatalog, isTrue);
  });

  test('rejects JSON documents that are not OPDS catalog feeds', () {
    expect(
      () => OpdsCatalogParser.parse(
        baseUri: Uri.parse('https://example.org/catalog.json'),
        bodyBytes: _bytes('{"title":"not an OPDS feed"}'),
        contentType: 'application/opds+json',
      ),
      throwsFormatException,
    );
  });

  test('catalog addresses require a web scheme and a usable host', () {
    for (final value in ['file:///feed', 'http://', 'https:///feed', 'feed.json',
        'https://bad host/feed', 'https://bad..host/feed', 'https://example.org:70000']) {
      expect(() => OpdsCatalogParser.catalogUri(value), throwsFormatException, reason: value);
    }
    expect(OpdsCatalogParser.catalogUri(' https://example.org/feed ').host, 'example.org');
    expect(OpdsCatalogParser.catalogUri('http://localhost:8080/feed').port, 8080);
  });

  test('rejects an HTML page or unrelated XML while allowing an empty Atom feed', () {
    List<OpdsCatalogEntry> parse(String xml) => OpdsCatalogParser.parse(
      baseUri: Uri.parse('https://example.org/'), bodyBytes: _bytes(xml),
      contentType: 'application/xml',
    );
    expect(() => parse('<html><body>Login</body></html>'), throwsFormatException);
    expect(() => parse('<rss/>'), throwsFormatException);
    expect(parse('<feed xmlns="http://www.w3.org/2005/Atom"/>'), isEmpty);
  });

  test('prefixed Atom selects a direct download over the checkout link', () {
    final entries = OpdsCatalogParser.parse(
      baseUri: Uri.parse('https://example.org/books/'), contentType: 'application/atom+xml',
      bodyBytes: _bytes('''
        <a:feed xmlns:a="http://www.w3.org/2005/Atom">
          <a:entry><a:title> A </a:title>
            <a:link rel="acquisition" type="text/html" href="checkout"/>
            <a:link rel="acquisition" type="application/pdf" href="book.pdf"/>
          </a:entry>
          <a:link rel="next" href="page2"/>
        </a:feed>'''),
    );
    expect(entries.first.uri.path, '/books/book.pdf');
    expect(entries.first.title, 'A');
    expect(entries.last.isCatalog, isTrue);
  });

  test('ignores templated pagination and accepts HTTPS acquisition relations', () {
    final entries = OpdsCatalogParser.parse(
      baseUri: Uri.parse('https://example.org/'), contentType: 'application/opds+json',
      bodyBytes: _bytes('''{"publications":[{"links":[
        {"rel":"https://opds-spec.org/acquisition/open-access","href":"book.epub"}
      ]}],"links":[{"rel":"next","href":"{page}","templated":true}]}'''),
    );
    expect(entries.single.uri.path, '/book.epub');
  });

  test('empty downloads and HTML login pages cannot become PDF files', () async {
    Future<List<int>> read(List<int> bytes, String mime) => OpdsCatalogParser.bookStream(
      Stream<List<int>>.fromIterable([[], bytes]), 'pdf', mime,
    ).expand((chunk) => chunk).toList();
    await expectLater(read([], 'application/pdf'), throwsFormatException);
    await expectLater(read([1], 'text/html; charset=utf-8'), throwsFormatException);
    expect(await read([1, 2], 'application/octet-stream'), [1, 2]);
  });
}
