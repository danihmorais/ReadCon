import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/main.dart';

void main() {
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
