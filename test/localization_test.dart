import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/l10n/active_messages.dart';
import 'package:readcon/l10n/storage_failure.dart';
import 'package:readcon/main.dart';

void main() {
  final pt = lookupAppLocalizations(const Locale('pt'));
  final en = lookupAppLocalizations(const Locale('en'));

  test('audio titles follow the language without rewriting saved names', () {
    final note = BookAudioNote(
      id: 'note',
      page: 1,
      data: '',
      durationMs: 100,
      name: pt.audioNoteName(7),
      sequence: 7,
    );
    expect(audioNoteTitle(note, en), en.audioNoteName(7));
    expect(note.name, pt.audioNoteName(7));
    note.name = 'AUDIO NOTE 7';
    expect(audioNoteTitle(note, pt), 'AUDIO NOTE 7');
    note.name = 'Aula 7';
    expect(audioNoteTitle(note, en), 'Aula 7');
    note.name = en.audioNoteName(12);
    expect(audioNoteTitle(note, pt), note.name);
    final legacy = BookAudioNote.fromJson(note.toJson()..remove('sequence'));
    expect(audioNoteTitle(legacy, pt), pt.audioNoteName(12));
    expect(nextAudioNumber([note, legacy]), 13);
  });

  test('About shows the version of the active deployment', () {
    String label(AppLocalizations strings, String path) => readConVersionLabel(
      strings,
      Uri.parse(path),
      production: '1.0.6',
      preview: '1.0.4',
    );

    expect(pt.uiAboutTheEditor, 'Sobre o ReadCon');
    expect(en.uiAboutTheEditor, 'About ReadCon');
    expect(label(pt, '/ReadCon/app-teste/#/books'), 'Testes v1.0.4');
    expect(label(pt, '/ReadCon/app/?next=/app-teste/'), 'Produção v1.0.6');
    expect(label(en, '/ReadCon/app-teste/'), 'Testing v1.0.4');
    expect(label(en, '/ReadCon/app/'), 'Production v1.0.6');
    expect(
      readConVersionLabel(pt, Uri.parse('/'), production: ''),
      'Versão local',
    );
  });

  test('reader, notebook and study messages follow the selected language', () {
    expect(pt.analyticsPrivacySettings, 'Privacidade e métricas');
    expect(en.analyticsPrivacySettings, 'Privacy and usage metrics');
    expect(pt.analyticsConsentOff, 'Desativar todas as métricas');
    expect(en.analyticsConsentOff, 'Disable all metrics');
    expect(pt.uiNotebooks, 'Cadernos');
    expect(en.uiNotebooks, 'Notebooks');
    expect(pt.uiStudyReminders, 'Lembretes de estudo');
    expect(en.uiStudyReminders, 'Study reminders');
    expect(pt.uiSkipPage, 'Pular página');
    expect(en.uiSkipPage, 'Skip page');
    expect(en.uiBulletinBoard, 'Bulletin board');
    expect(
      en.uiErrorImporting('cards.csv', '404'),
      'Error importing cards.csv: 404',
    );
    expect(
      en.folderDeleteConfirmation('A', 'B'),
      contains('Delete “A”? Documents and subfolders will move to “B”'),
    );
    expect(
      pt.reminderPaused(6, 12, '09:00', 'X'),
      'Pausado até 6/12 às 09:00\nX',
    );
    expect(
      en.reminderPaused(6, 12, '09:00', 'X'),
      'Paused until 12/6 at 09:00\nX',
    );
  });

  test('support contact method follows the interface language', () {
    expect(supportUsesPix(const Locale('pt')), isTrue);
    expect(supportUsesPix(const Locale('pt', 'BR')), isTrue);
    expect(supportUsesPix(const Locale('en')), isFalse);
    expect(supportUsesPix(const Locale('es')), isFalse);
    expect(pt.supportReadCon, 'Apoiar o ReadCon');
    expect(en.supportReadCon, 'Support ReadCon');
    expect(pt.supportPixLabel, 'Chave Pix');
    expect(en.supportPixLabel, 'Contact email');
    expect(en.supportDescription, contains('email address'));
    expect(pt.geminiNotebookPwa, 'Gemini Notebook · PWA');
  });

  test(
    'switching language keeps existing templates and localizes new cards',
    () {
      addTearDown(() => useAppMessages(pt));
      useAppMessages(pt);
      final note = CardNote.read(null);
      expect(note.fields.first.name, 'Termo');
      useAppMessages(en);
      expect(CardNote.read(null).fields.first.name, 'Term');
      expect(note.fields.first.name, 'Termo');
      expect(StorageFailure.archiveClosed.message, en.archiveClosed);
      expect(StorageFailure.incompleteDocument.message, 'Incomplete document.');
      useAppMessages(pt);
      expect(StorageFailure.archiveClosed.message, pt.archiveClosed);
      expect(
        StorageFailure.incompleteDocument.message,
        'Documento incompleto.',
      );
    },
  );
}
