// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appearanceSettings => 'Reading customization';

  @override
  String get appLock => 'App lock';

  @override
  String get appLockHint => 'Password and device unlock';

  @override
  String get bridgeLockTitle => 'App lock';

  @override
  String get bridgeLockInfo => 'Enter your password when opening or returning to ReadCon. This lock applies only to this browser and does not encrypt files. Keep your password safe. There is no email recovery.';

  @override
  String get bridgeLockPassword => 'Password';

  @override
  String get bridgeLockCurrent => 'Current password';

  @override
  String get bridgeLockNew => 'New password (at least 8 characters)';

  @override
  String get bridgeLockConfirm => 'Confirm new password';

  @override
  String get bridgeLockMismatch => 'Use at least 8 characters and enter the same password twice.';

  @override
  String get bridgeLockWrong => 'Incorrect password. Try again.';

  @override
  String get bridgeLockError => 'Cannot access app lock. Check your browser storage.';

  @override
  String get bridgeLockDevice => 'Use biometrics or device passcode';

  @override
  String get bridgeLockDeviceError => 'Verification cancelled or unsupported. You can still use your password.';

  @override
  String get bridgeLockChange => 'Change password';

  @override
  String get bridgeLockCreate => 'Create password';

  @override
  String get bridgeLockRemove => 'Remove lock';

  @override
  String get bridgeLockUnlock => 'Unlock';

  @override
  String get bridgeLockNow => 'Lock now';

  @override
  String get bridgeLockEnable => 'Enable biometrics or device passcode';

  @override
  String get bridgeLockDisable => 'Disable device unlock';

  @override
  String get bridgeLockUnsupported => 'Device unlock unavailable in this browser.';

  @override
  String get bridgeLockManage => 'Enter your current password to change or remove protection.';

  @override
  String get bridgeLockWait => 'Wait a few seconds before trying again.';

  @override
  String get appTheme => 'App theme';


  @override
  String get analyticsPrivacySettings => 'Privacy and usage metrics';

  @override
  String get analyticsPrivacyBasicStatus =>
      'Basic cookie-free measurement is active';

  @override
  String get analyticsPrivacyFullStatus => 'Full metrics are enabled';

  @override
  String get analyticsPrivacyOffStatus => 'Measurement is disabled';

  @override
  String get analyticsConsentTitle => 'How ReadCon measures usage';

  @override
  String get analyticsConsentDescription =>
      'Basic measurement starts by default and sends Google Analytics access signals without cookies or persistent analytics identifiers to understand usage volume. These signals may include IP address, browser and screen resolution; they record access events but cannot reliably distinguish unique people. The ReadCon version is included in both measurement modes. If you allow full metrics, analytics cookies may also recognize returning visits. We do not send book names, reading content, notes, flashcards, notebooks or in-app searches. You can change or disable measurement at any time in App theme → Privacy and usage metrics.';

  @override
  String get analyticsConsentFull => 'Allow full metrics';

  @override
  String get analyticsConsentBasic => 'Keep basic metrics only';

  @override
  String get analyticsConsentOff => 'Disable all metrics';

  @override
  String get analyticsConsentClose => 'Close';

  @override
  String get analyticsPrivacyPolicy => 'Read privacy policy';

  @override
  String get analyticsConsentSaved => 'Metrics preference saved.';

  @override
  String get analyticsConsentSaveFailed =>
      'Could not save this preference in the browser.';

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
  String get readerAppearance => 'Reading customization';

  @override
  String get readingMode => 'Reading mode';

  @override
  String get readerTwoPages => 'Two pages side by side';

  @override
  String get readerTwoPagesHint => 'On phones, the reader stays in landscape. On tablets, it follows screen rotation.';

  @override
  String readerSpread(int first, int last, int total) => 'Pages $first–$last of $total';

  @override
  String shortSeconds(int value) => '$value sec';

  @override
  String shortMinutes(int value) => '$value min';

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
  String get readerContents => 'Contents';

  @override
  String get readerReturn => 'Return to previous position';

  @override
  String get readerChapter => 'Chapter title';

  @override
  String get readerAdd => 'Add chapter here';

  @override
  String get readerChange => 'Edit chapter';

  @override
  String get readerHere => 'Use current position';

  @override
  String get readerEmpty => 'No chapters found';

  @override
  String get readerComfort => 'Reading comfort';

  @override
  String get readerSides => 'Side margins';

  @override
  String get readerTrim => 'PDF side trim';

  @override
  String get readerTrimHint => 'Zooms into the center without changing the file. Use single-page mode.';

  @override
  String get readerJustified => 'Justify text';

  @override
  String get readerHyphens => 'Portuguese hyphenation';

  @override
  String get readerScroll => 'Auto-scroll';

  @override
  String get readerStopScroll => 'Stop auto-scroll';

  @override
  String get readerSpeed => 'Seconds per screen';

  @override
  String get readerEta => 'Estimated time left';

  @override
  String get readerBookTime => 'Book';

  @override
  String get readerSectionTime => 'Chapter';

  @override
  String get readerEstimateHint => 'Starts at 220 words per minute or 1 minute per page and adapts as you read.';

  @override
  String get readerSaveFailure => 'Could not save reading changes.';

  @override
  String get readerPtTerm => 'Term in Portuguese';

  @override
  String get readerWiki => 'Open in Wiktionary';

  @override
  String get readerWikiSource => 'Wiktionary · CC BY-SA';

  @override
  String get readerSpreadsHint => 'Turn off two-page mode to trim margins.';

  @override
  String get readerScrollHint => 'Tap the content to stop. In paged mode, one screen advances at a time.';

  @override
  String get dictionaryLookup => 'Look up term';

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
  String get bridgeGateTitle => 'All your studies in one place.';

  @override
  String get bridgeGateIntro =>
      'Install ReadCon on your device to start studying.';

  @override
  String get bridgeGateFree => 'Free';

  @override
  String get bridgeGateOffline => 'Works offline';

  @override
  String get bridgeGateStore => 'No app store needed';

  @override
  String get bridgeGateUpdates => 'Automatic updates';

  @override
  String get bridgeGateOpen =>
      'Already installed? Open ReadCon from its app icon.';

  @override
  String get bridgeGateAndroid =>
      'If the option is missing, open this page in an up-to-date version of Chrome.';

  @override
  String get bridgeGateBackup => 'Used ReadCon in this browser before?';

  @override
  String get bridgeGateExport => 'Back up data from this browser';

  @override
  String get bridgeGateFailure => 'Could not load ReadCon.';

  @override
  String get gateTransfer =>
      'Save a copy before installing. On iPhone and iPad, browser and app data may be separate. If your installed library is empty, restore the copy in ReadCon.';

  @override
  String get gateReturn => 'Back to installation';

  @override
  String get archiveClosed => 'The file was closed. Reopen the book.';

  @override
  String get bridgeInvalidPdfPage =>
      'The PDF page size or rotation is invalid.';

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
  String get pwaInstalling => 'Confirm installation in your browser…';

  @override
  String get pwaPending => 'Waiting for browser confirmation…';

  @override
  String get pwaAdded => 'I installed it';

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
  String get driveConnecting => 'Checking access';

  @override
  String get driveComparing => 'Comparing versions';

  @override
  String get driveSaving => 'Waiting for local changes';

  @override
  String get driveListing => 'Finding files';

  @override
  String get driveSending => 'Uploading data';

  @override
  String get driveReceiving => 'Downloading data';

  @override
  String get driveFinishing => 'Finishing backup';

  @override
  String get driveQueued => 'Waiting for another sync';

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
  String saveHandwritingError(Object error) {
    return 'Could not save the handwriting: $error';
  }

  @override
  String saveBookmarkError(Object error) {
    return 'Could not save the bookmark: $error';
  }
  @override
  String saveBookFavoriteError(Object error) {
    return 'Could not update favorites: $error';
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
  String get readerVoiceHint =>
      'Download voices in your device’s speech or accessibility settings and refresh this list. Your browser may limit the available voices.';

  @override
  String get voiceSpeed => 'Voice and speed';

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
  String get readAloudSpeedTitle => 'Read aloud';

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
      'The copy will remove content from all marked areas. Review it before sharing. Other occurrences, comments, metadata and attachments may remain. The original will be preserved.';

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
  String get gradeAgain => 'Again';

  @override
  String get advancedTemplateEditor => 'Edit advanced markup';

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
  String mediaPlayError(Object error) {
    return 'Could not play the audio: $error';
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
  String get volumeBaseArea => 'Base area';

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
  String get recentDestinations => 'Recent destinations';

  @override
  String get discardChangesTitle => 'Discard changes?';

  @override
  String get discardChangesMessage => 'Your unsaved changes will be lost.';

  @override
  String get discardChanges => 'Discard';

  @override
  String movedTo(Object path) {
    return 'Moved to $path';
  }

  @override
  String get editablePdf => 'Export full editable PDF';

  @override
  String get redoEdit => 'Redo';

  @override
  String get addRedaction => 'Mark another area';

  @override
  String get finishVertices => 'Finish measurement';

  @override
  String get customHex => 'Custom color (#RRGGBB)';

  @override
  String get tapVertices => 'Tap vertices or draw freehand';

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
  String selectedHidden(Object count) {
    return '$count hidden by filter';
  }

  @override
  String masteredPercent(Object percent) {
    return 'Mastered · $percent%';
  }

  @override
  String get localBackupSection => 'Local backup';

  @override
  String get folderSelectionActionWarning =>
      'Folders are selected; batch archive and delete apply to decks only.';

  @override
  String get reviewMistakes => 'Review mistakes';

  @override
  String get importingAnkiPackage => 'Importing and organizing Anki decks…';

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
  String get maxIntervalDays => 'Maximum interval in days (1 to 36500)';

  @override
  String get scheduleLabel => 'Scheduling';

  @override
  String get buttonsLabel => 'Buttons and keys';

  @override
  String get resetOptions => 'Restore defaults';

  @override
  String get defaultQueue => 'Due cards and up to 20 new cards per day';

  @override
  String get sessionLimit => 'Session limit';

  @override
  String get allEligible => 'All due and new cards';

  @override
  String get quickReview => 'Due only';

  @override
  String get sortAlphabetical => 'A–Z';

  @override
  String get ankiPackageLabel => 'Anki · .apkg';

  @override
  String get googleDriveLabel => 'Google Drive';

  @override
  String get oneDriveLabel => 'OneDrive';

  @override
  String get urlExample => 'https://…';

  @override
  String get opdsExample => 'https://example.org/catalog.atom';

  @override
  String get geminiLabel => 'Gemini';

  @override
  String get geminiNotebookLabel => 'Gemini Notebook';

  @override
  String get sm2Label => 'SM-2';

  @override
  String get fsrsLabel => 'FSRS';

  @override
  String get sortTitle => 'Title';

  @override
  String get sortProgress => 'Progress';

  @override
  String get sortLastOpened => 'Last opened';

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
  String get editorInlineCode => 'Inline code';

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

  @override
  String awardsProgress(Object earned, Object total) {
    return '$earned of $total';
  }

  @override
  String closePane(Object name) {
    return 'Close $name';
  }

  @override
  String get deviceSettingsSummary =>
      'Study reminders, vibration and shortcuts';

  @override
  String exportFailureDetails(Object error) {
    return 'Export failed. $error';
  }

  @override
  String get fixedBookLayoutHint =>
      'This book keeps its layout while drawings exist.';

  @override
  String folderDeleteConfirmation(Object path, Object destination) {
    return 'Delete “$path”? Documents and subfolders will move to “$destination”. No files will be deleted.';
  }

  @override
  String get folderDestinationConflict =>
      'That folder name already exists at the destination. Rename it first.';

  @override
  String get freehandMarkerHint =>
      'No selectable text. Use the freehand marker.';

  @override
  String importValidRowsPrompt(Object value1) {
    return 'Rows $value1. Import valid cards only?';
  }

  @override
  String invalidClozeCount(Object value1) {
    return 'Cards without a valid cloze: $value1';
  }

  @override
  String get libraryExportBlocked =>
      'Export was blocked because the library did not load completely.';

  @override
  String get libraryLoadBlocked =>
      'Could not load the entire library. Saving has been disabled to prevent data loss.';

  @override
  String get librarySaveBlocked =>
      'Saving was blocked to protect data that could not be loaded.';

  @override
  String get librarySyncBlocked =>
      'Sync was blocked because the library did not load completely.';

  @override
  String get linkedSectionsWarning =>
      '\nCourse sections linked to this deck will be unavailable and can be skipped.';

  @override
  String get localVoiceUnavailable =>
      'Local voice unavailable. Install a voice on your device or choose another language.';

  @override
  String get notebookDeleteWarning =>
      'All contents will be deleted from this device.';

  @override
  String get enableNotifications => 'Enable notifications';

  @override
  String get notificationsAllowed => 'Notification permission granted.';

  @override
  String get notificationSubscriptionFailed => 'Permission granted, but registration failed. Check your connection and reopen the app.';

  @override
  String get notificationPermissionHint =>
      'Allow notifications in your browser settings.';

  @override
  String get ocrBeforeSearch => 'Run OCR on the pages you want to search.';

  @override
  String get ocrSearchTitle => 'Search pages recognized by OCR in this session';

  @override
  String get pdfLayerResolutionReduced =>
      'Large page. Image layer resolution was reduced to save memory.';

  @override
  String get popupLinksHint =>
      'Applies to annotation and catalog links. If the window is blocked, the browser opens the link normally.';

  @override
  String get positiveIntegerRequired =>
      'Enter a whole number greater than zero.';

  @override
  String get readerTouchDisabled =>
      'Touch disabled. Use the arrows to change pages.';

  @override
  String reminderAt(Object start) {
    return 'At $start';
  }

  @override
  String get reminderBulletinBody =>
      'Under On this device, open Study reminders. Choose the days and interval, and whether to receive reminders only when reviews are due or your goal is pending.';

  @override
  String get reminderBulletinTitle => 'Reminders even when the app is closed';

  @override
  String get reminderCancelPending =>
      'Disabled on this device. Cancellation will be retried when you reconnect.';

  @override
  String reminderEnd(Object value1) {
    return 'End · $value1';
  }

  @override
  String get reminderEndError =>
      'Choose an end time that allows at least two notifications on the same day.';

  @override
  String get reminderFilterHint =>
      'You will be notified if at least one condition applies.';

  @override
  String reminderInterval(Object start, Object end, Object interval) {
    return '$start – $end · every $interval min';
  }

  @override
  String get reminderIntervalError =>
      'Choose an interval between 15 and 720 minutes.';

  @override
  String get reminderIosHint => 'On iPhone, open the app from the Home Screen.';

  @override
  String get reminderNoFilters =>
      'Without filters, you receive a reminder at every scheduled time.';

  @override
  String reminderPaused(
    Object day,
    Object month,
    Object time,
    Object frequency,
  ) {
    return 'Paused until $month/$day at $time\n$frequency';
  }

  @override
  String get reminderSaveFailed =>
      'Could not save. Check your connection and try again.';

  @override
  String get reminderSetupHint =>
      'Choose how often and on which days to receive reminders, even when the app is closed.';

  @override
  String get reminderTimeZoneHint =>
      'Even when the app is closed, in the local time of this device.';

  @override
  String resumeReviewPrompt(Object pending, Object current) {
    return 'Resume the $pending pending cards or start a new queue with the current filters ($current)?';
  }

  @override
  String get returnToStartHint =>
      'Go back to the start of the pane you want to close.';

  @override
  String get reviewVibrationHint =>
      'Vibrate briefly when you rate your answer, if supported by your device.';

  @override
  String get selectPassageHint => 'Select to highlight with a note or search';

  @override
  String get skipSectionPrompt =>
      'This section is unavailable. Skip it and continue the course?';

  @override
  String get splitBulletinBody =>
      'On a tablet or computer, use split screen to write a summary while reading the PDF.';

  @override
  String get splitBulletinTitle => 'Study material and notebook side by side';

  @override
  String get studyShortcutHint =>
      'Enter one character per action. Leave blank to use the space bar.';

  @override
  String studyStatsSummary(Object progress, Object goal, Object streak) {
    return '$progress$goal cards today · $streak days in a row';
  }

  @override
  String get ui100000Reviews => '100,000 reviews';

  @override
  String get ui10000Reviews => '10,000 reviews';

  @override
  String get ui30DaysInARow => '30 days in a row';

  @override
  String get ui365DaysInARow => '365 days in a row';

  @override
  String get ui7DaysInARow => '7 days in a row';

  @override
  String get automaticConflict => 'Open cloud sync and sync to choose which version to keep.';

  @override
  String get feedbackAttachmentFailed => 'Feedback sent, but the screenshot was not attached.';

  @override
  String get uiAbout => 'About';

  @override
  String get uiAboutTheEditor => 'About ReadCon';

  @override
  String get buildTesting => 'Testing';

  @override
  String get buildProduction => 'Production';

  @override
  String get buildLocal => 'Local build';

  @override
  String uiActivityInDays(Object year, Object days) {
    return 'Activity in $year · $days days';
  }

  @override
  String get uiAddNote => 'Add note';

  @override
  String get uiAddSection => 'Add section';

  @override
  String get uiAdvanced => 'Advanced';

  @override
  String get uiAgenda => 'Agenda';

  @override
  String get uiAllowMicrophoneAccess => 'Allow microphone access';

  @override
  String uiAnswer(Object value1) {
    return 'Answer: $value1';
  }

  @override
  String get uiApply => 'Apply';

  @override
  String get uiAutomatic => 'Automatic';

  @override
  String get uiAutomaticLocalVoice => 'Automatic (local voice)';

  @override
  String get uiBackUpYourNewAnnotations => 'Back up your new annotations';

  @override
  String get uiBlockDeleted => 'Block deleted';

  @override
  String get uiBookUnavailable => 'Book unavailable';

  @override
  String get uiBookmarks => 'Bookmarks';

  @override
  String get uiBulletinBoard => 'Bulletin board';

  @override
  String get uiCaptureAPageRegion => 'Capture a page region';

  @override
  String uiCardAddedTo(Object name) {
    return 'Card added to $name';
  }

  @override
  String get uiCardEditor => 'Card editor';

  @override
  String get uiCharacter => 'character';

  @override
  String get uiPaperA4 => 'A4 · 210 × 297 mm';

  @override
  String get uiPaperA5 => 'A5 · 148 × 210 mm';

  @override
  String get uiPaperLetter => 'Letter · 8.5 × 11 in';

  @override
  String get uiCharacters => 'characters';

  @override
  String get uiChooseAPage => 'Choose a page';

  @override
  String get uiChooseAUniqueKey => 'Choose a unique key';

  @override
  String get uiChooseAnImageFile => 'Choose an image file';

  @override
  String get uiChooseAtLeastOneDay => 'Choose at least one day.';

  @override
  String get uiChooseDeck => 'Choose deck';

  @override
  String get uiChoosePosition => 'Choose position';

  @override
  String get uiCoral => 'Coral';

  @override
  String get uiCornellNotes => 'Cornell notes';

  @override
  String get uiCorrect => '✓ Correct';

  @override
  String get uiCouldNotCompleteTheAction => 'Could not complete the action';

  @override
  String uiCouldNotImport(Object file, Object error) {
    return 'Could not import $file: $error';
  }

  @override
  String get uiCouldNotOpenGitHub => 'Could not open GitHub.';

  @override
  String get uiCouldNotReadAloudCheckTheLocal =>
      'Could not read aloud. Check the local voice in study settings.';

  @override
  String uiCouldNotReadPage(Object value1) {
    return 'Could not read page $value1';
  }

  @override
  String uiCouldNotRemoveBook(Object error) {
    return 'Could not remove book: $error';
  }

  @override
  String get uiCouldNotSaveTryAgain => 'Could not save. Try again.';

  @override
  String get uiCourseName => 'Course name';

  @override
  String get uiCreateCourse => 'Create course';

  @override
  String get uiCustomize => 'Customize';

  @override
  String get uiDarkerColorsIndicateMoreReviews =>
      'Darker colors indicate more reviews.';

  @override
  String get uiDecisions => 'Decisions';

  @override
  String get uiDeleteBlock => 'Delete block';

  @override
  String get uiDeleteNotebook => 'Delete notebook';

  @override
  String get uiDeletePage => 'Delete page';

  @override
  String uiDeletePrompt(Object value1) {
    return 'Delete “$value1”?';
  }

  @override
  String get uiDeleteSection => 'Delete section';

  @override
  String get uiDisableTouch => 'Disable touch';

  @override
  String get uiDiscard => 'Discard';

  @override
  String get uiDiscardRecording => 'Discard recording';

  @override
  String get uiDiscardRecordingPrompt => 'Discard recording?';

  @override
  String get uiDone => 'Done';

  @override
  String get uiDownloadRequested => 'Download requested';

  @override
  String get uiDragAcrossItemsToErase => 'Drag across items to erase';

  @override
  String get uiDragOnThePageToDraw => 'Drag on the page to draw';

  @override
  String get uiDragToMeasure => 'Drag to measure';

  @override
  String get uiDragToNavigate => 'Drag to navigate';

  @override
  String get uiDrawATranslucentStroke => 'Draw a translucent stroke';

  @override
  String get uiDuplicate => 'Duplicate';

  @override
  String get uiDuplicatePage => 'Duplicate page';

  @override
  String get uiEditSchedule => 'Edit schedule';

  @override
  String get uiEditorFailedRetry => 'Editor failed. Retry';

  @override
  String get uiEmptyFolder => 'Empty folder';

  @override
  String get uiEnable => 'Enable';

  @override
  String get uiEnterAName => 'Enter a name';

  @override
  String get uiEnterATopic => 'Enter a topic';

  @override
  String get uiEraserSize => 'Eraser size';

  @override
  String uiErrorImporting(Object name, Object error) {
    return 'Error importing $name: $error';
  }

  @override
  String uiErrorSavingSession(Object value1) {
    return 'Error saving session: $value1';
  }

  @override
  String get uiEveryDay => 'Every day';

  @override
  String get uiExportCancelled => 'Export cancelled';

  @override
  String get uiExportFailed => 'Export failed';

  @override
  String get uiExportMarkdown => 'Export Markdown';

  @override
  String get uiExportNotebook => 'Export notebook';

  @override
  String get uiExportNotebooks => 'Export notebooks';

  @override
  String get uiExportPageAsMarkdown => 'Export page as Markdown';

  @override
  String get uiExportRawData => 'Export raw data';

  @override
  String get uiExportValidCardsOnly => 'Export valid cards only';

  @override
  String get addToFavorites => 'Add to favorites';

  @override
  String get removeFromFavorites => 'Remove from favorites';

  @override
  String get uiFavorite => 'Favorite';

  @override
  String uiField(Object name) {
    return 'Field · $name';
  }

  @override
  String get uiFieldUnavailable => 'Field unavailable';

  @override
  String get uiFileExported => 'File exported';

  @override
  String get uiFindAndExportAnnotations => 'Find and export annotations';

  @override
  String get uiFlashcardsAreDueForReview => 'Flashcards are due for review';

  @override
  String get uiFolderAlreadyExists => 'Folder already exists';

  @override
  String get uiFolderName => 'Folder name';

  @override
  String get uiFolders => 'Folders';

  @override
  String get drawingLayoutHint =>
      'Font and layout are fixed to keep drawings aligned with text.';

  @override
  String get uiFor1Hour => 'For 1 hour';

  @override
  String get uiFor24Hours => 'For 24 hours';

  @override
  String get uiFor7Days => 'For 7 days';

  @override
  String uiFreeSpaceOnPrompt(Object provider) {
    return 'Free space on $provider?';
  }

  @override
  String get uiFri => 'Fri';

  @override
  String get uiFromTheBeginning => 'From the beginning';

  @override
  String get uiFromTheSelection => 'From the selection';

  @override
  String get uiGoBackAndFix => 'Go back and fix';

  @override
  String get uiHandwriting => 'Handwriting';

  @override
  String get uiHeading => 'Heading';

  @override
  String get uiHide => 'Hide';

  @override
  String get uiHighlightAPassageWithoutANote =>
      'Highlight a passage without a note';

  @override
  String get uiImportCouldNotBeSavedRetry =>
      'Import could not be saved. Retry.';

  @override
  String get uiImportNotebooks => 'Import notebooks';

  @override
  String get uiImportValidCards => 'Import valid cards';

  @override
  String get uiInbox => 'Inbox';

  @override
  String get uiIntervalInMinutes => 'Interval in minutes';

  @override
  String get uiInvalidName => 'Invalid name';

  @override
  String uiInvalidRows(Object value1) {
    return 'Invalid rows: $value1';
  }

  @override
  String get uiItemDeleted => 'Item deleted';

  @override
  String itemsKeptLocked(Object count) => 'Locked items kept: $count';

  @override
  String uiItemsDeleted(Object count) {
    return 'Items deleted: $count';
  }

  @override
  String get uiKeepOnPage => 'Keep on page';

  @override
  String get uiKeepRecording => 'Keep recording';

  @override
  String get uiKeyIdeas => 'Key ideas';

  @override
  String get uiLastBackup => 'Last backup';

  @override
  String get uiLetter => 'Letter';

  @override
  String get uiLilac => 'Lilac';

  @override
  String get uiLinkBook => 'Link book';

  @override
  String get uiLinkPage => 'Link page';

  @override
  String get uiLocalStorageUnavailable => 'Local storage unavailable.';

  @override
  String get uiLocalVoice => 'Local voice';

  @override
  String get uiLock => 'Lock';

  @override
  String get uiMarkerWidth => 'Marker width';

  @override
  String get uiMeeting => 'Meeting';

  @override
  String get uiMon => 'Mon';

  @override
  String get uiMoveDown => 'Move down';

  @override
  String get uiMoveToFolder => 'Move to folder';

  @override
  String get uiMoveToSection => 'Move to section';

  @override
  String get uiMoveUp => 'Move up';

  @override
  String get uiName => 'Name';

  @override
  String get uiNewNotebook => 'New notebook';

  @override
  String get uiNewPage => 'New page';

  @override
  String get uiNewPageSize => 'New page size';

  @override
  String get uiNewSection => 'New section';

  @override
  String get uiNextMonth => 'Next month';

  @override
  String get uiNextSteps => 'Next steps';

  @override
  String get uiNoActiveCardsInThisSection => 'No active cards in this section';

  @override
  String get uiNoBackupRecorded => 'No backup recorded';

  @override
  String get uiNoHighlightsOrNotesInThisBook =>
      'No highlights or notes in this book yet.';

  @override
  String get uiNoItemsAvailable => 'No items available';

  @override
  String get uiNoResultsOnRecognizedPages => 'No results on recognized pages.';

  @override
  String get uiNotebook => 'Notebook';

  @override
  String get uiNotebooks => 'Notebooks';

  @override
  String get uiNotebooksImportedAsCopies => 'Notebooks imported as copies';

  @override
  String get uiNotes => 'Notes';

  @override
  String get uiOff => 'Off';

  @override
  String get uiOnceADay => 'Once a day';

  @override
  String get uiOnlyOnThisDevice => 'Only on this device';

  @override
  String get uiOnlyTheSelectedText => 'Only the selected text';

  @override
  String get uiOpenFailedRetry => 'Open failed. Retry';

  @override
  String get uiOpenLinksInASeparateWindow => 'Open links in a separate window';

  @override
  String get uiOptionalTag => 'Optional tag';

  @override
  String get uiPDFOnly => 'PDF only';

  @override
  String get uiPage => 'Page';

  @override
  String get uiPageFromBookHighlights => 'Page from book highlights';

  @override
  String get uiPageFromTemplate => 'Page from template';

  @override
  String uiPageNumber(Object value1) {
    return 'Page $value1';
  }

  @override
  String get uiParentFolder => 'Parent folder';

  @override
  String get uiPending => 'Pending';

  @override
  String get uiPreviousMonth => 'Previous month';

  @override
  String get uiProgressNotSaved => 'Progress not saved';

  @override
  String get uiQuestions => 'Questions';

  @override
  String get uiQuotes => 'Quotes';

  @override
  String get uiReadAloudOnReveal => 'Read aloud on reveal';

  @override
  String get uiReader => 'Reader';

  @override
  String get uiReading => 'Reading';

  @override
  String get uiReadingGoalHasNotBeenMet => 'Reading goal has not been met';

  @override
  String get uiRecordOrListenOnThisPage => 'Record or listen on this page';

  @override
  String get uiRecordingAudioUpTo90S => 'Recording audio · up to 90 s';

  @override
  String get uiRefreshVoices => 'Refresh voices';

  @override
  String get uiRemoveContentInACopy => 'Remove content in a copy';

  @override
  String get uiRename => 'Rename';

  @override
  String uiRepairedStrokes(Object repaired) {
    return 'Repaired strokes: $repaired';
  }

  @override
  String get uiResizePanes => 'Resize panes';

  @override
  String get uiRestoreThisVersionPrompt => 'Restore this version?';

  @override
  String get uiResumeOnSave => 'Resume on save';

  @override
  String get uiRetry => 'Retry';

  @override
  String get uiReview => 'Review';

  @override
  String get uiReviewCalendar => 'Review calendar';

  @override
  String get uiReviewFlashcardsInReadCon => 'Review flashcards in ReadCon';

  @override
  String get uiReviewInProgress => 'Review in progress';

  @override
  String uiReviews(Object date, Object count) {
    return '$date · $count reviews';
  }

  @override
  String get uiSat => 'Sat';

  @override
  String get uiSaveFailedRetry => 'Save failed. Retry';

  @override
  String get uiSaveOrDiscardTheRecordingPrompt =>
      'Save or discard the recording?';

  @override
  String get saveAudioBeforeLeaving =>
      'Save the audio and wait for it to finish.';

  @override
  String get uiSaveVersion => 'Save version';

  @override
  String get uiSavingLocally => 'Saving locally';

  @override
  String get uiSearchForTheSelection => 'Search for the selection';

  @override
  String get uiSearchNamesAndContent => 'Search names and content';

  @override
  String uiSearchingPDFFound(Object count) {
    return 'Searching PDF · $count found';
  }

  @override
  String get uiSection => 'Section';

  @override
  String get lassoSelectionHint =>
      'Drag a rectangle to select strokes, markups, images and inserted text.';

  @override
  String get uiSelectAPassage => 'Select a passage';

  @override
  String get uiSelectAll => 'Select all';

  @override
  String get uiSelectThePassageAgain => 'Select the passage again.';

  @override
  String get uiSetAReferenceDistance => 'Set a reference distance';

  @override
  String get uiShortcutsAndPenButton => 'Shortcuts and pen button';

  @override
  String get uiShow => 'Show';

  @override
  String get uiShowNotebookInNavigation => 'Show Notebook in navigation';

  @override
  String get uiSidebar => 'Sidebar';

  @override
  String get uiSkipPage => 'Skip page';

  @override
  String get uiSkipSection => 'Skip section';

  @override
  String get unreadableBooksWarning =>
      'Some books could not be read. Their original records were preserved. Export and sync are disabled until the books are recovered.';

  @override
  String get uiSource => 'Source';

  @override
  String get uiSourceCode => 'Source code';

  @override
  String get uiSpace => 'Space';

  @override
  String uiSpeed(Object value1) {
    return 'Speed · $value1%';
  }

  @override
  String get uiSplit => 'Split';

  @override
  String get uiSplitScreen => 'Split screen';

  @override
  String get uiStart => 'Start';

  @override
  String get uiStartReading => 'Start reading';

  @override
  String get uiStrokes => 'strokes';

  @override
  String get uiStudyReminders => 'Study reminders';

  @override
  String get uiSummary => 'Summary';

  @override
  String get uiSun => 'Sun';

  @override
  String get uiSwapPanes => 'Swap panes';

  @override
  String get uiSyncConfigured => 'Sync configured';

  @override
  String get uiSyncStatusUnknown => 'Sync status unknown';

  @override
  String get uiTTSFields => 'TTS fields';

  @override
  String get uiTapAWordToStartReading => 'Tap a word to start reading';

  @override
  String get uiTapDirectlyOnAWord => 'Tap directly on a word.';

  @override
  String get uiTapTheImageAndEnterACaption =>
      'Tap the image and enter a caption';

  @override
  String get uiTapToEditDuplicateOrDelete => 'Tap to edit, duplicate or delete';

  @override
  String get uiTapToInsertAndDragToMove => 'Tap to insert and drag to move';

  @override
  String get uiTask => 'Task';

  @override
  String get uiTeal => 'Teal';

  @override
  String get uiThemeColorsAndLanguage => 'Theme, colors and language';

  @override
  String get uiThirdPartyLicenses => 'Third-party licenses';

  @override
  String get uiThu => 'Thu';

  @override
  String get uiTime => 'Time';

  @override
  String get uiTimeToStudy => 'Time to study';

  @override
  String get uiToggleThePageBookmark => 'Toggle the page bookmark';

  @override
  String uiTopic(Object value1) {
    return 'Topic $value1';
  }

  @override
  String get uiTouchEnabled => 'Touch enabled.';

  @override
  String get uiTraceTheOutline => 'Trace the outline';

  @override
  String get uiTue => 'Tue';

  @override
  String get uiUnableToOpenLink => 'Unable to open link';

  @override
  String uiUnavailable(Object value1) {
    return '$value1 unavailable';
  }

  @override
  String get uiUnlock => 'Unlock';

  @override
  String uiUnreadableItemsPreserved(Object invalid) {
    return 'Unreadable items preserved: $invalid';
  }

  @override
  String uiUpToRemindersPerSelectedDay(Object value1) {
    return 'Up to $value1 reminders per selected day.';
  }

  @override
  String get uiUseCurrentFilters => 'Use current filters';

  @override
  String get uiVersionHistory => 'Version history';

  @override
  String get uiVersionSaved => 'Version saved';

  @override
  String get uiVibrateWhenReviewingFlashcards =>
      'Vibrate when reviewing flashcards';

  @override
  String get uiViewAnnouncements => 'View announcements';

  @override
  String get uiWed => 'Wed';

  @override
  String get uiWhatToRead => 'What to read';

  @override
  String get uiWhenToNotify => 'When to notify';

  @override
  String get unreadableRecordsPreserved =>
      'Some records could not be read and were preserved unchanged.';

  @override
  String get unreadableRecordsWarning =>
      'Some records could not be read and were preserved unchanged. Export a backup before attempting recovery.';

  @override
  String unusedBackupFilesWarning(Object count) {
    return 'The current backup does not use $count document or audio files flagged at least 7 days ago. Deletion may be permanent. Cancel if another device is syncing.';
  }

  @override
  String ankiArchiveInvalid(Object value1) {
    return 'The Anki package is not a valid ZIP archive: $value1';
  }

  @override
  String get ankiDatabaseMissing =>
      'SQLite did not produce an Anki collection database.';

  @override
  String ankiMissingFile(Object value1) {
    return 'The Anki package is missing $value1.';
  }

  @override
  String ankiVersionUnsupported(Object value1) {
    return 'Unsupported Anki package version: $value1';
  }

  @override
  String get ankiWal =>
      'Anki package contains a separate WAL. Re-export the deck from Anki.';

  @override
  String backupUploadFailure(Object value1) {
    return 'Backup upload failed (HTTP $value1).';
  }

  @override
  String get badAudioReference => 'Invalid audio reference';

  @override
  String get badReviewState => 'Invalid review state';

  @override
  String get bookWriteUnavailable => 'This book is unavailable for saving.';

  @override
  String get browserCameraRequired => 'Requires a camera in the browser';

  @override
  String get changedBackup => 'The backup changed during upload. Sync again.';

  @override
  String get chooseCardFormat => 'Choose APKG or CSV.';

  @override
  String get closedLibrary => 'Library closed.';

  @override
  String get corruptAudio => 'Corrupt audio';

  @override
  String get corruptBlock => 'Corrupt document block.';

  @override
  String get documentLimit => 'This file exceeds the size limit.';

  @override
  String get documentReadFailure => 'Could not read the entire document.';

  @override
  String get documentSyncChange => 'The document changed during sync.';

  @override
  String get driveFileDownloadFailed =>
      'Could not download the file from Google Drive';

  @override
  String get driveFileMissing => 'File missing from Google Drive';

  @override
  String get duplicatePageId => 'Duplicate page ID';

  @override
  String get emptyAnkiPackage => 'The Anki package is empty.';

  @override
  String get emptyBackup => 'Empty backup.';

  @override
  String get emptyDocument => 'Empty document.';

  @override
  String get emptyExtract => 'No text found.';

  @override
  String failedWrite(Object value1) {
    return 'Could not save $value1';
  }

  @override
  String get fileOver8Mb => 'File exceeds 8 MB.';

  @override
  String incompleteAnkiModel(Object value1, Object value2) {
    return 'Incomplete Anki template: $value1, card $value2';
  }

  @override
  String get incompleteDocument => 'Incomplete document.';

  @override
  String get incompleteStorage => 'Document storage is incomplete.';

  @override
  String invalidAnkiDatabase(Object value1) {
    return 'The Anki collection database is invalid: $value1';
  }

  @override
  String get invalidAnkiMedia => 'Invalid Anki media map.';

  @override
  String get invalidAppearance => 'Invalid appearance preferences.';

  @override
  String get invalidBlockId => 'Invalid block ID.';

  @override
  String get invalidBook => 'Invalid book record.';

  @override
  String get invalidCardPackage => 'Unsupported flashcard package.';

  @override
  String invalidClozeDetail(Object value1, Object value2) {
    return 'Invalid cloze in $value1: $value2';
  }

  @override
  String get invalidDeckRecord => 'Invalid flashcard deck record.';

  @override
  String get invalidDocumentBlock =>
      'The document block is missing or invalid.';

  @override
  String get invalidDocumentReference => 'Invalid document reference.';

  @override
  String get invalidJsonCatalog => 'Invalid OPDS JSON catalog.';

  @override
  String get invalidOneDriveAppFolder => 'Invalid OneDrive app folder';

  @override
  String get invalidOneDriveResponse => 'Invalid OneDrive response.';

  @override
  String get invalidOneDriveUrl => 'Invalid OneDrive download URL';

  @override
  String get invalidPagination => 'Invalid pagination';

  @override
  String get invalidProtobufEncoding => 'Unsupported protobuf field encoding.';

  @override
  String get invalidProtobufField => 'Invalid protobuf field.';

  @override
  String get invalidProtobufLength => 'Invalid protobuf length.';

  @override
  String get invalidProtobufValue => 'Invalid protobuf varint.';

  @override
  String get invalidReadRange =>
      'The read position and length must be positive.';

  @override
  String get invalidUploadAck => 'Invalid backup acknowledgment.';

  @override
  String get closeSplitSync =>
      'Close split screen to download the library from the cloud.';

  @override
  String get libraryBusy =>
      'The library is in use or has changed. Retry sync from the library.';

  @override
  String get libraryWriteUnavailable => 'Library unavailable for saving.';

  @override
  String get localContentsChanged => 'Local content changed.';

  @override
  String get missingAnkiMetadata => 'No Anki collection metadata.';

  @override
  String get missingAttachment => 'Missing attachment';

  @override
  String get missingAudio => 'Missing audio';

  @override
  String get missingEditorData => 'Missing editor data';

  @override
  String get missingLibraryDocument => 'Document not found in the library.';

  @override
  String get missingNotebookVersion => 'Missing notebook version';

  @override
  String get missingPdfMatch => 'No matching PDF text';

  @override
  String get missingRecording => 'The recording file was not found.';

  @override
  String get missingStudyMigration => 'Missing study migration';

  @override
  String get missingUploadAck => 'The server did not confirm upload progress.';

  @override
  String get missingVersionDate => 'Missing version date';

  @override
  String get noAnkiCards => 'The Anki package contains no cards.';

  @override
  String get noAnkiText => 'No valid Anki text cards were found.';

  @override
  String get noCardsFound => 'No cards found.';

  @override
  String get noPackageDecks => 'The package contains no decks.';

  @override
  String get notOpds => 'The JSON document is not an OPDS catalog.';

  @override
  String get notebookReadConflict => 'Notebooks changed while being read.';

  @override
  String get notebookRetry => 'Notebooks have changed. Try again.';

  @override
  String get ocrWebOnly => 'Comic OCR is available in the ReadCon PWA only.';

  @override
  String get oneDriveAppFolderMissing => 'OneDrive app folder unavailable';

  @override
  String get oneDriveBadCopy => 'The OneDrive backup is invalid.';

  @override
  String get oneDriveDownloadFailure => 'OneDrive download failed';

  @override
  String get oneDriveFileDownloadFailed =>
      'Could not download the file from OneDrive';

  @override
  String get oneDriveFileMissing => 'File missing from OneDrive';

  @override
  String get pendingPdf => 'PDF pending';

  @override
  String recordingReadError(Object value1) {
    return 'Could not read the recorded audio (HTTP $value1).';
  }

  @override
  String get redactionUnconfirmed =>
      'The PDF engine did not confirm every redaction region.';

  @override
  String get reopenToEdit =>
      'Notebooks changed in another tab. Reopen before editing.';

  @override
  String get reopenToRead =>
      'Notebooks changed in another tab. Reopen before reading.';

  @override
  String get saveNotebooksFirst =>
      'Save pending notebook changes and try again.';

  @override
  String get savedReviewCardMismatch => 'Card incompatible with saved review.';

  @override
  String get savedReviewDeckMismatch => 'Deck incompatible with saved review.';

  @override
  String get syncOneDriveWeb =>
      'OneDrive sync is available in the web version.';

  @override
  String systemSpeechError(Object value1) {
    return 'System speech synthesis failed: $value1';
  }

  @override
  String get unavailableLibrary => 'Library unavailable.';

  @override
  String get unbalancedAnkiTemplate => 'Unbalanced Anki template';

  @override
  String get unclosedAnkiCondition => 'Unclosed Anki condition';

  @override
  String get unclosedQuote => 'Field missing closing quote.';

  @override
  String get unsupportedFormat => 'Unsupported format.';

  @override
  String get unsupportedStudySchema => 'Unsupported study schema';

  @override
  String get generalDeckName => 'General';

  @override
  String get untitledDeck => 'Deck';

  @override
  String get preparingSearch => 'Preparing your search…';

  @override
  String get studyByRating => 'Study by rating';

  @override
  String get noHistory => 'No history';

  @override
  String get notebookStatisticsTitle => 'Notebook statistics';

  @override
  String get notebookStatsSections => 'Sections';

  @override
  String get notebookStatsPages => 'Pages';

  @override
  String get notebookStatsWords => 'Words';

  @override
  String get notebookStatsContent => 'Content';

  @override
  String get notebookStatsCharacters => 'Characters';

  @override
  String get notebookStatsFavorites => 'Favorites';

  @override
  String get notebookStatsBookPages => 'Pages linked to books';

  @override
  String get notebookStatsLinks => 'Links between pages';

  @override
  String get notebookStatsVersions => 'Saved versions';

  @override
  String get notebookStatsByNotebook => 'By notebook';

  @override
  String get notebookStatsEmpty =>
      'Create notebooks and pages to see statistics here.';

  @override
  String notebookStatsBreakdown(
    Object sections,
    Object pages,
    Object words,
    Object favorites,
  ) {
    return 'Sections: $sections · Pages: $pages · Words: $words · Favorites: $favorites';
  }

  @override
  String get errorUnexpected => 'Something unexpected happened. Try again.';

  @override
  String get errorNetwork => 'Connection failed. Check your internet.';

  @override
  String get errorTimeout => 'The operation took too long. Try again.';

  @override
  String get errorInvalidFile => 'Invalid or corrupted file or data.';

  @override
  String get supportReadCon => "Support ReadCon";

  @override
  String get supportDescription => "To support ReadCon, please contact us using the email address below.";

  @override
  String get supportPixLabel => "Contact email";

  @override
  String get supportContactAction => "Contact by email";

  @override
  String get supportPixCopied => "Pix key copied.";

  @override
  String get supportPixCopyFailed => "Could not copy the Pix key.";

  @override
  String get supportContactFailed => "Could not open an email app.";

  @override
  String get supportEmailSubject => "ReadCon support";

  @override
  String get geminiNotebookPwa => "Gemini Notebook · PWA";

  @override
  String get notebookReadConNotebooks => "ReadCon · Notebooks";

  @override
  String get notebookPreparingPage => "Preparing page";

  @override
  String get notebookWriteHere => "Write here…";

  @override
  String get notebookCouldNotAttachFile => "Could not attach file";

  @override
  String get notebookDropOnlyImagesOnThePage => "Drop only images on the page";

  @override
  String get notebookSelectTextFirst => "Select text first.";

  @override
  String get notebookEraserScope => 'The eraser removes strokes, shapes and notes. The pen button only erases strokes while touching the screen.';

  @override
  String get notebookSavingAudio => "Saving audio…";

  @override
  String get notebookCouldNotAttachAudio => "Could not attach audio";

  @override
  String get notebookSaveAudio => "■ Save audio";

  @override
  String get notebookMicrophoneUnavailable => "Microphone unavailable";

  @override
  String get notebookStrokeSettings => "Stroke settings";

  @override
  String get notebookCloseStrokeSettings => "Close stroke settings";

  @override
  String get notebookCustomColor => "Custom color";

  @override
  String get notebookWidth => "Width";

  @override
  String get notebookRedo => "Redo";

  @override
  String get notebookWritingMode => "Writing mode";

  @override
  String get notebookPan => "Pan";

  @override
  String get notebookLasso => "Lasso";

  @override
  String get notebookConnector => "Connector";

  @override
  String get notebookDiamond => "Diamond";

  @override
  String get notebookMindMap => "Mind map";

  @override
  String get notebookYellowNote => "Yellow note";

  @override
  String get notebookBlueNote => "Blue note";

  @override
  String get notebookGreenNote => "Green note";

  @override
  String get notebookPurpleNote => "Purple note";

  @override
  String get notebookStroke => "Stroke";

  @override
  String get notebookQuote => "Quote";

  @override
  String get notebookTable => "Table";

  @override
  String get notebookKanban => "Kanban";

  @override
  String get notebookAttachment => "Attachment";

  @override
  String get notebookUnderline => "Underline";

  @override
  String get notebookStrike => "Strike";

  @override
  String get notebookHighlight => "Highlight";

  @override
  String get notebookPaper => "Paper";

  @override
  String get notebookPlain => "Plain";

  @override
  String get notebookRuled => "Ruled";

  @override
  String get notebookGrid => "Grid";

  @override
  String get notebookFullWidth => "Full width";

  @override
  String get notebookPageWidth => "Page width";

  @override
  String get notebookStartAudioRecording => "Start audio recording?";

  @override
  String get notebookPrintPDF => "Print / PDF";

  @override
  String get notebookBranch => "Branch";

  @override
  String get notebookMoveToPreviousColumn => "Move to previous column";

  @override
  String get notebookMoveToNextColumn => "Move to next column";

  @override
  String get notebookResizeBlock => "Resize block";

  @override
  String get notebookIdea => "Idea";

  @override
  String get notebookUntitled => "Untitled";

  @override
  String get notebookTableView => "Table View";

  @override
  String get notebookKanbanView => "Kanban View";

  @override
  String get notebookNewRecord => "New Record";

  @override
  String get notebookNewGroup => "New Group";

  @override
  String get notebookGroup => "Group";

  @override
  String get notebookUngroups => "Ungroups";

  @override
  String get notebookProperties => "Properties";

  @override
  String get notebookFilter => "Filter";

  @override
  String get notebookSort => "Sort";

  @override
  String get notebookLayout => "Layout";

  @override
  String get notebookMoveLeft => "Move Left";

  @override
  String get notebookMoveRight => "Move Right";

  @override
  String get notebookAddFilter => "Add filter";

  @override
  String get notebookAddSort => "Add sort";

  @override
  String get notebookGroupBy => "Group By";

  @override
  String get notebookRemoveGrouping => "Remove Grouping";

  @override
  String get notebookAddFilterGroup => "Add filter group";

  @override
  String get notebookNewSort => "New sort";

  @override
  String get notebookNewFilter => "New filter";

  @override
  String get notebookAddProperty => "Add property";

  @override
  String get notebookHeadings => "Headings";

  @override
  String get notebookStyle => "Style";

  @override
  String get notebookContentMedia => "Content & Media";

  @override
  String get notebookDocumentGroupFrame => "Document Group & Frame";

  @override
  String get notebookDate => "Date";

  @override
  String get notebookDatabase => "Database";

  @override
  String get notebookActions => "Actions";

  @override
  String get notebookOtherHeadings => "Other Headings";

  @override
  String get notebookInlineEquation => "Inline equation";

  @override
  String get notebookNewDoc => "New Doc";

  @override
  String get notebookLinkedDoc => "Linked Doc";

  @override
  String get notebookEquation => "Equation";

  @override
  String get notebookTomorrow => "Tomorrow";

  @override
  String get notebookYesterday => "Yesterday";

  @override
  String get notebookNow => "Now";

  @override
  String get notebookTodo => "Todo";

  @override
  String get notebookMoveUp => "Move Up";

  @override
  String get notebookMoveDown => "Move Down";

  @override
  String get notebookBulletedList => "Bulleted List";

  @override
  String get notebookNumberedList => "Numbered List";

  @override
  String get notebookToDoList => "To-do List";

  @override
  String get notebookCodeBlock => "Code Block";

  @override
  String get notebookDivider => "Divider";

  @override
  String get notebookStartTypingWithPlainText => "Start typing with plain text.";

  @override
  String get notebookCreateABulletedList => "Create a bulleted list.";

  @override
  String get notebookCreateANumberedList => "Create a numbered list.";

  @override
  String get notebookAddTasksToAToDoList => "Add tasks to a to-do list.";

  @override
  String get notebookCodeSnippetWithFormatting => "Code snippet with formatting.";

  @override
  String get notebookAddABlockquoteForEmphasis => "Add a blockquote for emphasis.";

  @override
  String get notebookVisuallySeparateContent => "Visually separate content.";

  @override
  String get notebookCreateAEquationBlock => "Create a equation block.";

  @override
  String get notebookStartANewDocument => "Start a new document.";

  @override
  String get notebookLinkToAnotherDocument => "Link to another document.";

  @override
  String get notebookInsertAnImage => "Insert an image.";

  @override
  String get notebookAddABookmarkForReference => "Add a bookmark for reference.";

  @override
  String get notebookAttachAFileToDocument => "Attach a file to document.";

  @override
  String get notebookEmbedAYouTubeVideo => "Embed a YouTube video.";

  @override
  String get notebookLinkToAGitHubRepository => "Link to a GitHub repository.";

  @override
  String get notebookEmbedAFigmaDocument => "Embed a Figma document.";

  @override
  String get notebookDisplayItemsInATableFormat => "Display items in a table format.";

  @override
  String get notebookVisualizeDataInADashboard => "Visualize data in a dashboard.";

  @override
  String get notebookShiftThisLineUp => "Shift this line up.";

  @override
  String get notebookShiftThisLineDown => "Shift this line down.";

  @override
  String get notebookCopyThisLineToClipboard => "Copy this line to clipboard.";

  @override
  String get notebookCreateADuplicateOfThisLine => "Create a duplicate of this line.";

  @override
  String get notebookRemoveThisLinePermanently => "Remove this line permanently.";

  @override
  String get notebookHeading1 => "Heading 1";

  @override
  String get notebookHeadingsInTheLargestFont => "Headings in the largest font.";

  @override
  String get notebookHeading2 => "Heading 2";

  @override
  String get notebookHeadingsInThe2ndFontSize => "Headings in the 2nd font size.";

  @override
  String get notebookHeading3 => "Heading 3";

  @override
  String get notebookHeadingsInThe3rdFontSize => "Headings in the 3rd font size.";

  @override
  String get notebookHeading4 => "Heading 4";

  @override
  String get notebookHeadingsInThe4thFontSize => "Headings in the 4th font size.";

  @override
  String get notebookHeading5 => "Heading 5";

  @override
  String get notebookHeadingsInThe5thFontSize => "Headings in the 5th font size.";

  @override
  String get notebookHeading6 => "Heading 6";

  @override
  String get notebookHeadingsInThe6thFontSize => "Headings in the 6th font size.";

  @override
  String get notebookStatus => "Status";

  @override
  String get notebookTODO => "TODO";

  @override
  String get notebookInProgress => "In Progress";

  @override
  String get notebookDone => "Done";

  @override
  String get notebookMore => "More";

  @override
  String get bridgeClose => "Close";

  @override
  String get defaultDeck => "Default";

  @override
  String get positionSaveFailed => "Could not save your reading position.";

  @override
  String get bridgeContinueWithOneDrive => "Continue with OneDrive";

  @override
  String get bridgeContinueWithGoogleDrive => "Continue with Google Drive";

  @override
  String get bridgeConnectToOneDrive => "Connect to OneDrive";

  @override
  String get bridgeConnectToGoogleDrive => "Connect to Google Drive";

  @override
  String get bridgeIfYouAreAlreadySignedIn => "If you are already signed in to Chrome, you can use that session. Then return to ReadCon.";

  @override
  String get bridgeContinueInChrome => "Continue in Chrome";

  @override
  String get bridgeFinishSigningInToChromeReturn => "Finish signing in to Chrome. Return to ReadCon if it does not reopen automatically. If Chrome does not open, continue in this window.";

  @override
  String get bridgeContinueInThisWindow => "Continue in this window";

  @override
  String get bridgeReturnToReadConYouCanClose => "Return to ReadCon. You can close this window.";

  @override
  String get bridgeCompletingAuthorization => "Completing authorization…";

  @override
  String get bridgeReturnToReadConToContinueIf => "Return to ReadCon to continue. If this tab stays open, close it and tap the app icon.";

  @override
  String get bridgeAuthorizationFailedReturnToReadConAnd => "Authorization failed. Return to ReadCon and try again.";

  @override
  String get bridgeTheOCREngineHasNotLoaded => "The OCR engine has not loaded yet.";

  @override
  String get bridgeNoOCRModelIsConfiguredFor => "No OCR model is configured for the selected language.";

  @override
  String get bridgeCheckGoogleLoginConfigurationAndConnectivity => "Check Google login configuration and connectivity.";

  @override
  String get bridgePleaseGrantNotebookAccess => "Please grant Notebook access.";

  @override
  String get bridgeAllowPopUpsAndRetry => "Allow pop-ups and retry.";

  @override
  String get bridgeSignInCancelled => "Sign-in cancelled.";

  @override
  String get bridgeAccountMismatchUseSwitchAccount => "Account mismatch. Use Switch account.";

  @override
  String get bridgeCouldNotSaveAccountLink => "Could not save account link.";

  @override
  String get bridgeCheckSourceContentFormatAndLimits => "Check source content, format and limits.";

  @override
  String get bridgeSessionExpiredReconnect => "Session expired. Reconnect.";

  @override
  String get bridgeCheckAPIEnablementPermissionsAndPersonal => "Check API enablement, permissions and personal account eligibility.";

  @override
  String get bridgeItemUnavailableSignInOnThe => "Item unavailable. Sign in on the Gemini Notebook site before first use.";

  @override
  String get bridgeRateLimitReachedTryLater => "Rate limit reached. Try later.";

  @override
  String get bridgeLimitOf200MiBPerFile => "Limit of 200 MiB per file or 1 MB per text.";

  @override
  String get bridgeReconnect => "Reconnect";

  @override
  String get bridgeUnableToFinishCheckYourConnection => "Unable to finish. Check your connection and retry.";

  @override
  String get bridgeOpenInGoogle => "Open in Google ↗";

  @override
  String get bridgeStudyThisSource => "Study this source";

  @override
  String get bridgeStudyInReadCon => "Study in ReadCon";

  @override
  String get bridgeNotebookName => "Notebook name";

  @override
  String get bridgeFile => "File";

  @override
  String get bridgeSourceType => "Source type";

  @override
  String get bridgeOptionalTitle => "Optional title";

  @override
  String get bridgeSourceWillBeSentToGemini => "Source will be sent to Gemini Notebook for ";

  @override
  String get bridgeConnectGoogleAccount => "Connect Google account";

  @override
  String get bridgeSwitchAccount => "Switch account";

  @override
  String get bridgeUnlink => "Unlink";

  @override
  String get bridgePracticeQuestionsExploreMindMapsListen => "Practice questions, explore mind maps, listen and read comics using your materials.";

  @override
  String get bridgeUseAPersonalGoogleAccountIt => "Use a personal Google account. It may differ from your ReadCon sync account.";

  @override
  String get bridgeReadConSyncsTheAccountIDAuthorize => "ReadCon syncs the account ID. Authorize access on each device.";

  @override
  String get bridgeChatStudioSharingAndDeletionAre => "Chat, Studio, sharing and deletion are available on Google.";

  @override
  String get bridgeBack => "← Back";

  @override
  String get bridgeAllNotebooks => "All notebooks";

  @override
  String get bridgeMyNotebooks => "My notebooks";

  @override
  String get bridgeSharedWithMe => "Shared with me";

  @override
  String get bridgeOwnership => "Ownership";

  @override
  String get bridgeRefresh => "Refresh";

  @override
  String get bridgeAddSource => "Add source";

  @override
  String get bridgeNewNotebook => "New notebook";

  @override
  String get bridgeSearchSources => "Search sources";

  @override
  String get bridgeSearchNotebooks => "Search notebooks";

  @override
  String get bridgeReady => "Ready";

  @override
  String get bridgeProcessing => "Processing";

  @override
  String get bridgeFailed => "Failed";

  @override
  String get bridgeDeleting => "Deleting";

  @override
  String get bridgeViewOriginal => "View original ↗";

  @override
  String get bridgeNoResults => "No results.";

  @override
  String get bridgeAddYourFirstSource => "Add your first source.";

  @override
  String get bridgeNoNotebooksHere => "No notebooks here.";

  @override
  String get bridgeRefreshToCheckTheSource => "Refresh to check the source.";

  @override
  String get bridgePasteTextOrOpenFile => "Paste text or open file";

  @override
  String get bridgePasteYourStudyMaterialHere => "Paste your study material here…";

  @override
  String get bridgeSelectMaterialOrPasteSomeStudy => "Select material or paste some study text.";

  @override
  String get bridgeIncludeAFullSentenceToMake => "Include a full sentence to make a question.";

  @override
  String get bridgeCorrect => "Correct";

  @override
  String get bridgeTryAgain => "Try again";

  @override
  String get bridgeCompleteTheSentence => "Complete the sentence";

  @override
  String get bridgeCorrectResponse => "Correct!";

  @override
  String get bridgeCorrectAnswer => "Correct answer: ";

  @override
  String get bridgeSeeScore => "See score";

  @override
  String get bridgeNext => "Next";

  @override
  String get bridgeYourAnswer => "Your answer";

  @override
  String get bridgeCheck => "Check";

  @override
  String get bridgeOther => "Other";

  @override
  String get bridgeUnsupportedAudioFormat => "Unsupported audio format.";

  @override
  String get bridgeVoiceUnavailableOpenAnAudioFile => "Voice unavailable. Open an audio file.";

  @override
  String get bridgeResume => "Resume";

  @override
  String get bridgeUnableToPlayVoice => "Unable to play voice.";

  @override
  String get bridgeStop => "Stop";

  @override
  String get bridgePrevious => "Previous";

  @override
  String get bridgeReadMore => "Read more";

  @override
  String get bridgeUseUpTo1MBOf => "Use up to 1 MB of text, audio or images. For PDFs choose reader highlights.";

  @override
  String get bridgeCouldNotOpenFile => "Could not open file.";

  @override
  String get bridgeBackToNotebook => "Back to Notebook";

  @override
  String get bridgeUseNotesAndHighlightsPasteText => "Use notes and highlights, paste text or open files. Activities run on this device.";

  @override
  String get bridgeMyMaterial => "My material";

  @override
  String get bridgeTextAudioOrComicImages => "Text, audio or comic images";

  @override
  String get bridgePracticeQuestions => "Practice questions";

  @override
  String get bridgeListen => "Listen";

  @override
  String get bridgeComics => "Comics";

  @override
  String get bridgeLoadingReadCon => "Loading ReadCon…";

  @override
  String get bridgeWaitingForLibraryAccessCloseReadCon => "Waiting for library access. Close ReadCon in the other tab to continue here.";

  @override
  String get bridgeCouldNotOpenTheLibrarySafely => "Could not open the library safely. Reload the page.";

  @override
  String get bridgeReadConIsOpenInAnotherTab => "ReadCon is open in another tab. To avoid conflicts, edit the library in only one tab.";

  @override
  String get bridgeTimeToReviewYourCards => "Time to review your cards.";

  @override
  String get bridgeCouldNotOpenTheFileTry => "Could not open the file. Try importing it from the cards menu.";

  @override
  String get bridgeMicrosoftConfig => "MICROSOFT_OAUTH_WEB_CLIENT_ID is not configured.";

  @override
  String get bridgeMicrosoftLoad => "Microsoft Authentication Library did not load.";

  @override
  String get bridgePdfRenderer => "PDF crop or rotation requires the original renderer";

  @override
  String get bridgeMissingManifest => "Flutter precache manifest is unavailable.";

  @override
  String get bridgeMissingAsset => "Missing ReadCon asset: ";

  @override
  String get bridgeInstalled => "Installation confirmed";

  @override
  String get bridgeOpenInstalled => "Open ReadCon from your home screen or apps list. The icon may take a few seconds to appear.";

  @override
  String get bridgeCloseNow => "Close now";

  @override
  String get bridgeCloseManually => "You can close this tab manually. The library is available in the app.";

  @override
  String get bridgeCountdown => "We will try to close this tab in %s s.";

  @override
  String get pwaName => "ReadCon — Exam preparation";

  @override
  String get pwaDescription => "Read PDFs, take notes and review flashcards to prepare for exams.";

  @override
  String get cardPlaceholder => "text";

  @override
  String get unitExamples => "e.g. cm, m, mm";

  @override
  String get filePickerUnavailable => "The file picker is unavailable.";

  @override
  String get invalidVersion => "Invalid version. Use the X.Y.Z format.";

  @override
  String get emptySearchQuery => "Select text to search for.";

  @override
  String get unsupportedSearchTool => "This tool does not support external searches.";

  @override
  String shortHours(int value) => "$value h";

  @override
  String shortDays(int value) => "$value d";

  @override
  String secondsPerAnswer(String value) => "$value sec per answer";

  @override
  String audioStorageSize(String value) => "Audio · $value MiB";

  @override
  String bridgeAssetFailure(String path) => "Could not load $path.";

  @override
  String get bridgeCameraPreview => "Camera preview";

  @override
  String get bridgePreviewTitle => "ReadCon Test";

  @override
  String get bridgePreviewWarning => "This version shares your ReadCon library. Changes and deletions affect both versions.";

  @override
  String get bridgePreviewPassword => "Test password";

  @override
  String get bridgePreviewEnter => "Sign in";

  @override
  String get bridgePreviewPasswordFormat => "Use 12 to 128 visible ASCII characters without spaces.";

  @override
  String get bridgePreviewChecking => "Checking…";

  @override
  String get bridgePreviewWrongPassword => "Incorrect password. Try again.";

  @override
  String get bridgePreviewMismatch => "Version mismatch. Reload the page after deployment.";

  @override
  String get bridgePreviewLoadError => "Could not load the app. Reload the page.";

  @override
  String get bridgePreviewOffline => "Could not open the test version. Check your connection and try again.";

  @override
  String get studyAlertBoth => "You have flashcards to review and your reading goal is still pending.";

  @override
  String get studyAlertCards => "You have flashcards to review.";

  @override
  String get studyAlertGoal => "How about reading a little to reach your goal for today?";

  @override
  String get studyAlertGeneral => "Time to study. Continue studying in ReadCon.";
}
