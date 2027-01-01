import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('pt'),
  ];

  String get appearanceSettings;

  String get appLock;

  String get appLockHint;

  String get bridgeLockTitle;

  String get bridgeLockInfo;

  String get bridgeLockPassword;

  String get bridgeLockCurrent;

  String get bridgeLockNew;

  String get bridgeLockConfirm;

  String get bridgeLockMismatch;

  String get bridgeLockWrong;

  String get bridgeLockError;

  String get bridgeLockDevice;

  String get bridgeLockDeviceError;

  String get bridgeLockChange;

  String get bridgeLockCreate;

  String get bridgeLockRemove;

  String get bridgeLockUnlock;

  String get bridgeLockNow;

  String get bridgeLockEnable;

  String get bridgeLockDisable;

  String get bridgeLockUnsupported;

  String get bridgeLockManage;

  String get bridgeLockWait;

  String get appTheme;

  String get analyticsPrivacySettings;

  String get analyticsPrivacyBasicStatus;

  String get analyticsPrivacyFullStatus;

  String get analyticsPrivacyOffStatus;

  String get analyticsConsentTitle;

  String get analyticsConsentDescription;

  String get analyticsConsentFull;

  String get analyticsConsentBasic;

  String get analyticsConsentOff;

  String get analyticsConsentClose;

  String get analyticsPrivacyPolicy;

  String get analyticsConsentSaved;

  String get analyticsConsentSaveFailed;

  String get followSystem;

  String get lightTheme;

  String get darkTheme;

  String get interfaceLanguage;

  String get systemLanguage;

  String get portuguese;

  String get english;

  String get readerAppearance;

  String get readingMode;

  String get readerTwoPages;

  String get readerTwoPagesHint;

  String readerSpread(int first, int last, int total);

  String shortSeconds(int value);

  String shortMinutes(int value);

  String get readerPageFlow;

  String get readerPageFlowAutomatic;

  String get readerPageFlowVertical;

  String get readerPageFlowHorizontal;

  String get previousPage;

  String get nextPage;

  String get jumpToPage;

  String get goToPage;

  String get pageNumber;

  String pageNumberRangeError(int total);

  String readerPageIndicator(int current, int total);

  String pdfTextSelectionError(Object error);

  String feedbackSendFailedStatus(int status);

  String get fontFamily;

  String get systemFont;

  String get serifFont;

  String get sansSerifFont;

  String get monospaceFont;

  String get fontSize;

  String get rotation;

  String get lineSpacing;

  String get pageBackground;

  String get paperBackground;

  String get sepiaBackground;

  String get mintBackground;

  String get blueBackground;

  String get nightBackground;

  String get accentColor;

  String get favoriteTools;

  String get markupTools;

  String get markupStrokeWidth;

  String get stylusButtonTool;

  String get clearAllMarkupsConfirmation;

  String get favoriteToolsHint;

  String get addFavoriteTool;

  String get removeFavoriteTool;

  String get noFavoriteTools;

  String appearanceSaveError(Object error);

  String get searchInBook;

  String get wordOrPhrase;

  String get search;

  String get readerContents;

  String get readerReturn;

  String get readerChapter;

  String get readerAdd;

  String get readerChange;

  String get readerHere;

  String get readerEmpty;

  String get readerComfort;

  String get readerSides;

  String get readerTrim;

  String get readerTrimHint;

  String get readerJustified;

  String get readerHyphens;

  String get readerScroll;

  String get readerStopScroll;

  String get readerSpeed;

  String get readerEta;

  String get readerBookTime;

  String get readerSectionTime;

  String get readerEstimateHint;

  String get readerSaveFailure;

  String get readerPtTerm;

  String get readerWiki;

  String get readerWikiSource;

  String get readerSpreadsHint;

  String get readerScrollHint;

  String get dictionaryLookup;

  String get settings;

  String get decreaseText;

  String get increaseText;

  String get inkAndSelection;

  String get drawingAndShapes;

  String get textAndReview;

  String get externalSearch;

  String get toolSearchWithGoogle;

  String get toolSearchWithChatGpt;

  String get insert;

  String get measurementAndRedaction;

  String get tools;

  String get toolPickerTitle;

  String get toolPickerHint;

  String get browserPopupBlockedHint;

  String get cancel;

  String get close;

  String get lookupTerm;

  String get englishTerm;

  String get termHint;

  String get pdfLoading;

  String get bookHasNoText;

  String get noSearchMatches;

  String get markedTools;

  String get readingTools;

  String get searchAnnotations;

  String get statistics;

  String get backupSyncUpdates;

  String get bridgeGateTitle;

  String get bridgeGateIntro;

  String get bridgeGateFree;

  String get bridgeGateOffline;

  String get bridgeGateStore;

  String get bridgeGateUpdates;

  String get bridgeGateOpen;

  String get bridgeGateAndroid;

  String get bridgeGateBackup;

  String get bridgeGateExport;

  String get bridgeGateFailure;

  String get gateTransfer;

  String get gateReturn;

  String get archiveClosed;

  String get bridgeInvalidPdfPage;

  String get pwaInstall;

  String get pwaIntro;

  String get pwaChromeIos;

  String get pwaIos;

  String get pwaAdd;

  String get pwaConfirm;

  String get pwaIosFallback;

  String get pwaAndroid;

  String get pwaDesktop;

  String get pwaMac;

  String get pwaDownload;

  String get pwaActivating;

  String get pwaTitle;

  String get pwaRetry;

  String get pwaLater;

  String get pwaFiles;

  String get pwaInstalling;

  String get pwaPending;

  String get pwaAdded;

  String get pwaInstalled;

  String get checkingUpdates;

  String get checkUpdates;

  String get exportCopy;

  String get restoreCopy;

  String get driveDisconnect;

  String get oneDriveInterval;

  String get oneDriveDisconnect;

  String get oneDriveWorking;

  String get driveInterval;

  String get driveManualOnly;

  String get driveConnecting;

  String get driveComparing;

  String get driveSaving;

  String get driveListing;

  String get driveSending;

  String get driveReceiving;

  String get driveFinishing;

  String get driveQueued;

  String get driveWorking;

  String get drivePending;

  String get syncGoogleDrive;

  String get setDailyReminder;

  String get disableDailyReminder;

  String get dailyGoal;

  String get library;

  String get discover;

  String get import;

  String minutesAndGoal(Object minutes, Object goal);

  String get searchLibrary;

  String get myLibrary;

  String bookCount(Object count);

  String readProgress(Object extension, Object percent);

  String get emptyShelf;

  String get supportedFormats;

  String get chooseFiles;

  String get annotationTools;

  String get highlight;

  String get write;

  String get insertText;

  String get cancelText;

  String get stopReading;

  String get readSelectionOrPage;

  String get comicOcr;

  String get insertImagePdf;

  String get savedMarkups;

  String get saveButton;

  String get addButton;

  String get restoreButton;

  String get bookNoteKind;

  String get highlighterNoteKind;

  String get markupNoteKind;

  String get webReaderTitle;

  String get webReaderDescription;

  String get saveArticleByUrl;

  String get opdsCatalogs;

  String get addCatalog;

  String get saveArticleTitle;

  String get articleSavedOffline;

  String articleSaveError(Object error);

  String get addOpdsCatalogTitle;

  String get bookSingular;

  String booksCount(Object count);

  String catalogOpenError(Object error);

  String get bookSizeLimit;

  String downloadBookError(Object error);

  String get incompatibleBackupFile;

  String get restoreLibraryTitle;

  String restoreLibraryDescription(Object count);

  String restoreError(Object error);

  String get dailyReadingGoalTitle;

  String get readingStatisticsTitle;

  String currentStreakSingle(Object count);

  String currentStreakPlural(Object count);

  String readingDaysCount(Object count);

  String libraryBooksCount(Object count);

  String get readingTimeExplanation;

  String get searchMarkupsTitle;

  String get searchAllBooksHint;

  String get noMarkupResults;

  String get driveSettingsChanged;

  String get driveWebClientMissing;

  String get authWindowClosed;

  String get driveTapToAuthorize;

  String get driveAuthorizationExpired;

  String get driveAuthorizationCanceled;

  String get driveBackupPermission;

  String driveAuthorizationError(Object error);

  String driveUploadInitError(Object error);

  String get driveTransferUrlMissing;

  String get syncConflictTitle;

  String get syncConflictDescription;

  String get syncLocalVersion;

  String get syncUnknownTime;

  String get syncReplaceLocal;

  String get syncReplaceCloud;

  String get syncConfirm;

  String get useLocalLibrary;

  String get driveAlreadySynced;

  String get invalidDriveBackupId;

  String driveDownloadError(Object error);

  String get driveBackupIncompatible;

  String get driveLibraryDownloaded;

  String get driveLibraryUploaded;

  String driveSyncError(Object error);

  String get removeFromLibraryTitle;

  String get bookAnnotationsTitle;

  String get bookNotesTitle;

  String get noteInputHint;

  String get conversionNoText;

  String conversionError(Object name, Object error);

  String get stylusModeEnabled;

  String get stylusModeDisabled;

  String get textInsertionTapHint;

  String get textInsertionDisabled;

  String saveHandwritingError(Object error);

  String saveBookmarkError(Object error);

  String saveBookFavoriteError(Object error);

  String bookmarkAdded(Object page);

  String get imageOnlyPdf;

  String get freehandWriting;

  String get undoLastStroke;

  String get readAloud;

  String get readerVoiceHint;

  String get voiceSpeed;

  String get readingTimer;

  String get bookAnnotation;

  String get insertTextPageTitle;

  String get insertTextHint;

  String get editInsertedTextTitle;

  String get flashcardAdded;

  String get dictionarySearchPrompt;

  String get dictionaryEnglishInputInvalid;

  String get dictionaryNoDefinitionFound;

  String get dictionaryNoDefinitionForTerm;

  String dictionaryTitle(Object query);

  String get dictionarySource;

  String dictionaryLookupError(Object error);

  String get pageTextLanguage;

  String get languageLatin;

  String get languageChinese;

  String get languageJapanese;

  String get languageDevanagari;

  String get recognizedTextTitle;

  String get noTextRecognized;

  String ocrPageError(Object error);

  String get noSavedAnnotations;

  String get deleteSavedMarkupTooltip;

  String markupPageLabel(Object page);

  String audioNotePageLabel(Object page);

  String bookmarkPageLabel(Object page);

  String handwritingPageLabel(Object page);

  String insertedTextPageLabel(Object page);

  String get deleteHandwritingTooltip;

  String get deleteInsertedTextTooltip;

  String get playAudioNoteTooltip;

  String get ocrForReadAloudHint;

  String get noReadableTextFound;

  String startReadAloudError(Object error);

  String get readAloudSpeedTitle;

  String get stopVoiceAfter;

  String voiceStopsInMinutes(Object minutes);

  String occurrenceCounter(Object current, Object count);

  String get previousOccurrence;

  String get nextOccurrence;

  String get closeSearchTooltip;

  String get hyperlinkAddress;

  String get enterContent;

  String get invalidHttpAddress;

  String get redactionPdfOnly;

  String get redactionRegionTooSmall;

  String get redactionWarning;

  String get redactAndExportCopy;

  String get drawLineToCalibrate;

  String get calibratePageScale;

  String get realDistance;

  String get positiveDistanceRequired;

  String calibrationSaveError(Object error);

  String get openButton;

  String get deleteButton;

  String get openHyperlinkError;

  String openHyperlinkErrorDetails(Object error);

  String deleteStrokeError(Object error);

  String removeMarkupError(Object error);

  String saveMarkupError(Object error);

  String get markupProperties;

  String get contentLabel;

  String saveMarkupPropertiesError(Object error);

  String get redactionExportCanceled;

  String redactedCopySaved(Object count);

  String get selectRealPdfText;

  String applyMarkupError(Object error);

  String get noTextMarkupsThisPage;

  String clearMarkupsError(Object error);

  String get chooseHighlighterColor;

  String get saveHighlighterTitle;

  String applyRedactionError(Object error);

  String audioNotesPageTitle(Object page);

  String get audioNotesDriveSync;

  String get noAudioNotesHere;

  String get playButton;

  String get deleteAudioNoteTooltip;

  String get stopAndSaveAudio;

  String get recordAudioNote;

  String get cancelAudioRecording;

  String get microphonePermissionDenied;

  String startAudioRecordingError(Object error);

  String get audioRecordingNoFile;

  String get audioRecordingSizeLimit;

  String audioNoteName(Object count);

  String get audioNoteSaved;

  String saveAudioRecordingError(Object error);

  String playAudioError(Object error);

  String deleteAudioNoteError(Object error);

  String get snapshotPageNotReady;

  String get snapshotImageGenerationError;

  String get snapshotSaved;

  String snapshotError(Object error);

  String get renderHandwritingError;

  String get renderInsertedTextError;

  String get renderMarkupError;

  String get renderHighlightError;

  String openImageError(Object error);

  String insertImagePageTitle(Object page);

  String get imageCenteringHelp;

  String get validImageWidth;

  String get imageTooLarge;

  String insertImageError(Object error);

  String flashcardsTitle(Object book);

  String get firstFlashcardHint;

  String get flashcardLibraryTitle;

  String get flashcardLibraryEmpty;

  String get flashcardCreateButton;

  String get flashcardCreationHint;

  String get decksTitle;

  String get createFlashcardDeck;

  String get editFlashcardDeck;

  String get deleteFlashcardDeck;

  String deleteFlashcardDeckConfirmation(Object deck, Object count);

  String get deckName;

  String get deckDescription;

  String get createButton;

  String get flashcardStudyOverview;

  String get dueCards;

  String get newCards;

  String get totalCards;

  String get reviewsToday;

  String get searchFlashcards;

  String deckCount(Object count);

  String deckCardCount(Object count);

  String get noFlashcardDecks;

  String get noMatchingFlashcards;

  String get noFlashcardsInDeck;

  String reviewQueueCounts(Object due, Object newCount);

  String flashcardReviewsCount(Object count);

  String get startReview;

  String get showAnswer;

  String get again;

  String get gradeAgain;

  String get advancedTemplateEditor;

  String get hard;

  String get good;

  String get easy;

  String flashcardSessionComplete(Object count);

  String get noCardsToReview;

  String get refreshReviewQueue;

  String cardReviewCount(Object count);

  String get suspendedCard;

  String get suspendCard;

  String get unsuspendCard;

  String get deleteFlashcard;

  String get addFlashcard;

  String get editFlashcard;

  String get cardTypeLabel;

  String get basicCard;

  String get clozeCard;

  String get clozeSyntaxHelp;

  String get tagsLabel;

  String get tagsHint;

  String get attachImage;

  String get cardTemplates;

  String get templateTokensHelp;

  String get frontTemplate;

  String get backTemplate;

  String get importAnkiText;

  String get importAnkiPackage;

  String get exportAnkiPackage;

  String get exportFlashcards;

  String get importFlashcards;

  String importedFlashcards(Object count);

  String flashcardSaveError(Object error);

  String mediaPlayError(Object error);

  String pdfZoomError(Object error);

  String get pdfNotReady;

  String get answerLabel;

  String get tapToRevealAnswer;

  String get deleteFlashcardTooltip;

  String get nextFlashcard;

  String get signInWithGoogle;

  String googleSignInError(Object error);

  String get toolPen;

  String get toolFreeHighlighter;

  String get toolEraser;

  String get toolLassoSelection;

  String get toolSelectText;

  String get toolEraseSelection;

  String get toolSelectMarkup;

  String get toolMovePage;

  String get toolLine;

  String get toolArrow;

  String get toolPolyline;

  String get toolRectangle;

  String get toolEllipse;

  String get toolPolygon;

  String get toolCloud;

  String get toolLinearMeasure;

  String get toolLaserPointer;

  String get toolInsertText;

  String get toolCallout;

  String get toolHighlightText;

  String get toolUnderlineText;

  String get toolWavyUnderline;

  String get toolStrikethroughText;

  String get toolClearTextMarkups;

  String get documentOpenFailure;

  String get redactedSuffix;

  String get toolNote;

  String get toolPin;

  String get toolMarkupLibrary;

  String get toolInsertImage;

  String get toolHyperlink;

  String get toolAudioNote;

  String get toolCapturePage;

  String get toolBookmark;

  String get toolSignature;

  String get toolStamp;

  String get toolCalibrateMeasurement;

  String get toolMeasureLength;

  String get toolMeasurePerimeter;

  String get toolMeasurePolyline;

  String get volumeBaseArea;

  String get toolMeasureArea;

  String get toolMeasureVolume;

  String get toolMeasureRectangleArea;

  String get toolRedactSafely;

  String get pronunciation;

  String insertTextError(Object error);

  String editInsertedTextError(Object error);

  String deleteMarkupError(Object error);

  String deleteHandwritingError(Object error);

  String deleteInsertedTextError(Object error);

  String dictionaryResponseError(Object status);

  String get notificationsPermissionHint;

  String get reminderNotificationBody;

  String get reminderChannelName;

  String get reminderChannelDescription;

  String reminderSetConfirmation(Object time);

  String reminderSetError(Object error);

  String get bookmarkRemoved;

  String get redactPermanently;

  String get calibrate;

  String get positiveDepthRequired;

  String applySecureRedactionError(Object error);

  String saveMarkupPdfError(Object error);

  String get imageWidthPoints;

  String get imageInsertedSavedPdf;

  String get invalidArticleUrl;

  String get createFlashcardFromSelection;

  String get zoomIn;

  String get zoomOut;

  String normalSpeechSpeed(Object percent);

  String get volumeDepthTitle;

  String get optionalNoteLabel;

  String httpStatusError(Object status);

  String get minutesSuffix;

  String readingTimeRecorded(Object minutes);

  String highlightsCount(Object count);

  String flashcardsCount(Object count);

  String studyFlashcardsCount(Object count);

  String minutesValue(Object minutes);

  String scaleSaved(Object value);

  String get measurementDepthUnits;

  String get optionalAnswerLabel;

  String repliesCount(Object count);

  String hyperlinkPrefix(Object url);

  String selectedMarkup(Object kind);

  String get authorLabel;

  String get colorLabel;

  String get selectColorTooltip;

  String get opacityLabel;

  String get newFlashcardTitle;

  String fileSizeLimit(Object name);

  String get authorizeGoogleDrive;

  String get authorizeAccess;

  String get useGoogleDrive;

  String get reminderDisabled;

  String get readingReminderTitle;

  String get disableTimer;

  String get timerDisabled;

  String get questionLabel;

  String get calculateButton;

  String get decimalExample;

  String progressCounter(Object current, Object total);

  String get languageKorean;

  String get playReading;

  String get pauseReading;

  String get resumeReading;

  String get penFallback;

  String get penDiagnostics;

  String get penDiagnosticsHint;

  String get penBaseline;

  String get penPressed;

  String get penCopy;

  String get penCopied;

  String get penReset;

  String get penSignals;

  String get penCompare;

  String get penDifference;

  String get penNoDifference;

  String get penManualCopy;

  String get stylusModeLabel;

  String get selectTextToHighlight;

  String saveHighlightError(Object error);

  String get insertedTextKind;

  String get driveContactSupport;

  String get checkForUpdates;

  String get updateAvailable;

  String get updateReady;

  String get updateNow;

  String get updateDownloading;

  String get alreadyUpToDate;

  String get updateCheckFailed;

  String get sendFeedback;

  String get feedbackTitle;

  String get feedbackCategory;

  String get feedbackBug;

  String get feedbackFeature;

  String get feedbackOther;

  String get feedbackDescription;

  String get feedbackDescriptionHint;

  String get feedbackAddScreenshot;

  String get feedbackRemoveScreenshot;

  String get feedbackPrivacyNotice;

  String get feedbackSend;

  String get feedbackSent;

  String get feedbackUnavailable;

  String get feedbackSendFailed;

  String feedbackSendFailedDetails(String details);

  String get feedbackDescriptionRequired;

  String get feedbackScreenshotTooLarge;

  String get feedbackScreenshotUnsupported;

  String get oneDriveSync;

  String get oneDriveClientMissing;

  String get oneDriveLoginRequired;

  String get oneDriveAuthorizationExpired;

  String get oneDriveAlreadySynced;

  String get oneDriveBackupIncompatible;

  String get oneDriveLibraryDownloaded;

  String get oneDriveLibraryUploaded;

  String get oneDriveSyncError;

  String get oneDriveConcurrentChange;

  String get useOneDrive;

  String get move;

  String get moveTo;

  String get recentDestinations;

  String get discardChangesTitle;

  String get discardChangesMessage;

  String get discardChanges;

  String movedTo(Object path);

  String get editablePdf;

  String get redoEdit;

  String get addRedaction;

  String get finishVertices;

  String get customHex;

  String get tapVertices;

  String get undo;

  String get rootFolder;

  String get currentLocation;

  String get newFolder;

  String get newSubfolder;

  String get renameFolder;

  String get deleteFolder;

  String folderImpact(Object decks, Object folders, Object path);

  String get folderRemoved;

  String get newDeck;

  String get newCard;

  String get archiveDeck;

  String get archivedDecks;

  String get restoreDeck;

  String get reviewNow;

  String get reviewFolder;

  String get includesChildren;

  String get inboxHint;

  String get transfer;

  String get backupHint;

  String get studyHub;

  String get deckStorage;

  String get studySetup;

  String get fieldsModels;

  String get noteFields;

  String get cardGrid;

  String get shareCsv;

  String get sortBy;

  String get sortDue;

  String get sortRecent;

  String get sortCreated;

  String get dueDate;

  String get cardSideA;

  String get cardSideB;

  String get gradeLabel;

  String selectedItems(Object count);

  String selectedHidden(Object count);

  String masteredPercent(Object percent);

  String get localBackupSection;

  String get folderSelectionActionWarning;

  String get reviewMistakes;

  String get importingAnkiPackage;

  String searchResults(Object count);

  String get addTags;

  String get removeTags;

  String get copyCards;

  String get confirmAction;

  String get deleteSelection;

  String get commaTags;

  String get gridSearch;

  String get duplicateId;

  String get pinDeck;

  String get unpinDeck;

  String get deckType;

  String get frontLayout;

  String get backLayout;

  String get kindBasic;

  String get kindLanguage;

  String get kindCode;

  String get kindCustom;

  String get styleAuto;

  String get styleCenter;

  String get styleLeft;

  String get styleCode;

  String get styleLarge;

  String get swatchBlue;

  String get swatchBlack;

  String get swatchRed;

  String get swatchGreen;

  String get swatchPurple;

  String get swatchOrange;

  String get swatchYellow;

  String get swatchTeal;

  String get swatchPink;

  String get swatchViolet;

  String get swatchRust;

  String get queueLabel;

  String get maxIntervalDays;

  String get scheduleLabel;

  String get buttonsLabel;

  String get resetOptions;

  String get defaultQueue;

  String get sessionLimit;

  String get allEligible;

  String get quickReview;

  String get sortAlphabetical;

  String get ankiPackageLabel;

  String get googleDriveLabel;

  String get oneDriveLabel;

  String get urlExample;

  String get opdsExample;

  String get geminiLabel;

  String get geminiNotebookLabel;

  String get sm2Label;

  String get fsrsLabel;

  String get sortTitle;

  String get sortProgress;

  String get sortLastOpened;

  String get importOrder;

  String get allBooks;

  String get notStarted;

  String get readingNow;

  String get finishedBooks;

  String get keyboardOptions;

  String get showIntervals;

  String get reverseRatings;

  String get largeRatings;

  String get repeatErrors;

  String get timerLabel;

  String get goalSetting;

  String get fontSetting;

  String get invalidSetting;

  String get retentionLabel;

  String get lastSynced;

  String get bookCollection;

  String get noCollection;

  String get allCollections;

  String get emptyBookSearch;

  String get pureBlack;

  String moveLinked(Object count);

  String deleteBatch(Object count);

  String get deleteBatchDone;

  String get newFolderHere;

  String get searchFolders;

  String get searchDecks;

  String get moveHere;

  String get deckRemoved;

  String get cardsRemoved;

  String get cardsCopied;

  String get selectItem;

  String get selectEvery;

  String get clearSelected;

  String get onlyDecks;

  String get simpleCard;

  String get fieldCard;

  String get newestFirst;

  String get previewLabel;

  String get captureFailed;

  String get inlineImage;

  String get clearColor;

  String get studyPause;

  String get studyPaused;

  String get studyResume;

  String get cardDetails;

  String get hideAnswer;

  String get perAnswer;

  String get rateApp;

  String get dismissInvite;

  String get weekly;

  String get reviewsMetric;

  String get minutesMetric;

  String get retentionMetric;

  String get streakMetric;

  String get forecastTitle;

  String get forecastHelp;

  String get awardsTitle;

  String get weeklyHelp;

  String get stabilityLabel;

  String get difficultyLabel;

  String get recallLabel;

  String get firstRatingHint;

  String get freshLabel;

  String get todayLabel;

  String get fieldTitle;

  String get fieldText;

  String get fieldTts;

  String get fieldImage;

  String get fieldAudio;

  String get fieldBlank;

  String get fieldChoice;

  String get editModel;

  String get fillCard;

  String get optionalField;

  String get fieldRequired;

  String get fieldNameError;

  String get removeField;

  String get changeField;

  String get chooseMedia;

  String get ttsHint;

  String get choiceHint;

  String get alsoReverse;

  String get reverseLocked;

  String get unknownField;

  String get missingField;

  String get missingMedia;

  String get exerciseReverse;

  String get differentOptions;

  String get markCaption;

  String get fillTemplates;

  String get clozeFront;

  String get termName;

  String get meaningName;

  String get exampleName;

  String get saveReviewName;

  String get reviewName;

  String get uniqueReview;

  String get reviewDeleted;

  String get coursePlans;

  String get courseHint;

  String get createCourseLabel;

  String get tagList;

  String get studyAction;

  String get courseDone;

  String get courseSections;

  String get missingDeck;

  String get sectionEmpty;

  String get catalogRemoved;

  String get readingSample;

  String get slateSwatch;

  String get indigoSwatch;

  String get originalColor;

  String get catalogSaveFailure;

  String get importAnkiShort;

  String get swipeLabel;

  String get listenAgain;

  String get editorCode;

  String get editorBold;

  String get editorInlineCode;

  String get editorItalic;

  String get editorList;

  String get editorNumbered;

  String get editorCamera;

  String get editorMic;

  String get firstStudyTitle;

  String get firstStudyHelp;

  String get startSession;

  String get customUnit;

  String get pointsUnit;

  String get unitName;

  String get scaleAll;

  String get clearScale;

  String get pdfMeasureOnly;

  String get calibratedScale;

  String awardsProgress(Object earned, Object total);

  String closePane(Object name);

  String get deviceSettingsSummary;

  String exportFailureDetails(Object error);

  String get fixedBookLayoutHint;

  String folderDeleteConfirmation(Object path, Object destination);

  String get folderDestinationConflict;

  String get freehandMarkerHint;

  String importValidRowsPrompt(Object value1);

  String invalidClozeCount(Object value1);

  String get libraryExportBlocked;

  String get libraryLoadBlocked;

  String get librarySaveBlocked;

  String get librarySyncBlocked;

  String get linkedSectionsWarning;

  String get localVoiceUnavailable;

  String get notebookDeleteWarning;

  String get enableNotifications;

  String get notificationsAllowed;

  String get notificationSubscriptionFailed;

  String get notificationPermissionHint;

  String get ocrBeforeSearch;

  String get ocrSearchTitle;

  String get pdfLayerResolutionReduced;

  String get popupLinksHint;

  String get positiveIntegerRequired;

  String get readerTouchDisabled;

  String reminderAt(Object start);

  String get reminderBulletinBody;

  String get reminderBulletinTitle;

  String get reminderCancelPending;

  String reminderEnd(Object value1);

  String get reminderEndError;

  String get reminderFilterHint;

  String reminderInterval(Object start, Object end, Object interval);

  String get reminderIntervalError;

  String get reminderIosHint;

  String get reminderNoFilters;

  String reminderPaused(
    Object day,
    Object month,
    Object time,
    Object frequency,
  );

  String get reminderSaveFailed;

  String get reminderSetupHint;

  String get reminderTimeZoneHint;

  String resumeReviewPrompt(Object pending, Object current);

  String get returnToStartHint;

  String get reviewVibrationHint;

  String get selectPassageHint;

  String get skipSectionPrompt;

  String get splitBulletinBody;

  String get splitBulletinTitle;

  String get studyShortcutHint;

  String studyStatsSummary(Object progress, Object goal, Object streak);

  String get ui100000Reviews;

  String get ui10000Reviews;

  String get ui30DaysInARow;

  String get ui365DaysInARow;

  String get ui7DaysInARow;

  String get automaticConflict;

  String get feedbackAttachmentFailed;

  String get uiAbout;

  String get uiAboutTheEditor;

  String get buildTesting;

  String get buildProduction;

  String get buildLocal;

  String uiActivityInDays(Object year, Object days);

  String get uiAddNote;

  String get uiAddSection;

  String get uiAdvanced;

  String get uiAgenda;

  String get uiAllowMicrophoneAccess;

  String uiAnswer(Object value1);

  String get uiApply;

  String get uiAutomatic;

  String get uiAutomaticLocalVoice;

  String get uiBackUpYourNewAnnotations;

  String get uiBlockDeleted;

  String get uiBookUnavailable;

  String get uiBookmarks;

  String get uiBulletinBoard;

  String get uiCaptureAPageRegion;

  String uiCardAddedTo(Object name);

  String get uiCardEditor;

  String get uiCharacter;

  String get uiPaperA4;

  String get uiPaperA5;

  String get uiPaperLetter;

  String get uiCharacters;

  String get uiChooseAPage;

  String get uiChooseAUniqueKey;

  String get uiChooseAnImageFile;

  String get uiChooseAtLeastOneDay;

  String get uiChooseDeck;

  String get uiChoosePosition;

  String get uiCoral;

  String get uiCornellNotes;

  String get uiCorrect;

  String get uiCouldNotCompleteTheAction;

  String uiCouldNotImport(Object file, Object error);

  String get uiCouldNotOpenGitHub;

  String get uiCouldNotReadAloudCheckTheLocal;

  String uiCouldNotReadPage(Object value1);

  String uiCouldNotRemoveBook(Object error);

  String get uiCouldNotSaveTryAgain;

  String get uiCourseName;

  String get uiCreateCourse;

  String get uiCustomize;

  String get uiDarkerColorsIndicateMoreReviews;

  String get uiDecisions;

  String get uiDeleteBlock;

  String get uiDeleteNotebook;

  String get uiDeletePage;

  String uiDeletePrompt(Object value1);

  String get uiDeleteSection;

  String get uiDisableTouch;

  String get uiDiscard;

  String get uiDiscardRecording;

  String get uiDiscardRecordingPrompt;

  String get uiDone;

  String get uiDownloadRequested;

  String get uiDragAcrossItemsToErase;

  String get uiDragOnThePageToDraw;

  String get uiDragToMeasure;

  String get uiDragToNavigate;

  String get uiDrawATranslucentStroke;

  String get uiDuplicate;

  String get uiDuplicatePage;

  String get uiEditSchedule;

  String get uiEditorFailedRetry;

  String get uiEmptyFolder;

  String get uiEnable;

  String get uiEnterAName;

  String get uiEnterATopic;

  String get uiEraserSize;

  String uiErrorImporting(Object name, Object error);

  String uiErrorSavingSession(Object value1);

  String get uiEveryDay;

  String get uiExportCancelled;

  String get uiExportFailed;

  String get uiExportMarkdown;

  String get uiExportNotebook;

  String get uiExportNotebooks;

  String get uiExportPageAsMarkdown;

  String get uiExportRawData;

  String get uiExportValidCardsOnly;

  String get addToFavorites;

  String get removeFromFavorites;

  String get uiFavorite;

  String uiField(Object name);

  String get uiFieldUnavailable;

  String get uiFileExported;

  String get uiFindAndExportAnnotations;

  String get uiFlashcardsAreDueForReview;

  String get uiFolderAlreadyExists;

  String get uiFolderName;

  String get uiFolders;

  String get drawingLayoutHint;

  String get uiFor1Hour;

  String get uiFor24Hours;

  String get uiFor7Days;

  String uiFreeSpaceOnPrompt(Object provider);

  String get uiFri;

  String get uiFromTheBeginning;

  String get uiFromTheSelection;

  String get uiGoBackAndFix;

  String get uiHandwriting;

  String get uiHeading;

  String get uiHide;

  String get uiHighlightAPassageWithoutANote;

  String get uiImportCouldNotBeSavedRetry;

  String get uiImportNotebooks;

  String get uiImportValidCards;

  String get uiInbox;

  String get uiIntervalInMinutes;

  String get uiInvalidName;

  String uiInvalidRows(Object value1);

  String get uiItemDeleted;

  String itemsKeptLocked(Object count);

  String uiItemsDeleted(Object count);

  String get uiKeepOnPage;

  String get uiKeepRecording;

  String get uiKeyIdeas;

  String get uiLastBackup;

  String get uiLetter;

  String get uiLilac;

  String get uiLinkBook;

  String get uiLinkPage;

  String get uiLocalStorageUnavailable;

  String get uiLocalVoice;

  String get uiLock;

  String get uiMarkerWidth;

  String get uiMeeting;

  String get uiMon;

  String get uiMoveDown;

  String get uiMoveToFolder;

  String get uiMoveToSection;

  String get uiMoveUp;

  String get uiName;

  String get uiNewNotebook;

  String get uiNewPage;

  String get uiNewPageSize;

  String get uiNewSection;

  String get uiNextMonth;

  String get uiNextSteps;

  String get uiNoActiveCardsInThisSection;

  String get uiNoBackupRecorded;

  String get uiNoHighlightsOrNotesInThisBook;

  String get uiNoItemsAvailable;

  String get uiNoResultsOnRecognizedPages;

  String get uiNotebook;

  String get uiNotebooks;

  String get uiNotebooksImportedAsCopies;

  String get uiNotes;

  String get uiOff;

  String get uiOnceADay;

  String get uiOnlyOnThisDevice;

  String get uiOnlyTheSelectedText;

  String get uiOpenFailedRetry;

  String get uiOpenLinksInASeparateWindow;

  String get uiOptionalTag;

  String get uiPDFOnly;

  String get uiPage;

  String get uiPageFromBookHighlights;

  String get uiPageFromTemplate;

  String uiPageNumber(Object value1);

  String get uiParentFolder;

  String get uiPending;

  String get uiPreviousMonth;

  String get uiProgressNotSaved;

  String get uiQuestions;

  String get uiQuotes;

  String get uiReadAloudOnReveal;

  String get uiReader;

  String get uiReading;

  String get uiReadingGoalHasNotBeenMet;

  String get uiRecordOrListenOnThisPage;

  String get uiRecordingAudioUpTo90S;

  String get uiRefreshVoices;

  String get uiRemoveContentInACopy;

  String get uiRename;

  String uiRepairedStrokes(Object repaired);

  String get uiResizePanes;

  String get uiRestoreThisVersionPrompt;

  String get uiResumeOnSave;

  String get uiRetry;

  String get uiReview;

  String get uiReviewCalendar;

  String get uiReviewFlashcardsInReadCon;

  String get uiReviewInProgress;

  String uiReviews(Object date, Object count);

  String get uiSat;

  String get uiSaveFailedRetry;

  String get uiSaveOrDiscardTheRecordingPrompt;

  String get saveAudioBeforeLeaving;

  String get uiSaveVersion;

  String get uiSavingLocally;

  String get uiSearchForTheSelection;

  String get uiSearchNamesAndContent;

  String uiSearchingPDFFound(Object count);

  String get uiSection;

  String get lassoSelectionHint;

  String get uiSelectAPassage;

  String get uiSelectAll;

  String get uiSelectThePassageAgain;

  String get uiSetAReferenceDistance;

  String get uiShortcutsAndPenButton;

  String get uiShow;

  String get uiShowNotebookInNavigation;

  String get uiSidebar;

  String get uiSkipPage;

  String get uiSkipSection;

  String get unreadableBooksWarning;

  String get uiSource;

  String get uiSourceCode;

  String get uiSpace;

  String uiSpeed(Object value1);

  String get uiSplit;

  String get uiSplitScreen;

  String get uiStart;

  String get uiStartReading;

  String get uiStrokes;

  String get uiStudyReminders;

  String get uiSummary;

  String get uiSun;

  String get uiSwapPanes;

  String get uiSyncConfigured;

  String get uiSyncStatusUnknown;

  String get uiTTSFields;

  String get uiTapAWordToStartReading;

  String get uiTapDirectlyOnAWord;

  String get uiTapTheImageAndEnterACaption;

  String get uiTapToEditDuplicateOrDelete;

  String get uiTapToInsertAndDragToMove;

  String get uiTask;

  String get uiTeal;

  String get uiThemeColorsAndLanguage;

  String get uiThirdPartyLicenses;

  String get uiThu;

  String get uiTime;

  String get uiTimeToStudy;

  String get uiToggleThePageBookmark;

  String uiTopic(Object value1);

  String get uiTouchEnabled;

  String get uiTraceTheOutline;

  String get uiTue;

  String get uiUnableToOpenLink;

  String uiUnavailable(Object value1);

  String get uiUnlock;

  String uiUnreadableItemsPreserved(Object invalid);

  String uiUpToRemindersPerSelectedDay(Object value1);

  String get uiUseCurrentFilters;

  String get uiVersionHistory;

  String get uiVersionSaved;

  String get uiVibrateWhenReviewingFlashcards;

  String get uiViewAnnouncements;

  String get uiWed;

  String get uiWhatToRead;

  String get uiWhenToNotify;

  String get unreadableRecordsPreserved;

  String get unreadableRecordsWarning;

  String unusedBackupFilesWarning(Object count);

  String ankiArchiveInvalid(Object value1);

  String get ankiDatabaseMissing;

  String ankiMissingFile(Object value1);

  String ankiVersionUnsupported(Object value1);

  String get ankiWal;

  String backupUploadFailure(Object value1);

  String get badAudioReference;

  String get badReviewState;

  String get bookWriteUnavailable;

  String get browserCameraRequired;

  String get changedBackup;

  String get chooseCardFormat;

  String get closedLibrary;

  String get corruptAudio;

  String get corruptBlock;

  String get documentLimit;

  String get documentReadFailure;

  String get documentSyncChange;

  String get driveFileDownloadFailed;

  String get driveFileMissing;

  String get duplicatePageId;

  String get emptyAnkiPackage;

  String get emptyBackup;

  String get emptyDocument;

  String get emptyExtract;

  String failedWrite(Object value1);

  String get fileOver8Mb;

  String incompleteAnkiModel(Object value1, Object value2);

  String get incompleteDocument;

  String get incompleteStorage;

  String invalidAnkiDatabase(Object value1);

  String get invalidAnkiMedia;

  String get invalidAppearance;

  String get invalidBlockId;

  String get invalidBook;

  String get invalidCardPackage;

  String invalidClozeDetail(Object value1, Object value2);

  String get invalidDeckRecord;

  String get invalidDocumentBlock;

  String get invalidDocumentReference;

  String get invalidJsonCatalog;

  String get invalidOneDriveAppFolder;

  String get invalidOneDriveResponse;

  String get invalidOneDriveUrl;

  String get invalidPagination;

  String get invalidProtobufEncoding;

  String get invalidProtobufField;

  String get invalidProtobufLength;

  String get invalidProtobufValue;

  String get invalidReadRange;

  String get invalidUploadAck;

  String get closeSplitSync;

  String get libraryBusy;

  String get libraryWriteUnavailable;

  String get localContentsChanged;

  String get missingAnkiMetadata;

  String get missingAttachment;

  String get missingAudio;

  String get missingEditorData;

  String get missingLibraryDocument;

  String get missingNotebookVersion;

  String get missingPdfMatch;

  String get missingRecording;

  String get missingStudyMigration;

  String get missingUploadAck;

  String get missingVersionDate;

  String get noAnkiCards;

  String get noAnkiText;

  String get noCardsFound;

  String get noPackageDecks;

  String get notOpds;

  String get notebookReadConflict;

  String get notebookRetry;

  String get ocrWebOnly;

  String get oneDriveAppFolderMissing;

  String get oneDriveBadCopy;

  String get oneDriveDownloadFailure;

  String get oneDriveFileDownloadFailed;

  String get oneDriveFileMissing;

  String get pendingPdf;

  String recordingReadError(Object value1);

  String get redactionUnconfirmed;

  String get reopenToEdit;

  String get reopenToRead;

  String get saveNotebooksFirst;

  String get savedReviewCardMismatch;

  String get savedReviewDeckMismatch;

  String get syncOneDriveWeb;

  String systemSpeechError(Object value1);

  String get unavailableLibrary;

  String get unbalancedAnkiTemplate;

  String get unclosedAnkiCondition;

  String get unclosedQuote;

  String get unsupportedFormat;

  String get unsupportedStudySchema;

  String get generalDeckName;

  String get untitledDeck;

  String get preparingSearch;

  String get studyByRating;

  String get noHistory;

  String get notebookStatisticsTitle;

  String get notebookStatsSections;

  String get notebookStatsPages;

  String get notebookStatsWords;

  String get notebookStatsContent;

  String get notebookStatsCharacters;

  String get notebookStatsFavorites;

  String get notebookStatsBookPages;

  String get notebookStatsLinks;

  String get notebookStatsVersions;

  String get notebookStatsByNotebook;

  String get notebookStatsEmpty;

  String notebookStatsBreakdown(
    Object sections,
    Object pages,
    Object words,
    Object favorites,
  );

  String get errorUnexpected;

  String get errorNetwork;

  String get errorTimeout;

  String get errorInvalidFile;

  String get supportReadCon;
  String get supportDescription;
  String get supportPixLabel;
  String get supportContactAction;
  String get supportPixCopied;
  String get supportPixCopyFailed;
  String get supportContactFailed;
  String get supportEmailSubject;

  String get geminiNotebookPwa;

  String get notebookReadConNotebooks;

  String get notebookPreparingPage;

  String get notebookWriteHere;

  String get notebookCouldNotAttachFile;

  String get notebookDropOnlyImagesOnThePage;

  String get notebookSelectTextFirst;

  String get notebookEraserScope;

  String get notebookSavingAudio;

  String get notebookCouldNotAttachAudio;

  String get notebookSaveAudio;

  String get notebookMicrophoneUnavailable;

  String get notebookStrokeSettings;

  String get notebookCloseStrokeSettings;

  String get notebookCustomColor;

  String get notebookWidth;

  String get notebookRedo;

  String get notebookWritingMode;

  String get notebookPan;

  String get notebookLasso;

  String get notebookConnector;

  String get notebookDiamond;

  String get notebookMindMap;

  String get notebookYellowNote;

  String get notebookBlueNote;

  String get notebookGreenNote;

  String get notebookPurpleNote;

  String get notebookStroke;

  String get notebookQuote;

  String get notebookTable;

  String get notebookKanban;

  String get notebookAttachment;

  String get notebookUnderline;

  String get notebookStrike;

  String get notebookHighlight;

  String get notebookPaper;

  String get notebookPlain;

  String get notebookRuled;

  String get notebookGrid;

  String get notebookFullWidth;

  String get notebookPageWidth;

  String get notebookStartAudioRecording;

  String get notebookPrintPDF;

  String get notebookBranch;

  String get notebookMoveToPreviousColumn;

  String get notebookMoveToNextColumn;

  String get notebookResizeBlock;

  String get notebookIdea;

  String get notebookUntitled;

  String get notebookTableView;

  String get notebookKanbanView;

  String get notebookNewRecord;

  String get notebookNewGroup;

  String get notebookGroup;

  String get notebookUngroups;

  String get notebookProperties;

  String get notebookFilter;

  String get notebookSort;

  String get notebookLayout;

  String get notebookMoveLeft;

  String get notebookMoveRight;

  String get notebookAddFilter;

  String get notebookAddSort;

  String get notebookGroupBy;

  String get notebookRemoveGrouping;

  String get notebookAddFilterGroup;

  String get notebookNewSort;

  String get notebookNewFilter;

  String get notebookAddProperty;

  String get notebookHeadings;

  String get notebookStyle;

  String get notebookContentMedia;

  String get notebookDocumentGroupFrame;

  String get notebookDate;

  String get notebookDatabase;

  String get notebookActions;

  String get notebookOtherHeadings;

  String get notebookInlineEquation;

  String get notebookNewDoc;

  String get notebookLinkedDoc;

  String get notebookEquation;

  String get notebookTomorrow;

  String get notebookYesterday;

  String get notebookNow;

  String get notebookTodo;

  String get notebookMoveUp;

  String get notebookMoveDown;

  String get notebookBulletedList;

  String get notebookNumberedList;

  String get notebookToDoList;

  String get notebookCodeBlock;

  String get notebookDivider;

  String get notebookStartTypingWithPlainText;

  String get notebookCreateABulletedList;

  String get notebookCreateANumberedList;

  String get notebookAddTasksToAToDoList;

  String get notebookCodeSnippetWithFormatting;

  String get notebookAddABlockquoteForEmphasis;

  String get notebookVisuallySeparateContent;

  String get notebookCreateAEquationBlock;

  String get notebookStartANewDocument;

  String get notebookLinkToAnotherDocument;

  String get notebookInsertAnImage;

  String get notebookAddABookmarkForReference;

  String get notebookAttachAFileToDocument;

  String get notebookEmbedAYouTubeVideo;

  String get notebookLinkToAGitHubRepository;

  String get notebookEmbedAFigmaDocument;

  String get notebookDisplayItemsInATableFormat;

  String get notebookVisualizeDataInADashboard;

  String get notebookShiftThisLineUp;

  String get notebookShiftThisLineDown;

  String get notebookCopyThisLineToClipboard;

  String get notebookCreateADuplicateOfThisLine;

  String get notebookRemoveThisLinePermanently;

  String get notebookHeading1;

  String get notebookHeadingsInTheLargestFont;

  String get notebookHeading2;

  String get notebookHeadingsInThe2ndFontSize;

  String get notebookHeading3;

  String get notebookHeadingsInThe3rdFontSize;

  String get notebookHeading4;

  String get notebookHeadingsInThe4thFontSize;

  String get notebookHeading5;

  String get notebookHeadingsInThe5thFontSize;

  String get notebookHeading6;

  String get notebookHeadingsInThe6thFontSize;

  String get notebookStatus;

  String get notebookTODO;

  String get notebookInProgress;

  String get notebookDone;

  String get notebookMore;

  String get bridgeClose;

  String get defaultDeck;

  String get positionSaveFailed;

  String get bridgeContinueWithOneDrive;

  String get bridgeContinueWithGoogleDrive;

  String get bridgeConnectToOneDrive;

  String get bridgeConnectToGoogleDrive;

  String get bridgeIfYouAreAlreadySignedIn;

  String get bridgeContinueInChrome;

  String get bridgeFinishSigningInToChromeReturn;

  String get bridgeContinueInThisWindow;

  String get bridgeReturnToReadConYouCanClose;

  String get bridgeCompletingAuthorization;

  String get bridgeReturnToReadConToContinueIf;

  String get bridgeAuthorizationFailedReturnToReadConAnd;

  String get bridgeTheOCREngineHasNotLoaded;

  String get bridgeNoOCRModelIsConfiguredFor;

  String get bridgeCheckGoogleLoginConfigurationAndConnectivity;

  String get bridgePleaseGrantNotebookAccess;

  String get bridgeAllowPopUpsAndRetry;

  String get bridgeSignInCancelled;

  String get bridgeAccountMismatchUseSwitchAccount;

  String get bridgeCouldNotSaveAccountLink;

  String get bridgeCheckSourceContentFormatAndLimits;

  String get bridgeSessionExpiredReconnect;

  String get bridgeCheckAPIEnablementPermissionsAndPersonal;

  String get bridgeItemUnavailableSignInOnThe;

  String get bridgeRateLimitReachedTryLater;

  String get bridgeLimitOf200MiBPerFile;

  String get bridgeReconnect;

  String get bridgeUnableToFinishCheckYourConnection;

  String get bridgeOpenInGoogle;

  String get bridgeStudyThisSource;

  String get bridgeStudyInReadCon;

  String get bridgeNotebookName;

  String get bridgeFile;

  String get bridgeSourceType;

  String get bridgeOptionalTitle;

  String get bridgeSourceWillBeSentToGemini;

  String get bridgeConnectGoogleAccount;

  String get bridgeSwitchAccount;

  String get bridgeUnlink;

  String get bridgePracticeQuestionsExploreMindMapsListen;

  String get bridgeUseAPersonalGoogleAccountIt;

  String get bridgeReadConSyncsTheAccountIDAuthorize;

  String get bridgeChatStudioSharingAndDeletionAre;

  String get bridgeBack;

  String get bridgeAllNotebooks;

  String get bridgeMyNotebooks;

  String get bridgeSharedWithMe;

  String get bridgeOwnership;

  String get bridgeRefresh;

  String get bridgeAddSource;

  String get bridgeNewNotebook;

  String get bridgeSearchSources;

  String get bridgeSearchNotebooks;

  String get bridgeReady;

  String get bridgeProcessing;

  String get bridgeFailed;

  String get bridgeDeleting;

  String get bridgeViewOriginal;

  String get bridgeNoResults;

  String get bridgeAddYourFirstSource;

  String get bridgeNoNotebooksHere;

  String get bridgeRefreshToCheckTheSource;

  String get bridgePasteTextOrOpenFile;

  String get bridgePasteYourStudyMaterialHere;

  String get bridgeSelectMaterialOrPasteSomeStudy;

  String get bridgeIncludeAFullSentenceToMake;

  String get bridgeCorrect;

  String get bridgeTryAgain;

  String get bridgeCompleteTheSentence;

  String get bridgeCorrectResponse;

  String get bridgeCorrectAnswer;

  String get bridgeSeeScore;

  String get bridgeNext;

  String get bridgeYourAnswer;

  String get bridgeCheck;

  String get bridgeOther;

  String get bridgeUnsupportedAudioFormat;

  String get bridgeVoiceUnavailableOpenAnAudioFile;

  String get bridgeResume;

  String get bridgeUnableToPlayVoice;

  String get bridgeStop;

  String get bridgePrevious;

  String get bridgeReadMore;

  String get bridgeUseUpTo1MBOf;

  String get bridgeCouldNotOpenFile;

  String get bridgeBackToNotebook;

  String get bridgeUseNotesAndHighlightsPasteText;

  String get bridgeMyMaterial;

  String get bridgeTextAudioOrComicImages;

  String get bridgePracticeQuestions;

  String get bridgeListen;

  String get bridgeComics;

  String get bridgeLoadingReadCon;

  String get bridgeWaitingForLibraryAccessCloseReadCon;

  String get bridgeCouldNotOpenTheLibrarySafely;

  String get bridgeReadConIsOpenInAnotherTab;

  String get bridgeTimeToReviewYourCards;

  String get bridgeCouldNotOpenTheFileTry;

  String get bridgeMicrosoftConfig;

  String get bridgeMicrosoftLoad;

  String get bridgePdfRenderer;

  String get bridgeMissingManifest;

  String get bridgeMissingAsset;

  String get bridgeInstalled;

  String get bridgeOpenInstalled;

  String get bridgeCloseNow;

  String get bridgeCloseManually;

  String get bridgeCountdown;

  String get pwaName;

  String get pwaDescription;

  String get cardPlaceholder;

  String get unitExamples;

  String get filePickerUnavailable;

  String get invalidVersion;

  String get emptySearchQuery;

  String get unsupportedSearchTool;

  String shortHours(int value);

  String shortDays(int value);

  String secondsPerAnswer(String value);

  String audioStorageSize(String value);

  String bridgeAssetFailure(String path);

  String get bridgeCameraPreview;

  String get bridgePreviewTitle;

  String get bridgePreviewWarning;

  String get bridgePreviewPassword;

  String get bridgePreviewEnter;

  String get bridgePreviewPasswordFormat;

  String get bridgePreviewChecking;

  String get bridgePreviewWrongPassword;

  String get bridgePreviewMismatch;

  String get bridgePreviewLoadError;

  String get bridgePreviewOffline;

  String get studyAlertBoth;

  String get studyAlertCards;

  String get studyAlertGoal;

  String get studyAlertGeneral;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
