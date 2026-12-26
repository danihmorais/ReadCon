import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart';

void main() {
  test('reflow uses the saved text anchor before page or progress', () {
    const ranges = [TextRange(start: 0, end: 50), TextRange(start: 50, end: 100)];
    expect(restoredTextPage(ranges, 50, .2, 1), 1);
    expect(restoredTextPage(ranges, 49, 1, 2), 0);
    expect(restoredTextPage(ranges, null, .9, 1), 1);
    final book = Book.fromJson({'name':'A', 'ext':'html', 'storageId':'a',
      'textOffset':55, 'bookmarkOffsets':{'4':55}});
    final copy = Book.fromJson(book.toJson());
    expect(copy.textOffset, 55);
    expect(restoredTextPage(ranges, copy.bookmarkOffsets[4], 0, 1), 1);
  });

  test('article charset honors HTTP and meta declarations', () {
    expect(decodeArticle([0x93, 0xe7, 0x94], 'text/html; charset=windows-1252'), '“ç”');
    expect(decodeArticle([...'<meta charset="iso-8859-1">'.codeUnits, 0xe3], null), endsWith('ã'));
    expect(decodeArticle([0xc3, 0xa3], null), 'ã');
  });
  test('the exact occurrence is kept, including accents and hyphens', () {
    const text = 'ação, ação guarda-chuva';
    expect(speechWordStart(text, 8), 6);
    expect(speechWordStart(text, 20), 11);
    expect(speechWordStart(text, 5), isNull);
    expect(speechWordStart(text, text.length), isNull);
    expect(ReaderTool.values.map((t) => t.name), isNot(contains('textCleaner')));
  });

  testWidgets('hit test on the last letter starts at the second occurrence', (tester) async {
    const text = 'teste teste fim';
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Center(child: SelectableText(text))),
    ));
    final editable = tester.state<EditableTextState>(find.byType(EditableText)).renderEditable;
    final box = editable.getBoxesForSelection(
      const TextSelection(baseOffset: 10, extentOffset: 11),
    ).single.toRect();
    final hit = editable.localToGlobal(Offset(box.right - 0.2, box.center.dy));
    expect(speechTapOffset(editable, text, hit), 6);
    expect(speechTapOffset(editable, text, hit + const Offset(0, 100)), isNull);
  });
}
