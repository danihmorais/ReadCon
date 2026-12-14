import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:readcon/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('PDF highlight geometry survives serialization', () {
    final highlight = BookHighlight(
      start: 0,
      end: 5,
      quote: 'Texto',
      color: 0xffffeb3b,
      note: 'Revisar',
      pdfBoxes: [
        PdfHighlightBox(
          page: 2,
          pageWidth: 595,
          pageHeight: 842,
          left: 72,
          bottom: 700,
          right: 180,
          top: 716,
        ),
      ],
    );
    final restored = BookHighlight.fromJson(highlight.toJson());

    expect(restored.quote, 'Texto');
    expect(restored.note, 'Revisar');
    expect(restored.pdfBoxes, hasLength(1));
    expect(restored.pdfBoxes.single.page, 2);
    expect(restored.pdfBoxes.single.left, 72);
    expect(restored.pdfBoxes.single.top, 716);
  });

  testWidgets('ReadCon opens the library', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ReadConApp());
    await tester.pumpAndSettle();

    expect(find.text('ReadCon'), findsOneWidget);
    expect(find.text('Minha biblioteca'), findsOneWidget);
    expect(find.byTooltip('Pesquisar todas as marcações e notas'), findsOneWidget);
  });
}
