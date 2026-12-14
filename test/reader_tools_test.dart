import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart';

void main() {
  test('findTextOccurrences finds all case-insensitive occurrences', () {
    expect(
      findTextOccurrences('Casa, casa e CASAMENTO', 'casa'),
      [0, 6, 13],
    );
  });

  test('findTextOccurrences includes overlapping matches', () {
    expect(findTextOccurrences('banana banana', 'ana'), [1, 3, 8, 10]);
  });

  test('findTextOccurrences handles empty and missing queries', () {
    expect(findTextOccurrences('Texto para pesquisa', ''), isEmpty);
    expect(findTextOccurrences('Texto para pesquisa', 'ausente'), isEmpty);
  });
}
