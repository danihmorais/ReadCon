import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readcon/main.dart';

void main() {
  test('rotated annotations respond to the actual outline and crossing gestures', () {
    const box = Rect.fromLTWH(0, 40, 100, 20);
    const angle = math.pi / 4;
    expect(readerBoxHit(box, angle, [const Offset(15, 85)], 4), isFalse);
    expect(readerBoxHit(box, angle, [const Offset(20, 20)], 4), isTrue);
    expect(readerBoxHit(box, angle, [const Offset(0, 90), const Offset(100, 10)], 1), isTrue);
    const region = Rect.fromLTWH(0, 0, 100, 100);
    expect(readerBoxHit(box, angle, [region.topLeft, region.topRight,
        region.bottomRight, region.bottomLeft, region.topLeft], 1, selection: region), isTrue);
  });

  test('duplicating multiline markup keeps lines together on their page', () {
    BookMarkup line(double y, int page) => BookMarkup(
      page: page, selectionId: 'source', kind: 'textUnderline',
      points: [Offset(.2, y), Offset(.99, y + .02)],
    );
    final marks = [line(.3, 1), line(.4, 1), line(.1, 2)];
    final copies = PdfMarkupOperations(marks).duplicateSelection(marks[1]);
    expect(marks, hasLength(3));
    expect(copies, hasLength(2));
    expect(copies.first.sharesSelectionWith(copies.last), isTrue);
    expect(copies.first.sharesSelectionWith(marks.first), isFalse);
    expect(copies.first.points.last.dx, lessThan(1));
    expect(copies.last.points.first.dy - copies.first.points.first.dy, closeTo(.1, .0001));
  });

  testWidgets('card CSS preserves alpha, RGB and simultaneous decorations', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: CardContent(
      '<span style="color:#ff000080;background-color:rgb(10,20,30);text-decoration:underline line-through">Study</span>'
      '<img src="missing.png" alt="Diagram">', [],
    ))));
    final rich = tester.widgetList<RichText>(find.byType(RichText))
        .firstWhere((r) => r.text.toPlainText() == 'Study');
    final style = (rich.text as TextSpan).children!.single.style!;
    expect(style.color, const Color(0x80ff0000));
    expect(style.backgroundColor, const Color(0xff0a141e));
    expect(style.decoration!.contains(TextDecoration.lineThrough), isTrue);
    expect(style.decoration!.contains(TextDecoration.underline), isTrue);
    expect(find.text('Diagram'), findsOneWidget);
  });
}
