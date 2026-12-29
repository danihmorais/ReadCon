import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'card_test_assets.dart';

import 'package:flutter/rendering.dart' show SelectedContent;
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readcon/main.dart';

Widget host(Widget home) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('pt'),
  home: home,
);

Future<void> openDeckGrid(WidgetTester tester) async {
  await tester.tap(
    find.byTooltip(lookupAppLocalizations(const Locale('pt')).cardGrid),
  );
  await tester.pumpAndSettle();
}

void main() {
  configureCardTests();
  testWidgets('folder search only opens matching scope including nested decks', (tester) async {
    final folder = FlashcardDeck(name: 'Course', type: 'folder');
    final child = FlashcardDeck(name: 'Module', type: 'folder', parentId: folder.id);
    for (final scoped in [false, true]) {
      final opened = <int>[];
      FlashcardDeck deferred(int i) {
        final deck = FlashcardDeck(
          name: 'Deck $i',
          parentId: i == 0 ? folder.id : i == 1 ? child.id : null,
          cards: List.generate(100, (j) => BookFlashcard(
            front: i == 1 && j == 99 ? 'needle' : 'front $j',
            back: 'answer',
          )),
        );
        final row = encodeLocalDeck(deck);
        return FlashcardDeck.deferred(jsonDecode(deck.header()), () {
          opened.add(i);
          return row;
        });
      }
      final decks = [folder, child, ...List.generate(50, deferred)];
      await tester.pumpWidget(host(FlashcardsPage(
        key: ValueKey(scoped), decks: decks, onSave: () async {},
        folder: scoped ? folder : null,
      )));
      await tester.pumpAndSettle();
      expect(opened, isEmpty);
      await tester.enterText(find.byType(TextField).first, 'needle');
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(find.text('Deck 1'), findsOneWidget);
      expect(opened, scoped ? [0, 1] : List.generate(50, (i) => i));
      // ignore: avoid_print
      print('RCBENCH search scoped=$scoped opened=${opened.length} cards=${opened.length * 100}');
    }
  });

  testWidgets('malformed inline media does not prevent studying a card', (tester) async {
    await tester.pumpWidget(host(const Scaffold(
      body: CardContent('<img src="damaged.png">', [
        FlashcardMedia(name: 'damaged.png', mimeType: 'image/png', data: '!!!'),
      ]),
    )));
    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.broken_image), findsOneWidget);
  });
  testWidgets('favorite and new filters count a shared card once', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final deck = FlashcardDeck(name: 'D', cards: [
      BookFlashcard(front: 'Q', back: 'A'),
    ]);
    final writes = <int>[];
    await tester.pumpWidget(host(FlashcardDeckPage(
      deck: deck,
      onSave: () async => fail('expected a single card write'),
      onReview: (_, index) async { writes.add(index); },
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Adicionar aos favoritos'));
    await tester.pumpAndSettle();
    expect(writes, [0]);
    expect(deck.cards.single.favorite, isTrue);
    await tester.tap(find.text('Estudar por nota'));
    await tester.pumpAndSettle();
    for (final id in [6, 0]) {
      final filter = find.byKey(ValueKey('rating-$id'));
      await tester.ensureVisible(filter);
      await tester.tap(filter);
      await tester.pumpAndSettle();
      expect(find.text('Revisar (1)'), findsOneWidget);
    }
  });

  testWidgets('Localizes built-in deck labels without changing stored names', (
    tester,
  ) async {
    final decks = [
      FlashcardDeck(name: 'Default'),
      FlashcardDeck(name: 'Inbox', id: 'readcon-inbox'),
      FlashcardDeck(name: 'English'),
    ];
    await tester.pumpWidget(
      host(FlashcardsPage(decks: decks, onSave: () async {})),
    );
    await tester.pumpAndSettle();
    expect(find.text('Padrão'), findsOneWidget);
    expect(find.text('Caixa de entrada'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    final inbox = tester.getCenter(find.byIcon(Icons.inbox_outlined));
    final inboxTile = find.widgetWithText(ListTile, 'Caixa de entrada');
    expect(tester.getRect(inboxTile).right - inbox.dx, closeTo(32, 0.5));
    final menus = find.descendant(
      of: find.byType(ListTile),
      matching: find.byIcon(Icons.more_vert),
    );
    expect(menus, findsNWidgets(2));
    for (final menu in [menus.first, menus.last]) {
      expect(tester.getCenter(menu).dx, closeTo(inbox.dx, 0.5));
    }
    expect(decks.map((deck) => deck.name), ['Default', 'Inbox', 'English']);
  });
  test('imports a checkpointed Anki collection with WAL header', () async {
    final original = await buildAnkiApkg([
      FlashcardDeck(
        name: 'WAL',
        cards: [BookFlashcard(front: 'Frente', back: 'Verso')],
      ),
    ]);
    final archive = ZipDecoder().decodeBytes(original);
    final db = Uint8List.fromList(
      archive.findFile('collection.anki2')!.content,
    );
    db[18] = db[19] = 2;
    final package = Archive()
      ..addFile(ArchiveFile('collection.anki2', db.length, db));
    final bytes = Uint8List.fromList(ZipEncoder().encode(package));
    final before = Uint8List.fromList(bytes);
    final decks = await parseAnkiApkg(bytes);
    expect(decks.single.cards.single.front, 'Frente');
    expect(decks.single.cards.single.back, 'Verso');
    expect(bytes, orderedEquals(before));
  });
  testWidgets('creates a folder directly from the flashcard library', (
    tester,
  ) async {
    final decks = <FlashcardDeck>[];
    final strings = lookupAppLocalizations(const Locale('pt'));
    await tester.pumpWidget(
      host(FlashcardsPage(decks: decks, onSave: () async {})),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(strings.newFolder));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, strings.uiFolderName),
      'Direito',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.createButton));
    await tester.pumpAndSettle();
    expect(decks.where((d) => d.folder).single.name, 'Direito');
  });

  testWidgets('APKG and JSON actions share the transfer menu', (tester) async {
    await tester.pumpWidget(
      host(FlashcardsPage(decks: [], onSave: () async {})),
    );
    await tester.pumpAndSettle();
    final strings = lookupAppLocalizations(const Locale('pt'));
    expect(find.text(strings.newDeck), findsOneWidget);
    expect(find.textContaining('(.json)'), findsNothing);
    expect(find.text(strings.importAnkiShort), findsNothing);
    await tester.tap(find.byTooltip(strings.transfer));
    await tester.pumpAndSettle();
    expect(find.text(strings.importAnkiPackage), findsOneWidget);
    expect(find.text(strings.exportAnkiPackage), findsOneWidget);
    expect(find.text(strings.importFlashcards), findsOneWidget);
    expect(find.text(strings.exportFlashcards), findsOneWidget);
    expect(find.textContaining('(.json)'), findsNothing);
    expect(find.textContaining('todos os arquivos'), findsNothing);
    await tester.tapAt(const Offset(12, 500));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.newDeck));
    await tester.pumpAndSettle();
    expect(find.text(strings.newDeck), findsWidgets);
    expect(find.text(strings.importAnkiShort), findsNothing);
    expect(find.text(strings.importAnkiPackage), findsNothing);
  });
  testWidgets(
    'grid edits all filtered cards, copies and deletes in one save per action',
    (tester) async {
      final deck = FlashcardDeck(
        name: 'A',
        cards: List.generate(
          155,
          (i) => BookFlashcard(
            front: 'item $i',
            back: 'B',
            tags: [i < 150 ? 'alvo' : 'outros'],
          ),
        ),
      );
      var saves = 0;
      await tester.pumpWidget(
        host(
          FlashcardDeckPage(
            deck: deck,
            onSave: () async {
              saves++;
            },
          ),
        ),
      );
      await openDeckGrid(tester);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'alvo');
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.more_vert).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Adicionar tags'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'nova');
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
      expect(deck.cards.where((c) => c.tags.contains('nova')).length, 150);
      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.more_vert).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Copiar'));
      await tester.pumpAndSettle();
      expect(deck.cards.length, 305);
      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Excluir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
      expect(deck.cards.length, 5);
      expect(saves, 3);
    },
  );
  testWidgets('hiding during a favorite write saves a paused session', (tester) async {
    final card = BookFlashcard(front: 'Q', back: 'A');
    final deck = FlashcardDeck(name: 'D', cards: [card]);
    final run = StudyRun([StudyTarget(deck, card.id)]);
    final saving = Completer<void>();
    String? saved;
    await tester.pumpWidget(host(StudyPage(
      deck: deck,
      run: run,
      onSave: () => saving.future,
      checkpoint: (data) async { saved = data; },
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Adicionar aos favoritos'));
    expect(card.favorite, isTrue);
    for (final state in [
      AppLifecycleState.inactive, AppLifecycleState.hidden,
      AppLifecycleState.inactive, AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    saving.complete();
    await tester.pumpAndSettle();
    expect(run.paused, isTrue);
    expect(StudyRun.restore(saved, [deck])?.paused, isTrue);
  });

  testWidgets('study search buttons stay visible and require a selection', (
    tester,
  ) async {
    final strings = lookupAppLocalizations(const Locale('pt'));
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final searches = <Uri>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      searches.add(Uri.parse(call.arguments['url'] as String));
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    const query = 'preço & prazo';
    final card = BookFlashcard(front: 'Qual o $query?', back: 'Resposta');
    final deck = FlashcardDeck(name: 'D', cards: [card]);
    await tester.pumpWidget(host(StudyPage(
      deck: deck,
      run: StudyRun([StudyTarget(deck, card.id)]),
      onSave: () async {},
    )));
    await tester.pumpAndSettle();
    final google = find.text(strings.toolSearchWithGoogle);
    final chatGpt = find.text(strings.toolSearchWithChatGpt);
    expect(google, findsOneWidget);
    expect(chatGpt, findsOneWidget);
    await tester.tap(google);
    await tester.pumpAndSettle();
    expect(find.text(strings.emptySearchQuery), findsOneWidget);
    expect(searches, isEmpty);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();

    final select = tester.widget<SelectionArea>(find.byType(SelectionArea))
        .onSelectionChanged!;
    select(SelectedContent(plainText: 'preço'));
    select(SelectedContent(plainText: ' $query '));
    await tester.pumpAndSettle();
    expect(searches, isEmpty);
    await tester.tap(chatGpt);
    await tester.pumpAndSettle();
    expect(searches.single.host, 'chatgpt.com');
    expect(searches.single.queryParameters['q'], query);

    await tester.tap(find.text(strings.showAnswer));
    await tester.pumpAndSettle();
    await tester.tap(chatGpt);
    await tester.pumpAndSettle();
    expect(find.text(strings.emptySearchQuery), findsOneWidget);
    expect(searches, hasLength(1));
  });

  testWidgets('landscape study keeps search available beside the progress controls',
      (tester) async {
    tester.view.physicalSize = const Size(640, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final strings = lookupAppLocalizations(const Locale('pt'));
    final card = BookFlashcard(front: 'Rio', back: 'Água');
    final deck = FlashcardDeck(name: 'D', cards: [card]);
    await tester.pumpWidget(host(StudyPage(
      deck: deck,
      run: StudyRun([StudyTarget(deck, card.id)]),
      onSave: () async {},
    )));
    await tester.pumpAndSettle();
    for (final label in [strings.toolSearchWithGoogle, strings.toolSearchWithChatGpt]) {
      expect(find.byTooltip(label).hitTestable(), findsOneWidget);
    }
    expect(find.byType(CardContent).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('exercise answer selection can be searched without sending the card',
      (tester) async {
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final searches = <Uri>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      searches.add(Uri.parse(call.arguments['url'] as String));
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final card = BookFlashcard(
      front: 'Pergunta', back: 'Resposta', templateId: 'fields-v1',
      fields: {'@type:test': 'blank', 'test': 'Porto Alegre'},
    );
    final deck = FlashcardDeck(name: 'D', cards: [card]);
    await tester.pumpWidget(host(StudyPage(
      deck: deck,
      run: StudyRun([StudyTarget(deck, card.id)]),
      onSave: () async {},
    )));
    await tester.pumpAndSettle();
    final input = tester.widget<EditableText>(find.byType(EditableText)).controller;
    input.text = 'Porto Alegre';
    input.selection = const TextSelection(baseOffset: 5, extentOffset: 0);
    await tester.pump();
    await tester.tap(find.text(lookupAppLocalizations(const Locale('pt')).toolSearchWithGoogle));
    await tester.pumpAndSettle();
    expect(searches.single.queryParameters['q'], 'Porto');
  });

  testWidgets('centers the pause control and review counter together', (
    tester,
  ) async {
    final deck = FlashcardDeck(
      name: 'D',
      cards: [BookFlashcard(front: 'Q', back: 'A')],
    );
    await tester.pumpWidget(
      host(
        StudyPage(
          deck: deck,
          run: StudyRun([StudyTarget(deck, deck.cards.single.id)]),
          onSave: () async {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    final controls = find.byKey(const ValueKey('study-progress-controls'));
    final screenWidth = tester.getSize(find.byType(Scaffold).first).width;
    expect(tester.getCenter(controls).dx, closeTo(screenWidth / 2, 0.5));
    expect(
      find.descendant(of: controls, matching: find.byIcon(Icons.pause)),
      findsOneWidget,
    );
  });

  testWidgets('renders block elements on separate lines inside inline tags', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        Scaffold(
          body: CardContent(
            '<small><div>Primeiro bloco</div><div>Segundo bloco</div></small>',
            const [],
          ),
        ),
      ),
    );

    final first = find.text('Primeiro bloco', findRichText: true);
    final second = find.text('Segundo bloco', findRichText: true);
    expect(first, findsOneWidget);
    expect(second, findsOneWidget);
    expect(
      tester.getTopLeft(second).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(first).dy),
    );
    expect(
      tester.getTopLeft(second).dy - tester.getBottomLeft(first).dy,
      lessThanOrEqualTo(1),
    );
  });

  testWidgets('block tags break to the next line without paragraph spacing', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        Scaffold(
          body: CardContent(
            'Antes<small>Menor</small>Depois<div>Linha</div>Fim',
            const [],
          ),
        ),
      ),
    );

    final before = find.textContaining('Antes', findRichText: true);
    final small = find.text('Menor', findRichText: true);
    final after = find.textContaining('Depois', findRichText: true);
    final line = find.text('Linha', findRichText: true);
    final end = find.text('Fim', findRichText: true);
    expect(before, findsOneWidget);
    expect(small, findsOneWidget);
    expect(after, findsOneWidget);
    expect(line, findsOneWidget);
    expect(end, findsOneWidget);
    final ordered = [
      tester.getTopLeft(before).dy,
      tester.getTopLeft(small).dy,
      tester.getTopLeft(after).dy,
      tester.getTopLeft(line).dy,
      tester.getTopLeft(end).dy,
    ];
    for (var i = 1; i < ordered.length; i++) {
      expect(ordered[i], greaterThan(ordered[i - 1]));
      expect(ordered[i] - ordered[i - 1], lessThanOrEqualTo(24));
    }
  });

  testWidgets('inline formatting tags stay on the same line', (tester) async {
    await tester.pumpWidget(
      host(
        const Scaffold(
          body: CardContent(
            'A <b>negrito</b> <i>itálico</i> <span>texto</span>',
            [],
          ),
        ),
      ),
    );
    final line = find.textContaining('negrito', findRichText: true);
    expect(line, findsOneWidget);
    expect(find.textContaining('itálico', findRichText: true), findsOneWidget);
  });

  testWidgets('review reveals a rich answer and repeats an incorrect card', (
    tester,
  ) async {
    final d = FlashcardDeck(
      name: 'D',
      settings: {'repeat': true},
      cards: [BookFlashcard(front: '<i>A</i>', back: '<b>Bravo</b>')],
    );
    await tester.pumpWidget(host(StudyPage(deck: d, onSave: () async {})));
    await tester.pumpAndSettle();
    expect(find.textContaining('Bravo', findRichText: true), findsNothing);
    await tester.tap(find.text('Mostrar resposta'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Bravo', findRichText: true), findsOneWidget);
    await tester.tap(
      find.text(lookupAppLocalizations(const Locale('pt')).gradeAgain),
    );
    await tester.pumpAndSettle();
    expect(d.cards.single.reviewCount, 1);
    expect(find.text('Mostrar resposta'), findsOneWidget);
  });
  testWidgets(
    'a note updates the linked inverse and keeps its review history',
    (tester) async {
      final n = CardNote.read(null)..reverse = true;
      for (final f in n.fields) {
        f.value = '${f.name} 1';
      }
      final deck = FlashcardDeck(name: 'A', cards: n.generate([]));
      deck.cards.last.scheduleReview(FlashcardRating.good, DateTime.now());
      final id = deck.cards.last.id;
      await tester.pumpWidget(
        host(FlashcardDeckPage(deck: deck, onSave: () async {})),
      );
      await tester.tap(find.text('Termo 1').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'novo');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(deck.cards.first.front, 'novo');
      expect(deck.cards.last.back, 'novo');
      expect(deck.cards.last.id, id);
      expect(deck.cards.last.reviews.length, 1);
    },
  );
  test('import, move to a subfolder, format and export without losing Anki content', () async {
    final source = FlashcardDeck(
      name: 'Cards',
      cards: [
        BookFlashcard(
          front: 'Frente',
          back: 'Verso',
          tags: ['tag'],
          media: [
            const FlashcardMedia(
              name: 'a.png',
              mimeType: 'image/png',
              data: 'AAAA',
              side: 'back',
            ),
          ],
        ),
      ],
    );
    final imported = (await parseAnkiApkg(await buildAnkiApkg([source])))
        .single;
    final a = FlashcardDeck(name: 'A', type: 'folder');
    final b = FlashcardDeck(name: 'B', type: 'folder', parentId: a.id);
    imported.parentId = b.id;
    final editor = TextEditingController(text: imported.cards.single.front);
    editor.selection = const TextSelection(baseOffset: 0, extentOffset: 6);
    insertMarkup(editor, '<b>', '</b>');
    imported.cards.single.front = editor.text;
    editor.dispose();
    final result = importDeckPaths(
      await parseAnkiApkg(await buildAnkiApkg([a, b, imported])),
      [],
    );
    final deck = result.last;
    expect(deck.pathIn(result), 'A::B::Cards');
    final card = deck.cards.single;
    expect(card.front, '<b>Frente</b>');
    expect(card.back, contains('Verso'));
    expect(card.tags, ['tag']);
    expect(card.media.single.data, 'AAAA');
    expect(card.media.single.side, 'back');
  });
  testWidgets(
    'folder deletion promotes children and preserves their contents',
    (tester) async {
      final folder = FlashcardDeck(name: 'Folder', type: 'folder');
      final child = FlashcardDeck(
        name: 'Child',
        parentId: folder.id,
        cards: [BookFlashcard(front: 'x', back: 'y')],
      );
      final decks = [folder, child];
      await tester.pumpWidget(
        host(FlashcardsPage(decks: decks, onSave: () async {})),
      );
      await tester.pumpAndSettle();
      final menu = find.byType(PopupMenuButton<String>).first;
      await Scrollable.ensureVisible(tester.element(menu), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(menu.hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Excluir pasta'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(lookupAppLocalizations(const Locale('pt')).deleteButton),
      );
      await tester.pumpAndSettle();
      expect(decks.single.parentId, isNull);
      expect(child.cards.single.front, 'x');
    },
  );
}
