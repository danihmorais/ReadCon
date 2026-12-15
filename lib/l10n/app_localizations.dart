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

  /// No description provided for @appearanceSettings.
  ///
  /// In pt, this message translates to:
  /// **'Personalizar aparência'**
  String get appearanceSettings;

  /// No description provided for @appTheme.
  ///
  /// In pt, this message translates to:
  /// **'Tema do aplicativo'**
  String get appTheme;

  /// No description provided for @followSystem.
  ///
  /// In pt, this message translates to:
  /// **'Seguir sistema'**
  String get followSystem;

  /// No description provided for @lightTheme.
  ///
  /// In pt, this message translates to:
  /// **'Claro'**
  String get lightTheme;

  /// No description provided for @darkTheme.
  ///
  /// In pt, this message translates to:
  /// **'Escuro'**
  String get darkTheme;

  /// No description provided for @interfaceLanguage.
  ///
  /// In pt, this message translates to:
  /// **'Idioma da interface'**
  String get interfaceLanguage;

  /// No description provided for @systemLanguage.
  ///
  /// In pt, this message translates to:
  /// **'Idioma do dispositivo'**
  String get systemLanguage;

  /// No description provided for @portuguese.
  ///
  /// In pt, this message translates to:
  /// **'Português'**
  String get portuguese;

  /// No description provided for @english.
  ///
  /// In pt, this message translates to:
  /// **'Inglês'**
  String get english;

  /// No description provided for @readerAppearance.
  ///
  /// In pt, this message translates to:
  /// **'Aparência da leitura'**
  String get readerAppearance;

  /// No description provided for @fontFamily.
  ///
  /// In pt, this message translates to:
  /// **'Fonte'**
  String get fontFamily;

  /// No description provided for @systemFont.
  ///
  /// In pt, this message translates to:
  /// **'Padrão'**
  String get systemFont;

  /// No description provided for @serifFont.
  ///
  /// In pt, this message translates to:
  /// **'Serifada'**
  String get serifFont;

  /// No description provided for @sansSerifFont.
  ///
  /// In pt, this message translates to:
  /// **'Sem serifa'**
  String get sansSerifFont;

  /// No description provided for @monospaceFont.
  ///
  /// In pt, this message translates to:
  /// **'Monoespaçada'**
  String get monospaceFont;

  /// No description provided for @fontSize.
  ///
  /// In pt, this message translates to:
  /// **'Tamanho do texto'**
  String get fontSize;

  /// No description provided for @lineSpacing.
  ///
  /// In pt, this message translates to:
  /// **'Espaçamento entre linhas'**
  String get lineSpacing;

  /// No description provided for @pageBackground.
  ///
  /// In pt, this message translates to:
  /// **'Fundo da página'**
  String get pageBackground;

  /// No description provided for @paperBackground.
  ///
  /// In pt, this message translates to:
  /// **'Papel claro'**
  String get paperBackground;

  /// No description provided for @sepiaBackground.
  ///
  /// In pt, this message translates to:
  /// **'Sépia'**
  String get sepiaBackground;

  /// No description provided for @mintBackground.
  ///
  /// In pt, this message translates to:
  /// **'Verde suave'**
  String get mintBackground;

  /// No description provided for @blueBackground.
  ///
  /// In pt, this message translates to:
  /// **'Azul suave'**
  String get blueBackground;

  /// No description provided for @nightBackground.
  ///
  /// In pt, this message translates to:
  /// **'Noturno'**
  String get nightBackground;

  /// No description provided for @accentColor.
  ///
  /// In pt, this message translates to:
  /// **'Cor de destaque'**
  String get accentColor;

  /// No description provided for @favoriteTools.
  ///
  /// In pt, this message translates to:
  /// **'Atalhos da barra de ferramentas'**
  String get favoriteTools;

  /// No description provided for @favoriteToolsHint.
  ///
  /// In pt, this message translates to:
  /// **'Arraste para reordenar ou remova um atalho.'**
  String get favoriteToolsHint;

  /// No description provided for @addFavoriteTool.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar atalho'**
  String get addFavoriteTool;

  /// No description provided for @removeFavoriteTool.
  ///
  /// In pt, this message translates to:
  /// **'Remover atalho'**
  String get removeFavoriteTool;

  /// No description provided for @noFavoriteTools.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum atalho selecionado.'**
  String get noFavoriteTools;

  /// No description provided for @appearanceSaveError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível salvar as preferências: {error}'**
  String appearanceSaveError(Object error);

  /// No description provided for @searchInBook.
  ///
  /// In pt, this message translates to:
  /// **'Buscar no livro'**
  String get searchInBook;

  /// No description provided for @wordOrPhrase.
  ///
  /// In pt, this message translates to:
  /// **'Palavra ou frase'**
  String get wordOrPhrase;

  /// No description provided for @search.
  ///
  /// In pt, this message translates to:
  /// **'Buscar'**
  String get search;

  /// No description provided for @translateSelection.
  ///
  /// In pt, this message translates to:
  /// **'Traduzir seleção'**
  String get translateSelection;

  /// No description provided for @translateWord.
  ///
  /// In pt, this message translates to:
  /// **'Traduzir palavra ou trecho'**
  String get translateWord;

  /// No description provided for @sourceLanguage.
  ///
  /// In pt, this message translates to:
  /// **'Idioma original'**
  String get sourceLanguage;

  /// No description provided for @targetLanguage.
  ///
  /// In pt, this message translates to:
  /// **'Traduzir para'**
  String get targetLanguage;

  /// No description provided for @dictionaryLookup.
  ///
  /// In pt, this message translates to:
  /// **'Pesquisar termo no dicionário inglês'**
  String get dictionaryLookup;

  /// No description provided for @settings.
  ///
  /// In pt, this message translates to:
  /// **'Configurações'**
  String get settings;

  /// No description provided for @decreaseText.
  ///
  /// In pt, this message translates to:
  /// **'Diminuir texto'**
  String get decreaseText;

  /// No description provided for @increaseText.
  ///
  /// In pt, this message translates to:
  /// **'Aumentar texto'**
  String get increaseText;

  /// No description provided for @inkAndSelection.
  ///
  /// In pt, this message translates to:
  /// **'Tinta e seleção'**
  String get inkAndSelection;

  /// No description provided for @drawingAndShapes.
  ///
  /// In pt, this message translates to:
  /// **'Desenho e formas'**
  String get drawingAndShapes;

  /// No description provided for @textAndReview.
  ///
  /// In pt, this message translates to:
  /// **'Texto e revisão'**
  String get textAndReview;

  /// No description provided for @insert.
  ///
  /// In pt, this message translates to:
  /// **'Inserir'**
  String get insert;

  /// No description provided for @measurementAndRedaction.
  ///
  /// In pt, this message translates to:
  /// **'Medição e tratamento'**
  String get measurementAndRedaction;

  /// No description provided for @tools.
  ///
  /// In pt, this message translates to:
  /// **'Ferramentas'**
  String get tools;

  /// No description provided for @toolPickerTitle.
  ///
  /// In pt, this message translates to:
  /// **'Ferramentas de leitura e marcação'**
  String get toolPickerTitle;

  /// No description provided for @toolPickerHint.
  ///
  /// In pt, this message translates to:
  /// **'Toque em uma ferramenta para ativá-la.'**
  String get toolPickerHint;

  /// No description provided for @cancel.
  ///
  /// In pt, this message translates to:
  /// **'Cancelar'**
  String get cancel;

  /// No description provided for @close.
  ///
  /// In pt, this message translates to:
  /// **'Fechar'**
  String get close;

  /// No description provided for @translate.
  ///
  /// In pt, this message translates to:
  /// **'Traduzir'**
  String get translate;

  /// No description provided for @lookupTerm.
  ///
  /// In pt, this message translates to:
  /// **'Pesquisar termo'**
  String get lookupTerm;

  /// No description provided for @englishTerm.
  ///
  /// In pt, this message translates to:
  /// **'Termo em inglês'**
  String get englishTerm;

  /// No description provided for @termHint.
  ///
  /// In pt, this message translates to:
  /// **'Ex.: procurement'**
  String get termHint;

  /// No description provided for @selectionRequired.
  ///
  /// In pt, this message translates to:
  /// **'Selecione um trecho para traduzir.'**
  String get selectionRequired;

  /// No description provided for @chooseDifferentLanguages.
  ///
  /// In pt, this message translates to:
  /// **'Escolha idiomas diferentes.'**
  String get chooseDifferentLanguages;

  /// No description provided for @preparingTranslation.
  ///
  /// In pt, this message translates to:
  /// **'Preparando a tradução no dispositivo…'**
  String get preparingTranslation;

  /// No description provided for @translationError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível traduzir o trecho: {error}'**
  String translationError(Object error);

  /// No description provided for @pdfLoading.
  ///
  /// In pt, this message translates to:
  /// **'O PDF ainda está sendo carregado.'**
  String get pdfLoading;

  /// No description provided for @bookHasNoText.
  ///
  /// In pt, this message translates to:
  /// **'Este arquivo não possui texto extraível. Em quadrinhos, use primeiro o OCR da página.'**
  String get bookHasNoText;

  /// No description provided for @noSearchMatches.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma ocorrência encontrada.'**
  String get noSearchMatches;

  /// No description provided for @markedTools.
  ///
  /// In pt, this message translates to:
  /// **'Marcações e textos salvos'**
  String get markedTools;

  /// No description provided for @readingTools.
  ///
  /// In pt, this message translates to:
  /// **'Ferramentas de leitura e marcação'**
  String get readingTools;

  /// No description provided for @onDeviceTranslationHint.
  ///
  /// In pt, this message translates to:
  /// **'Os modelos português-inglês são baixados sob demanda do GitHub; a tradução permanece no dispositivo. Outros idiomas móveis usam modelos locais.'**
  String get onDeviceTranslationHint;

  /// No description provided for @windowsTranslationUnavailable.
  ///
  /// In pt, this message translates to:
  /// **'A tradução offline no Windows funciona atualmente apenas entre português e inglês. Nenhum texto é enviado a um serviço externo.'**
  String get windowsTranslationUnavailable;

  /// No description provided for @translatedFromTo.
  ///
  /// In pt, this message translates to:
  /// **'Tradução · {source} → {target}'**
  String translatedFromTo(Object source, Object target);

  /// No description provided for @searchAnnotations.
  ///
  /// In pt, this message translates to:
  /// **'Pesquisar todas as marcações e notas'**
  String get searchAnnotations;

  /// No description provided for @statistics.
  ///
  /// In pt, this message translates to:
  /// **'Estatísticas'**
  String get statistics;

  /// No description provided for @backupSyncUpdates.
  ///
  /// In pt, this message translates to:
  /// **'Cópias, sincronização e atualizações'**
  String get backupSyncUpdates;

  /// No description provided for @checkingUpdates.
  ///
  /// In pt, this message translates to:
  /// **'Verificando atualizações…'**
  String get checkingUpdates;

  /// No description provided for @checkUpdates.
  ///
  /// In pt, this message translates to:
  /// **'Verificar atualizações'**
  String get checkUpdates;

  /// No description provided for @exportCopy.
  ///
  /// In pt, this message translates to:
  /// **'Exportar cópia'**
  String get exportCopy;

  /// No description provided for @restoreCopy.
  ///
  /// In pt, this message translates to:
  /// **'Restaurar cópia'**
  String get restoreCopy;

  /// No description provided for @syncGoogleDrive.
  ///
  /// In pt, this message translates to:
  /// **'Sincronizar Google Drive'**
  String get syncGoogleDrive;

  /// No description provided for @setDailyReminder.
  ///
  /// In pt, this message translates to:
  /// **'Definir lembrete diário'**
  String get setDailyReminder;

  /// No description provided for @disableDailyReminder.
  ///
  /// In pt, this message translates to:
  /// **'Desativar lembrete'**
  String get disableDailyReminder;

  /// No description provided for @dailyGoal.
  ///
  /// In pt, this message translates to:
  /// **'Meta diária'**
  String get dailyGoal;

  /// No description provided for @library.
  ///
  /// In pt, this message translates to:
  /// **'Biblioteca'**
  String get library;

  /// No description provided for @discover.
  ///
  /// In pt, this message translates to:
  /// **'Descobrir'**
  String get discover;

  /// No description provided for @import.
  ///
  /// In pt, this message translates to:
  /// **'Importar'**
  String get import;

  /// No description provided for @nextChapterStarts.
  ///
  /// In pt, this message translates to:
  /// **'Seu próximo capítulo começa aqui.'**
  String get nextChapterStarts;

  /// No description provided for @minutesAndGoal.
  ///
  /// In pt, this message translates to:
  /// **'{minutes} min lidos hoje · Meta: {goal} min'**
  String minutesAndGoal(Object minutes, Object goal);

  /// No description provided for @searchLibrary.
  ///
  /// In pt, this message translates to:
  /// **'Buscar na biblioteca'**
  String get searchLibrary;

  /// No description provided for @myLibrary.
  ///
  /// In pt, this message translates to:
  /// **'Minha biblioteca'**
  String get myLibrary;

  /// No description provided for @bookCount.
  ///
  /// In pt, this message translates to:
  /// **'{count} livros'**
  String bookCount(Object count);

  /// No description provided for @readProgress.
  ///
  /// In pt, this message translates to:
  /// **'{extension} · {percent}% lido'**
  String readProgress(Object extension, Object percent);

  /// No description provided for @emptyShelf.
  ///
  /// In pt, this message translates to:
  /// **'Sua estante está esperando'**
  String get emptyShelf;

  /// No description provided for @supportedFormats.
  ///
  /// In pt, this message translates to:
  /// **'Importe EPUB, PDF, CBZ, TXT, Markdown ou HTML para começar.'**
  String get supportedFormats;

  /// No description provided for @chooseFiles.
  ///
  /// In pt, this message translates to:
  /// **'Escolher arquivos'**
  String get chooseFiles;

  /// No description provided for @annotationTools.
  ///
  /// In pt, this message translates to:
  /// **'Ferramentas de anotação'**
  String get annotationTools;

  /// No description provided for @highlight.
  ///
  /// In pt, this message translates to:
  /// **'Grifar'**
  String get highlight;

  /// No description provided for @write.
  ///
  /// In pt, this message translates to:
  /// **'Escrever'**
  String get write;

  /// No description provided for @finishWriting.
  ///
  /// In pt, this message translates to:
  /// **'Concluir escrita'**
  String get finishWriting;

  /// No description provided for @insertText.
  ///
  /// In pt, this message translates to:
  /// **'Inserir texto'**
  String get insertText;

  /// No description provided for @cancelText.
  ///
  /// In pt, this message translates to:
  /// **'Cancelar texto'**
  String get cancelText;

  /// No description provided for @stopReading.
  ///
  /// In pt, this message translates to:
  /// **'Parar leitura'**
  String get stopReading;

  /// No description provided for @readSelectionOrPage.
  ///
  /// In pt, this message translates to:
  /// **'Ler seleção ou página'**
  String get readSelectionOrPage;

  /// No description provided for @comicOcr.
  ///
  /// In pt, this message translates to:
  /// **'OCR da página do quadrinho'**
  String get comicOcr;

  /// No description provided for @insertImagePdf.
  ///
  /// In pt, this message translates to:
  /// **'Inserir imagem no PDF'**
  String get insertImagePdf;

  /// No description provided for @savedMarkups.
  ///
  /// In pt, this message translates to:
  /// **'Marcações e textos salvos'**
  String get savedMarkups;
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
