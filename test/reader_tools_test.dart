import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart';

void main() {
  test('findTextOccurrences finds all case-insensitive occurrences', () {
    expect(findTextOccurrences('Casa, casa e CASAMENTO', 'casa'), [0, 6, 13]);
  });

  test('findTextOccurrences includes overlapping matches', () {
    expect(findTextOccurrences('banana banana', 'ana'), [1, 3, 8, 10]);
  });

  test('findTextOccurrences matches complete phrases case-insensitively', () {
    expect(
      findTextOccurrences(
        'Sincronize as preferências entre dispositivos',
        'PREFERÊNCIAS entre',
      ),
      [14],
    );
  });

  test('findTextOccurrences handles empty and missing queries', () {
    expect(findTextOccurrences('Texto para pesquisa', ''), isEmpty);
    expect(findTextOccurrences('Texto para pesquisa', 'ausente'), isEmpty);
  });
  test('compareSemanticVersions compares stable numeric components', () {
    expect(compareSemanticVersions('1.0.0', 'v1.0.1'), lessThan(0));
    expect(compareSemanticVersions('2.0.0', '1.99.99'), greaterThan(0));
    expect(compareSemanticVersions('1.2.3', 'v1.2.3'), 0);
    expect(compareSemanticVersions('1.2.3+4', '1.2.3+9'), 0);
  });

  test('compareSemanticVersions follows prerelease ordering', () {
    expect(compareSemanticVersions('1.0.0-alpha', '1.0.0-beta'), lessThan(0));
    expect(
      compareSemanticVersions('1.0.0-beta.2', '1.0.0-beta.10'),
      lessThan(0),
    );
    expect(compareSemanticVersions('1.0.0-rc.1', '1.0.0'), lessThan(0));
    expect(compareSemanticVersions('1.0.0', '1.0.0-rc.1'), greaterThan(0));
  });

  test(
    'compareSemanticVersions rejects tags outside semantic version format',
    () {
      expect(
        () => compareSemanticVersions('1.0', '1.0.1'),
        throwsFormatException,
      );
      expect(
        () => compareSemanticVersions('1.0.0', 'release-latest'),
        throwsFormatException,
      );
    },
  );
  test('every reader tool uses a distinct icon', () {
    final icons = ReaderTool.values.map((tool) => tool.icon).toList();
    expect(icons.toSet(), hasLength(icons.length));
  });

  test('Book persists its current reading page and accepts old data', () {
    final book = Book(
      name: 'sample.txt',
      ext: 'txt',
      data: 'c2FtcGxl',
      progress: .5,
      currentPage: 4,
    );
    expect(Book.fromJson(book.toJson()).currentPage, 4);
    final legacyJson = book.toJson()..remove('currentPage');
    expect(Book.fromJson(legacyJson).currentPage, isNull);
  });

  test('markup preferences migrate legacy eraser settings', () {
    const defaults = AppPreferences();
    expect(defaults.stylusButtonTool, 'eraserSelect');
    final restored = AppPreferences.fromJson(
      const AppPreferences(
        readerMarkupColor: 0xffc62828,
        readerMarkupWidth: 9,
        stylusButtonTool: 'highlighter',
      ).toJson(),
    );
    expect(restored.readerMarkupColor, 0xffc62828);
    expect(restored.readerMarkupWidth, 9);
    expect(restored.stylusButtonTool, 'highlighter');
    final migratedEraser = AppPreferences.fromJson({
      'stylusButtonTool': 'eraser',
      'favoriteReaderTools': ['eraser', 'highlighter'],
    });
    expect(migratedEraser.stylusButtonTool, 'eraserSelect');
    expect(migratedEraser.favoriteReaderTools, ['eraserSelect', 'highlighter']);
    final migratedFavorites = AppPreferences.fromJson({
      'favoriteReaderTools': ['text'],
    });
    expect(migratedFavorites.favoriteReaderTools, ['callout']);
  });

  test('readerToolFromName resolves tools and rejects unknown names', () {
    expect(readerToolFromName('eraser'), ReaderTool.eraserSelect);
    expect(readerToolFromName('highlighter'), ReaderTool.highlighter);
    expect(readerToolFromName('unknown'), isNull);
  });

  test('lasso and point selection tools preserve selected markups', () {
    expect(ReaderTool.lassoSelect.isMarkupSelection, isTrue);
    expect(ReaderTool.select.isMarkupSelection, isTrue);
    expect(ReaderTool.eraserSelect.isMarkupSelection, isFalse);
  });
}
