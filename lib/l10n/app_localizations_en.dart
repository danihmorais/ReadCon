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
  String get readerPageFlow => 'Page navigation';

  @override
  String get readerPageFlowAutomatic => 'Automatic';

  @override
  String get readerPageFlowVertical => 'Continuous vertical scrolling';

  @override
  String get readerPageFlowHorizontal => 'Turn pages horizontally';

  @override
  String get previousPage => 'Previous page';

  @override
  String get nextPage => 'Next page';

  @override
  String get jumpToPage => 'Go to page';

  @override
  String get goToPage => 'Go';

  @override
  String get pageNumber => 'Page number';

  @override
  String pageNumberRangeError(int total) {
    return 'Enter a number from 1 to $total.';
  }

  @override
  String readerPageIndicator(int current, int total) {
    return 'Page $current of $total';
  }

  @override
  String pdfTextSelectionError(Object error) {
    return 'Could not read the selected text: $error';
  }

  @override
  String feedbackSendFailedStatus(int status) {
    return 'Could not send feedback (HTTP $status). Check the service and try again.';
  }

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
  String get rotation => 'Rotation';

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
  String get markupTools => 'Markup tools';

  @override
  String get markupStrokeWidth => 'Stroke width';

  @override
  String get stylusButtonTool => 'Pen button action';

  @override
  String get clearAllMarkupsConfirmation =>
      'This will erase all markups, drawings, inserted text, and images in this book. Bookmarks and audio notes will be preserved.';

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
  String get externalSearch => 'Search with…';

  @override
  String get toolSearchWithGoogle => 'Search with Google';

  @override
  String get toolSearchWithChatGpt => 'Search with ChatGPT';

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
  String get browserPopupBlockedHint =>
      'If the search window does not open automatically, tap Open to try again.';

  @override
  String get cancel => 'Cancel';

  @override
  String get close => 'Close';

  @override
  String get lookupTerm => 'Look up a term';

  @override
  String get englishTerm => 'Term in English';

  @override
  String get termHint => 'E.g. procurement';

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
  String get searchAnnotations => 'Search all markups and notes';

  @override
  String get statistics => 'Statistics';

  @override
  String get backupSyncUpdates => 'Backups and sync';

  @override
  String get pwaInstall => 'Install ReadCon';

  @override
  String get pwaIntro =>
      'Open your library from the home screen and read saved books offline.';

  @override
  String get pwaChromeIos =>
      'In Chrome, tap Share to the right of the address bar.';

  @override
  String get pwaIos => 'Tap the Share button in your browser.';

  @override
  String get pwaAdd => 'Scroll down and select Add to Home Screen.';

  @override
  String get pwaConfirm => 'If Open as Web App appears, turn it on. Tap Add.';

  @override
  String get pwaIosFallback =>
      'If the option is missing, open this page in Safari and tap Share.';

  @override
  String get pwaAndroid =>
      'Open the browser menu and choose Install app or Add to Home screen.';

  @override
  String get pwaDesktop =>
      'Look for the install icon in the address bar or the install option in the browser menu. If unavailable, try Chrome or Edge.';

  @override
  String get pwaMac => 'In Safari, choose File → Add to Dock.';

  @override
  String get pwaDownload => 'Downloading update…';

  @override
  String get pwaActivating => 'Applying update…';

  @override
  String get pwaTitle => 'ReadCon update';

  @override
  String get pwaRetry => 'Try again';

  @override
  String get pwaLater => 'Not now';

  @override
  String get pwaFiles => 'files';

  @override
  String get pwaInstalled => 'ReadCon is already installed.';

  @override
  String get checkingUpdates => 'Checking for updates…';

  @override
  String get checkUpdates => 'Check for updates';

  @override
  String get exportCopy => 'Export backup';

  @override
  String get restoreCopy => 'Restore backup';

  @override
  String get driveDisconnect => 'Disconnect Google Drive on this device';

  @override
  String get oneDriveInterval => 'OneDrive interval';

  @override
  String get oneDriveDisconnect => 'Disconnect OneDrive on this device';

  @override
  String get oneDriveWorking => 'Syncing with OneDrive';

  @override
  String get driveInterval => 'Google Drive interval';

  @override
  String get driveManualOnly => 'Manual only';

  @override
  String get driveWorking => 'Syncing with Google Drive';

  @override
  String get drivePending => 'Sync pending. Tap to retry.';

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

  @override
  String get saveButton => 'Save';

  @override
  String get addButton => 'Add';

  @override
  String get restoreButton => 'Restore';

  @override
  String get bookNoteKind => 'Book note';

  @override
  String get highlighterNoteKind => 'Highlight';

  @override
  String get markupNoteKind => 'Markup note';

  @override
  String get webReaderTitle => 'Web reader';

  @override
  String get webReaderDescription =>
      'Save articles and chapters as HTML for offline reading.';

  @override
  String get saveArticleByUrl => 'Save article by URL';

  @override
  String get opdsCatalogs => 'OPDS catalogs';

  @override
  String get addCatalog => 'Add catalog';

  @override
  String get saveArticleTitle => 'Save article';

  @override
  String get articleSavedOffline => 'Article saved for offline reading.';

  @override
  String articleSaveError(Object error) {
    return 'Could not save the article: $error';
  }

  @override
  String get addOpdsCatalogTitle => 'Add OPDS catalog';

  @override
  String get bookSingular => 'Book';

  @override
  String booksCount(Object count) {
    return 'Books · $count';
  }

  @override
  String catalogOpenError(Object error) {
    return 'Could not open the catalog: $error';
  }

  @override
  String get bookSizeLimit => 'The book exceeds the 8 MB local limit.';

  @override
  String downloadBookError(Object error) {
    return 'Could not download the book: $error';
  }

  @override
  String get incompatibleBackupFile => 'Incompatible backup file.';

  @override
  String get restoreLibraryTitle => 'Restore library?';

  @override
  String restoreLibraryDescription(Object count) {
    return 'The backup contains $count books, including markups and audio notes. It will replace the current library.';
  }

  @override
  String restoreError(Object error) {
    return 'Could not restore the backup: $error';
  }

  @override
  String get dailyReadingGoalTitle => 'Daily reading goal';

  @override
  String get readingStatisticsTitle => 'Reading statistics';

  @override
  String currentStreakSingle(Object count) {
    return 'Current streak: $count day';
  }

  @override
  String currentStreakPlural(Object count) {
    return 'Current streak: $count days';
  }

  @override
  String readingDaysCount(Object count) {
    return 'Days read: $count';
  }

  @override
  String libraryBooksCount(Object count) {
    return 'Books in library: $count';
  }

  @override
  String get readingTimeExplanation =>
      'Reading time is counted while a book is open.';

  @override
  String get searchMarkupsTitle => 'Search markups and notes';

  @override
  String get searchAllBooksHint => 'Type to search across all books.';

  @override
  String get noMarkupResults => 'No markups or notes found.';

  @override
  String get driveSettingsChanged =>
      'The Google Drive configuration changed. Restart ReadCon.';

  @override
  String get driveWebClientMissing =>
      'Web sync requires GOOGLE_OAUTH_WEB_CLIENT_ID in the repository variables.';

  @override
  String get authWindowClosed =>
      'The ReadCon window was closed during authentication.';

  @override
  String get driveTapToAuthorize =>
      'Select “Sync Google Drive” and choose your Google account.';

  @override
  String get driveAuthorizationExpired =>
      'Google Drive authorization must be renewed. Select “Sync Google Drive”.';

  @override
  String get driveAuthorizationCanceled =>
      'Google Drive authorization was cancelled.';

  @override
  String get driveBackupPermission =>
      'Allow ReadCon to access only the app\'s private backup folder.';

  @override
  String driveAuthorizationError(Object error) {
    return 'Could not authorize Google Drive: $error';
  }

  @override
  String driveUploadInitError(Object error) {
    return 'Could not start the Google Drive upload: $error';
  }

  @override
  String get driveTransferUrlMissing =>
      'Google Drive did not return the upload URL.';

  @override
  String get syncConflictTitle => 'Both versions have changed';

  @override
  String get syncConflictDescription =>
      'Which library version do you want to keep?';

  @override
  String get syncLocalVersion => 'On this device';

  @override
  String get syncUnknownTime => 'Date and time unavailable';

  @override
  String get syncReplaceLocal =>
      'The cloud version will replace the library on this device. This action is irreversible.';

  @override
  String get syncReplaceCloud =>
      'The library on this device will replace the cloud version. This action is irreversible.';

  @override
  String get syncConfirm => 'Confirm replacement';

  @override
  String get useLocalLibrary => 'Use local library';

  @override
  String get driveAlreadySynced =>
      'Google Drive and the library are already in sync.';

  @override
  String get invalidDriveBackupId =>
      'The Google Drive backup has an invalid file ID.';

  @override
  String driveDownloadError(Object error) {
    return 'Could not download the Google Drive backup: $error';
  }

  @override
  String get driveBackupIncompatible =>
      'The Google Drive backup is not compatible with this version of ReadCon.';

  @override
  String get driveLibraryDownloaded => 'Library downloaded from Google Drive.';

  @override
  String get driveLibraryUploaded => 'Library uploaded to Google Drive.';

  @override
  String driveSyncError(Object error) {
    return 'Could not sync with Google Drive: $error';
  }

  @override
  String get removeFromLibraryTitle => 'Remove from library';

  @override
  String get bookAnnotationsTitle => 'Notes and highlights';

  @override
  String get bookNotesTitle => 'Book notes';

  @override
  String get noteInputHint => 'Save a quote, highlight, or note…';

  @override
  String get conversionNoText =>
      'The file contains no text that can be converted.';

  @override
  String conversionError(Object name, Object error) {
    return 'Could not convert $name: $error';
  }

  @override
  String get stylusModeEnabled =>
      'Pen mode on. Write with the pen and navigate with a finger.';

  @override
  String get stylusModeDisabled => 'Pen mode off.';

  @override
  String get textInsertionTapHint =>
      'Tap the position on the page where you want to insert text.';

  @override
  String get textInsertionDisabled => 'Text insertion is off.';

  @override
  String undoStrokeError(Object error) {
    return 'Could not undo the stroke: $error';
  }

  @override
  String saveHandwritingError(Object error) {
    return 'Could not save the handwriting: $error';
  }

  @override
  String saveBookmarkError(Object error) {
    return 'Could not save the bookmark: $error';
  }

  @override
  String bookmarkAdded(Object page) {
    return 'Bookmark added to page $page.';
  }

  @override
  String get imageOnlyPdf => 'Image insertion is available on PDF pages.';

  @override
  String get freehandWriting => 'Freehand writing';

  @override
  String get undoLastStroke => 'Undo last stroke';

  @override
  String get readAloud => 'Read aloud';

  @override
  String get voiceSpeed => 'Speech rate';

  @override
  String get readingTimer => 'Reading timer';

  @override
  String get bookAnnotation => 'Book note';

  @override
  String get insertTextPageTitle => 'Insert text on page';

  @override
  String get insertTextHint => 'Enter the text to insert';

  @override
  String get editInsertedTextTitle => 'Edit text';

  @override
  String get flashcardAdded => 'Flashcard added to the book.';

  @override
  String get dictionarySearchPrompt => 'Search for a word or short phrase.';

  @override
  String get dictionaryEnglishInputInvalid =>
      'Enter an English term using letters, spaces, or hyphens.';

  @override
  String get dictionaryNoDefinitionFound =>
      'No definition was found in the English dictionary. Check the spelling or try a single word.';

  @override
  String get dictionaryNoDefinitionForTerm =>
      'No definition is available for this term.';

  @override
  String dictionaryTitle(Object query) {
    return 'English dictionary · $query';
  }

  @override
  String get dictionarySource => 'Source: Free Dictionary API';

  @override
  String dictionaryLookupError(Object error) {
    return 'Could not look up the dictionary. Check your internet connection. ($error)';
  }

  @override
  String get pageTextLanguage => 'Page text language';

  @override
  String get languageLatin => 'Latin (Portuguese and English)';

  @override
  String get languageChinese => 'Chinese';

  @override
  String get languageJapanese => 'Japanese';

  @override
  String get languageDevanagari => 'Devanagari';

  @override
  String get recognizedTextTitle => 'Recognized text';

  @override
  String get noTextRecognized => 'No text was recognized on this page.';

  @override
  String ocrPageError(Object error) {
    return 'Could not recognize this page: $error';
  }

  @override
  String get noSavedAnnotations =>
      'There are no saved markups, handwriting, or bookmarks yet.';

  @override
  String get deleteSavedMarkupTooltip => 'Delete saved markup';

  @override
  String markupPageLabel(Object page) {
    return 'Markup · page $page';
  }

  @override
  String audioNotePageLabel(Object page) {
    return 'Audio note · page $page';
  }

  @override
  String bookmarkPageLabel(Object page) {
    return 'Bookmark · page $page';
  }

  @override
  String handwritingPageLabel(Object page) {
    return 'Page $page';
  }

  @override
  String insertedTextPageLabel(Object page) {
    return 'Inserted text · page $page';
  }

  @override
  String get deleteHandwritingTooltip => 'Delete saved handwriting';

  @override
  String get deleteInsertedTextTooltip => 'Delete saved text';

  @override
  String get playAudioNoteTooltip => 'Play audio note';

  @override
  String get ocrForReadAloudHint =>
      'Run page OCR to make its text available for read aloud.';

  @override
  String get noReadableTextFound =>
      'No readable text was found on this page or document.';

  @override
  String startReadAloudError(Object error) {
    return 'Could not start read aloud: $error';
  }

  @override
  String get readAloudSpeedTitle => 'Read-aloud speed';

  @override
  String get stopVoiceAfter => 'Stop speech after';

  @override
  String voiceStopsInMinutes(Object minutes) {
    return 'Speech will stop in $minutes minutes.';
  }

  @override
  String occurrenceCounter(Object current, Object count) {
    return '$current of $count matches';
  }

  @override
  String get previousOccurrence => 'Previous match';

  @override
  String get nextOccurrence => 'Next match';

  @override
  String get closeSearchTooltip => 'Close search';

  @override
  String get hyperlinkAddress => 'Hyperlink address';

  @override
  String get enterContent => 'Enter the content';

  @override
  String get invalidHttpAddress => 'Enter a valid HTTP or HTTPS address.';

  @override
  String get redactionPdfOnly => 'Secure redaction is available only for PDFs.';

  @override
  String get redactionRegionTooSmall => 'Draw a larger redaction area.';

  @override
  String get redactionWarning =>
      'The content inside the selected region on this page will be removed and a new PDF copy will be exported. Occurrences on other pages, metadata, and attachments are not removed automatically. Review the copy before sharing it; the original book will not be changed.';

  @override
  String get redactAndExportCopy => 'Redact and export copy';

  @override
  String get drawLineToCalibrate => 'Draw a line to calibrate the page.';

  @override
  String get calibratePageScale => 'Calibrate page scale';

  @override
  String get realDistance => 'Actual distance';

  @override
  String get positiveDistanceRequired => 'Enter a positive actual distance.';

  @override
  String calibrationSaveError(Object error) {
    return 'Could not save calibration: $error';
  }

  @override
  String get openButton => 'Open';

  @override
  String get deleteButton => 'Delete';

  @override
  String get openHyperlinkError => 'Could not open the hyperlink.';

  @override
  String openHyperlinkErrorDetails(Object error) {
    return 'Could not open the hyperlink: $error';
  }

  @override
  String deleteStrokeError(Object error) {
    return 'Could not delete the stroke: $error';
  }

  @override
  String removeMarkupError(Object error) {
    return 'Could not remove the markup: $error';
  }

  @override
  String saveMarkupError(Object error) {
    return 'Could not save the markup: $error';
  }

  @override
  String get markupProperties => 'Markup properties';

  @override
  String get contentLabel => 'Content';

  @override
  String saveMarkupPropertiesError(Object error) {
    return 'Could not save the properties: $error';
  }

  @override
  String get redactionExportCanceled =>
      'Export cancelled; the original PDF remains unchanged.';

  @override
  String redactedCopySaved(Object count) {
    return 'Redacted copy saved. Elements removed or modified: $count.';
  }

  @override
  String get selectRealPdfText => 'Select actual text on the PDF page first.';

  @override
  String applyMarkupError(Object error) {
    return 'Could not apply the markup: $error';
  }

  @override
  String get noTextMarkupsThisPage => 'There are no text markups on this page.';

  @override
  String clearMarkupsError(Object error) {
    return 'Could not clear the markups: $error';
  }

  @override
  String get chooseHighlighterColor => 'Choose the highlighter color';

  @override
  String get saveHighlighterTitle => 'Save highlight';

  @override
  String applyRedactionError(Object error) {
    return 'Could not apply secure redaction: $error';
  }

  @override
  String audioNotesPageTitle(Object page) {
    return 'Audio notes · page $page';
  }

  @override
  String get audioNotesDriveSync =>
      'Synced across your devices with Google Drive.';

  @override
  String get noAudioNotesHere => 'No audio notes on this page.';

  @override
  String get playButton => 'Play';

  @override
  String get deleteAudioNoteTooltip => 'Delete audio note';

  @override
  String get stopAndSaveAudio => 'Stop and save';

  @override
  String get recordAudioNote => 'Record note';

  @override
  String get cancelAudioRecording => 'Cancel recording';

  @override
  String get microphonePermissionDenied =>
      'Microphone permission was not granted.';

  @override
  String startAudioRecordingError(Object error) {
    return 'Could not start recording: $error';
  }

  @override
  String get audioRecordingNoFile =>
      'The recording did not produce an audio file.';

  @override
  String get audioRecordingSizeLimit =>
      'The recording is empty or exceeds the 6 MB limit.';

  @override
  String audioNoteName(Object count) {
    return 'Audio note $count';
  }

  @override
  String get audioNoteSaved => 'Audio note saved.';

  @override
  String saveAudioRecordingError(Object error) {
    return 'Could not save the recording: $error';
  }

  @override
  String playAudioError(Object error) {
    return 'Could not play the audio: $error';
  }

  @override
  String deleteAudioNoteError(Object error) {
    return 'Could not delete the audio note: $error';
  }

  @override
  String get snapshotPageNotReady =>
      'The page is not ready to be captured yet.';

  @override
  String get snapshotImageGenerationError =>
      'Could not generate the page image.';

  @override
  String get snapshotSaved => 'Page snapshot saved.';

  @override
  String snapshotError(Object error) {
    return 'Could not capture the page: $error';
  }

  @override
  String get renderHandwritingError => 'Could not render handwriting.';

  @override
  String get renderInsertedTextError => 'Could not render inserted text.';

  @override
  String get renderMarkupError => 'Could not render markups.';

  @override
  String get renderHighlightError => 'Could not render the highlight.';

  @override
  String openImageError(Object error) {
    return 'Could not open the image: $error';
  }

  @override
  String insertImagePageTitle(Object page) {
    return 'Insert image · page $page';
  }

  @override
  String get imageCenteringHelp =>
      'The image will be centered on the page. Enter its width in points; the original aspect ratio will be preserved.';

  @override
  String get validImageWidth =>
      'Enter a valid width no greater than the page width.';

  @override
  String get imageTooLarge =>
      'The image is larger than the page. Reduce its width.';

  @override
  String insertImageError(Object error) {
    return 'Could not insert the image: $error';
  }

  @override
  String flashcardsTitle(Object book) {
    return 'Flashcards · $book';
  }

  @override
  String get firstFlashcardHint =>
      'In the reader, select a passage and tap “Create flashcard”. The passage becomes the answer; write a question for the front of the card.';

  @override
  String get flashcardLibraryTitle => 'Flashcards';

  @override
  String get flashcardLibraryEmpty =>
      'There are no flashcards yet. In the reader, select a passage and tap “Create flashcard”.';

  @override
  String get flashcardCreateButton => 'Create flashcard';

  @override
  String get flashcardCreationHint =>
      'The question goes on the front of the card and the answer on the back. The selected passage is inserted as the answer.';

  @override
  String get decksTitle => 'Decks';

  @override
  String get createFlashcardDeck => 'Create deck';

  @override
  String get editFlashcardDeck => 'Edit deck';

  @override
  String get deleteFlashcardDeck => 'Delete deck';

  @override
  String deleteFlashcardDeckConfirmation(Object deck, Object count) {
    return 'Delete “$deck” and its $count cards?';
  }

  @override
  String get deckName => 'Deck name';

  @override
  String get deckDescription => 'Description';

  @override
  String get createButton => 'Create';

  @override
  String get flashcardStudyOverview => 'Study overview';

  @override
  String get dueCards => 'Due';

  @override
  String get newCards => 'New';

  @override
  String get totalCards => 'Cards';

  @override
  String get reviewsToday => 'Reviews today';

  @override
  String get searchFlashcards => 'Search cards, decks, or tags';

  @override
  String deckCount(Object count) {
    return '$count decks';
  }

  @override
  String deckCardCount(Object count) {
    return '$count cards';
  }

  @override
  String get noFlashcardDecks => 'No decks yet. Create a deck to get started.';

  @override
  String get noMatchingFlashcards => 'No cards or decks match your search.';

  @override
  String get noFlashcardsInDeck => 'This deck does not have any cards yet.';

  @override
  String reviewQueueCounts(Object due, Object newCount) {
    return '$due due · $newCount new';
  }

  @override
  String flashcardReviewsCount(Object count) {
    return 'Reviews completed: $count';
  }

  @override
  String get startReview => 'Study now';

  @override
  String get showAnswer => 'Show answer';

  @override
  String get again => 'Again';

  @override
  String get hard => 'Hard';

  @override
  String get good => 'Good';

  @override
  String get easy => 'Easy';

  @override
  String flashcardSessionComplete(Object count) {
    return 'Session complete: $count cards reviewed.';
  }

  @override
  String get noCardsToReview => 'No new or due cards to study right now.';

  @override
  String get refreshReviewQueue => 'Refresh queue';

  @override
  String cardReviewCount(Object count) {
    return '$count reviews';
  }

  @override
  String get suspendedCard => 'Suspended';

  @override
  String get suspendCard => 'Suspend card';

  @override
  String get unsuspendCard => 'Unsuspend card';

  @override
  String get deleteFlashcard => 'Delete card';

  @override
  String get addFlashcard => 'Add card';

  @override
  String get editFlashcard => 'Edit card';

  @override
  String get cardTypeLabel => 'Card type';

  @override
  String get basicCard => 'Basic';

  @override
  String get clozeCard => 'Cloze deletion';

  @override
  String get clozeSyntaxHelp =>
      'Use c1::answer inside double curly braces to hide text during review.';

  @override
  String get tagsLabel => 'Tags';

  @override
  String get tagsHint => 'Separate tags with commas';

  @override
  String get attachImage => 'Attach image';

  @override
  String get cardTemplates => 'Card templates';

  @override
  String get templateTokensHelp =>
      'Use the Front, Back, FrontSide, and Tags tokens inside double curly braces.';

  @override
  String get frontTemplate => 'Front template';

  @override
  String get backTemplate => 'Back template';

  @override
  String get importAnkiText => 'Import Anki TSV/CSV';

  @override
  String get importAnkiPackage => 'Import Anki package (.apkg)';

  @override
  String get importAnkiAllFiles => 'Import Anki (all files)';

  @override
  String get exportAnkiPackage => 'Export Anki package (.apkg)';

  @override
  String get exportFlashcards => 'Export collection';

  @override
  String get importFlashcards => 'Import ReadCon collection';

  @override
  String importedFlashcards(Object count) {
    return 'Imported $count cards.';
  }

  @override
  String flashcardSaveError(Object error) {
    return 'Could not save flashcards: $error';
  }

  @override
  String pdfZoomError(Object error) {
    return 'Could not adjust PDF zoom: $error';
  }

  @override
  String get pdfNotReady => 'The PDF is still loading. Try again in a moment.';

  @override
  String get answerLabel => 'Answer';

  @override
  String get tapToRevealAnswer => 'Tap the card to reveal the answer';

  @override
  String get deleteFlashcardTooltip => 'Delete card';

  @override
  String get nextFlashcard => 'Next';

  @override
  String get signInWithGoogle => 'Sign in with Google';

  @override
  String googleSignInError(Object error) {
    return 'Google sign-in failed: $error';
  }

  @override
  String get toolPen => 'Pen';

  @override
  String get toolFreeHighlighter => 'Free highlighter';

  @override
  String get toolEraser => 'Eraser';

  @override
  String get toolLassoSelection => 'Rectangular selection';

  @override
  String get toolSelectText => 'Select text';

  @override
  String get toolEraseSelection => 'Erase selection';

  @override
  String get toolSelectMarkup => 'Select markup';

  @override
  String get toolMovePage => 'Pan page';

  @override
  String get toolLine => 'Line';

  @override
  String get toolArrow => 'Arrow';

  @override
  String get toolPolyline => 'Polyline';

  @override
  String get toolRectangle => 'Rectangle';

  @override
  String get toolEllipse => 'Ellipse';

  @override
  String get toolPolygon => 'Triangle';

  @override
  String get toolCloud => 'Cloud';

  @override
  String get toolLinearMeasure => 'Linear measure';

  @override
  String get toolLaserPointer => 'Laser pointer';

  @override
  String get toolInsertText => 'Insert text';

  @override
  String get toolCallout => 'Callout';

  @override
  String get toolHighlightText => 'Highlight text';

  @override
  String get toolUnderlineText => 'Underline text';

  @override
  String get toolWavyUnderline => 'Wavy underline';

  @override
  String get toolStrikethroughText => 'Strikethrough';

  @override
  String get toolClearTextMarkups => 'Clear text markups on this page';

  @override
  String get documentOpenFailure => 'Could not open this document';

  @override
  String get redactedSuffix => 'redacted';

  @override
  String get toolNote => 'Note';

  @override
  String get toolPin => 'Pin';

  @override
  String get toolMarkupLibrary => 'Markup library';

  @override
  String get toolInsertImage => 'Insert image';

  @override
  String get toolHyperlink => 'Hyperlink';

  @override
  String get toolAudioNote => 'Audio note';

  @override
  String get toolCapturePage => 'Capture page';

  @override
  String get toolBookmark => 'Add/remove bookmark';

  @override
  String get toolSignature => 'Signature';

  @override
  String get toolStamp => 'Stamp';

  @override
  String get toolCalibrateMeasurement => 'Calibrate measurement';

  @override
  String get toolMeasureLength => 'Measure length';

  @override
  String get toolMeasurePerimeter => 'Measure perimeter';

  @override
  String get toolMeasurePolyline => 'Measure polyline';

  @override
  String get toolMeasureArea => 'Measure area';

  @override
  String get toolMeasureVolume => 'Measure volume';

  @override
  String get toolMeasureRectangleArea => 'Measure rectangle area';

  @override
  String get toolRedactSafely => 'Redact securely';

  @override
  String get pronunciation => 'Pronunciation';

  @override
  String insertTextError(Object error) {
    return 'Could not insert the text: $error';
  }

  @override
  String editInsertedTextError(Object error) {
    return 'Could not save text changes: $error';
  }

  @override
  String deleteMarkupError(Object error) {
    return 'Could not delete the markup: $error';
  }

  @override
  String deleteHandwritingError(Object error) {
    return 'Could not delete the handwriting: $error';
  }

  @override
  String deleteInsertedTextError(Object error) {
    return 'Could not delete the text: $error';
  }

  @override
  String dictionaryResponseError(Object status) {
    return 'The dictionary returned HTTP $status.';
  }

  @override
  String get notificationsPermissionHint =>
      'Allow ReadCon notifications in your device settings.';

  @override
  String get reminderNotificationBody =>
      'Set aside a few minutes to continue reading.';

  @override
  String get reminderChannelName => 'Reading reminders';

  @override
  String get reminderChannelDescription =>
      'Daily reminder for your reading goal';

  @override
  String reminderSetConfirmation(Object time) {
    return 'Daily reminder set for $time.';
  }

  @override
  String reminderSetError(Object error) {
    return 'Could not set the reminder: $error';
  }

  @override
  String get bookmarkRemoved => 'Bookmark removed.';

  @override
  String get redactPermanently => 'Apply redaction permanently';

  @override
  String get calibrate => 'Calibrate';

  @override
  String get positiveDepthRequired => 'Enter a positive depth.';

  @override
  String applySecureRedactionError(Object error) {
    return 'Could not apply secure redaction: $error';
  }

  @override
  String saveMarkupPdfError(Object error) {
    return 'Could not write the markup to the PDF: $error';
  }

  @override
  String get imageWidthPoints => 'Width (pt)';

  @override
  String get imageInsertedSavedPdf => 'Image inserted and saved to the PDF.';

  @override
  String get invalidArticleUrl => 'Enter an HTTP or HTTPS URL.';

  @override
  String get createFlashcardFromSelection => 'Create flashcard from selection';

  @override
  String get zoomIn => 'Zoom in';

  @override
  String get zoomOut => 'Zoom out';

  @override
  String normalSpeechSpeed(Object percent) {
    return '$percent% of normal speed';
  }

  @override
  String get volumeDepthTitle => 'Volume depth';

  @override
  String get optionalNoteLabel => 'Optional note';

  @override
  String httpStatusError(Object status) {
    return 'The server returned HTTP $status.';
  }

  @override
  String get minutesSuffix => 'minutes';

  @override
  String readingTimeRecorded(Object minutes) {
    return 'Reading time recorded: $minutes minutes';
  }

  @override
  String highlightsCount(Object count) {
    return 'Highlights: $count';
  }

  @override
  String flashcardsCount(Object count) {
    return 'Flashcards: $count';
  }

  @override
  String studyFlashcardsCount(Object count) {
    return 'Study flashcards ($count)';
  }

  @override
  String minutesValue(Object minutes) {
    return '$minutes minutes';
  }

  @override
  String scaleSaved(Object value) {
    return 'Scale saved: $value units.';
  }

  @override
  String get measurementDepthUnits => 'Depth (units)';

  @override
  String get optionalAnswerLabel => 'Answer (optional)';

  @override
  String repliesCount(Object count) {
    return '$count replies';
  }

  @override
  String hyperlinkPrefix(Object url) {
    return 'Hyperlink: $url';
  }

  @override
  String selectedMarkup(Object kind) {
    return 'Selected: $kind';
  }

  @override
  String get authorLabel => 'Author';

  @override
  String get colorLabel => 'Color';

  @override
  String get selectColorTooltip => 'Select color';

  @override
  String get opacityLabel => 'Opacity';

  @override
  String get newFlashcardTitle => 'New flashcard';

  @override
  String fileSizeLimit(Object name) {
    return '$name: 8 MB local limit';
  }

  @override
  String get authorizeGoogleDrive => 'Authorize Google Drive';

  @override
  String get authorizeAccess => 'Authorize access';

  @override
  String get useGoogleDrive => 'Use Google Drive';

  @override
  String get reminderDisabled => 'Reminder disabled.';

  @override
  String get readingReminderTitle => 'Time to read';

  @override
  String get disableTimer => 'Disable timer';

  @override
  String get timerDisabled => 'Timer disabled.';

  @override
  String get questionLabel => 'Question';

  @override
  String get calculateButton => 'Calculate';

  @override
  String get decimalExample => 'E.g. 2.5';

  @override
  String progressCounter(Object current, Object total) {
    return '$current of $total';
  }

  @override
  String get languageKorean => 'Korean';

  @override
  String get playReading => 'Start reading';

  @override
  String get pauseReading => 'Pause reading';

  @override
  String get resumeReading => 'Resume reading';

  @override
  String get penFallback => 'Write with touch and mouse too';

  @override
  String get penDiagnostics => 'Pen diagnostics';

  @override
  String get penDiagnosticsHint =>
      'Hover, move and make a short stroke in the box. Repeat in B holding the side button before contact until after lifting the tip.';

  @override
  String get penBaseline => 'A · No button';

  @override
  String get penPressed => 'B · With button';

  @override
  String get penCopy => 'Copy test';

  @override
  String get penCopied => 'Test copied';

  @override
  String get penReset => 'Reset test';

  @override
  String get penSignals => 'Observed signals';

  @override
  String get penCompare => 'Try both steps to compare.';

  @override
  String get penDifference => 'Signals only in B';

  @override
  String get penNoDifference => 'No signal unique to B yet.';

  @override
  String get penManualCopy => 'Touch and hold to copy the report.';

  @override
  String get stylusModeLabel => 'Pen mode';

  @override
  String get selectTextToHighlight =>
      'Select a text passage before applying the highlighter.';

  @override
  String saveHighlightError(Object error) {
    return 'Could not save the highlight: $error';
  }

  @override
  String get insertedTextKind => 'Inserted text';

  @override
  String get driveContactSupport =>
      'Google Drive could not be connected. Please try again. If the problem persists, send feedback from ReadCon.';

  @override
  String get checkForUpdates => 'Check for updates';

  @override
  String get updateAvailable =>
      'An update is ready. Use the Update now button above Import.';

  @override
  String get updateReady => 'A ReadCon update is ready.';

  @override
  String get updateNow => 'Update now';

  @override
  String get updateDownloading =>
      'An update was found and is downloading. A notice will appear when it is ready.';

  @override
  String get alreadyUpToDate => 'ReadCon is up to date.';

  @override
  String get updateCheckFailed =>
      'Updates could not be checked right now. Please try again.';

  @override
  String get sendFeedback => 'Send feedback';

  @override
  String get feedbackTitle => 'Send feedback';

  @override
  String get feedbackCategory => 'Message type';

  @override
  String get feedbackBug => 'Report a problem';

  @override
  String get feedbackFeature => 'Suggest a feature';

  @override
  String get feedbackOther => 'Other';

  @override
  String get feedbackDescription => 'Comment';

  @override
  String get feedbackDescriptionHint =>
      'Tell us what happened or what you would like to see in ReadCon.';

  @override
  String get feedbackAddScreenshot => 'Add screenshot (optional)';

  @override
  String get feedbackRemoveScreenshot => 'Remove image';

  @override
  String get feedbackPrivacyNotice =>
      'Your report, image, and technical browser/platform details may be publicly visible for project tracking. Do not include passwords, documents, or personal information.';

  @override
  String get feedbackSend => 'Send';

  @override
  String get feedbackSent =>
      'Feedback sent. Thank you for helping improve ReadCon!';

  @override
  String get feedbackUnavailable =>
      'Feedback submission is currently unavailable. Please try again later.';

  @override
  String get feedbackSendFailed =>
      'Feedback could not be sent. Check your connection and try again.';

  @override
  String feedbackSendFailedDetails(String details) {
    return 'Feedback could not be sent. Details: $details';
  }

  @override
  String get feedbackDescriptionRequired =>
      'Enter a comment with at least 10 characters.';

  @override
  String get feedbackScreenshotTooLarge => 'The image must be 7 MB or smaller.';

  @override
  String get feedbackScreenshotUnsupported => 'Use a PNG, JPG, or WebP image.';

  @override
  String get oneDriveSync => 'Sync OneDrive';

  @override
  String get oneDriveClientMissing =>
      'Web sync requires MICROSOFT_OAUTH_WEB_CLIENT_ID in the repository variables.';

  @override
  String get oneDriveLoginRequired =>
      'Sign in with your Microsoft account to sync OneDrive.';

  @override
  String get oneDriveAuthorizationExpired =>
      'OneDrive authorization must be renewed. Select “Sync OneDrive” again.';

  @override
  String get oneDriveAlreadySynced =>
      'OneDrive and the library are already in sync.';

  @override
  String get oneDriveBackupIncompatible =>
      'The OneDrive backup is not compatible with this version of ReadCon.';

  @override
  String get oneDriveLibraryDownloaded => 'Library downloaded from OneDrive.';

  @override
  String get oneDriveLibraryUploaded => 'Library uploaded to OneDrive.';

  @override
  String get oneDriveSyncError =>
      'Could not sync with OneDrive. Check your connection and authorization, then try again.';

  @override
  String get oneDriveConcurrentChange =>
      'The OneDrive backup changed during synchronization. Please try again.';

  @override
  String get useOneDrive => 'Use OneDrive';

  @override
  String get move => 'Move';

  @override
  String get moveTo => 'Move to';

  @override
  String movedTo(Object path) {
    return 'Moved to $path';
  }

  @override
  String get undo => 'Undo';

  @override
  String get rootFolder => 'Root';

  @override
  String get currentLocation => 'Current location';

  @override
  String get newFolder => 'New folder';

  @override
  String get newSubfolder => 'New subfolder';

  @override
  String get renameFolder => 'Rename folder';

  @override
  String get deleteFolder => 'Delete folder';

  @override
  String folderImpact(Object decks, Object folders, Object path) {
    return 'The folder will be removed. Decks moved to $path — $decks. Subfolders moved — $folders.';
  }

  @override
  String get folderRemoved => 'Folder deleted';

  @override
  String get newDeck => 'New deck';

  @override
  String get newCard => 'New card';

  @override
  String get archiveDeck => 'Archive';

  @override
  String get archivedDecks => 'Archived';

  @override
  String get restoreDeck => 'Restore';

  @override
  String get reviewNow => 'Review now';

  @override
  String get reviewFolder => 'Review folder';

  @override
  String get includesChildren => 'Includes active decks in subfolders.';

  @override
  String get inboxHint => 'Cards created without choosing a deck go here.';

  @override
  String get transfer => 'Import and export';

  @override
  String get backupHint => 'ReadCon backup';

  @override
  String get studyHub => 'Custom review';

  @override
  String get deckStorage => 'Storage';

  @override
  String get studySetup => 'Study settings';

  @override
  String get fieldsModels => 'Fields and templates';

  @override
  String get noteFields => 'Fields';

  @override
  String get cardGrid => 'Grid';

  @override
  String get shareCsv => 'Share CSV';

  @override
  String get sortBy => 'Sort by';

  @override
  String get sortDue => 'Most due';

  @override
  String get sortRecent => 'Recently studied';

  @override
  String get sortCreated => 'Created';

  @override
  String get dueDate => 'Due date';

  @override
  String get cardSideA => 'Front';

  @override
  String get cardSideB => 'Back';

  @override
  String get gradeLabel => 'Rating';

  @override
  String selectedItems(Object count) {
    return 'Selected · $count';
  }

  @override
  String searchResults(Object count) {
    return 'Results · $count';
  }

  @override
  String get addTags => 'Add tags';

  @override
  String get removeTags => 'Remove tags';

  @override
  String get copyCards => 'Copy';

  @override
  String get confirmAction => 'Confirm';

  @override
  String get deleteSelection =>
      'Delete the selected cards and their review history?';

  @override
  String get commaTags => 'Comma-separated tags';

  @override
  String get gridSearch => 'Front, back, tags or rating';

  @override
  String get duplicateId =>
      'The destination already has a card with the same ID.';

  @override
  String get pinDeck => 'Pin';

  @override
  String get unpinDeck => 'Unpin';

  @override
  String get deckType => 'Deck type';

  @override
  String get frontLayout => 'Front layout';

  @override
  String get backLayout => 'Back layout';

  @override
  String get kindBasic => 'Default';

  @override
  String get kindLanguage => 'Language';

  @override
  String get kindCode => 'Code';

  @override
  String get kindCustom => 'Custom';

  @override
  String get styleAuto => 'Use deck type';

  @override
  String get styleCenter => 'Centered';

  @override
  String get styleLeft => 'Left aligned';

  @override
  String get styleCode => 'Monospace';

  @override
  String get styleLarge => 'Large';

  @override
  String get swatchBlue => 'Blue';

  @override
  String get swatchBlack => 'Black';

  @override
  String get swatchRed => 'Red';

  @override
  String get swatchGreen => 'Green';

  @override
  String get swatchPurple => 'Purple';

  @override
  String get swatchOrange => 'Orange';

  @override
  String get swatchYellow => 'Yellow';

  @override
  String get swatchTeal => 'Teal';

  @override
  String get swatchPink => 'Pink';

  @override
  String get swatchViolet => 'Violet';

  @override
  String get swatchRust => 'Dark orange';

  @override
  String get queueLabel => 'Queue';

  @override
  String get scheduleLabel => 'Scheduling';

  @override
  String get buttonsLabel => 'Buttons and keys';

  @override
  String get resetOptions => 'Restore defaults';

  @override
  String get defaultQueue => 'Due cards and up to 20 new cards';

  @override
  String get sessionLimit => 'Session limit';

  @override
  String get allEligible => 'All due and new cards';

  @override
  String get quickReview => 'Due only';

  @override
  String get sortTitle => 'Title';

  @override
  String get sortProgress => 'Progress';

  @override
  String get importOrder => 'Import order';

  @override
  String get allBooks => 'All';

  @override
  String get notStarted => 'Not started';

  @override
  String get readingNow => 'Reading';

  @override
  String get finishedBooks => 'Finished';

  @override
  String get keyboardOptions => 'Keyboard shortcuts';

  @override
  String get showIntervals => 'Show intervals';

  @override
  String get reverseRatings => 'Reverse rating order';

  @override
  String get largeRatings => 'Large buttons';

  @override
  String get repeatErrors => 'Repeat missed cards';

  @override
  String get timerLabel => 'Timer';

  @override
  String get goalSetting => 'Daily goal (0 disables)';

  @override
  String get fontSetting => 'Font size (12–60)';

  @override
  String get invalidSetting => 'Invalid value';

  @override
  String get retentionLabel => 'Target retention';

  @override
  String get lastSynced => 'Last sync';

  @override
  String get bookCollection => 'Collection';

  @override
  String get noCollection => 'Unfiled';

  @override
  String get allCollections => 'All collections';

  @override
  String get emptyBookSearch => 'No books found.';

  @override
  String get pureBlack => 'Pure black in dark mode';

  @override
  String moveLinked(Object count) {
    return 'Linked cards will move with their note so they can still be edited together. Total cards — $count.';
  }

  @override
  String deleteBatch(Object count) {
    return 'Delete all $count selected decks with their cards and review histories?';
  }

  @override
  String get deleteBatchDone => 'Decks deleted';

  @override
  String get newFolderHere => 'New folder here';

  @override
  String get searchFolders => 'Search folders';

  @override
  String get searchDecks => 'Search decks';

  @override
  String get moveHere => 'Move here';

  @override
  String get deckRemoved => 'Deck deleted';

  @override
  String get cardsRemoved => 'Cards deleted';

  @override
  String get cardsCopied => 'Cards copied';

  @override
  String get selectItem => 'Select';

  @override
  String get selectEvery => 'Select all';

  @override
  String get clearSelected => 'Clear selection';

  @override
  String get onlyDecks => 'Available for decks only';

  @override
  String get simpleCard => 'Simple card';

  @override
  String get fieldCard => 'Card with fields';

  @override
  String get newestFirst => 'Newest first';

  @override
  String get previewLabel => 'Preview';

  @override
  String get captureFailed =>
      'Could not capture media. Check browser permissions.';

  @override
  String get inlineImage => 'Inline image';

  @override
  String get clearColor => 'Clear color';

  @override
  String get studyPause => 'Pause';

  @override
  String get studyPaused => 'Session paused';

  @override
  String get studyResume => 'Resume';

  @override
  String get cardDetails => 'Card details';

  @override
  String get hideAnswer => 'Hide answer';

  @override
  String get perAnswer => 'per answer';

  @override
  String get rateApp => 'Rate ReadCon on GitHub';

  @override
  String get dismissInvite => 'Dismiss';

  @override
  String get weekly => 'Last 7 days';

  @override
  String get reviewsMetric => 'Reviews';

  @override
  String get minutesMetric => 'Minutes';

  @override
  String get retentionMetric => 'Retention';

  @override
  String get streakMetric => 'Day streak';

  @override
  String get forecastTitle => 'Next 30 days';

  @override
  String get forecastHelp =>
      'Today includes overdue cards. New and suspended cards are excluded.';

  @override
  String get awardsTitle => 'Achievements';

  @override
  String get weeklyHelp =>
      'Retention excludes the first presentation. A dash means no data.';

  @override
  String get stabilityLabel => 'Stability (days)';

  @override
  String get difficultyLabel => 'Difficulty';

  @override
  String get recallLabel => 'Recall probability';

  @override
  String get firstRatingHint => 'Estimates start after the first rating.';

  @override
  String get freshLabel => 'New';

  @override
  String get todayLabel => 'Today';

  @override
  String get fieldTitle => 'Field';

  @override
  String get fieldText => 'Text';

  @override
  String get fieldTts => 'Read aloud';

  @override
  String get fieldImage => 'Image';

  @override
  String get fieldAudio => 'Audio';

  @override
  String get fieldBlank => 'Fill in the blank';

  @override
  String get fieldChoice => 'Multiple choice';

  @override
  String get editModel => 'Edit template';

  @override
  String get fillCard => 'Fill in card';

  @override
  String get optionalField => 'Optional';

  @override
  String get fieldRequired => 'Required field';

  @override
  String get fieldNameError => 'Use a unique name without @ or braces.';

  @override
  String get removeField => 'Remove field';

  @override
  String get changeField => 'Discard this field’s content?';

  @override
  String get chooseMedia => 'Choose file';

  @override
  String get ttsHint =>
      'Read aloud when the answer appears. Adjust the voice in study settings.';

  @override
  String get choiceHint =>
      'Correct answer first. Separate options with a vertical bar.';

  @override
  String get alsoReverse => 'Also create the reverse';

  @override
  String get reverseLocked => 'Available only when creating a card.';

  @override
  String get unknownField => 'Unknown field in template';

  @override
  String get missingField => 'Check the names and values of required fields.';

  @override
  String get missingMedia => 'Choose media for the field';

  @override
  String get exerciseReverse => 'Disable reverse cards for exercises';

  @override
  String get differentOptions =>
      'Separate distinct choices with a vertical bar.';

  @override
  String get markCaption => 'Enter a caption for the marker';

  @override
  String get fillTemplates => 'Fill in both templates';

  @override
  String get clozeFront =>
      'Place the cloze on the front and disable reverse cards';

  @override
  String get termName => 'Term';

  @override
  String get meaningName => 'Meaning';

  @override
  String get exampleName => 'Example';

  @override
  String get saveReviewName => 'Save review';

  @override
  String get reviewName => 'Review name';

  @override
  String get uniqueReview => 'Choose a different name.';

  @override
  String get reviewDeleted => 'Review deleted';

  @override
  String get coursePlans => 'Study plans and courses';

  @override
  String get courseHint =>
      'Study all active cards in the section, even before they are due. Each rating updates the schedule.';

  @override
  String get createCourseLabel => 'New course';

  @override
  String get tagList => 'Any tag (comma-separated)';

  @override
  String get studyAction => 'Review';

  @override
  String get courseDone => 'Completed';

  @override
  String get courseSections => 'Sections completed';

  @override
  String get missingDeck => 'Missing deck';

  @override
  String get sectionEmpty => 'No cards available. Check the deck and tag.';

  @override
  String get catalogRemoved => 'Catalog removed';

  @override
  String get readingSample =>
      'A good read starts with a page that feels comfortable on the eyes.';

  @override
  String get slateSwatch => 'Slate';

  @override
  String get indigoSwatch => 'Indigo';

  @override
  String get originalColor => 'Previous color';

  @override
  String get catalogSaveFailure => 'Could not save catalogs.';

  @override
  String get importAnkiShort => 'Import from Anki';

  @override
  String get swipeLabel => 'Swipe';

  @override
  String get listenAgain => 'Listen again';

  @override
  String get editorCode => 'Code';

  @override
  String get editorBold => 'Bold';

  @override
  String get editorItalic => 'Italic';

  @override
  String get editorList => 'List';

  @override
  String get editorNumbered => 'Numbered list';

  @override
  String get editorCamera => 'Take a photo';

  @override
  String get editorMic => 'Record audio';

  @override
  String get firstStudyTitle => 'First review';

  @override
  String get firstStudyHelp =>
      'Tap to reveal the answer. Use the rating buttons or swipe in the direction shown on screen. Return to the same review to pick up where you left off.';

  @override
  String get startSession => 'Start';

  @override
  String get customUnit => 'units';

  @override
  String get pointsUnit => 'pt';

  @override
  String get unitName => 'Unit';

  @override
  String get scaleAll => 'Apply to all pages';

  @override
  String get clearScale => 'Remove calibration';

  @override
  String get pdfMeasureOnly => 'Measurements are available only in PDF files';

  @override
  String get calibratedScale => 'Calibrated scale';
}
