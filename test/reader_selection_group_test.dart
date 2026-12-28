import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/pdf_markup_operations.dart';

void main() {
  BookMarkup line({String? selection = 'a', int page = 1, int flags = 0}) =>
      BookMarkup(
        page: page,
        kind: 'underline',
        points: const [],
        selectionId: selection,
        flags: flags,
      );

  test('a middle line targets only its visible editable page group', () {
    final group = [line(), line(), line()];
    final all = [
      ...group,
      line(selection: 'b'),
      line(page: 2),
      line(flags: PdfMarkupOperations.flagHidden),
      line(flags: PdfMarkupOperations.flagLocked),
      line(flags: PdfMarkupOperations.flagReadOnly),
    ];
    expect(all.where(group[1].sharesSelectionWith), group);
    for (final flag in [
      PdfMarkupOperations.flagHidden,
      PdfMarkupOperations.flagLocked,
    ]) {
      final changed = group.map((m) => m.copyWith(flags: flag)).toList();
      expect(changed.where(changed.last.sharesSelectionWith), changed);
    }
  });

  test('ungrouped marks stay independent', () {
    for (final id in <String?>[null, '']) {
      final first = line(selection: id);
      expect(first.sharesSelectionWith(first), isTrue);
      expect(first.sharesSelectionWith(line(selection: id)), isFalse);
    }
  });
}
