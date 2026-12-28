import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readcon/main.dart';
import 'package:readcon/preferences_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('opening one indexed page skips sibling bodies and history', (tester) async {
    Map<String,dynamic> node(String id,List children) => {
      'name':id,'id':id,'children':children,'blocks':[],
    };
    final root=node('root',[
      node('Book',[
        node('Section',[
          {'pageRef':'a','summary':{'name':'Ready'},'versionRefs':['old']},
          {'pageRef':'b','summary':{'name':'Other'}},
        ])
      ])
    ])..['path']=[0,0];
    SharedPreferences.setMockInitialValues({
      'readcon_notebooks_v1':jsonEncode(root),
      'readcon_notebook_page_a':jsonEncode(node('a',[])..['name']='Ready'),
      'readcon_notebook_page_b':'invalid',
      'readcon_notebook_version_old':'invalid',
    });
    await tester.pumpWidget(const MaterialApp(
      locale:Locale('en'),
      localizationsDelegates:AppLocalizations.localizationsDelegates,
      supportedLocales:AppLocalizations.supportedLocales,
      home:Scaffold(body:NotebooksPage()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Other'),findsOneWidget);
    await tester.tap(find.text('Ready'));
    await tester.pumpAndSettle();
    final prefs=await SharedPreferences.getInstance();
    final saved=jsonDecode(prefs.getString('readcon_notebooks_v1')!);
    expect(saved['path'],[0,0,0]);
    final pages=saved['children'][0]['children'][0]['children'];
    expect(pages[0]['versionRefs'],['old']);
    expect(pages[1]['pageRef'],'b');
    expect(prefs.getString('readcon_notebook_page_b'),'invalid');
  });
  testWidgets('New pages copy the size of their own section', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final saved = <String, String?>{};
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,

        home: Scaffold(
          body: NotebooksPage(
            persist: (batch) async {
              saved.addAll(batch);
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    for (final label in ['New notebook', 'New section']) {
      await tap(find.text(label));
      await tester.enterText(find.byType(TextFormField), label);
      await tap(find.text('Save'));
    }
    await tap(find.byType(PopupMenuButton<String>));
    await tap(find.text('New page size'));
    expect(find.text('Letter · 8.5 × 11 in'), findsOneWidget);
    await tap(find.text('A4 · 210 × 297 mm'));
    await tap(find.text('New page'));
    await tap(find.text('Save'));
    final tree = jsonDecode(saved['readcon_notebooks_v1']!);
    final book = tree['children'].single;
    final section = book['children'].single;
    expect(book['sheetSize'], isNull);
    expect(section['sheetSize'], 'a4');
    final id = section['children'].single['pageRef'];
    expect(jsonDecode(saved['readcon_notebook_page_$id']!)['sheetSize'], 'a4');
    final name = section['children'].single['summary']['name'];
    for (final suffix in [2, 3]) {
      await tap(find.byType(PopupMenuButton<String>));
      await tester.ensureVisible(find.text('Duplicate page'));
      await tap(find.text('Duplicate page'));
      final current = jsonDecode(saved['readcon_notebooks_v1']!);
      final pages = current['children'].single['children'].single['children'];
      expect(pages.last['summary']['name'], '$name ($suffix)');
      expect(pages.last['pageRef'], isNot(id));
      await tap(find.byType(BackButton));
      await tap(find.text(name));
    }
  });

  testWidgets(
    'Unreadable pages survive migration and healthy siblings still open',
    (tester) async {
      Map<String, dynamic> node(String name, List children) => {
        'name': name,
        'id': name,
        'board': false,
        'blocks': [],
        'ink': [],
        'children': children,
      };
      final broken = node('Incomplete', [])..['rich'] = {'files': []};
      final tree = node('', [
        node('Notebook', [
          node('Section', [broken, node('Reunião', [])]),
        ]),
      ])..['path'] = [0, 0, 1];
      SharedPreferences.setMockInitialValues({
        'readcon_notebooks_v1': jsonEncode(tree),
      });
      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: NotebooksPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Export raw data'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'reuniao');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reunião'));
      await tester.pumpAndSettle();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('readcon_notebooks_v1'), contains('Incomplete'));
      expect(
        prefs.getString('readcon_notebook_page_Reunião'),
        contains('Reunião'),
      );
    },
  );

  testWidgets(
    'Typing coalesces writes and flushing never rewrites sibling pages',
    (tester) async {
      final writes = <Map<String, String?>>[];
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,

          home: Scaffold(
            body: NotebooksPage(
              persist: (data) async {
                writes.add(data);
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final label in ['New notebook', 'New section', 'New page']) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField), label);
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
      }
      writes.clear();
      await tester.enterText(find.byType(TextFormField), 'One');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.enterText(find.byType(TextFormField), 'Two');
      await tester.pump(const Duration(milliseconds: 500));
      expect(writes, isEmpty);
      expect(find.byIcon(Icons.sync), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 310));
      await tester.pumpAndSettle();
      expect(writes.single.values.whereType<String>().join(), contains('Two'));
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save version'));
      await tester.pumpAndSettle();
      final history = writes.last.keys.singleWhere(
        (key) => key.startsWith('readcon_notebook_version_'),
      );
      expect(writes.last[history], contains('Two'));
      expect(writes.last['readcon_notebooks_v1'], contains('versionRefs'));
      await tester.enterText(find.byType(TextFormField), 'Three');
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(writes.last.values.whereType<String>().join(), contains('Three'));
      expect(writes.last.containsKey(history), isFalse);
      expect(
        writes.last.values.whereType<String>().join(),
        isNot(contains('Two')),
      );
    },
  );
  testWidgets('continuous notebook typing persists before the idle delay', (tester) async {
    final writes = <Map<String, String?>>[];
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: NotebooksPage(persist: (batch) async { writes.add(batch); })),
    ));
    await tester.pumpAndSettle();
    for (final label in ['New notebook', 'New section', 'New page']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), label);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
    }
    writes.clear();
    for (var i = 0; i < 20; i++) {
      await tester.enterText(find.byType(TextFormField), 'Continuous $i');
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tester.pump();
    expect(writes, isNotEmpty);
    expect(writes.last.values.whereType<String>().join(), contains('Continuous 19'));
    await tester.enterText(find.byType(TextFormField), 'Final text');
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(writes.last.values.whereType<String>().join(), contains('Final text'));
  });

  testWidgets('Notebook hierarchy, text and tasks survive reopening on paper', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(360, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Future<void> open() async {
      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: NotebooksPage()),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> tap(Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await open();
    for (final item in [
      ('New notebook', 'Study'),
      ('New section', 'Math'),
      ('New page', 'Algebra'),
    ]) {
      await tap(find.text(item.$1));
      await tester.enterText(find.byType(TextFormField), item.$2);
      await tap(find.text('Save'));
    }
    await tester.enterText(find.byType(TextFormField), 'Quadratic equations');
    await tap(find.byTooltip('Task'));
    await tap(find.byType(Checkbox));
    expect(find.text('Canvas'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await open();
    expect(find.text('Algebra'), findsOneWidget);
    expect(find.text('Quadratic equations'), findsOneWidget);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
    expect(find.text('Show drawings on canvas'), findsNothing);
    for (int i = 0; i < 3; i++) {
      await tap(find.byType(BackButton));
    }
    await tester.enterText(find.byType(TextField), 'quadratic');
    await tester.pumpAndSettle();
    await tap(find.text('Algebra'));
    expect(find.text('Quadratic equations'), findsOneWidget);
  });

  testWidgets(
    'Version recovery, backlinks, books and cards use the same page',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final source = Book(name: 'Geometry.pdf', ext: 'pdf', storageId: 'book1');
      final deck = FlashcardDeck(name: 'Proofs');
      Book? opened;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,

          home: Scaffold(
            body: NotebooksPage(
              books: [source],
              decks: [deck],
              onBook: (b) => opened = b,
              onCard: (id, card) async {
                expect(id, deck.id);
                deck.cards.add(card);
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      Future<void> create(String kind, String name) async {
        await tap(find.text(kind));
        await tester.enterText(find.byType(TextFormField), name);
        await tap(find.text('Save'));
      }

      Future<void> menu(String action) async {
        await tap(find.byType(PopupMenuButton<String>));
        await tap(find.text(action));
      }

      await create('New notebook', 'Study notes');
      await create('New section', 'Math');
      await create('New page', 'Triangle');
      await tester.enterText(find.byType(TextFormField), 'Three sides');
      await menu('Save version');
      await tester.enterText(find.byType(TextFormField), 'Revised');
      await tester.pump(const Duration(seconds: 1));
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();
      expect(find.text('Revised'), findsOneWidget);
      await menu('Version history');
      await tap(find.textContaining('· Triangle'));
      await tap(find.text('Restore'));
      expect(find.text('Three sides'), findsOneWidget);
      await menu('Link book');
      await tap(find.text('Geometry.pdf'));
      await tap(find.text('Geometry.pdf'));
      expect(opened, source);
      await menu('Create flashcard');
      await tap(find.text('Proofs'));
      final answer = find.descendant(
        of: find.byType(AlertDialog), matching: find.byType(TextFormField),
      ).last;
      await tester.enterText(answer, '   ');
      await tap(find.text('Create'));
      expect(find.text('Required field'), findsOneWidget);
      expect(deck.cards, isEmpty);
      await tester.enterText(answer, 'Three sides');
      await tap(find.text('Create'));
      expect(deck.cards.single.tags, ['Study_notes']);
      expect(deck.cards.single.front, 'Triangle');
      expect(deck.cards.single.back, 'Three sides');
      await tap(find.byType(BackButton));
      await create('New page', 'Shapes');
      await menu('Link page');
      await tap(find.text('Study notes › Math › Triangle'));
      await tap(find.text('Triangle'));
      expect(find.text('Shapes'), findsOneWidget);
      expect(find.text('Three sides'), findsOneWidget);
    },
  );

  test('recordings reject empty data and keep their container and card side', () {
    expect(() => cardRecordingMedia(Uint8List(0), 'audio/mp4', 'front'),
        throwsFormatException);
    final media = cardRecordingMedia(
      Uint8List.fromList([1, 2]), 'Audio/Ogg; codecs=opus', 'back',
    );
    expect(media.name, endsWith('.ogg'));
    expect(media.mimeType, 'audio/ogg');
    expect(media.side, 'back');
    expect(media.data, 'AQI=');
  });

  test('notebook extraction separates ungrouped quotes and skips hidden notes', () async {
    final book = Book(name: 'PDF', ext: 'pdf', storageId: 'test');
    BookMarkup mark(String kind, String text, {int flags = 0}) => BookMarkup(
      kind: kind, text: text, page: 1, selectionId: '', points: const [], flags: flags,
    );
    book.markups.addAll([
      mark('textHighlight', 'One'), mark('textHighlight', 'Two'),
      mark('note', 'Visible'), mark('pin', 'Hidden', flags: PdfMarkupOperations.flagHidden),
      mark('hyperlink', 'https://example.org'),
    ]);
    final lines = await notebookBookHighlights(book);
    expect(lines.map((entry) => entry.text), ['One', 'Two', 'Visible']);
    expect(lines.last.heading, isFalse);
  });

  testWidgets('statistics ignore deleted targets until undo and omit legacy titles', (tester) async {
    Map<String, dynamic> node(String id, List children) => {
      'name': id, 'id': id, 'children': children, 'blocks': [],
    };
    final a = node('Alpha', [])
      ..['links'] = ['Beta', 'Alpha', 'missing']
      ..['rich'] = {'data': 'AQ==', 'files': {}}
      ..['text'] = 'Alpha\nbody';
    final b = node('Beta', [])
      ..['rich'] = {'data': 'AQ==', 'files': {}, 'bodyIndex': true}
      ..['text'] = 'Beta\nbody';
    final root = node('root', [node('Book', [node('Section', [a,b])])])
      ..['path'] = [0,0];
    SharedPreferences.setMockInitialValues({'readcon_notebooks_v1': jsonEncode(root)});
    await tester.pumpWidget(const MaterialApp(
      locale: Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: NotebooksPage()),
    ));
    await tester.pumpAndSettle();
    Future<NotebookStats> stats() async =>
        loadNotebookStats(await PreferencesStore.getInstance());
    final before = await stats();
    expect(before.words, 3);
    expect(before.links, 1);
    expect(before.byNotebook.single.pages, 2);
    await tester.tap(find.byTooltip('Delete page').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect((await stats()).links, 0);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect((await stats()).links, 1);
  });
}
