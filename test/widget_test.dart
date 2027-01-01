import 'dart:convert';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/gestures.dart'
    show kPrimaryButton, kSecondaryStylusButton;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idb_shim/idb_shim.dart';
import 'package:pdf_manipulator/pdf_manipulator.dart' as pdfm;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:readcon/main.dart';
import 'package:readcon/document_storage.dart';
import 'package:readcon/document_backup.dart' show portableBytes;

Future<String> storeTestDocument(WidgetTester tester, List<int> bytes) async {
  final id = DocumentStorage.createId();
  await tester.runAsync(
    () => DocumentStorage.writeBytes(id, Uint8List.fromList(bytes)),
  );
  return id;
}

Future<void> waitForReaderDocument(WidgetTester tester, Book book) async {
  final readerText = find.byType(SelectableText);
  for (var attempt = 0; attempt < 50; attempt++) {
    if (readerText.evaluate().isNotEmpty) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 20));
  }
  expect(
    readerText,
    findsWidgets,
    reason: 'O leitor não terminou de carregar ${book.name} do armazenamento.',
  );
}

Future<void> chooseEraser(WidgetTester tester, AppLocalizations strings) async {
  final eraser = find.text(strings.toolEraser);
  await tester.scrollUntilVisible(
    eraser, 160, scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
  await tester.ensureVisible(eraser);
  await tester.pumpAndSettle();
  await tester.tap(eraser);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  DocumentStorage.useFactoryForTesting(newIdbFactoryMemory());

  testWidgets('reader adds a chapter and applies per-book text preferences', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final s = lookupAppLocalizations(const Locale('pt'));
    final book = Book(name: 'Texto', ext: 'txt',
      storageId: await storeTestDocument(tester, utf8.encode('Administração pública.')));
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('pt'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ReaderPage(book: book, onSave: () async {}, onMinute: () {}),
    ));
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();
    Future<void> tap(Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }
    await tap(find.byType(PopupMenuButton<String>));
    await tap(find.text(s.readerContents));
    await tap(find.byTooltip(s.readerAdd));
    await tester.enterText(find.byType(TextFormField), 'Introdução');
    await tester.pumpAndSettle();
    await tap(find.text(s.saveButton));
    expect(find.text('Introdução'), findsOneWidget);
    await tap(find.text('Introdução'));
    await tap(find.byType(PopupMenuButton<String>));
    expect(find.text(s.readerReturn), findsOneWidget);
    await tap(find.text(s.readerComfort));
    await tap(find.text(s.readerJustified));
    await tap(find.text(s.readerHyphens));
    await tap(find.text(s.saveButton));
    expect(book.readingOptions['justify'], isTrue);
    expect(book.readingOptions['hyphens'], isTrue);
    expect(tester.widget<SelectableText>(find.byType(SelectableText).first).textAlign,
        TextAlign.justify);
  });

  test('Audio numbers ignore gaps, custom names and language changes', () {
    expect(
      nextAudioNumber([
        for (final name in ['Audio note 1', 'Nota de áudio 3', 'Chapter 10'])
          BookAudioNote(
            id: name,
            page: 0,
            data: '',
            durationMs: 100,
            name: name,
          ),
      ]),
      4,
    );
    expect(foldReaderSearch('Reunião ÇÁFÉ'), 'reuniao cafe');
  });
  for (final hasRanges in [false, true]) {
    testWidgets(
      'Eraser protects locks and restores multi-page notes (range text: $hasRanges)',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final strings = lookupAppLocalizations(const Locale('pt'));
        PdfHighlightBox box(int page) => PdfHighlightBox(
          page: page,
          rangeText: hasRanges ? (page == 0 ? 'Te' : 'xto') : null,
          pageWidth: 200,
          pageHeight: 500,
          left: 90,
          bottom: 230,
          right: 110,
          top: 270,
        );
        final shared = BookHighlight(
          start: 0,
          end: 5,
          quote: 'Texto',
          note: 'Nota',
          pdfBoxes: [box(0), box(1)],
        );
        final other = BookHighlight(
          start: 0,
          end: 5,
          quote: 'Texto',
          pdfBoxes: [box(1)],
        );
        final locked = BookMarkup(
          page: 0,
          kind: 'textHighlight',
          points: const [Offset(.45, .45), Offset(.55, .55)],
          flags: PdfMarkupOperations.flagLocked,
        );
        final book = Book(
          name: 'Test.txt',
          ext: 'txt',
          storageId: await storeTestDocument(tester, utf8.encode('Texto')),
          markups: [locked],
          highlights: [
            shared,
            other,
          ],
        );
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('pt'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ReaderPage(book: book, onSave: () async {}, onMinute: () {}),
          ),
        );
        await waitForReaderDocument(tester, book);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip(strings.annotationTools));
        await tester.pumpAndSettle();
        expect(find.text(strings.toolClearTextMarkups), findsNothing);
        await chooseEraser(tester, strings);
        await tester.pumpAndSettle();
        final area = tester.getRect(find.byType(ListView).first);
        await tester.dragFrom(area.center - const Offset(0, 30), const Offset(0, 60));
        await tester.pumpAndSettle();
        expect(book.markups.single, locked);
        expect(book.highlights, [shared, other]);
        expect(shared.pdfBoxes.single.page, 1);
        expect(shared.note, 'Nota');
        expect(shared.quote, hasRanges ? 'xto' : 'Texto');
        await tester.tap(find.text(strings.undo));
        await tester.pumpAndSettle();
        expect(shared.pdfBoxes, hasLength(2));
        expect(shared.quote, 'Texto');
        expect(shared.note, 'Nota');
        expect(book.highlights, hasLength(2));
        await tester.tap(find.byTooltip(strings.redoEdit));
        await tester.pumpAndSettle();
        expect(shared.pdfBoxes.single.page, 1);
        expect(book.markups.single, locked);
      },
    );
  }

  testWidgets('eraser hits the text under the tip and undo restores the note', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final strings = lookupAppLocalizations(const Locale('pt'));
    final book = Book(
      name: 'Teste.txt',
      ext: 'txt',
      storageId: await storeTestDocument(tester, utf8.encode('Texto de teste')),
      highlights: [BookHighlight(start: 0, end: 5, quote: 'Texto', note: 'Nota')],
    );
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('pt'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ReaderPage(book: book, onSave: () async {}, onMinute: () {}),
    ));
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.info_outline), findsNothing);
    await tester.tap(find.byTooltip(strings.annotationTools));
    await tester.pumpAndSettle();
    await chooseEraser(tester, strings);
    await tester.pumpAndSettle();
    final editable = tester.state<EditableTextState>(find.byType(EditableText).first).renderEditable;
    final box = editable.getBoxesForSelection(
      const TextSelection(baseOffset: 0, extentOffset: 5),
    ).first.toRect();
    final start = editable.localToGlobal(box.center);
    await tester.dragFrom(start, const Offset(40, 0));
    await tester.pumpAndSettle();
    expect(book.highlights, isEmpty);
    await tester.tap(find.text(strings.undo));
    await tester.pumpAndSettle();
    expect(book.highlights.single.note, 'Nota');
  });

  test('successive PDF edits always start from the original bytes', () async {
    final book = Book(
      name: 'Leitura.pdf',
      ext: 'pdf',
      storageId: DocumentStorage.createId(),
    );
    SharedPreferences.setMockInitialValues({});
    final original = Uint8List.fromList([1, 2]);
    await DocumentStorage.writeBytes(book.storageId, original);
    await book.savePdfOutput(Uint8List.fromList([1, 2, 3]), () async {});
    final first = book.pdfOutputStorageId!;
    expect(await book.readPdfSource(), original);
    late String failedOutput;
    await expectLater(
      book.savePdfOutput(original, () async {
        failedOutput = book.pdfOutputStorageId!;
        throw StateError('save');
      }),
      throwsStateError,
    );
    expect(book.pdfOutputStorageId, first);
    await expectLater(DocumentStorage.length(failedOutput), throwsStateError);
    expect(await DocumentStorage.readAll(first), [1, 2, 3]);
    await book.savePdfOutput(await book.readPdfSource(), () async {});
    expect(await DocumentStorage.readAll(book.pdfOutputStorageId!), original);
    expect(await book.readPdfSource(), original);
    await expectLater(DocumentStorage.length(first), throwsStateError);
  });

  test(
    'erased PDF fragments can be marked again without duplicating others',
    () {
      PdfHighlightBox box(int page) => PdfHighlightBox(
        page: page,
        pageWidth: 100,
        pageHeight: 200,
        left: 10,
        right: 20,
        top: 70,
        bottom: 50,
      );
      final boxes = [box(1), box(2)];
      final marks = [
        for (final fragment in boxes)
          BookMarkup(
            page: fragment.page,
            kind: 'underline',
            text: 'texto',
            points: const [],
            quads: [fragment.normalizedQuad],
          ),
      ];
      Iterable<PdfHighlightBox> missing() =>
          unmarkedPdfBoxes(marks, boxes, 'underline', 'texto');
      expect(missing(), isEmpty);
      marks.removeLast();
      expect(missing(), [boxes.last]);
      marks.clear();
      expect(missing(), boxes);
    },
  );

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
      storageId: 'serialized-book',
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
          rotation: .25,
        ),
      ],
      images: [
        BookImage(
          name: 'Figura.png',
          page: 2,
          x: 80,
          y: 120,
          width: 160,
          height: 90,
          data: base64Encode([1, 2, 3]),
          rotation: -.4,
        ),
      ],
      inkStrokes: [
        InkStroke(page: 2, points: const [Offset(.1, .2), Offset(.3, .4)]),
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
    expect(restored.textAnnotations.single.rotation, .25);
    expect(restored.images.single.rotation, -.4);
    expect(restored.inkStrokes, hasLength(1));
    expect(restored.inkStrokes.single.page, 2);
    expect(restored.inkStrokes.single.points, [
      const Offset(.1, .2),
      const Offset(.3, .4),
    ]);
  });

  test('shape markups and page bookmarks survive book serialization', () {
    final book = Book(
      name: 'Revisão.pdf',
      ext: 'pdf',
      storageId: 'serialized-book',
      markups: [
        BookMarkup(
          page: 3,
          kind: 'arrow',
          points: const [Offset(.1, .2), Offset(.8, .7)],
          color: 0xffc62828,
          width: 4,
        ),
        BookMarkup(
          page: 3,
          kind: 'note',
          points: const [Offset(.25, .35)],
          text: 'Conferir este trecho',
        ),
      ],
      bookmarks: [1, 3],
      calibrationScales: {3: .25},
    );

    final restored = Book.fromJson(
      Map<String, dynamic>.from(jsonDecode(jsonEncode(book.toJson())) as Map),
    );

    expect(restored.markups, hasLength(2));
    expect(restored.markups.first.kind, 'arrow');
    expect(restored.markups.first.points, const [
      Offset(.1, .2),
      Offset(.8, .7),
    ]);
    expect(restored.markups.last.text, 'Conferir este trecho');
    expect(restored.bookmarks, [1, 3]);
    expect(restored.calibrationScales, {3: .25});
  });

  test(
    'native markup API preserves geometry, appearance and threaded replies',
    () {
      final markups = <BookMarkup>[];
      final operations = PdfMarkupOperations(markups);
      final annotation = operations.createAnnotation(
        page: 1,
        kind: 'textHighlight',
        points: const [Offset(.1, .2), Offset(.4, .3)],
        text: 'Trecho',
        author: 'Leitor',
      );
      final quad = PdfMarkupQuad(const [
        Offset(.1, .2),
        Offset(.4, .2),
        Offset(.4, .3),
        Offset(.1, .3),
      ]);

      operations.addQuad(annotation.id, quad);
      operations.setFlags(annotation.id, PdfMarkupOperations.flagPrint);
      operations.setAppearance(
        annotation.id,
        const PdfMarkupAppearance(
          strokeColor: 0xffc62828,
          fillColor: 0x66ffc107,
          strokeWidth: 2,
          opacity: .6,
          fontSize: 14,
          rotation: .35,
        ),
      );
      final reply = operations.addReply(
        annotation.id,
        author: 'Revisor',
        contents: 'Conferido',
      );
      final updated = operations.annotation(annotation.id)!;
      final restored = BookMarkup.fromJson(
        Map<String, dynamic>.from(
          jsonDecode(jsonEncode(updated.toJson())) as Map,
        ),
      );
      final copy = operations.copyAnnotation(
        annotation.id,
        offset: const Offset(.05, .05),
      );

      expect(
        operations.boundingBox(annotation.id),
        const Rect.fromLTRB(.1, .2, .4, .3),
      );
      expect(operations.quadAt(annotation.id, 0), quad);
      expect(operations.flags(annotation.id), PdfMarkupOperations.flagPrint);
      expect(operations.getAppearance(annotation.id)?.opacity, .6);
      expect(restored.rotation, .35);
      expect(operations.replies(annotation.id).single.contents, 'Conferido');
      expect(operations.removeReply(annotation.id, reply.id), isTrue);
      expect(restored.author, 'Leitor');
      expect(restored.quads, hasLength(1));
      expect(copy.id, isNot(annotation.id));
      expect(copy.points.first.dx, closeTo(.15, 1e-12));
      expect(copy.points.first.dy, closeTo(.25, 1e-12));
      expect(operations.removeAnnotation(copy.id), isTrue);
    },
  );

  test('native ink modeler filters duplicate touches and keeps endpoints', () {
    final modeler = InkStrokeModeler();
    modeler
      ..addPoint(const Offset(0, 0))
      ..addPoint(const Offset(.0001, .0001))
      ..addPoint(const Offset(.2, .2))
      ..addPoint(const Offset(.4, .4));

    expect(modeler.rawPath, hasLength(3));
    expect(modeler.optimizedPath.first, const Offset(0, 0));
    expect(modeler.optimizedPath.last, const Offset(.4, .4));
    expect(modeler.optimizationAmount, 0);
  });

  test(
    'normalized redaction rectangle converts from screen to PDF coordinates',
    () {
      final pdfRect = pdfRectFromNormalizedBounds(
        const Rect.fromLTRB(.1, .2, .4, .5),
        pageWidth: 600,
        pageHeight: 800,
      );

      expect(
        pdfRect,
        const pdfm.PdfRect.fromEdges(
          left: 60,
          bottom: 400,
          right: 240,
          top: 640,
        ),
      );
    },
  );

  test('redaction follows the rotated and cropped page on screen', () async {
    // MediaBox 400x520, CropBox [40 60 340 460], Rotate 90.
    // In the 400x300 viewport SECRET occupies x=277..292, y=30..75.
    final original = base64Decode(
      'JVBERi0xLjcKJcK1wrYKCjEgMCBvYmoKPDwvVHlwZS9DYXRhbG9nL1BhZ2VzIDIgMCBSPj4KZW5k'
      'b2JqCgoyIDAgb2JqCjw8L1R5cGUvUGFnZXMvQ291bnQgMS9LaWRzWzMgMCBSXT4+CmVuZG9iagoK'
      'MyAwIG9iago8PC9UeXBlL1BhZ2UvTWVkaWFCb3hbMCAwIDQwMCA1MjBdL1JvdGF0ZSA5MC9SZXNv'
      'dXJjZXM8PC9Gb250PDwvaGVsdiA0IDAgUj4+Pj4vUGFyZW50IDIgMCBSL0NvbnRlbnRzIDUgMCBS'
      'L0Nyb3BCb3hbNDAgNjAgMzQwIDQ2MF0+PgplbmRvYmoKCjQgMCBvYmoKPDwvVHlwZS9Gb250L1N1'
      'YnR5cGUvVHlwZTEvQmFzZUZvbnQvSGVsdmV0aWNhL0VuY29kaW5nL1dpbkFuc2lFbmNvZGluZz4+'
      'CmVuZG9iagoKNSAwIG9iago8PC9MZW5ndGggMTAyPj4Kc3RyZWFtCnEgQlQvaGVsdiAxMSBUZiAx'
      'IDAgMCAxIDcwIDM0MCBUbVsoU0VDUkVUKV1USiBFVCBRIHEgQlQvaGVsdiAxMSBUZiAxIDAgMCAx'
      'IDIxNSAxNDAgVG1bKFBVQkxJQyldVEogRVQgUQplbmRzdHJlYW0KZW5kb2JqCgp4cmVmCjAgNgow'
      'MDAwMDAwMDAwIDY1NTM1IGYgCjAwMDAwMDAwMTYgMDAwMDAgbiAKMDAwMDAwMDA2MiAwMDAwMCBu'
      'IAowMDAwMDAwMTE0IDAwMDAwIG4gCjAwMDAwMDAyNjIgMDAwMDAgbiAKMDAwMDAwMDM1MSAwMDAw'
      'MCBuIAoKdHJhaWxlcgo8PC9TaXplIDYvUm9vdCAxIDAgUj4+CnN0YXJ0eHJlZgo1MDMKJSVFT0YK'
    );
    final region = pdfRectFromNormalizedBounds(
      const Rect.fromLTRB(.675, .08, .75, .28),
      pageWidth: 300, pageHeight: 400, cropX: 40, cropY: 60, rotation: 90,
    );
    final result = await const PdfSecureRedactor().apply(
      source: original, page: 0, regions: [region],
    );
    final verifier = pdfm.Pdf();
    try {
      final text = await verifier
          .readOnce(pdfm.PdfInput(pdfm.MemorySource(result.bytes)))
          .text();
      expect(text, isNot(contains('SECRET')));
      expect(text, contains('PUBLIC'));
      expect(result.report.glyphsRemoved, greaterThan(0));
    } finally {
      await verifier.dispose();
    }
  });

  test('native PDF redaction removes text from a new copy only', () async {
    final pdf = pdfm.Pdf();
    final source = pdfm.MemorySink();
    try {
      await pdf.buildTo(source, (builder) async {
        final page = await builder.addPage(
          const pdfm.PdfPageSize.points(300, 300),
        );
        await page.moveTo(const pdfm.PdfPoint(20, 200));
        await page.text('CONFIDENTIAL');
        await page.moveTo(const pdfm.PdfPoint(20, 150));
        await page.text('PRIVATE');
        await page.moveTo(const pdfm.PdfPoint(20, 100));
        await page.text('PUBLIC');
      });
    } finally {
      await pdf.dispose();
    }

    final original = source.takeBytes();
    final result = await const PdfSecureRedactor().apply(
      source: original,
      page: 0,
      regions: [
        const pdfm.PdfRect.fromEdges(
          left: 15,
          bottom: 190,
          right: 150,
          top: 220,
        ),
        const pdfm.PdfRect.fromEdges(
          left: 15,
          bottom: 140,
          right: 150,
          top: 170,
        ),
      ],
    );
    final verifier = pdfm.Pdf();
    try {
      final originalText = await verifier
          .readOnce(pdfm.PdfInput(pdfm.MemorySource(original)))
          .text();
      final redactedText = await verifier
          .readOnce(pdfm.PdfInput(pdfm.MemorySource(result.bytes)))
          .text();
      expect(originalText, contains('CONFIDENTIAL'));
      expect(redactedText, isNot(contains('CONFIDENTIAL')));
      expect(redactedText, contains('PUBLIC'));
      expect(result.report.regionCount, 2);
      expect(originalText, contains('PRIVATE'));
      expect(redactedText, isNot(contains('PRIVATE')));
      expect(result.report.glyphsRemoved, greaterThan(0));
    } finally {
      await verifier.dispose();
    }
  });

  test('audio notes survive serialization in Drive backup payloads', () {
    final book = Book(
      name: 'Audio.pdf',
      ext: 'pdf',
      storageId: 'serialized-book',
      audioNotes: [
        BookAudioNote(
          id: 'audio-1',
          page: 2,
          data: base64Encode([1, 2, 3]),
          durationMs: 1200,
        ),
      ],
    );
    final drivePayload = book.toJson();
    final restored = Book.fromJson(drivePayload);

    expect(drivePayload['audioNotes'], hasLength(1));
    expect(restored.audioNotes.single.page, 2);
    expect(restored.audioNotes.single.data, base64Encode([1, 2, 3]));
  });

  test(
    'appearance preferences round-trip theme, reading style and shortcuts',
    () {
      const preferences = AppPreferences(
        themeMode: ThemeMode.dark,
        languageCode: 'en',
        readerFontFamily: 'serif',
        readerFontSize: 24,
        readerLineSpacing: 2,
        readerBackground: ReaderBackground.mint,
        accentColor: 0xff6750a4,
        readerTwoPages: true,
        readerPageFlow: ReaderPageFlow.horizontal,
        favoriteReaderTools: [],
      );
      final restored = AppPreferences.fromJson(
        Map<String, dynamic>.from(
          jsonDecode(jsonEncode(preferences.toJson())) as Map,
        ),
      );

      expect(restored.themeMode, ThemeMode.dark);
      expect(restored.languageCode, 'en');
      expect(restored.readerFontFamily, 'serif');
      expect(restored.readerFontSize, 24);
      expect(restored.readerLineSpacing, 2);
      expect(restored.readerBackground, ReaderBackground.mint);
      expect(restored.accentColor, 0xff6750a4);
      expect(restored.readerTwoPages, isTrue);
      expect(AppPreferences.fromJson({}).readerTwoPages, isFalse);
      expect(restored.readerPageFlow, ReaderPageFlow.horizontal);
      expect(restored.favoriteReaderTools, isEmpty);
    },
  );

  test('invalid fields do not discard valid appearance preferences', () {
    final restored = AppPreferences.fromJson({
      'languageCode': 'en',
      'favoriteReaderTools': false,
      'readerFontSize': 'invalid',
      'readerMarkupWidth': double.nan,
      'readerLineSpacing': 1.6,
      'accentColor': {},
    });
    const defaults = AppPreferences();
    expect(restored.languageCode, 'en');
    expect(restored.readerLineSpacing, 1.6);
    expect(restored.favoriteReaderTools, defaults.favoriteReaderTools);
    expect(restored.readerFontSize, defaults.readerFontSize);
    expect(restored.readerMarkupWidth, defaults.readerMarkupWidth);
    expect(restored.accentColor, defaults.accentColor);
  });

  test('legacy eraser favorites migrate once in their original position', () {
    final restored = AppPreferences.fromJson({
      'favoriteReaderTools': ['ink', 'eraser', 'line', 'eraserSelect'],
    });
    expect(restored.favoriteReaderTools, ['ink', 'eraserSelect', 'line']);
  });

  test('appearance preferences clamp invalid typography settings', () {
    final restored = AppPreferences.fromJson({
      'readerFontSize': 100,
      'readerLineSpacing': .2,
      'favoriteReaderTools': ['invalid-tool', 'textCleaner', 'highlighter'],
    });

    expect(restored.readerFontSize, 34);
    expect(restored.readerLineSpacing, 1.2);
    expect(restored.favoriteReaderTools, ['highlighter']);
  });

  test('English localization covers settings, search and reader tools', () {
    final strings = lookupAppLocalizations(const Locale('en'));

    expect(strings.appearanceSettings, 'Reading customization');
    expect(strings.searchInBook, 'Search in book');
    expect(strings.dictionaryLookup, 'Look up term');
    expect(strings.readerPageIndicator(2, 8), 'Page 2 of 8');
    expect(ReaderTool.ink.localizedLabel(strings), 'Pen');
  });

  test('portable preferences validate individual fields and exclude device state', () async {
    final portable = <String, Object>{
      'readcon_library_book_order': 'lastOpened',
      'deckOrder': 2,
      'reader_highlight_color': 0xff80cbc4,
      'readerSpeechRate': '1.25',
      'readerReadingMode': true,
    };
    final payload = jsonDecode(jsonEncode({
      ...portable,
      'readerVoice': 'local voice',
      'readcon_stylus_highlighter': true,
      'readcon.device.lock.v1': 'local only',
      'analyticsConsent': 'off',
      'readcon_local_revision': 900,
    }));
    expect(syncedDisplayPreferences(payload), portable);
    final bytes = await portableBytes({
      'schema': 2,
      'books': [],
      'displayPreferences': syncedDisplayPreferences(payload),
    });
    final restored = StudySchema.migrate(jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>);
    expect(restored['displayPreferences'], portable);
    expect(syncedDisplayPreferences(null), isEmpty);
    expect(syncedDisplayPreferences('invalid'), isEmpty);
    expect(syncedDisplayPreferences({
      ...portable,
      'readcon_library_book_order': 'unknown',
      'reader_highlight_color': -1,
      'readerSpeechRate': 'NaN',
      'readerReadingMode': 'yes',
    }), {'deckOrder': 2});
    expect(syncedDisplayPreferences({
      'deckOrder': 3,
      'readerSpeechRate': '2.0',
    }), isEmpty);
  });

  for (final brightness in Brightness.values) {
    testWidgets('favorite star contrast on $brightness surfaces', (tester) async {
      final scheme = ColorScheme.fromSeed(
        seedColor: const Color(0xff185d9b),
        brightness: brightness,
      );
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(colorScheme: scheme),
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: Builder(builder: (context) => libraryBookCard(
          context,
          Book(name: 'A.txt', ext: 'txt', storageId: 'a', favorite: true),
          '',
          toggle: () {},
          menu: () {},
          open: () {},
        ))),
      ));
      final star = find.widgetWithIcon(IconButton, Icons.star);
      final icon = tester.widget<IconButton>(star).color!.computeLuminance();
      final surface = scheme.surfaceContainerLow.computeLuminance();
      final ratio = (icon + .05) / (surface + .05);
      expect(ratio > 1 ? ratio : 1 / ratio, greaterThanOrEqualTo(3));
    });
  }

  testWidgets('starring a book pins it without changing storage order', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'books': [
        for (final id in ['A.txt', 'B.txt'])
          jsonEncode(Book(name: id, ext: 'txt', storageId: id).toJson()),
      ],
    });
    await tester.pumpWidget(const ReadConApp());
    await tester.pumpAndSettle();
    double y(String name) => tester.getCenter(find.text(name)).dy;
    expect(y('A.txt'), lessThan(y('B.txt')));
    await tester.tap(find.byTooltip('Adicionar aos favoritos').last);
    await tester.pumpAndSettle();
    expect(y('B.txt'), lessThan(y('A.txt')));
    final prefs = await SharedPreferences.getInstance();
    final saved = jsonDecode(prefs.getStringList('books')!.last);
    expect(saved['name'], 'B.txt');
    expect(saved['favorite'], isTrue);
    await tester.tap(find.byTooltip('Remover dos favoritos'));
    await tester.pumpAndSettle();
    expect(y('A.txt'), lessThan(y('B.txt')));
  });

  for (final language in ['pt', 'en']) {
    testWidgets('last backup shows the saved local date and time ($language)', (
      tester,
    ) async {
      final backup = DateTime(2026, 12, 27, 15, 42);
      final strings = lookupAppLocalizations(Locale(language));
      SharedPreferences.setMockInitialValues({
        'lastBackup': backup.millisecondsSinceEpoch,
        'readcon_appearance_preferences': jsonEncode({
          'languageCode': language,
        }),
      });
      await tester.pumpWidget(const ReadConApp());
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(LibraryPage));
      final date = MaterialLocalizations.of(context).formatMediumDate(backup);
      final time = TimeOfDay.fromDateTime(backup).format(context);
      await tester.tap(find.byTooltip(strings.backupSyncUpdates));
      await tester.pumpAndSettle();

      expect(
        find.text('${strings.uiLastBackup} · $date · $time'),
        findsOneWidget,
      );
      expect(find.text(strings.uiNoBackupRecorded), findsNothing);
    });
  }

  testWidgets('backup menu preserves the no-backup message', (tester) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ReadConApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(strings.backupSyncUpdates));
    await tester.pumpAndSettle();
    expect(find.text(strings.uiNoBackupRecorded), findsOneWidget);
    expect(find.textContaining(strings.uiLastBackup), findsNothing);
  });

  testWidgets('ReadCon opens the library', (tester) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ReadConApp());
    await tester.pumpAndSettle();

    expect(find.text('ReadCon'), findsOneWidget);
    expect(find.text('Minha biblioteca'), findsOneWidget);
    expect(find.byTooltip(strings.searchAnnotations), findsNothing);
    expect(find.byIcon(Icons.manage_search), findsNothing);
    expect(find.byIcon(Icons.track_changes), findsNothing);
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    expect(find.text(strings.searchAnnotations), findsOneWidget);
    expect(find.text(strings.readingStatisticsTitle), findsNothing);
    expect(find.text(strings.dailyGoal), findsOneWidget);
    await tester.tapAt(const Offset(4, 300));
    await tester.pumpAndSettle();
    expect(find.text(strings.flashcardLibraryTitle), findsOneWidget);
    await tester.tap(find.byIcon(Icons.style_outlined));
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      1,
    );
    expect(find.byType(FlashcardsPage), findsOneWidget);
  });

  testWidgets('home headings and search fields share their top positions', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final strings = lookupAppLocalizations(const Locale('pt'));
    await tester.pumpWidget(const ReadConApp());
    await tester.pumpAndSettle();
    final title = find.text(strings.myLibrary);
    final y = tester.getTopLeft(title).dy;
    final fontSize = tester.widget<Text>(title).style!.fontSize;
    final searchY = tester.getTopLeft(find.byType(TextField).first).dy;
    for (final (icon, label) in [
      (Icons.style_outlined, strings.flashcardLibraryTitle),
      (Icons.auto_stories_outlined, strings.uiNotebooks),
    ]) {
      await tester.tap(find.byIcon(icon).first);
      await tester.pumpAndSettle();
      final heading = find.text(label).first;
      expect(tester.getTopLeft(heading).dy, y);
      expect(tester.widget<Text>(heading).style!.fontSize, fontSize);
      expect(tester.getTopLeft(find.byType(TextField).first).dy, searchY);
    }
  });

  testWidgets('reader text size updates while the reader route is open', (
    tester,
  ) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    SharedPreferences.setMockInitialValues({});
    AppPreferences? changedPreferences;
    final book = Book(
      name: 'Leitura.txt',
      ext: 'txt',
      storageId: await storeTestDocument(
        tester,
        utf8.encode('Texto para validar o tamanho da leitura.'),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ReaderPage(
          book: book,
          preferences: const AppPreferences(readerFontSize: 18),
          onPreferencesChanged: (value) async {
            changedPreferences = value;
          },
          onSave: () async {},
          onMinute: () {},
        ),
      ),
    );
    await waitForReaderDocument(tester, book);
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.byIcon(Icons.text_fields));
    await tester.pumpAndSettle();
    final increaseTextButton = find.text(strings.increaseText);
    expect(increaseTextButton, findsOneWidget);
    await tester.tap(increaseTextButton);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 100));

    expect(changedPreferences?.readerFontSize, 19);
    final readerText = tester.widget<SelectableText>(
      find.byType(SelectableText).first,
    );
    expect(readerText.textSpan?.style?.fontSize, 19);
  });

  testWidgets('English interface and appearance controls load from settings', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'readcon_appearance_preferences': jsonEncode({
        'languageCode': 'en',
        'themeMode': 'light',
      }),
    });
    await tester.pumpWidget(const ReadConApp());
    await tester.pumpAndSettle();

    expect(find.text('My library'), findsOneWidget);
    final en = lookupAppLocalizations(const Locale('en'));
    await tester.tap(find.byTooltip(en.appTheme));
    await tester.pumpAndSettle();

    expect(find.byType(AppThemeSettingsSheet), findsOneWidget);
    expect(find.text(en.uiThemeColorsAndLanguage), findsOneWidget);
    expect(find.byType(AppearanceSettingsSheet), findsNothing);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.appearanceSettings));
    await tester.pumpAndSettle();

    expect(find.byType(AppearanceSettingsSheet), findsOneWidget);
    expect(find.text('Reading customization'), findsOneWidget);
    expect(
      find.text(en.readingSample),
      findsOneWidget,
    );
    final tools = find.text(en.markupTools);
    await tester.scrollUntilVisible(
      tools,
      250,
      scrollable: find
          .descendant(
            of: find.byType(AppearanceSettingsSheet),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(tools);
    await tester.pumpAndSettle();
    await tester.tap(tools);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Toolbar shortcuts'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(AppearanceSettingsSheet),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Toolbar shortcuts'), findsOneWidget);
  });

  test('books accept missing optional fields and reject malformed ones', () {
    final legacy = {'name': 'Livro', 'ext': 'txt', 'storageId': 'original'};
    final book = Book.fromJson(legacy);
    expect(book.audioNotes, isEmpty);
    expect(book.progress, 0);
    expect(book.storageId, 'original');
    expect(
      () => Book.fromJson({...legacy, 'audioNotes': 'invalid'}),
      throwsA(isA<TypeError>()),
    );
  });

  testWidgets('ReadCon preserves unreadable book entries across saves', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'books': ['{not-valid-json', '  {"name": 3}  '],
    });
    await tester.pumpWidget(const ReadConApp());
    await tester.pumpAndSettle();

    expect(find.text('Minha biblioteca'), findsOneWidget);
    expect(find.text('0 livros'), findsOneWidget);
    expect(find.textContaining('Alguns livros não puderam'), findsWidgets);

    final strings = lookupAppLocalizations(const Locale('pt'));
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.dailyGoal));
    await tester.pumpAndSettle();
    final goalField = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(goalField, '35');
    await tester.tap(find.text(strings.saveButton));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('goal'), 35);
    expect(prefs.getStringList('books'), [
      '{not-valid-json',
      '  {"name": 3}  ',
    ]);
  });

  test('deck and grid orders survive export independently of study settings', () {
    final deck = FlashcardDeck(name: 'A', settings: {
      'cardOrder': 3, 'gridColumn': 4, 'gridAscending': false, 'daily': 10,
    });
    final copy = FlashcardDeck.fromJson(jsonDecode(jsonEncode(deck.toJson())));
    expect((copy.cardOrder, copy.gridColumn, copy.gridAscending), (3, 4, false));
    expect(copy.settings['daily'], 10);
    final other = FlashcardDeck(name: 'B', settings: {
      'cardOrder': -1, 'gridColumn': 5, 'gridAscending': 'no',
    });
    expect((other.cardOrder, other.gridColumn, other.gridAscending), (0, 0, true));
  });

  test('opening history merges by stable book ID and keeps the newest time', () {
    final books = [
      for (final id in ['a', 'b', 'c', 'd'])
        Book(name: id, ext: 'txt', storageId: 'new-$id', readingId: id),
    ];
    final local = BookOpeningHistory()..restore(['d'], {'a': 200, 'b': 100});
    final history = local.merged({'a': 150, 'b': 300, 'c': 'bad', 'gone': 400}, books);
    expect(history.exportTimes(books), {'d': 1, 'a': 200, 'b': 300});
    expect(history.fields[BookOpeningHistory.key], ['d', 'a', 'b']);
    final reopened = BookOpeningHistory()
      ..restore([], jsonDecode(history.fields[BookOpeningHistory.timesKey] as String));
    reopened.sort(books);
    expect(books.map((b) => b.name), ['b', 'a', 'd', 'c']);
    expect(reopened.merged(null, books).exportTimes(books), history.exportTimes(books));
  });

  test('opening order survives restore, reopening and filters', () {
    Book book(String id) => Book(name: id, ext: 'txt', storageId: id);
    final books = ['z', 'b', 'a', 'c'].map(book).toList();
    final history = BookOpeningHistory();
    history.record(books[1], books);
    history.record(books[3], books);
    final saved = history.record(books[1], books);
    final restored = BookOpeningHistory()..restore(saved);
    final visible = books.toList();
    restored.sort(visible);
    expect(visible.map((b) => b.name), ['b', 'c', 'z', 'a']);
    final filtered = books.where((b) => b.name != 'b').toList();
    restored.sort(filtered);
    expect(filtered.map((b) => b.name), ['c', 'z', 'a']);
    expect(books.map((b) => b.name), ['z', 'b', 'a', 'c']);
  });

  for (final brightness in Brightness.values) {
    testWidgets('reader mode icons contrast with the $brightness menu', (tester) async {
      SharedPreferences.setMockInitialValues({'readcon_stylus_highlighter': true});
      final book = Book(
        name: 'Leitura.txt',
        ext: 'txt',
        storageId: await storeTestDocument(tester, utf8.encode('Texto de teste.')),
      );
      final dark = brightness == Brightness.dark;
      final scheme = ColorScheme.fromSeed(seedColor: Colors.blue, brightness: brightness);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            colorScheme: scheme,
            scaffoldBackgroundColor: dark ? Colors.black : Colors.white,
          ),
          locale: const Locale('pt'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ReaderPage(
            book: book,
            preferences: AppPreferences(
              readerBackground: dark ? ReaderBackground.paper : ReaderBackground.night,
            ),
            onSave: () async {},
            onMinute: () {},
          ),
        ),
      );
      await waitForReaderDocument(tester, book);
      await tester.pumpAndSettle();
      final menu = find.byType(PopupMenuButton<String>);
      await tester.tap(menu);
      await tester.pumpAndSettle();
      final background = tester.widget<PopupMenuButton<String>>(menu).color!;
      for (final symbol in [Icons.check_box, Icons.check_box_outline_blank]) {
        final icon = tester.widget<Icon>(find.byIcon(symbol));
        final a = icon.color!.computeLuminance() + .05;
        final b = background.computeLuminance() + .05;
        expect(a > b ? a / b : b / a, greaterThanOrEqualTo(4.5));
      }
    });
  }

  testWidgets('reading mode expands the page after the last contact', (
    tester,
  ) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    SharedPreferences.setMockInitialValues({});
    final book = Book(
      name: 'Leitura.txt',
      ext: 'txt',
      storageId: await storeTestDocument(
        tester,
        utf8.encode('Texto de teste para desenhar.'),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ReaderPage(book: book, onSave: () async {}, onMinute: () {}),
      ),
    );
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();

    Scaffold reader() => tester.widget<Scaffold>(find.byType(Scaffold));
    double height() => tester.getSize(find.byWidget(reader().body!)).height;
    Future<void> toggle({required bool checked}) async {
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 3));
      final mode = find.widgetWithText(Row, strings.readingMode);
      expect(
        find.descendant(
          of: mode,
          matching: find.byIcon(checked ? Icons.check_box : Icons.check_box_outline_blank),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text(strings.readingMode));
      await tester.pumpAndSettle();
    }

    final original = height();
    await toggle(checked: false);
    expect((await SharedPreferences.getInstance()).getBool('readerReadingMode'), isTrue);
    final contact = await tester.startGesture(const Offset(15, 25));
    await tester.pump(const Duration(seconds: 3));
    expect(height(), original);
    await contact.up();
    await tester.pump(const Duration(milliseconds: 1999));
    expect(reader().appBar, isNotNull);
    await tester.pump(const Duration(milliseconds: 1));
    expect(reader().appBar, isNull);
    expect(reader().bottomNavigationBar, isNull);
    expect(height(), greaterThan(original));

    await tester.tapAt(const Offset(400, 300));
    await tester.pump();
    expect(height(), original);
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.tapAt(const Offset(400, 300));
    await tester.pump(const Duration(milliseconds: 1500));
    expect(reader().bottomNavigationBar, isNotNull);
    await tester.tap(find.byType(PopupMenuButton<int>));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    expect(reader().appBar, isNotNull);
    expect(find.text(strings.increaseText), findsOneWidget);
    await tester.tapAt(const Offset(10, 550));
    await tester.pumpAndSettle();
    await toggle(checked: true);
    expect((await SharedPreferences.getInstance()).getBool('readerReadingMode'), isFalse);
    await tester.pump(const Duration(seconds: 3));
    expect(height(), original);
  });

  testWidgets('reader tool picker exposes the native markup tools', (
    tester,
  ) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    SharedPreferences.setMockInitialValues({});
    final book = Book(
      name: 'Leitura.txt',
      ext: 'txt',
      storageId: await storeTestDocument(
        tester,
        utf8.encode('Texto de teste para desenhar.'),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ReaderPage(book: book, onSave: () async {}, onMinute: () {}),
      ),
    );
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(strings.annotationTools));
    await tester.pumpAndSettle();

    expect(find.text(strings.inkAndSelection), findsOneWidget);
    expect(find.text(ReaderTool.ink.localizedLabel(strings)), findsOneWidget);
    expect(ReaderTool.eraserSelect.localizedLabel(strings), strings.toolEraser);
    final position = Scrollable.of(
      tester.element(find.text(strings.inkAndSelection)),
    ).position;
    Future<void> reveal(String label) async {
      final target = find.text(label);
      for (var step = 0; step < 60 && target.evaluate().isEmpty; step++) {
        if (position.extentAfter <= 0) break;
        position.jumpTo(position.pixels + position.viewportDimension / 3);
        await tester.pumpAndSettle();
      }
      expect(target, findsOneWidget);
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
    }

    await reveal(strings.toolEraser);
    expect(find.byIcon(ReaderTool.eraserSelect.icon), findsWidgets);
    expect(
      find.text(strings.toolClearTextMarkups),
      findsNothing,
    );
    expect(
      find.text(ReaderTool.eraserSelect.localizedLabel(strings)),
      findsOneWidget,
    );
    await reveal(strings.drawingAndShapes);
    expect(find.text(strings.drawingAndShapes), findsOneWidget);
    await reveal(ReaderTool.audio.localizedLabel(strings));
    expect(find.text('Tirar foto'), findsNothing);
    expect(find.text(ReaderTool.audio.localizedLabel(strings)), findsOneWidget);
    await reveal(ReaderTool.redaction.localizedLabel(strings));
    expect(
      find.text(ReaderTool.redaction.localizedLabel(strings)),
      findsOneWidget,
    );
    expect(
      tester
          .widget<ListTile>(
            find.ancestor(
              of: find.text(ReaderTool.redaction.localizedLabel(strings)),
              matching: find.byType(ListTile),
            ),
          )
          .enabled,
      isFalse,
    );
    expect(find.text(strings.toolSignature), findsNothing);
  });

  testWidgets('active favorite tool receives a selected background', (
    tester,
  ) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    SharedPreferences.setMockInitialValues({});
    final book = Book(
      name: 'Leitura.txt',
      ext: 'txt',
      storageId: await storeTestDocument(
        tester,
        utf8.encode('Texto para testar favoritos.'),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ReaderPage(
          book: book,
          preferences: const AppPreferences(
            favoriteReaderTools: ['eraserSelect'],
          ),
          onSave: () async {},
          onMinute: () {},
        ),
      ),
    );
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();

    final eraser = find.byWidgetPredicate(
      (widget) =>
          widget is IconButton &&
          widget.tooltip == ReaderTool.eraserSelect.localizedLabel(strings),
    );
    await tester.tap(eraser);
    await tester.pumpAndSettle();

    final button = tester.widget<IconButton>(eraser);
    final selectedColor = Theme.of(tester.element(find.byType(ReaderPage)))
        .colorScheme
        .primaryContainer;
    expect(button.style?.backgroundColor?.resolve({}), selectedColor);
  });

  testWidgets('flowing text refuses layout-dependent calibration', (
    tester,
  ) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    SharedPreferences.setMockInitialValues({});
    final book = Book(
      name: 'Leitura.txt',
      ext: 'txt',
      storageId: await storeTestDocument(tester, utf8.encode('Texto')),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ReaderPage(
          book: book,
          preferences: const AppPreferences(
            readerPageFlow: ReaderPageFlow.vertical,
            favoriteReaderTools: ['calibration'],
          ),
          onSave: () async {},
          onMinute: () {},
        ),
      ),
    );
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();

    expect(
      find.byTooltip(ReaderTool.calibration.localizedLabel(strings)),
      findsNothing,
    );
    expect(book.calibrationScales, isEmpty);
  });

  testWidgets('vertical bookmark follows the reader viewport', (tester) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    SharedPreferences.setMockInitialValues({});
    final book = Book(
      name: 'Leitura.txt',
      ext: 'txt',
      storageId: await storeTestDocument(
        tester,
        utf8.encode(List.filled(8000, 'texto').join(' ')),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ReaderPage(
          book: book,
          preferences: const AppPreferences(
            readerPageFlow: ReaderPageFlow.vertical,
            favoriteReaderTools: ['bookmark'],
          ),
          onSave: () async {},
          onMinute: () {},
        ),
      ),
    );
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(strings.nextPage));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byTooltip(ReaderTool.bookmark.localizedLabel(strings)),
    );
    await tester.pumpAndSettle();

    expect(book.bookmarks, [1]);
    expect(book.bookmarkOffsets[1], greaterThan(0));
    await tester.tap(
      find.byTooltip(ReaderTool.bookmark.localizedLabel(strings)),
    );
    await tester.pumpAndSettle();
    expect(book.bookmarkOffsets, isEmpty);
    expect(book.bookmarks, isEmpty);
  });

  testWidgets('right page annotations keep their editing toolbar', (
    tester,
  ) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    SharedPreferences.setMockInitialValues({});
    final book = Book(
      name: 'Leitura.txt',
      textAnnotations: [
        BookTextAnnotation(page: 1, pageWidth: 400, pageHeight: 600,
          x: 40, y: 80, width: 220, fontSize: 18, text: 'Anotação direita'),
      ],
      ext: 'txt',
      storageId: await storeTestDocument(
        tester,
        utf8.encode(List.filled(8000, 'texto').join(' ')),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ReaderPage(
          book: book,
          preferences: const AppPreferences(
            readerTwoPages: true,
          ),
          onSave: () async {},
          onMinute: () {},
        ),
      ),
    );
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Anotação direita'));
    // Wait for the double-tap recognizer before checking the single tap.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.byTooltip(strings.editInsertedTextTitle), findsOneWidget);
    expect(find.byTooltip(strings.uiDuplicate), findsOneWidget);
    await tester.tap(find.byTooltip(strings.uiDuplicate));
    await tester.pumpAndSettle();
    expect(book.textAnnotations.map((a) => a.page), [1, 1]);
  });

  testWidgets('book view advances and returns by two pages', (
    tester,
  ) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    SharedPreferences.setMockInitialValues({});
    final book = Book(
      name: 'Leitura.txt',
      ext: 'txt',
      storageId: await storeTestDocument(
        tester,
        utf8.encode(List.filled(8000, 'texto').join(' ')),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ReaderPage(
          book: book,
          preferences: const AppPreferences(
            readerTwoPages: true,
          ),
          onSave: () async {},
          onMinute: () {},
        ),
      ),
    );
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();

    expect(find.byType(PageView), findsOneWidget);
    expect(find.byTooltip(strings.nextPage), findsOneWidget);
    await tester.tap(find.byTooltip(strings.nextPage));
    await tester.pumpAndSettle();

    expect(book.currentPage, 3);
    expect(find.byType(SelectableText).hitTestable(), findsNWidgets(2));
    await tester.tap(find.byTooltip(strings.previousPage));
    await tester.pumpAndSettle();
    expect(book.currentPage, 1);
  });

  Future<Book> openPagedBook(
    WidgetTester tester, {
    bool twoPages = false,
    ReaderPageFlow flow = ReaderPageFlow.horizontal,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final book = Book(
      name: 'Leitura.txt',
      ext: 'txt',
      storageId: await storeTestDocument(
        tester,
        utf8.encode(List.filled(8000, 'texto').join(' ')),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ReaderPage(
          book: book,
          preferences: AppPreferences(
            readerTwoPages: twoPages,
            readerPageFlow: flow,
          ),
          onSave: () async {},
          onMinute: () {},
        ),
      ),
    );
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();
    return book;
  }

  for (final flow in [ReaderPageFlow.horizontal, ReaderPageFlow.vertical]) {
    testWidgets('two-page text respects the selected axis: $flow', (tester) async {
      await openPagedBook(tester, twoPages: true, flow: flow);
      final pages = tester.widget<PageView>(find.byType(PageView));
      final horizontal = flow == ReaderPageFlow.horizontal;
      expect(pages.scrollDirection, horizontal ? Axis.horizontal : Axis.vertical);
      expect(pages.pageSnapping, horizontal);
      expect(find.byType(SelectableText).hitTestable(), findsNWidgets(2));
    });
  }

  for (final hidden in [true, false]) {
    testWidgets('reading mode keeps selection actions available (hidden: $hidden)', (
      tester,
    ) async {
      final strings = lookupAppLocalizations(const Locale('pt'));
      await openPagedBook(tester);
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.readingMode));
      await tester.pumpAndSettle();
      if (hidden) {
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
      }

      Scaffold reader() => tester.widget<Scaffold>(find.byType(Scaffold));
      expect(reader().bottomNavigationBar == null, hidden);
      final pages = find.byType(PageView);
      final viewport = tester.getRect(pages);
      final body = find.byType(SelectableText).hitTestable().first;
      final point = tester.getRect(body).topLeft + const Offset(12, 12);
      await tester.longPressAt(point);
      await tester.pump();

      void expectSelection() {
        expect(reader().appBar == null, hidden);
        expect(reader().bottomNavigationBar, isNotNull);
        expect(find.byType(AdaptiveTextSelectionToolbar), findsNothing);
        expect(find.descendant(
          of: find.byWidget(reader().bottomNavigationBar!), matching: find.byIcon(Icons.copy),
        ), findsOneWidget);
        expect(tester.getRect(pages), viewport);
        expect(find.byTooltip(strings.dictionaryLookup), findsOneWidget);
        final editable = tester.widget<EditableText>(
          find.descendant(of: body, matching: find.byType(EditableText)),
        );
        final value = editable.controller.value;
        expect(value.selection.textInside(value.text).trim(), 'texto');
      }

      expectSelection();
      await tester.pump(const Duration(seconds: 3));
      expectSelection();
      await tester.tapAt(point + const Offset(0, 60));
      await tester.pump();
      expect(find.byTooltip(strings.dictionaryLookup), findsNothing);
      await tester.pump(const Duration(seconds: 2));
      expect(reader().bottomNavigationBar, isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  for (final spread in [false, true]) {
    testWidgets('volume and paging keys navigate one spread (spread: $spread)', (
      tester,
    ) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final book = await openPagedBook(tester, twoPages: spread);
      Future<void> press(LogicalKeyboardKey key, int page) async {
        final handled = await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
        expect(book.currentPage, page, reason: '$key handled=$handled');
      }

      final next = spread ? 3 : 2;
      await press(LogicalKeyboardKey.audioVolumeUp, next);
      await press(LogicalKeyboardKey.audioVolumeDown, 1);
      await press(LogicalKeyboardKey.audioVolumeDown, 1);
      await press(LogicalKeyboardKey.pageDown, next);
      await press(LogicalKeyboardKey.pageUp, 1);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  for (final swipe in [true, false]) {
    testWidgets('turning a page clears the previous selection (swipe: $swipe)', (
      tester,
    ) async {
      final strings = lookupAppLocalizations(const Locale('pt'));
      final book = await openPagedBook(tester);
      if (swipe) {
        await tester.tap(find.byType(PopupMenuButton<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text(strings.readingMode));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
      }
      final body = find.byType(SelectableText).hitTestable().first;
      await tester.longPressAt(tester.getRect(body).topLeft + const Offset(12, 12));
      await tester.pump();
      final dynamic reader = tester.state(find.byType(ReaderPage));
      expect(reader.selectedText, 'texto');

      Future<void> turn(int direction) async {
        if (swipe) {
          final rect = tester.getRect(find.byType(PageView));
          await tester.dragFrom(
            rect.center + Offset(direction * rect.width * .35, 0),
            Offset(-direction * rect.width * .75, 0),
          );
        } else {
          await tester.tap(find.byTooltip(
            direction > 0 ? strings.nextPage : strings.previousPage,
          ));
        }
        await tester.pumpAndSettle();
        expect(reader.selectedText, isEmpty);
        expect(reader.selectionStart, isNull);
        expect(reader.selectionEnd, isNull);
        expect(find.byTooltip(strings.dictionaryLookup), findsNothing);
      }

      await turn(1);
      expect(book.currentPage, 2);
      await turn(-1);
      expect(book.currentPage, 1);
      final editable = tester.widget<EditableText>(
        find.descendant(of: body, matching: find.byType(EditableText)),
      );
      expect(editable.controller.selection.isCollapsed, isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('reading mode turns pages without revealing the bars on drag', (
    tester,
  ) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    final book = await openPagedBook(tester);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.readingMode));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    final pages = find.byType(PageView);
    final viewport = tester.getRect(pages);
    Scaffold reader() => tester.widget<Scaffold>(find.byType(Scaffold));
    void expectHidden() {
      expect(reader().appBar, isNull);
      expect(reader().bottomNavigationBar, isNull);
      expect(tester.getRect(pages), viewport);
    }

    expectHidden();
    for (final direction in [-1, 1]) {
      final drag = await tester.startGesture(
        viewport.center - Offset(direction * viewport.width * .4, 0),
      );
      for (var i = 0; i < 8; i++) {
        await drag.moveBy(Offset(direction * viewport.width * .1, 0));
        await tester.pump(const Duration(milliseconds: 32));
        expectHidden();
      }
      await drag.up();
      await tester.pumpAndSettle();
      expectHidden();
      expect(book.currentPage, direction < 0 ? 2 : 1);
    }

    final held = await tester.startGesture(viewport.topLeft + const Offset(5, 5));
    await tester.pump(const Duration(milliseconds: 650));
    await held.up(timeStamp: const Duration(milliseconds: 650));
    await tester.pump();
    expectHidden();

    final cancelled = await tester.startGesture(viewport.center);
    await cancelled.cancel();
    await tester.pump();
    expectHidden();
    await tester.tapAt(viewport.center);
    await tester.pump();
    expect(reader().appBar, isNotNull);
    expect(reader().bottomNavigationBar, isNotNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('text reader paginates horizontally with quick page navigation', (
    tester,
  ) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    final book = await openPagedBook(tester);

    expect(find.byType(PageView), findsOneWidget);
    expect(find.byTooltip(strings.nextPage), findsOneWidget);
    await tester.tap(find.byTooltip(strings.nextPage));
    await tester.pumpAndSettle();

    expect(book.currentPage, 2);

    await tester.tap(find.byTooltip(strings.jumpToPage));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('reader-page-number-input')),
      '3',
    );
    await tester.tap(find.text(strings.goToPage));
    await tester.pumpAndSettle();

    expect(book.currentPage, 3);
  });

  testWidgets(
    'Phone lock blocks swipes, keeps the initial navigation bar and blocks touch on tools',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});
      final strings = lookupAppLocalizations(const Locale('pt'));
      final book = Book(
        name: 'Leitura.txt',
        ext: 'txt',
        storageId: await storeTestDocument(
          tester,
          utf8.encode('Estudar mais. ' * 600),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('pt'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ReaderPage(
            book: book,
            onSave: () async {},
            onMinute: () {},
            preferences: const AppPreferences(
              readerPageFlow: ReaderPageFlow.horizontal,
              favoriteReaderTools: ['pan', 'ink'],
            ),
          ),
        ),
      );
      await waitForReaderDocument(tester, book);
      await tester.pumpAndSettle();
      expect(find.byTooltip(strings.nextPage), findsOneWidget);
      final pan = find.byTooltip(ReaderTool.pan.localizedLabel(strings));
      expect(pan, findsOneWidget);
      await tester.ensureVisible(find.text('Desativar toque'));
      await tester.tap(find.text('Desativar toque'));
      await tester.pumpAndSettle();
      expect(find.text('Concluir escrita'), findsNothing);
      await tester.drag(find.byType(PageView), const Offset(-330, 0));
      await tester.pumpAndSettle();
      expect(book.currentPage, 1);
      await tester.tap(find.byTooltip(strings.nextPage));
      await tester.pumpAndSettle();
      expect(book.currentPage, 2);
      expect(pan, findsNothing);
      final pen = find.byTooltip(ReaderTool.ink.localizedLabel(strings));
      await tester.ensureVisible(pen);
      await tester.tap(pen);
      await tester.pumpAndSettle();
      expect(
        (tester.state(find.byType(ReaderPage)) as dynamic).activeTool,
        ReaderTool.textHighlight,
      );
      await tester.drag(find.byType(PageView), const Offset(-330, 0));
      await tester.pumpAndSettle();
      expect(book.currentPage, 2);
    },
  );

  testWidgets('S Pen mode blocks horizontal paging by finger', (
    tester,
  ) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    SharedPreferences.setMockInitialValues({});
    final book = Book(
      name: 'Leitura.txt',
      ext: 'txt',
      storageId: await storeTestDocument(
        tester,
        utf8.encode(List.filled(8000, 'texto').join(' ')),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ReaderPage(
          book: book,
          preferences: const AppPreferences(
            readerPageFlow: ReaderPageFlow.horizontal,
          ),
          onSave: () async {},
          onMinute: () {},
        ),
      ),
    );
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();

    final stylusModeButton = find.text(strings.stylusModeLabel);
    await tester.ensureVisible(stylusModeButton);
    await tester.tap(stylusModeButton);
    await tester.pumpAndSettle();

    final pageRect = tester.getRect(find.byType(PageView));
    final start = pageRect.center;
    final gesture = await tester.startGesture(
      start,
      kind: PointerDeviceKind.touch,
    );
    await gesture.moveTo(start - Offset(pageRect.width * .3, 0));
    await gesture.up();
    await tester.pumpAndSettle();

    final left = await tester.startGesture(start - const Offset(40, 0));
    final right = await tester.startGesture(start + const Offset(40, 0));
    await right.moveBy(const Offset(40, 0));
    await tester.pump();
    expect(tester.getRect(find.byType(PageView)).width, greaterThan(pageRect.width));
    await right.up();
    await left.up();
    await tester.pumpAndSettle();
    expect(book.currentPage, 1);
    expect(book.inkStrokes, isEmpty);
  });

  testWidgets('S Pen ignores palm contact and recovers after cancellation', (
    tester,
  ) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    SharedPreferences.setMockInitialValues({});
    final book = Book(
      name: 'Leitura.txt',
      ext: 'txt',
      storageId: await storeTestDocument(
        tester,
        utf8.encode(List.filled(8000, 'texto').join(' ')),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ReaderPage(
          book: book,
          preferences: const AppPreferences(
            readerPageFlow: ReaderPageFlow.horizontal,
          ),
          onSave: () async {},
          onMinute: () {},
        ),
      ),
    );
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();

    final stylusModeButton = find.text(strings.stylusModeLabel);
    await tester.ensureVisible(stylusModeButton);
    await tester.tap(stylusModeButton);
    await tester.pumpAndSettle();

    expect(
      (tester.state(find.byType(ReaderPage)) as dynamic).activeTool,
      ReaderTool.textHighlight,
    );
    final tool = find.byTooltip(ReaderTool.ink.localizedLabel(strings));
    final toolTap = await tester.startGesture(tester.getCenter(tool), kind: PointerDeviceKind.stylus);
    await toolTap.up();
    await tester.pumpAndSettle();
    final pageRect = tester.getRect(find.byType(PageView));
    final start = pageRect.center;
    final first = await tester.startGesture(
      start,
      kind: PointerDeviceKind.stylus,
    );
    await first.moveBy(const Offset(30, 5));
    await first.cancel();
    expect(book.inkStrokes, isEmpty);
    final palm = await tester.startGesture(start + const Offset(40, 50));
    final pen = await tester.startGesture(
      start,
      kind: PointerDeviceKind.stylus,
    );
    await tester.pump();
    await palm.up();
    await tester.tapAt(start + const Offset(70, 20));
    await pen.moveBy(const Offset(50, 15));
    await pen.up();
    await tester.pumpAndSettle();
    expect(book.currentPage, isNot(2));
    expect(book.inkStrokes.single.points.length, 2);
    expect(book.inkStrokes.single.page, 0);
    final saved = InkStroke.fromJson(book.inkStrokes.single.toJson());
    expect(saved.widthFactors, book.inkStrokes.single.widthFactors);
    expect(saved.points, book.inkStrokes.single.points);

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    expect(find.text(strings.penDiagnostics), findsNothing);
    await tester.tapAt(const Offset(1, 1));
    await tester.pumpAndSettle();
  });

  testWidgets('S Pen erases in the air then returns to ink', (tester) async {
    SharedPreferences.setMockInitialValues({
      'readcon_stylus_highlighter': true,
    });
    final book = Book(
      name: 'Leitura.txt',
      ext: 'txt',
      storageId: await storeTestDocument(
        tester,
        utf8.encode('Texto para apagar uma marcação.'),
      ),
      inkStrokes: [
        InkStroke(page: 0, points: const [Offset(.3, .5), Offset(.7, .5)]),
      ],
      markups: [
        BookMarkup(
          page: 0,
          kind: 'line',
          points: const [Offset(.5, .3), Offset(.5, .7)],
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ReaderPage(book: book, onSave: () async {}, onMinute: () {}),
      ),
    );
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();

    final readerArea = tester.getRect(find.byType(ListView).first);
    final start = Offset(
      readerArea.left + readerArea.width * .5,
      readerArea.top + readerArea.height * .4,
    );
    final end = Offset(
      readerArea.left + readerArea.width * .5,
      readerArea.top + readerArea.height * .6,
    );
    final dynamic state = tester.state(find.byType(ReaderPage));
    expect(state.stylusMode, isTrue);
    state.penHover.observe('pointerrawupdate', -1, 1, 0.0, start.dx, start.dy);
    state.penHover.observe('pointermove', -1, 1, 0.0, start.dx, start.dy);
    await tester.pump();
    expect(state.penHover.tracking, isTrue);
    state.penHover.observe('pointermove', -1, 1, 0.0, end.dx, end.dy);
    await tester.pump();
    state.penHover.observe('pointermove', -1, 0, 0.0, end.dx, end.dy);
    expect(state.penHover.tracking, isFalse);
    await tester.pumpAndSettle();
    expect(book.inkStrokes, isEmpty);
    expect(book.markups, isEmpty);

    expect(state.activeTool, ReaderTool.textHighlight);
    final ink = find.byTooltip(
      ReaderTool.ink.localizedLabel(lookupAppLocalizations(const Locale('pt'))),
    );
    final chooseInk = await tester.startGesture(
      tester.getCenter(ink),
      kind: PointerDeviceKind.stylus,
    );
    await chooseInk.up();
    await tester.pumpAndSettle();
    state.penHover.observe('pointerdown', 0, 1, .5, start.dx, start.dy);
    final normal = await tester.startGesture(
      start,
      kind: PointerDeviceKind.stylus,
    );
    await normal.moveTo(end);
    await normal.up();
    await tester.pumpAndSettle();
    expect(book.inkStrokes, hasLength(1));
  });

  testWidgets('vertical eraser crosses a virtual page and undo restores both sides',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final strings = lookupAppLocalizations(const Locale('pt'));
    final book = Book(
      name: 'Leitura.txt',
      ext: 'txt',
      storageId: await storeTestDocument(tester, utf8.encode('Uma linha de texto.\n' * 150)),
      inkStrokes: [
        InkStroke(page: 0, points: const [Offset(.3, .88), Offset(.7, .88)]),
        InkStroke(page: 1, points: const [Offset(.3, .12), Offset(.7, .12)]),
      ],
    );
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('pt'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ReaderPage(book: book, onSave: () async {}, onMinute: () {}),
    ));
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(strings.annotationTools));
    await tester.pumpAndSettle();
    await chooseEraser(tester, strings);
    final view = find.byType(ListView).first;
    final rect = tester.getRect(view);
    tester.widget<ListView>(view).controller!.jumpTo(rect.height / 2);
    await tester.pumpAndSettle();
    final delta = Offset(0, rect.height * .23);
    await tester.dragFrom(rect.center - delta, delta * 2);
    await tester.pumpAndSettle();
    expect(book.inkStrokes, isEmpty);
    await tester.tap(find.text(strings.undo));
    await tester.pumpAndSettle();
    expect(book.inkStrokes.map((s) => s.page), [0, 1]);
  });

  testWidgets('switching to eraser at the pen tip preserves the stroke', (tester) async {
    SharedPreferences.setMockInitialValues({'readcon_stylus_highlighter': true});
    final book = Book(
      name: 'Leitura.txt',
      ext: 'txt',
      storageId: await storeTestDocument(tester, utf8.encode('Traço')),
      markups: [
        BookMarkup(page: 0, kind: 'line',
            points: const [Offset(.7, .2), Offset(.7, .8)]),
      ],
    );
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('pt'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ReaderPage(book: book, onSave: () async {}, onMinute: () {}),
    ));
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();
    // Reflowable books start in text highlighting mode. Choose handwriting.
    final ink = find.byTooltip(
      ReaderTool.ink.localizedLabel(lookupAppLocalizations(const Locale('pt'))),
    );
    final chooseInk = await tester.startGesture(
      tester.getCenter(ink), kind: PointerDeviceKind.stylus,
    );
    await chooseInk.up();
    await tester.pumpAndSettle();
    final area = tester.getRect(find.byType(ListView).first);
    Offset point(double x) => Offset(area.left + x * area.width, area.center.dy);
    final pen = TestPointer(41, PointerDeviceKind.stylus);
    const button = kPrimaryButton | kSecondaryStylusButton;
    tester.binding.handlePointerEvent(pen.down(point(.2), buttons: kPrimaryButton));
    tester.binding.handlePointerEvent(pen.move(point(.4), buttons: kPrimaryButton));
    tester.binding.handlePointerEvent(pen.move(point(.402), buttons: button));
    tester.binding.handlePointerEvent(pen.move(point(.8), buttons: button));
    tester.binding.handlePointerEvent(pen.up());
    await tester.pumpAndSettle();
    expect(book.inkStrokes, hasLength(1));
    expect(book.markups, isEmpty);
  });

  testWidgets('S Pen primary button activates the configured eraser', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final book = Book(
      name: 'Leitura.txt',
      ext: 'txt',
      storageId: await storeTestDocument(
        tester,
        utf8.encode('Texto para apagar uma marcação.'),
      ),
      inkStrokes: [
        InkStroke(page: 0, points: const [Offset(.3, .5), Offset(.7, .5)]),
      ],
      markups: [
        BookMarkup(
          page: 0,
          kind: 'line',
          points: const [Offset(.5, .3), Offset(.5, .7)],
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ReaderPage(book: book, onSave: () async {}, onMinute: () {}),
      ),
    );
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();

    final readerArea = tester.getRect(find.byType(ListView).first);
    final start = Offset(
      readerArea.left + readerArea.width * .5,
      readerArea.top + readerArea.height * .4,
    );
    final end = Offset(
      readerArea.left + readerArea.width * .5,
      readerArea.top + readerArea.height * .6,
    );
    final pointer = TestPointer(31, PointerDeviceKind.stylus);
    tester.binding.handlePointerEvent(
      pointer.down(start, buttons: kPrimaryButton),
    );
    tester.binding.handlePointerEvent(
      pointer.move(
        Offset(start.dx, (start.dy + end.dy) / 2),
        buttons: kPrimaryButton | kSecondaryStylusButton,
      ),
    );
    tester.binding.handlePointerEvent(
      pointer.move(end, buttons: kPrimaryButton | kSecondaryStylusButton),
    );
    tester.binding.handlePointerEvent(pointer.up());
    await tester.pumpAndSettle();

    expect(book.inkStrokes, isEmpty);
    expect(book.markups, isEmpty);
  });

  for (final background in [ReaderBackground.paper, ReaderBackground.night]) {
    testWidgets('selection search contrasts with $background and its menu', (tester) async {
      final strings = lookupAppLocalizations(const Locale('pt'));
      SharedPreferences.setMockInitialValues({});
      final book = Book(
        name: 'Leitura.txt',
        ext: 'txt',
        storageId: await storeTestDocument(tester, utf8.encode('Uma palavra')),
      );
      final theme = ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xff185d9b),
          brightness: background == ReaderBackground.paper
              ? Brightness.dark
              : Brightness.light,
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          locale: const Locale('pt'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ReaderPage(
            book: book,
            preferences: AppPreferences(readerBackground: background),
            onSave: () async {},
            onMinute: () {},
          ),
        ),
      );
      await waitForReaderDocument(tester, book);
      await tester.pumpAndSettle();
      tester.widget<SelectableText>(find.byType(SelectableText).first).onSelectionChanged!(
        const TextSelection(baseOffset: 4, extentOffset: 11),
        SelectionChangedCause.longPress,
      );
      await tester.pumpAndSettle();
      final button = find.text(strings.externalSearch);
      expect(tester.widget<Text>(button).style?.color, background.foreground);
      final bar = tester.widget<Scaffold>(find.byType(Scaffold)).bottomNavigationBar!;
      final progress = find.descendant(
        of: find.byWidget(bar),
        matching: find.byWidgetPredicate((w) => w is Text && (w.data?.endsWith('%') ?? false)),
      );
      expect(tester.widget<Text>(progress).style?.color, background.foreground);
      final icon = find.descendant(
        of: find.byType(PopupMenuButton<ReaderTool>),
        matching: find.byIcon(Icons.search),
      );
      expect(tester.widget<Icon>(icon).color, background.foreground);
      await tester.tap(button);
      await tester.pumpAndSettle();
      for (final tool in externalSearchActions) {
        final label = find.text(tool.localizedLabel(strings));
        expect(tester.widget<Text>(label).style?.color, theme.colorScheme.onSurface);
      }
    });
  }

  testWidgets(
    'search waits for a provider and uses the complete final selection',
    (tester) async {
      final strings = lookupAppLocalizations(const Locale('pt'));
      SharedPreferences.setMockInitialValues({});
      const channel = MethodChannel('plugins.flutter.io/url_launcher');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final searches = <Uri>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        searches.add(Uri.parse(call.arguments['url'] as String));
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      const content = 'Texto com acentos, preço & prazo?';
      final book = Book(
        name: 'Leitura.txt',
        ext: 'txt',
        storageId: await storeTestDocument(tester, utf8.encode(content)),
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('pt'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ReaderPage(book: book, onSave: () async {}, onMinute: () {}),
        ),
      );
      await waitForReaderDocument(tester, book);
      await tester.pumpAndSettle();

      final menu = find.text(strings.externalSearch);
      expect(menu, findsNothing);
      final select = tester
          .widget<SelectableText>(find.byType(SelectableText).first)
          .onSelectionChanged!;
      final rect = tester.getRect(find.byType(SelectableText).first);
      await tester.longPressAt(rect.topLeft + const Offset(12, 12));
      await tester.pump(const Duration(seconds: 1));
      expect(menu, findsOneWidget);
      select(
        TextSelection(baseOffset: content.length, extentOffset: 0),
        SelectionChangedCause.drag,
      );
      await tester.pump(const Duration(seconds: 1));
      expect(searches, isEmpty);
      await tester.tap(menu);
      await tester.pumpAndSettle();
      expect(searches, isEmpty);
      await tester.tap(find.text(strings.toolSearchWithGoogle));
      await tester.pumpAndSettle();
      expect(searches.single.host, 'www.google.com');
      expect(searches.single.queryParameters['q'], content);

      select(
        const TextSelection(baseOffset: 6, extentOffset: 17),
        SelectionChangedCause.drag,
      );
      await tester.pump(const Duration(seconds: 1));
      expect(searches, hasLength(1));
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.toolSearchWithChatGpt));
      await tester.pumpAndSettle();
      expect(searches, hasLength(2));
      expect(searches.last.host, 'chatgpt.com');
      expect(searches.last.queryParameters['q'], content.substring(6, 17));
      select(
        const TextSelection.collapsed(offset: 0),
        SelectionChangedCause.tap,
      );
      await tester.pumpAndSettle();
      expect(menu, findsNothing);
    },
  );

  testWidgets('text selection exposes the highlight action', (tester) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    SharedPreferences.setMockInitialValues({});
    final book = Book(
      name: 'Leitura.txt',
      ext: 'txt',
      storageId: await storeTestDocument(
        tester,
        utf8.encode('Texto selecionável para realçar.'),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ReaderPage(book: book, onSave: () async {}, onMinute: () {}),
      ),
    );
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(strings.annotationTools));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(strings.toolSelectText),
      160,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text(strings.toolSelectText));
    await tester.pumpAndSettle();

    final text = find.byType(SelectableText).first;
    final textRect = tester.getRect(text);
    await tester.longPressAt(textRect.topLeft + const Offset(12, 12));
    await tester.pumpAndSettle();

    expect(find.text(strings.highlight), findsOneWidget);
    await tester.tap(find.text(strings.highlight));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Adicionar nota'), findsOneWidget);
    expect(book.highlights, hasLength(1));
    expect(book.highlights.single.quote, 'Texto');
  });

  for (final kind in [PointerDeviceKind.touch, PointerDeviceKind.stylus]) {
    testWidgets('text highlighter in pen mode selects text with $kind', (
      tester,
    ) async {
      final strings = lookupAppLocalizations(const Locale('pt'));
      SharedPreferences.setMockInitialValues({});
      final book = Book(
        name: 'Leitura.txt',
        ext: 'txt',
        storageId: await storeTestDocument(
          tester,
          utf8.encode('Texto selecionável para realçar.'),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('pt'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ReaderPage(
            book: book,
            preferences: const AppPreferences(
              favoriteReaderTools: ['textHighlight'],
            ),
            onSave: () async {},
            onMinute: () {},
          ),
        ),
      );
      await waitForReaderDocument(tester, book);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byTooltip(ReaderTool.textHighlight.localizedLabel(strings)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.stylusModeLabel).last);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check_box), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      final text = find.byType(SelectableText).first;
      final gesture = await tester.startGesture(
        tester.getRect(text).topLeft + const Offset(12, 12),
        kind: kind,
      );
      await tester.pump(const Duration(seconds: 1));
      expect(book.highlights, isEmpty);
      await gesture.moveBy(const Offset(70, 0));
      await gesture.up();
      expect(book.inkStrokes, isEmpty);
      await tester.pump();
      if (kind == PointerDeviceKind.touch) {
        expect(book.highlights, isEmpty);
        return;
      }
      expect(book.highlights, hasLength(1));
      await tester.pumpAndSettle();

      expect(book.highlights, hasLength(1));
      expect(book.highlights.single.quote, isNotEmpty);
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        (tester.state(find.byType(ReaderPage)) as dynamic).selectedText,
        isEmpty,
      );
    });
  }

  testWidgets('text balloon is the only text insertion tool', (tester) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    SharedPreferences.setMockInitialValues({});
    final book = Book(
      name: 'Leitura.txt',
      ext: 'txt',
      storageId: await storeTestDocument(
        tester,
        utf8.encode('Texto curto para testar inserção.'),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ReaderPage(
          book: book,
          preferences: const AppPreferences(
            readerPageFlow: ReaderPageFlow.horizontal,
          ),
          onSave: () async {},
          onMinute: () {},
        ),
      ),
    );
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();

    expect(find.text(strings.insertText), findsNothing);
    await tester.tap(find.byTooltip(strings.annotationTools));
    await tester.pumpAndSettle();
    final calloutLabel = ReaderTool.callout.localizedLabel(strings);
    await tester.scrollUntilVisible(
      find.text(calloutLabel),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text(calloutLabel));
    await tester.pumpAndSettle();
    await tester.tapAt(
      tester.getRect(find.byType(SelectableText).first).center,
    );
    await tester.pumpAndSettle();

    final input = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    expect(input, findsOneWidget);
    expect(tester.testTextInput.isVisible, isFalse);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, strings.saveButton),
          )
          .onPressed,
      isNull,
    );
    await tester.enterText(input, 'Balão editável');
    await tester.pump();
    await tester.tapAt(const Offset(2, 2));
    await tester.pumpAndSettle();
    expect(find.text('Balão editável'), findsOneWidget);
    await tester.tap(find.text(strings.saveButton));
    await tester.pumpAndSettle();

    expect(book.markups, hasLength(1));
    expect(book.markups.single.kind, ReaderTool.callout.name);
    expect(book.markups.single.text, 'Balão editável');
  });

  testWidgets('callout can be selected, edited, resized and rotated', (
    tester,
  ) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    SharedPreferences.setMockInitialValues({});
    final callout = BookMarkup(
      page: 0,
      kind: ReaderTool.callout.name,
      points: const [Offset(.1, .1)],
      text: 'Balão original',
    );
    final book = Book(
      name: 'Leitura.txt',
      ext: 'txt',
      storageId: await storeTestDocument(
        tester,
        utf8.encode('Texto para edição do balão.'),
      ),
      markups: [callout],
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ReaderPage(
          book: book,
          preferences: const AppPreferences(
            readerPageFlow: ReaderPageFlow.vertical,
          ),
          onSave: () async {},
          onMinute: () {},
        ),
      ),
    );
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();

    final calloutTarget = find.byKey(ValueKey('callout-markup-${callout.id}'));
    await tester.tap(calloutTarget);
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
    final editCallout = find.byKey(ValueKey('edit-callout-${callout.id}'));
    expect(editCallout, findsOneWidget);
    await tester.tap(editCallout);
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);

    final content = find.byType(TextFormField).first;
    await tester.enterText(content, 'Balão alterado');
    await tester.pump();
    expect(find.text('Balão alterado'), findsOneWidget);
    expect(book.markups.single.text, 'Balão original');
    final sliders = find.byType(Slider);
    await tester.drag(sliders.at(0), const Offset(50, 0));
    await tester.drag(sliders.at(1), const Offset(45, 0));
    await tester.tap(find.text(strings.saveButton));
    await tester.pumpAndSettle();

    expect(book.markups.single.text, 'Balão alterado');
    expect(book.markups.single.fontSize, greaterThan(13));
    expect(book.markups.single.rotation, isNot(0));
  });

  testWidgets('callout preview stays out of lifecycle saves and cancels cleanly', (
    tester,
  ) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    SharedPreferences.setMockInitialValues({});
    final callout = BookMarkup(
      page: 0,
      kind: ReaderTool.callout.name,
      points: const [Offset(.1, .1)],
      text: 'Balão original',
    );
    String? persisted;
    final book = Book(
      name: 'Leitura.txt',
      ext: 'txt',
      storageId: await storeTestDocument(
        tester,
        utf8.encode('Texto para cancelar a edição.'),
      ),
      markups: [callout],
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ReaderPage(
          book: book,
          onSave: () async { persisted = jsonEncode(book.toJson()); },
          onMinute: () {},
        ),
      ),
    );
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(ValueKey('callout-markup-${callout.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey('edit-callout-${callout.id}')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'Prévia temporária',
    );
    await tester.pump();

    expect(find.text('Prévia temporária'), findsOneWidget);
    expect(book.markups.single.text, 'Balão original');
    final dynamic reader = tester.state(find.byType(ReaderPage));
    reader.didChangeAppLifecycleState(AppLifecycleState.paused);
    await tester.pump();
    reader.didChangeAppLifecycleState(AppLifecycleState.resumed);
    expect(jsonDecode(persisted!)['markups'].single['text'], 'Balão original');
    await tester.tap(find.text(strings.cancel));
    await tester.pumpAndSettle();
    expect(book.markups.single.text, 'Balão original');
  });

  testWidgets('inserted text can be edited and its field fits the text', (
    tester,
  ) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    SharedPreferences.setMockInitialValues({});
    final annotation = BookTextAnnotation(
      page: 0,
      pageWidth: 400,
      pageHeight: 800,
      x: 20,
      y: 30,
      width: 280,
      fontSize: 18,
      text: 'Texto original',
    );
    final book = Book(
      name: 'Leitura.txt',
      ext: 'txt',
      storageId: await storeTestDocument(
        tester,
        utf8.encode('Página para editar a anotação.'),
      ),
      textAnnotations: [annotation],
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ReaderPage(
          book: book,
          preferences: const AppPreferences(
            readerPageFlow: ReaderPageFlow.horizontal,
          ),
          onSave: () async {},
          onMinute: () {},
        ),
      ),
    );
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();

    final annotationBox = tester.getRect(
      find.byKey(const ValueKey('text-annotation-0')),
    );
    expect(annotationBox.width, lessThan(200));
    final originalText = find.text('Texto original');
    await tester.tap(originalText);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(originalText);
    await tester.pumpAndSettle();

    final input = find.byType(TextField).first;
    await tester.enterText(input, 'Texto atualizado');
    await tester.drag(find.byType(Slider), const Offset(60, 0));
    await tester.tap(find.text(strings.saveButton));
    await tester.pumpAndSettle();

    expect(book.textAnnotations.single.text, 'Texto atualizado');
    expect(book.textAnnotations.single.fontSize, greaterThan(18));
  });

  testWidgets('free highlighter uses the user-selected markup color', (
    tester,
  ) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    SharedPreferences.setMockInitialValues({});
    const markupColor = 0xffe91e63;
    final book = Book(
      name: 'Leitura.txt',
      ext: 'txt',
      storageId: await storeTestDocument(
        tester,
        utf8.encode('Texto para destacar.'),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ReaderPage(
          book: book,
          preferences: const AppPreferences(readerMarkupColor: markupColor),
          onSave: () async {},
          onMinute: () {},
        ),
      ),
    );
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(strings.annotationTools));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ReaderTool.highlighter.localizedLabel(strings)));
    await tester.pumpAndSettle();

    final area = tester.getRect(find.byType(ListView).first);
    await tester.dragFrom(
      Offset(area.left + area.width * .3, area.top + area.height * .4),
      Offset(area.width * .3, 0),
    );
    await tester.pumpAndSettle();

    expect(book.markups, hasLength(1));
    expect(book.markups.single.kind, 'highlighter');
    expect(book.markups.single.color, markupColor);
  });

  testWidgets('triangle tool creates triangular geometry', (tester) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    SharedPreferences.setMockInitialValues({});
    final book = Book(
      name: 'Leitura.txt',
      ext: 'txt',
      storageId: await storeTestDocument(
        tester,
        utf8.encode('Texto para desenhar um triângulo.'),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ReaderPage(book: book, onSave: () async {}, onMinute: () {}),
      ),
    );
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(strings.annotationTools));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(ReaderTool.polygon.localizedLabel(strings)),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.text(ReaderTool.polygon.localizedLabel(strings)),
    );
    await tester.tap(find.text(ReaderTool.polygon.localizedLabel(strings)));
    await tester.pumpAndSettle();

    final area = tester.getRect(find.byType(ListView).first);
    final start = Offset(
      area.left + area.width * .25,
      area.top + area.height * .3,
    );
    final end = Offset(
      area.left + area.width * .75,
      area.top + area.height * .7,
    );
    await tester.dragFrom(start, end - start);
    await tester.pumpAndSettle();

    final points = book.markups.single.points;
    expect(book.markups.single.kind, 'polygon');
    expect(points, hasLength(4));
    expect(points.first.dx, (points[1].dx + points[2].dx) / 2);
    expect(points[1].dy, points[2].dy);
    expect(points[1].dx, greaterThan(points[2].dx));
  });

  testWidgets('laser follows just the current tip and leaves no markup', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final strings = lookupAppLocalizations(const Locale('pt'));
    final book = Book(
      name: 'Laser.txt',
      ext: 'txt',
      storageId: await storeTestDocument(tester, utf8.encode('Laser')),
    );
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('pt'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ReaderPage(
        book: book,
        preferences: const AppPreferences(favoriteReaderTools: ['laserPointer']),
        onSave: () async {},
        onMinute: () {},
      ),
    ));
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();
    final laser = find.byTooltip(strings.toolLaserPointer);
    await tester.ensureVisible(laser);
    await tester.tap(laser);
    await tester.pumpAndSettle();
    final dynamic state = tester.state(find.byType(ReaderPage));
    final area = tester.getRect(find.byType(ListView).first);
    final gesture = await tester.startGesture(area.center);
    for (final fraction in [.25, .75]) {
      await gesture.moveTo(Offset(area.left + area.width * fraction, area.center.dy));
      await tester.pump();
      final points = state.activeMarkupPoints as List<Offset>;
      expect(points, hasLength(1));
      expect(points.single.dx, closeTo(fraction, .01));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(state.activeMarkupPoints, isNull);
    expect(book.markups, isEmpty);
    expect(book.inkStrokes, isEmpty);
  });

  testWidgets('polyline simplifies a dragged path into line segments', (
    tester,
  ) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    SharedPreferences.setMockInitialValues({});
    final book = Book(
      name: 'Leitura.txt',
      ext: 'txt',
      storageId: await storeTestDocument(
        tester,
        utf8.encode('Texto para desenhar uma polilinha.'),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ReaderPage(book: book, onSave: () async {}, onMinute: () {}),
      ),
    );
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(strings.annotationTools));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(ReaderTool.polyLine.localizedLabel(strings)),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.text(ReaderTool.polyLine.localizedLabel(strings)),
    );
    await tester.tap(find.text(ReaderTool.polyLine.localizedLabel(strings)));
    await tester.pumpAndSettle();

    final area = tester.getRect(find.byType(ListView).first);
    final start = Offset(area.left + 30, area.top + 60);
    final gesture = await tester.startGesture(start);
    await gesture.moveTo(start + const Offset(30, 0));
    await gesture.moveTo(start + const Offset(60, 0));
    await gesture.moveTo(start + const Offset(60, 40));
    await gesture.moveTo(start + const Offset(60, 80));
    await gesture.moveTo(start + const Offset(100, 80));
    await gesture.moveTo(start + const Offset(140, 80));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(book.markups, hasLength(1));
    expect(book.markups.single.kind, 'polyLine');
    expect(book.markups.single.points.length, lessThan(7));
    expect(book.markups.single.points.length, greaterThanOrEqualTo(3));
  });

  testWidgets('eraser removes all objects crossed by its drag', (tester) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    SharedPreferences.setMockInitialValues({});
    final book = Book(
      name: 'Leitura.txt',
      ext: 'txt',
      storageId: await storeTestDocument(
        tester,
        utf8.encode('Texto para apagar uma marcação.'),
      ),
      inkStrokes: [
        InkStroke(page: 0, points: const [Offset(.3, .5), Offset(.7, .5)]),
      ],
      markups: [
        BookMarkup(
          page: 0,
          kind: 'line',
          points: const [Offset(.5, .4), Offset(.5, .6)],
        ),
      ],
    );
    // The apex is at the center of the reader, away from the diagonal.
    book.markups.add(
      BookMarkup(
        page: 0,
        kind: 'polygon',
        points: const [Offset(.25, .5), Offset(.75, .9)],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ReaderPage(book: book, onSave: () async {}, onMinute: () {}),
      ),
    );
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(strings.annotationTools));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(ReaderTool.eraserSelect.localizedLabel(strings)),
      160,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.text(ReaderTool.eraserSelect.localizedLabel(strings)),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.text(ReaderTool.eraserSelect.localizedLabel(strings)),
    );
    await tester.pumpAndSettle();

    final readerArea = tester.getRect(find.byType(ListView).first);
    final center = Offset(readerArea.width / 2, readerArea.height / 2);
    book.images.add(
      BookImage(
        name: 'image.png',
        page: 0,
        x: center.dx - 20,
        y: readerArea.height - center.dy - 20,
        width: 40,
        height: 40,
        data: base64Encode([1]),
      ),
    );
    book.textAnnotations.add(
      BookTextAnnotation(
        page: 0,
        pageWidth: readerArea.width,
        pageHeight: readerArea.height,
        x: center.dx - 30,
        y: center.dy - 12,
        width: 100,
        fontSize: 24,
        text: 'texto',
      ),
    );
    book.highlights.add(
      BookHighlight(
        start: 0,
        end: 5,
        quote: 'texto',
        pdfBoxes: [
          PdfHighlightBox(
            page: 0,
            pageWidth: readerArea.width,
            pageHeight: readerArea.height,
            left: center.dx - 20,
            bottom: readerArea.height - center.dy - 10,
            right: center.dx + 20,
            top: readerArea.height - center.dy + 10,
          ),
        ],
      ),
    );
    final start = readerArea.topLeft + center + const Offset(0, -30);
    final end = readerArea.topLeft + center + const Offset(0, 30);
    final preview = await tester.startGesture(start);
    await preview.moveTo(end);
    await tester.pump();
    expect(find.text('texto'), findsNothing);
    expect(book.textAnnotations, hasLength(1));
    await preview.cancel();
    await tester.pump();
    expect(find.text('texto'), findsOneWidget);
    expect(book.markups, hasLength(2));
    await tester.dragFrom(start, end - start);
    await tester.pumpAndSettle();

    expect(book.inkStrokes, isEmpty);
    expect(book.markups, isEmpty);
    expect(book.images, isEmpty);
    expect(book.textAnnotations, isEmpty);
    expect(book.highlights, isEmpty);
    final other = BookMarkup(
      page: 0,
      kind: 'line',
      points: const [Offset(.1, .1), Offset(.2, .2)],
    );
    book.markups.add(other);
    final dynamic state = tester.state(find.byType(ReaderPage));
    state.selectedMarkupIndex = 0;
    await tester.tap(find.text(strings.undo));
    await tester.pumpAndSettle();
    expect(book.inkStrokes, hasLength(1));
    expect(book.markups, hasLength(3));
    expect(book.markups[state.selectedMarkupIndex as int], same(other));
    expect(book.textAnnotations, hasLength(1));
    expect(book.images, hasLength(1));
    expect(book.highlights, hasLength(1));
  });

  testWidgets(
    'saved handwriting is grouped, searchable and confirmed before removal',
    (tester) async {
      final strings = lookupAppLocalizations(const Locale('pt'));
      SharedPreferences.setMockInitialValues({});
      final book = Book(
        name: 'Notas.txt',
        ext: 'txt',
        storageId: await storeTestDocument(
          tester,
          utf8.encode('Texto para anotar.'),
        ),
        inkStrokes: List.generate(
          84,
          (i) => InkStroke(page: 0, points: const [Offset(.4, .5)]),
        ),
        bookmarks: [0],
        highlights: [
          BookHighlight(start: 0, end: 5, quote: 'Texto', note: 'Lembrete'),
        ],
      );
      var saves = 0;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('pt'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ReaderPage(
            book: book,
            onSave: () async {
              saves++;
            },
            onMinute: () {},
          ),
        ),
      );
      await waitForReaderDocument(tester, book);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(strings.savedMarkups));
      await tester.pumpAndSettle();
      expect(find.textContaining('84 traços'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Lembrete');
      await tester.pumpAndSettle();
      expect(find.textContaining('84 traços'), findsNothing);
      await tester.enterText(find.byType(TextField), '');
      await tester.pumpAndSettle();
      await tester.longPress(find.textContaining('84 traços'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Lembrete'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.delete));
      await tester.pumpAndSettle();
      expect(book.inkStrokes, hasLength(84));
      final before = saves;
      await tester.tap(find.text(strings.deleteButton));
      await tester.pumpAndSettle();
      expect(book.inkStrokes, isEmpty);
      expect(book.highlights, isEmpty);
      expect(book.bookmarks, [0]);
      expect(saves, before + 1);
      await tester.tap(find.text(strings.undo));
      await tester.pumpAndSettle();
      expect(book.inkStrokes, hasLength(84));
      expect(book.highlights.single.note, 'Lembrete');
    },
  );

  testWidgets('reader saves a drawn shape markup', (tester) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    SharedPreferences.setMockInitialValues({});
    final book = Book(
      name: 'Leitura.txt',
      ext: 'txt',
      storageId: await storeTestDocument(
        tester,
        utf8.encode('Texto de teste para desenhar.'),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ReaderPage(book: book, onSave: () async {}, onMinute: () {}),
      ),
    );
    await waitForReaderDocument(tester, book);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(strings.annotationTools));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(ReaderTool.rectangle.localizedLabel(strings)),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.text(ReaderTool.rectangle.localizedLabel(strings)),
    );
    await tester.tap(find.text(ReaderTool.rectangle.localizedLabel(strings)));
    await tester.pumpAndSettle();
    await tester.dragFrom(const Offset(50, 160), const Offset(100, 100));
    await tester.pumpAndSettle();

    expect(book.markups, hasLength(1));
    expect(book.markups.single.kind, 'rectangle');
    expect(book.markups.single.points, hasLength(2));
  });

  test('ReadConTts forwards commands to flutter_tts plugin', () async {
    final calls = <MethodCall>[];
    const channel = MethodChannel('flutter_tts');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          if (call.method == 'speak') return 1;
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
    await tts.pause();
    await tts.resume('Capítulo um');
    await tts.stop();

    expect(
      calls.map((c) => c.method),
      containsAllInOrder([
        'awaitSpeakCompletion',
        'setSpeechRate',
        'awaitSpeakCompletion',
        'speak',
        'pause',
        'speak',
        'stop',
      ]),
    );
    final speakCall = calls.lastWhere((c) => c.method == 'speak');
    expect(speakCall.arguments, 'Capítulo um');
  });

  test('ReadConTts keeps a speech chunk pending while it is paused', () async {
    const channel = MethodChannel('flutter_tts');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async => 1);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    Future<void> sendNativeCall(String method) async {
      await messenger.handlePlatformMessage(
        channel.name,
        const StandardMethodCodec().encodeMethodCall(MethodCall(method)),
        null,
      );
    }

    final tts = ReadConTts();
    var speechCompleted = false;
    final speech = tts.speak('Capítulo um', waitForCompletion: true)
      ..then((_) => speechCompleted = true);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    await tts.pause();
    await sendNativeCall('speak.onCancel');
    await Future<void>.delayed(Duration.zero);

    expect(speechCompleted, isFalse);

    await tts.resume('Capítulo um');
    await sendNativeCall('speak.onContinue');
    await sendNativeCall('speak.onComplete');
    await speech;

    expect(speechCompleted, isTrue);
    await tts.stop();
  });
}
