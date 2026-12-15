// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appearanceSettings => 'Appearance settings';

  @override
  String get appTheme => 'App theme';

  @override
  String get followSystem => 'Follow system';

  @override
  String get lightTheme => 'Light';

  @override
  String get darkTheme => 'Dark';

  @override
  String get interfaceLanguage => 'Interface language';

  @override
  String get systemLanguage => 'Device language';

  @override
  String get portuguese => 'Portuguese';

  @override
  String get english => 'English';

  @override
  String get readerAppearance => 'Reading appearance';

  @override
  String get fontFamily => 'Font family';

  @override
  String get systemFont => 'Default';

  @override
  String get serifFont => 'Serif';

  @override
  String get sansSerifFont => 'Sans serif';

  @override
  String get monospaceFont => 'Monospaced';

  @override
  String get fontSize => 'Text size';

  @override
  String get lineSpacing => 'Line spacing';

  @override
  String get pageBackground => 'Page background';

  @override
  String get paperBackground => 'Light paper';

  @override
  String get sepiaBackground => 'Sepia';

  @override
  String get mintBackground => 'Soft green';

  @override
  String get blueBackground => 'Soft blue';

  @override
  String get nightBackground => 'Night';

  @override
  String get accentColor => 'Accent color';

  @override
  String get favoriteTools => 'Toolbar shortcuts';

  @override
  String get favoriteToolsHint => 'Drag to reorder or remove a shortcut.';

  @override
  String get addFavoriteTool => 'Add shortcut';

  @override
  String get removeFavoriteTool => 'Remove shortcut';

  @override
  String get noFavoriteTools => 'No shortcuts selected.';

  @override
  String appearanceSaveError(Object error) {
    return 'Could not save preferences: $error';
  }

  @override
  String get searchInBook => 'Search in book';

  @override
  String get wordOrPhrase => 'Word or phrase';

  @override
  String get search => 'Search';

  @override
  String get translateSelection => 'Translate selection';

  @override
  String get translateWord => 'Translate word or passage';

  @override
  String get sourceLanguage => 'Source language';

  @override
  String get targetLanguage => 'Translate to';

  @override
  String get dictionaryLookup => 'Look up English term';

  @override
  String get settings => 'Settings';

  @override
  String get decreaseText => 'Decrease text size';

  @override
  String get increaseText => 'Increase text size';

  @override
  String get inkAndSelection => 'Ink and selection';

  @override
  String get drawingAndShapes => 'Drawing and shapes';

  @override
  String get textAndReview => 'Text and review';

  @override
  String get insert => 'Insert';

  @override
  String get measurementAndRedaction => 'Measurement and redaction';

  @override
  String get tools => 'Tools';

  @override
  String get toolPickerTitle => 'Reading and markup tools';

  @override
  String get toolPickerHint => 'Tap a tool to activate it.';

  @override
  String get cancel => 'Cancel';

  @override
  String get close => 'Close';

  @override
  String get translate => 'Translate';

  @override
  String get lookupTerm => 'Look up a term';

  @override
  String get englishTerm => 'Term in English';

  @override
  String get termHint => 'E.g. procurement';

  @override
  String get selectionRequired => 'Select text to translate.';

  @override
  String get chooseDifferentLanguages => 'Choose different languages.';

  @override
  String get preparingTranslation => 'Preparing on-device translation…';

  @override
  String translationError(Object error) {
    return 'Could not translate the selection: $error';
  }

  @override
  String get pdfLoading => 'The PDF is still loading.';

  @override
  String get bookHasNoText =>
      'This file has no extractable text. For comics, run page OCR first.';

  @override
  String get noSearchMatches => 'No matches found.';

  @override
  String get markedTools => 'Saved markups and text';

  @override
  String get readingTools => 'Reading and markup tools';

  @override
  String get onDeviceTranslationHint =>
      'Portuguese-English models download on demand from GitHub; translation stays on this device. Other mobile languages use on-device models.';

  @override
  String get windowsTranslationUnavailable =>
      'Windows offline translation currently supports Portuguese and English only. No text is sent to an external translation service.';

  @override
  String translatedFromTo(Object source, Object target) {
    return 'Translation · $source → $target';
  }

  @override
  String get searchAnnotations => 'Search all markups and notes';

  @override
  String get statistics => 'Statistics';

  @override
  String get backupSyncUpdates => 'Backups, sync and updates';

  @override
  String get checkingUpdates => 'Checking for updates…';

  @override
  String get checkUpdates => 'Check for updates';

  @override
  String get exportCopy => 'Export backup';

  @override
  String get restoreCopy => 'Restore backup';

  @override
  String get syncGoogleDrive => 'Sync Google Drive';

  @override
  String get setDailyReminder => 'Set daily reminder';

  @override
  String get disableDailyReminder => 'Disable reminder';

  @override
  String get dailyGoal => 'Daily goal';

  @override
  String get library => 'Library';

  @override
  String get discover => 'Discover';

  @override
  String get import => 'Import';

  @override
  String get nextChapterStarts => 'Your next chapter starts here.';

  @override
  String minutesAndGoal(Object minutes, Object goal) {
    return '$minutes min read today · Goal: $goal min';
  }

  @override
  String get searchLibrary => 'Search your library';

  @override
  String get myLibrary => 'My library';

  @override
  String bookCount(Object count) {
    return '$count books';
  }

  @override
  String readProgress(Object extension, Object percent) {
    return '$extension · $percent% read';
  }

  @override
  String get emptyShelf => 'Your shelf is waiting';

  @override
  String get supportedFormats =>
      'Import EPUB, PDF, CBZ, TXT, Markdown or HTML to get started.';

  @override
  String get chooseFiles => 'Choose files';

  @override
  String get annotationTools => 'Annotation tools';

  @override
  String get highlight => 'Highlight';

  @override
  String get write => 'Write';

  @override
  String get finishWriting => 'Finish writing';

  @override
  String get insertText => 'Insert text';

  @override
  String get cancelText => 'Cancel text';

  @override
  String get stopReading => 'Stop reading';

  @override
  String get readSelectionOrPage => 'Read selection or page';

  @override
  String get comicOcr => 'Comic page OCR';

  @override
  String get insertImagePdf => 'Insert image into PDF';

  @override
  String get savedMarkups => 'Saved markups and text';
}
