import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readcon/main.dart';

import 'card_library_test.dart' show host;

void main() {
  final s = lookupAppLocalizations(const Locale('pt'));
  testWidgets('alphabetical order mixes folders and decks by visible name', (
    t,
  ) async {
    final decks = [
      FlashcardDeck(name: 'Biologia', type: 'folder'),
      FlashcardDeck(name: 'Direito'),
      FlashcardDeck(name: 'Álgebra'),
    ];
    await t.pumpWidget(host(FlashcardsPage(decks: decks, onSave: () async {})));
    await t.pumpAndSettle();
    double top(String name) => t.getTopLeft(find.text(name)).dy;
    expect(top('Álgebra'), lessThan(top('Biologia')));
    expect(top('Biologia'), lessThan(top('Direito')));
  });

  testWidgets('hierarchical tags have a separate readable line', (t) async {
    final card = BookFlashcard(
      front: 'Pergunta',
      back: 'Resposta',
      tags: ['Curso::Direito::Civil'],
      suspended: true,
    );
    final deck = FlashcardDeck(name: 'Teste', cards: [card]);
    await t.pumpWidget(host(FlashcardDeckPage(deck: deck, onSave: () async {})));
    await t.pumpAndSettle();
    expect(find.text('Curso › Direito › Civil'), findsOneWidget);
    expect(find.text(s.suspendedCard), findsOneWidget);
    expect(card.tags, ['Curso::Direito::Civil']);
  });

  test(
    'list and grid search ignore formatting, hidden hints and attachment paths',
    () {
      final card = BookFlashcard(
        front: '<ul><li>Café &amp; chá</li><li>{{c1::Leite::pista}}</li></ul>',
        back:
            '<img src="secret.jpg">[sound:voice.mp3]<script>invisible</script>',
      );
      final deck = FlashcardDeck(name: 'A', cards: [card]);
      expect(cardListText(card.front), 'Café & chá Leite');
      expect(gridCards(deck, 'café leite', 0, true), [card]);
      for (final term in [
        'pista',
        'secret',
        'mp3',
        'invisible',
        'src',
        '<li>',
      ]) {
        expect(gridCards(deck, term, 0, true), isEmpty);
      }
      expect(cardListText('x < 3 e y > 2'), 'x < 3 e y > 2');
    },
  );
  test('default example is optional and survives template reuse', () {
    final n = CardNote.read(null);
    n.fields.first.value = 'Dog';
    n.fields[1].value = 'Cão';
    final card = n.generate([]).single;
    expect(card.back, 'Cão');
    final copy = CardNote.read(card.fields);
    expect(copy.generate([]).single.back, 'Cão');
    copy.question = '{{Exemplo}}';
    expect(() => copy.generate([]), throwsFormatException);
  });
  test('clear color keeps formatted text and other spans', () {
    final c = TextEditingController(
      text: '<font color="#dc2626"><b>red</b></font> <font color="#2563eb">blue</font>',
    );
    c.selection = const TextSelection(baseOffset: 25, extentOffset: 27);
    clearCardColors(c);
    expect(c.text, '<b>red</b> <font color="#2563eb">blue</font>');
    c.dispose();
  });
  testWidgets('deck deletion can restore the original deck and history', (
    t,
  ) async {
    final c = BookFlashcard(front: 'Q', back: 'A')
      ..scheduleReview(FlashcardRating.good, DateTime.now());
    final d = FlashcardDeck(name: 'Teste', cards: [c]);
    final decks = [d];
    int writes = 0;
    await t.pumpWidget(
      host(
        FlashcardsPage(
          decks: decks,
          onSave: () async {
            writes++;
          },
        ),
      ),
    );
    await t.pumpAndSettle();
    final menu = find.descendant(
      of: find.widgetWithText(ListTile, d.name),
      matching: find.byType(PopupMenuButton<String>),
    );
    await t.ensureVisible(menu);
    await t.tap(menu);
    await t.pumpAndSettle();
    await t.tap(find.text(s.deleteFlashcardDeck));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, s.deleteButton));
    await t.pumpAndSettle();
    expect(decks, isEmpty);
    await t.tap(find.text(s.undo));
    await t.pumpAndSettle();
    expect(decks.single, same(d));
    expect(c.reviews, hasLength(1));
    expect(writes, 2);
  });
  testWidgets('undo card deletion preserves position and review history', (
    t,
  ) async {
    final c = BookFlashcard(front: 'Q', back: 'A')
      ..scheduleReview(FlashcardRating.good, DateTime.now());
    final d = FlashcardDeck(
      name: 'Teste',
      cards: [
        c,
        BookFlashcard(front: 'B', back: 'C'),
      ],
    );
    await t.pumpWidget(host(FlashcardDeckPage(deck: d, onSave: () async {})));
    await t.pumpAndSettle();
    final menu = find.descendant(
      of: find.widgetWithText(ListTile, 'Q'),
      matching: find.byIcon(Icons.more_vert),
    );
    await t.ensureVisible(menu);
    await t.tap(menu);
    await t.pumpAndSettle();
    await t.tap(find.text(s.deleteFlashcard));
    await t.pumpAndSettle();
    expect(d.cards, hasLength(1));
    await t.tap(find.text(s.undo));
    await t.pumpAndSettle();
    expect(d.cards.first, same(c));
    expect(c.reviews, hasLength(1));
  });
  testWidgets('card type options stay inside a narrow editor', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(360, 780);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final deck = FlashcardDeck(name: 'Teste');
    await t.pumpWidget(host(FlashcardDeckPage(deck: deck, onSave: () async {})));
    await t.tap(find.text(s.newCard));
    await t.pumpAndSettle();
    await t.tap(find.text(s.simpleCard));
    await t.pumpAndSettle();
    final dialog = t.getRect(find.byType(DropdownButtonFormField<String>));
    await t.tap(find.text(s.basicCard).first);
    await t.pumpAndSettle();
    final menu = t.getRect(find.byType(ListView).last);
    expect(menu.left, greaterThanOrEqualTo(dialog.left));
    expect(menu.right, lessThanOrEqualTo(dialog.right));
    await t.tap(find.text(s.clozeCard).last);
    await t.pumpAndSettle();
    expect(find.text(s.clozeSyntaxHelp), findsOneWidget);
  });

  testWidgets('card tools format the selected text on both sides', (t) async {
    final deck = FlashcardDeck(name: 'Teste');
    await t.pumpWidget(host(FlashcardDeckPage(deck: deck, onSave: () async {})));
    await t.tap(find.text(s.newCard));
    await t.pumpAndSettle();
    await t.tap(find.text(s.simpleCard));
    await t.pumpAndSettle();
    for (final side in [0, 1]) {
      final toggle = find.text(s.advancedTemplateEditor).at(side);
      await t.ensureVisible(toggle);
      await t.tap(toggle);
      await t.pumpAndSettle();
      final field = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ).at(side);
      final controller = t.widget<TextField>(field).controller!;
      for (final (label, formatted) in [
        (s.toolUnderlineText, '<u>x</u>'),
        (s.toolStrikethroughText, '<s>x</s>'),
        (s.highlighterNoteKind, '<span style="background-color:#fde68a;color:#202124">x</span>'),
        (s.editorInlineCode, '<code>x</code>'),
      ]) {
        controller.value = const TextEditingValue(
          text: 'axb',
          selection: TextSelection(baseOffset: 1, extentOffset: 2),
        );
        await t.pumpAndSettle();
        final button = find.byTooltip(label).at(side);
        await t.ensureVisible(button);
        await t.tap(button);
        await t.pumpAndSettle();
        expect(controller.text, 'a${formatted}b');
      }
    }
  });

  testWidgets('draft answer remains until a non-empty front can be saved', (
    t,
  ) async {
    final d = FlashcardDeck(name: 'Teste');
    await t.pumpWidget(host(FlashcardDeckPage(deck: d, onSave: () async {})));
    await t.tap(find.text(s.newCard));
    await t.pumpAndSettle();
    await t.tap(find.text(s.simpleCard));
    await t.pumpAndSettle();
    await t.tap(find.text(s.advancedTemplateEditor).first);
    await t.pumpAndSettle();
    await t.ensureVisible(find.text(s.advancedTemplateEditor).last);
    await t.tap(find.text(s.advancedTemplateEditor).last);
    await t.pumpAndSettle();
    final fields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await t.enterText(fields.at(1), 'answer');
    await t.pumpAndSettle();
    final save = find.widgetWithText(FilledButton, s.saveButton);
    expect(t.widget<FilledButton>(save).onPressed, isNull);
    await t.enterText(fields.first, 'question');
    await t.pumpAndSettle();
    await t.tap(save);
    await t.pumpAndSettle();
    expect(d.cards.single.back, 'answer');
  });
  testWidgets('custom review selects nested decks and keeps action visible', (
    t,
  ) async {
    final f = FlashcardDeck(name: 'F', type: 'folder');
    final d = FlashcardDeck(
      name: 'Teste',
      parentId: f.id,
      cards: [BookFlashcard(front: 'Q', back: 'A')],
    );
    await t.pumpWidget(
      host(FlashcardsPage(decks: [f, d], onSave: () async {})),
    );
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(s.studyHub));
    await t.pumpAndSettle();
    expect(find.text(s.deckStorage), findsNothing);
    expect(find.text('Revisar (1)').hitTestable(), findsOneWidget);
    await t.tap(find.byType(Checkbox).first);
    await t.pumpAndSettle();
    expect(
      t
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Revisar (0)'),
          )
          .onPressed,
      isNull,
    );
  });
}
