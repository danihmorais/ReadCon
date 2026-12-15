import 'dart:convert';

import 'package:flutter/services.dart';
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

  test('typed text and freehand writing survive book serialization', () {
    final book = Book(
      name: 'Anotações.pdf',
      ext: 'pdf',
      data: '',
      textAnnotations: [
        BookTextAnnotation(
          page: 2,
          pageWidth: 595,
          pageHeight: 842,
          x: 72,
          y: 120,
          width: 260,
          fontSize: 18,
          text: 'Texto digitado',
        ),
      ],
      inkStrokes: [
        InkStroke(
          page: 2,
          points: const [Offset(.1, .2), Offset(.3, .4)],
        ),
      ],
    );

    final encoded = jsonEncode(book.toJson());
    final restored = Book.fromJson(
      Map<String, dynamic>.from(jsonDecode(encoded) as Map),
    );

    expect(restored.textAnnotations, hasLength(1));
    expect(restored.textAnnotations.single.text, 'Texto digitado');
    expect(restored.textAnnotations.single.page, 2);
    expect(restored.textAnnotations.single.x, 72);
    expect(restored.inkStrokes, hasLength(1));
    expect(restored.inkStrokes.single.page, 2);
    expect(restored.inkStrokes.single.points, [const Offset(.1, .2), const Offset(.3, .4)]);
  });

  testWidgets('ReadCon opens the library', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ReadConApp());
    await tester.pumpAndSettle();

    expect(find.text('ReadCon'), findsOneWidget);
    expect(find.text('Minha biblioteca'), findsOneWidget);
    expect(find.byTooltip('Pesquisar todas as marcações e notas'), findsOneWidget);
  });

  testWidgets('ReadCon ignores corrupted stored book entries on startup', (tester) async {
    SharedPreferences.setMockInitialValues({
      'books': ['{not-valid-json'],
    });
    await tester.pumpWidget(const ReadConApp());
    await tester.pumpAndSettle();

    expect(find.text('Minha biblioteca'), findsOneWidget);
    expect(find.text('0 livros'), findsOneWidget);
  });

  test('ReadConTts forwards commands to the native TTS channel', () async {
    final calls = <MethodCall>[];
    const channel = MethodChannel('app.readcon.reader/tts');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return 1;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    final tts = ReadConTts();
    await tts.setSpeechRate(0.48);
    await tts.awaitSpeakCompletion(true);
    await tts.speak('Capítulo um');
    await tts.stop();

    expect(calls.map((c) => c.method), ['setSpeechRate', 'awaitSpeakCompletion', 'speak', 'stop']);
    expect(calls[0].arguments, 0.48);
    expect(calls[1].arguments, isTrue);
    expect(calls[2].arguments, 'Capítulo um');
  });
}
