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

  /// No description provided for @readerPageFlow.
  ///
  /// In pt, this message translates to:
  /// **'Modo de navegação'**
  String get readerPageFlow;

  /// No description provided for @readerPageFlowAutomatic.
  ///
  /// In pt, this message translates to:
  /// **'Automático'**
  String get readerPageFlowAutomatic;

  /// No description provided for @readerPageFlowVertical.
  ///
  /// In pt, this message translates to:
  /// **'Rolagem vertical contínua'**
  String get readerPageFlowVertical;

  /// No description provided for @readerPageFlowHorizontal.
  ///
  /// In pt, this message translates to:
  /// **'Passar páginas na horizontal'**
  String get readerPageFlowHorizontal;

  /// No description provided for @previousPage.
  ///
  /// In pt, this message translates to:
  /// **'Página anterior'**
  String get previousPage;

  /// No description provided for @nextPage.
  ///
  /// In pt, this message translates to:
  /// **'Próxima página'**
  String get nextPage;

  /// No description provided for @jumpToPage.
  ///
  /// In pt, this message translates to:
  /// **'Ir para a página'**
  String get jumpToPage;

  /// No description provided for @goToPage.
  ///
  /// In pt, this message translates to:
  /// **'Ir'**
  String get goToPage;

  /// No description provided for @pageNumber.
  ///
  /// In pt, this message translates to:
  /// **'Número da página'**
  String get pageNumber;

  /// No description provided for @pageNumberRangeError.
  ///
  /// In pt, this message translates to:
  /// **'Digite um número entre 1 e {total}.'**
  String pageNumberRangeError(int total);

  /// No description provided for @readerPageIndicator.
  ///
  /// In pt, this message translates to:
  /// **'Página {current} de {total}'**
  String readerPageIndicator(int current, int total);

  /// No description provided for @pdfTextSelectionError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível ler o texto selecionado: {error}'**
  String pdfTextSelectionError(Object error);

  /// No description provided for @feedbackSendFailedStatus.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível enviar o feedback (HTTP {status}). Verifique o serviço e tente novamente.'**
  String feedbackSendFailedStatus(int status);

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

  /// No description provided for @rotation.
  ///
  /// In pt, this message translates to:
  /// **'Rotação'**
  String get rotation;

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

  /// No description provided for @markupTools.
  ///
  /// In pt, this message translates to:
  /// **'Ferramentas de marcação'**
  String get markupTools;

  /// No description provided for @markupStrokeWidth.
  ///
  /// In pt, this message translates to:
  /// **'Espessura do traço'**
  String get markupStrokeWidth;

  /// No description provided for @stylusButtonTool.
  ///
  /// In pt, this message translates to:
  /// **'Ação do botão da caneta'**
  String get stylusButtonTool;

  /// No description provided for @clearAllMarkupsConfirmation.
  ///
  /// In pt, this message translates to:
  /// **'Isso apagará todas as marcações, desenhos, textos e imagens inseridos neste livro. Favoritos e notas de áudio serão preservados.'**
  String get clearAllMarkupsConfirmation;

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

  /// No description provided for @externalSearch.
  ///
  /// In pt, this message translates to:
  /// **'Pesquisar com…'**
  String get externalSearch;

  /// No description provided for @toolSearchWithGoogle.
  ///
  /// In pt, this message translates to:
  /// **'Pesquisar com o Google'**
  String get toolSearchWithGoogle;

  /// No description provided for @toolSearchWithChatGpt.
  ///
  /// In pt, this message translates to:
  /// **'Pesquisar com o ChatGPT'**
  String get toolSearchWithChatGpt;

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

  /// No description provided for @browserPopupBlockedHint.
  ///
  /// In pt, this message translates to:
  /// **'Se a janela não abrir automaticamente, toque em Abrir para tentar novamente.'**
  String get browserPopupBlockedHint;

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
  /// **'Cópias e sincronização'**
  String get backupSyncUpdates;

  /// No description provided for @pwaInstall.
  ///
  /// In pt, this message translates to:
  /// **'Instalar ReadCon'**
  String get pwaInstall;

  /// No description provided for @pwaIntro.
  ///
  /// In pt, this message translates to:
  /// **'Abra sua biblioteca pela tela inicial e leia seus livros salvos mesmo sem internet.'**
  String get pwaIntro;

  /// No description provided for @pwaChromeIos.
  ///
  /// In pt, this message translates to:
  /// **'No Chrome, toque em Compartilhar à direita da barra de endereço.'**
  String get pwaChromeIos;

  /// No description provided for @pwaIos.
  ///
  /// In pt, this message translates to:
  /// **'Toque no botão Compartilhar do navegador.'**
  String get pwaIos;

  /// No description provided for @pwaAdd.
  ///
  /// In pt, this message translates to:
  /// **'Role o menu e escolha Adicionar à Tela de Início.'**
  String get pwaAdd;

  /// No description provided for @pwaConfirm.
  ///
  /// In pt, this message translates to:
  /// **'Se aparecer a opção Abrir como App da Web, ative-a. Toque em Adicionar.'**
  String get pwaConfirm;

  /// No description provided for @pwaIosFallback.
  ///
  /// In pt, this message translates to:
  /// **'Se a opção não aparecer, abra esta página no Safari e use Compartilhar.'**
  String get pwaIosFallback;

  /// No description provided for @pwaAndroid.
  ///
  /// In pt, this message translates to:
  /// **'Abra o menu do navegador e escolha Instalar aplicativo ou Adicionar à tela inicial.'**
  String get pwaAndroid;

  /// No description provided for @pwaDesktop.
  ///
  /// In pt, this message translates to:
  /// **'Procure o ícone de instalação na barra de endereço ou a opção de instalar no menu do navegador. Se ela não aparecer, tente o Chrome ou o Edge.'**
  String get pwaDesktop;

  /// No description provided for @pwaMac.
  ///
  /// In pt, this message translates to:
  /// **'No Safari, use Arquivo → Adicionar ao Dock.'**
  String get pwaMac;

  /// No description provided for @pwaDownload.
  ///
  /// In pt, this message translates to:
  /// **'Baixando atualização…'**
  String get pwaDownload;

  /// No description provided for @pwaActivating.
  ///
  /// In pt, this message translates to:
  /// **'Aplicando atualização…'**
  String get pwaActivating;

  /// No description provided for @pwaTitle.
  ///
  /// In pt, this message translates to:
  /// **'Atualização do ReadCon'**
  String get pwaTitle;

  /// No description provided for @pwaRetry.
  ///
  /// In pt, this message translates to:
  /// **'Tentar novamente'**
  String get pwaRetry;

  /// No description provided for @pwaLater.
  ///
  /// In pt, this message translates to:
  /// **'Agora não'**
  String get pwaLater;

  /// No description provided for @pwaFiles.
  ///
  /// In pt, this message translates to:
  /// **'arquivos'**
  String get pwaFiles;

  /// No description provided for @pwaInstalled.
  ///
  /// In pt, this message translates to:
  /// **'O ReadCon já está instalado.'**
  String get pwaInstalled;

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

  /// No description provided for @driveDisconnect.
  ///
  /// In pt, this message translates to:
  /// **'Desconectar Google Drive neste dispositivo'**
  String get driveDisconnect;

  /// No description provided for @oneDriveInterval.
  ///
  /// In pt, this message translates to:
  /// **'Intervalo do OneDrive'**
  String get oneDriveInterval;

  /// No description provided for @oneDriveDisconnect.
  ///
  /// In pt, this message translates to:
  /// **'Desconectar OneDrive neste dispositivo'**
  String get oneDriveDisconnect;

  /// No description provided for @oneDriveWorking.
  ///
  /// In pt, this message translates to:
  /// **'Sincronizando com o OneDrive'**
  String get oneDriveWorking;

  /// No description provided for @driveInterval.
  ///
  /// In pt, this message translates to:
  /// **'Intervalo do Google Drive'**
  String get driveInterval;

  /// No description provided for @driveManualOnly.
  ///
  /// In pt, this message translates to:
  /// **'Somente manual'**
  String get driveManualOnly;

  /// No description provided for @driveWorking.
  ///
  /// In pt, this message translates to:
  /// **'Sincronizando com o Google Drive'**
  String get driveWorking;

  /// No description provided for @drivePending.
  ///
  /// In pt, this message translates to:
  /// **'Sincronização pendente. Toque para tentar de novo.'**
  String get drivePending;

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

  /// No description provided for @saveButton.
  ///
  /// In pt, this message translates to:
  /// **'Salvar'**
  String get saveButton;

  /// No description provided for @addButton.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar'**
  String get addButton;

  /// No description provided for @restoreButton.
  ///
  /// In pt, this message translates to:
  /// **'Restaurar'**
  String get restoreButton;

  /// No description provided for @bookNoteKind.
  ///
  /// In pt, this message translates to:
  /// **'Nota do livro'**
  String get bookNoteKind;

  /// No description provided for @highlighterNoteKind.
  ///
  /// In pt, this message translates to:
  /// **'Marca-texto'**
  String get highlighterNoteKind;

  /// No description provided for @markupNoteKind.
  ///
  /// In pt, this message translates to:
  /// **'Nota da marcação'**
  String get markupNoteKind;

  /// No description provided for @webReaderTitle.
  ///
  /// In pt, this message translates to:
  /// **'Leitor web'**
  String get webReaderTitle;

  /// No description provided for @webReaderDescription.
  ///
  /// In pt, this message translates to:
  /// **'Salve artigos e capítulos como HTML para ler offline.'**
  String get webReaderDescription;

  /// No description provided for @saveArticleByUrl.
  ///
  /// In pt, this message translates to:
  /// **'Salvar artigo por URL'**
  String get saveArticleByUrl;

  /// No description provided for @opdsCatalogs.
  ///
  /// In pt, this message translates to:
  /// **'Catálogos OPDS'**
  String get opdsCatalogs;

  /// No description provided for @addCatalog.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar catálogo'**
  String get addCatalog;

  /// No description provided for @saveArticleTitle.
  ///
  /// In pt, this message translates to:
  /// **'Salvar artigo'**
  String get saveArticleTitle;

  /// No description provided for @articleSavedOffline.
  ///
  /// In pt, this message translates to:
  /// **'Artigo salvo para leitura offline.'**
  String get articleSavedOffline;

  /// No description provided for @articleSaveError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível salvar o artigo: {error}'**
  String articleSaveError(Object error);

  /// No description provided for @addOpdsCatalogTitle.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar catálogo OPDS'**
  String get addOpdsCatalogTitle;

  /// No description provided for @bookSingular.
  ///
  /// In pt, this message translates to:
  /// **'Livro'**
  String get bookSingular;

  /// No description provided for @booksCount.
  ///
  /// In pt, this message translates to:
  /// **'Livros · {count}'**
  String booksCount(Object count);

  /// No description provided for @catalogOpenError.
  ///
  /// In pt, this message translates to:
  /// **'Falha ao abrir o catálogo: {error}'**
  String catalogOpenError(Object error);

  /// No description provided for @bookSizeLimit.
  ///
  /// In pt, this message translates to:
  /// **'O livro excede o limite local de 8 MB.'**
  String get bookSizeLimit;

  /// No description provided for @downloadBookError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível baixar o livro: {error}'**
  String downloadBookError(Object error);

  /// No description provided for @incompatibleBackupFile.
  ///
  /// In pt, this message translates to:
  /// **'Arquivo de cópia incompatível.'**
  String get incompatibleBackupFile;

  /// No description provided for @restoreLibraryTitle.
  ///
  /// In pt, this message translates to:
  /// **'Restaurar biblioteca?'**
  String get restoreLibraryTitle;

  /// No description provided for @restoreLibraryDescription.
  ///
  /// In pt, this message translates to:
  /// **'A cópia contém {count} livros, marcações e notas de áudio incluídas. Ela substituirá a biblioteca atual.'**
  String restoreLibraryDescription(Object count);

  /// No description provided for @restoreError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível restaurar: {error}'**
  String restoreError(Object error);

  /// No description provided for @dailyReadingGoalTitle.
  ///
  /// In pt, this message translates to:
  /// **'Meta diária de leitura'**
  String get dailyReadingGoalTitle;

  /// No description provided for @readingStatisticsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Estatísticas de leitura'**
  String get readingStatisticsTitle;

  /// No description provided for @currentStreakSingle.
  ///
  /// In pt, this message translates to:
  /// **'Sequência atual: {count} dia'**
  String currentStreakSingle(Object count);

  /// No description provided for @currentStreakPlural.
  ///
  /// In pt, this message translates to:
  /// **'Sequência atual: {count} dias'**
  String currentStreakPlural(Object count);

  /// No description provided for @readingDaysCount.
  ///
  /// In pt, this message translates to:
  /// **'Dias com leitura: {count}'**
  String readingDaysCount(Object count);

  /// No description provided for @libraryBooksCount.
  ///
  /// In pt, this message translates to:
  /// **'Livros na biblioteca: {count}'**
  String libraryBooksCount(Object count);

  /// No description provided for @readingTimeExplanation.
  ///
  /// In pt, this message translates to:
  /// **'O tempo é contado enquanto um livro está aberto.'**
  String get readingTimeExplanation;

  /// No description provided for @searchMarkupsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Pesquisar marcações e notas'**
  String get searchMarkupsTitle;

  /// No description provided for @searchAllBooksHint.
  ///
  /// In pt, this message translates to:
  /// **'Digite para pesquisar em todos os livros.'**
  String get searchAllBooksHint;

  /// No description provided for @noMarkupResults.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma marcação ou nota encontrada.'**
  String get noMarkupResults;

  /// No description provided for @driveSettingsChanged.
  ///
  /// In pt, this message translates to:
  /// **'A configuração interna do Google Drive mudou. Reinicie o ReadCon.'**
  String get driveSettingsChanged;

  /// No description provided for @driveWebClientMissing.
  ///
  /// In pt, this message translates to:
  /// **'A sincronização Web requer GOOGLE_OAUTH_WEB_CLIENT_ID nas variáveis do repositório.'**
  String get driveWebClientMissing;

  /// No description provided for @authWindowClosed.
  ///
  /// In pt, this message translates to:
  /// **'A tela do ReadCon foi fechada durante a autenticação.'**
  String get authWindowClosed;

  /// No description provided for @driveTapToAuthorize.
  ///
  /// In pt, this message translates to:
  /// **'Toque em “Sincronizar Google Drive” e selecione sua conta Google.'**
  String get driveTapToAuthorize;

  /// No description provided for @driveAuthorizationExpired.
  ///
  /// In pt, this message translates to:
  /// **'A autorização do Google Drive precisa ser renovada. Toque em “Sincronizar Google Drive”.'**
  String get driveAuthorizationExpired;

  /// No description provided for @driveAuthorizationCanceled.
  ///
  /// In pt, this message translates to:
  /// **'A autorização do Google Drive foi cancelada.'**
  String get driveAuthorizationCanceled;

  /// No description provided for @driveBackupPermission.
  ///
  /// In pt, this message translates to:
  /// **'Permita que o ReadCon acesse somente a pasta privada de backups do aplicativo.'**
  String get driveBackupPermission;

  /// No description provided for @driveAuthorizationError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível autorizar o Drive: {error}'**
  String driveAuthorizationError(Object error);

  /// No description provided for @driveUploadInitError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível iniciar o envio ao Google Drive: {error}'**
  String driveUploadInitError(Object error);

  /// No description provided for @driveTransferUrlMissing.
  ///
  /// In pt, this message translates to:
  /// **'O Google Drive não retornou o endereço da transferência.'**
  String get driveTransferUrlMissing;

  /// No description provided for @syncConflictTitle.
  ///
  /// In pt, this message translates to:
  /// **'Duas versões foram alteradas'**
  String get syncConflictTitle;

  /// No description provided for @syncConflictDescription.
  ///
  /// In pt, this message translates to:
  /// **'Qual versão da biblioteca você quer manter?'**
  String get syncConflictDescription;

  /// No description provided for @syncLocalVersion.
  ///
  /// In pt, this message translates to:
  /// **'Neste dispositivo'**
  String get syncLocalVersion;

  /// No description provided for @syncUnknownTime.
  ///
  /// In pt, this message translates to:
  /// **'Data e hora indisponíveis'**
  String get syncUnknownTime;

  /// No description provided for @syncReplaceLocal.
  ///
  /// In pt, this message translates to:
  /// **'A versão da nuvem substituirá a biblioteca neste dispositivo. Essa ação é irreversível.'**
  String get syncReplaceLocal;

  /// No description provided for @syncReplaceCloud.
  ///
  /// In pt, this message translates to:
  /// **'A biblioteca deste dispositivo substituirá a versão na nuvem. Essa ação é irreversível.'**
  String get syncReplaceCloud;

  /// No description provided for @syncConfirm.
  ///
  /// In pt, this message translates to:
  /// **'Confirmar substituição'**
  String get syncConfirm;

  /// No description provided for @useLocalLibrary.
  ///
  /// In pt, this message translates to:
  /// **'Usar biblioteca local'**
  String get useLocalLibrary;

  /// No description provided for @driveAlreadySynced.
  ///
  /// In pt, this message translates to:
  /// **'Google Drive e biblioteca já estão sincronizados.'**
  String get driveAlreadySynced;

  /// No description provided for @invalidDriveBackupId.
  ///
  /// In pt, this message translates to:
  /// **'O arquivo de backup do Google Drive não possui um identificador válido.'**
  String get invalidDriveBackupId;

  /// No description provided for @driveDownloadError.
  ///
  /// In pt, this message translates to:
  /// **'Falha ao baixar a cópia do Google Drive: {error}'**
  String driveDownloadError(Object error);

  /// No description provided for @driveBackupIncompatible.
  ///
  /// In pt, this message translates to:
  /// **'A cópia do Google Drive não é compatível com esta versão do ReadCon.'**
  String get driveBackupIncompatible;

  /// No description provided for @driveLibraryDownloaded.
  ///
  /// In pt, this message translates to:
  /// **'Biblioteca baixada do Google Drive.'**
  String get driveLibraryDownloaded;

  /// No description provided for @driveLibraryUploaded.
  ///
  /// In pt, this message translates to:
  /// **'Biblioteca enviada ao Google Drive.'**
  String get driveLibraryUploaded;

  /// No description provided for @driveSyncError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível sincronizar com o Google Drive: {error}'**
  String driveSyncError(Object error);

  /// No description provided for @removeFromLibraryTitle.
  ///
  /// In pt, this message translates to:
  /// **'Remover da biblioteca'**
  String get removeFromLibraryTitle;

  /// No description provided for @bookAnnotationsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Anotações e destaques'**
  String get bookAnnotationsTitle;

  /// No description provided for @bookNotesTitle.
  ///
  /// In pt, this message translates to:
  /// **'Notas do livro'**
  String get bookNotesTitle;

  /// No description provided for @noteInputHint.
  ///
  /// In pt, this message translates to:
  /// **'Guarde uma citação, destaque ou nota…'**
  String get noteInputHint;

  /// No description provided for @conversionNoText.
  ///
  /// In pt, this message translates to:
  /// **'O arquivo não contém texto que possa ser convertido.'**
  String get conversionNoText;

  /// No description provided for @conversionError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível converter {name}: {error}'**
  String conversionError(Object name, Object error);

  /// No description provided for @stylusModeEnabled.
  ///
  /// In pt, this message translates to:
  /// **'Modo Caneta ativado. Escreva com a caneta e navegue com o dedo.'**
  String get stylusModeEnabled;

  /// No description provided for @stylusModeDisabled.
  ///
  /// In pt, this message translates to:
  /// **'Modo Caneta desativado.'**
  String get stylusModeDisabled;

  /// No description provided for @textInsertionTapHint.
  ///
  /// In pt, this message translates to:
  /// **'Toque no local da página em que deseja inserir o texto.'**
  String get textInsertionTapHint;

  /// No description provided for @textInsertionDisabled.
  ///
  /// In pt, this message translates to:
  /// **'Inserção de texto desativada.'**
  String get textInsertionDisabled;

  /// No description provided for @undoStrokeError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível desfazer o traço: {error}'**
  String undoStrokeError(Object error);

  /// No description provided for @saveHandwritingError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível salvar a escrita: {error}'**
  String saveHandwritingError(Object error);

  /// No description provided for @saveBookmarkError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível salvar o marcador: {error}'**
  String saveBookmarkError(Object error);

  /// No description provided for @bookmarkAdded.
  ///
  /// In pt, this message translates to:
  /// **'Marcador adicionado à página {page}.'**
  String bookmarkAdded(Object page);

  /// No description provided for @imageOnlyPdf.
  ///
  /// In pt, this message translates to:
  /// **'A inserção de imagem está disponível em páginas PDF.'**
  String get imageOnlyPdf;

  /// No description provided for @freehandWriting.
  ///
  /// In pt, this message translates to:
  /// **'Escrever à mão livre'**
  String get freehandWriting;

  /// No description provided for @undoLastStroke.
  ///
  /// In pt, this message translates to:
  /// **'Desfazer último traço'**
  String get undoLastStroke;

  /// No description provided for @readAloud.
  ///
  /// In pt, this message translates to:
  /// **'Ler em voz alta'**
  String get readAloud;

  /// No description provided for @voiceSpeed.
  ///
  /// In pt, this message translates to:
  /// **'Velocidade da voz'**
  String get voiceSpeed;

  /// No description provided for @readingTimer.
  ///
  /// In pt, this message translates to:
  /// **'Temporizador de leitura'**
  String get readingTimer;

  /// No description provided for @bookAnnotation.
  ///
  /// In pt, this message translates to:
  /// **'Anotação do livro'**
  String get bookAnnotation;

  /// No description provided for @insertTextPageTitle.
  ///
  /// In pt, this message translates to:
  /// **'Inserir texto na página'**
  String get insertTextPageTitle;

  /// No description provided for @insertTextHint.
  ///
  /// In pt, this message translates to:
  /// **'Digite o texto que deseja inserir'**
  String get insertTextHint;

  /// No description provided for @editInsertedTextTitle.
  ///
  /// In pt, this message translates to:
  /// **'Editar texto'**
  String get editInsertedTextTitle;

  /// No description provided for @flashcardAdded.
  ///
  /// In pt, this message translates to:
  /// **'Flashcard adicionado ao livro.'**
  String get flashcardAdded;

  /// No description provided for @dictionarySearchPrompt.
  ///
  /// In pt, this message translates to:
  /// **'Pesquise uma palavra ou expressão curta.'**
  String get dictionarySearchPrompt;

  /// No description provided for @dictionaryEnglishInputInvalid.
  ///
  /// In pt, this message translates to:
  /// **'Informe um termo em inglês usando letras, espaços ou hífen.'**
  String get dictionaryEnglishInputInvalid;

  /// No description provided for @dictionaryNoDefinitionFound.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma definição foi encontrada no dicionário inglês. Verifique a grafia ou tente pesquisar uma palavra isolada.'**
  String get dictionaryNoDefinitionFound;

  /// No description provided for @dictionaryNoDefinitionForTerm.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma definição disponível para este termo.'**
  String get dictionaryNoDefinitionForTerm;

  /// No description provided for @dictionaryTitle.
  ///
  /// In pt, this message translates to:
  /// **'Dicionário inglês · {query}'**
  String dictionaryTitle(Object query);

  /// No description provided for @dictionarySource.
  ///
  /// In pt, this message translates to:
  /// **'Fonte: Free Dictionary API'**
  String get dictionarySource;

  /// No description provided for @dictionaryLookupError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível consultar o dicionário. Verifique a conexão com a internet. ({error})'**
  String dictionaryLookupError(Object error);

  /// No description provided for @pageTextLanguage.
  ///
  /// In pt, this message translates to:
  /// **'Idioma do texto da página'**
  String get pageTextLanguage;

  /// No description provided for @languageLatin.
  ///
  /// In pt, this message translates to:
  /// **'Latino (português e inglês)'**
  String get languageLatin;

  /// No description provided for @languageChinese.
  ///
  /// In pt, this message translates to:
  /// **'Chinês'**
  String get languageChinese;

  /// No description provided for @languageJapanese.
  ///
  /// In pt, this message translates to:
  /// **'Japonês'**
  String get languageJapanese;

  /// No description provided for @languageDevanagari.
  ///
  /// In pt, this message translates to:
  /// **'Devanágari'**
  String get languageDevanagari;

  /// No description provided for @recognizedTextTitle.
  ///
  /// In pt, this message translates to:
  /// **'Texto reconhecido'**
  String get recognizedTextTitle;

  /// No description provided for @noTextRecognized.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum texto reconhecido nesta página.'**
  String get noTextRecognized;

  /// No description provided for @ocrPageError.
  ///
  /// In pt, this message translates to:
  /// **'Não consegui reconhecer esta página: {error}'**
  String ocrPageError(Object error);

  /// No description provided for @noSavedAnnotations.
  ///
  /// In pt, this message translates to:
  /// **'Ainda não há marcações, escrita ou marcadores salvos.'**
  String get noSavedAnnotations;

  /// No description provided for @deleteSavedMarkupTooltip.
  ///
  /// In pt, this message translates to:
  /// **'Excluir marcação salva'**
  String get deleteSavedMarkupTooltip;

  /// No description provided for @markupPageLabel.
  ///
  /// In pt, this message translates to:
  /// **'Marcação · página {page}'**
  String markupPageLabel(Object page);

  /// No description provided for @audioNotePageLabel.
  ///
  /// In pt, this message translates to:
  /// **'Nota de áudio · página {page}'**
  String audioNotePageLabel(Object page);

  /// No description provided for @bookmarkPageLabel.
  ///
  /// In pt, this message translates to:
  /// **'Marcador · página {page}'**
  String bookmarkPageLabel(Object page);

  /// No description provided for @handwritingPageLabel.
  ///
  /// In pt, this message translates to:
  /// **'Página {page}'**
  String handwritingPageLabel(Object page);

  /// No description provided for @insertedTextPageLabel.
  ///
  /// In pt, this message translates to:
  /// **'Texto inserido · página {page}'**
  String insertedTextPageLabel(Object page);

  /// No description provided for @deleteHandwritingTooltip.
  ///
  /// In pt, this message translates to:
  /// **'Excluir escrita salva'**
  String get deleteHandwritingTooltip;

  /// No description provided for @deleteInsertedTextTooltip.
  ///
  /// In pt, this message translates to:
  /// **'Excluir texto salvo'**
  String get deleteInsertedTextTooltip;

  /// No description provided for @playAudioNoteTooltip.
  ///
  /// In pt, this message translates to:
  /// **'Reproduzir nota de áudio'**
  String get playAudioNoteTooltip;

  /// No description provided for @ocrForReadAloudHint.
  ///
  /// In pt, this message translates to:
  /// **'Execute o OCR da página para disponibilizar o texto para leitura em voz alta.'**
  String get ocrForReadAloudHint;

  /// No description provided for @noReadableTextFound.
  ///
  /// In pt, this message translates to:
  /// **'Não foi encontrado texto legível nesta página ou documento.'**
  String get noReadableTextFound;

  /// No description provided for @startReadAloudError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível iniciar a leitura em voz alta: {error}'**
  String startReadAloudError(Object error);

  /// No description provided for @readAloudSpeedTitle.
  ///
  /// In pt, this message translates to:
  /// **'Velocidade da leitura em voz alta'**
  String get readAloudSpeedTitle;

  /// No description provided for @stopVoiceAfter.
  ///
  /// In pt, this message translates to:
  /// **'Parar a voz após'**
  String get stopVoiceAfter;

  /// No description provided for @voiceStopsInMinutes.
  ///
  /// In pt, this message translates to:
  /// **'A voz vai parar em {minutes} minutos.'**
  String voiceStopsInMinutes(Object minutes);

  /// No description provided for @occurrenceCounter.
  ///
  /// In pt, this message translates to:
  /// **'{current} de {count} ocorrências'**
  String occurrenceCounter(Object current, Object count);

  /// No description provided for @previousOccurrence.
  ///
  /// In pt, this message translates to:
  /// **'Ocorrência anterior'**
  String get previousOccurrence;

  /// No description provided for @nextOccurrence.
  ///
  /// In pt, this message translates to:
  /// **'Próxima ocorrência'**
  String get nextOccurrence;

  /// No description provided for @closeSearchTooltip.
  ///
  /// In pt, this message translates to:
  /// **'Fechar pesquisa'**
  String get closeSearchTooltip;

  /// No description provided for @hyperlinkAddress.
  ///
  /// In pt, this message translates to:
  /// **'Endereço do hiperlink'**
  String get hyperlinkAddress;

  /// No description provided for @enterContent.
  ///
  /// In pt, this message translates to:
  /// **'Digite o conteúdo'**
  String get enterContent;

  /// No description provided for @invalidHttpAddress.
  ///
  /// In pt, this message translates to:
  /// **'Informe um endereço HTTP ou HTTPS válido.'**
  String get invalidHttpAddress;

  /// No description provided for @redactionPdfOnly.
  ///
  /// In pt, this message translates to:
  /// **'A redação segura está disponível somente em PDFs.'**
  String get redactionPdfOnly;

  /// No description provided for @redactionRegionTooSmall.
  ///
  /// In pt, this message translates to:
  /// **'Desenhe uma região de redação maior.'**
  String get redactionRegionTooSmall;

  /// No description provided for @redactionWarning.
  ///
  /// In pt, this message translates to:
  /// **'O conteúdo da região desta página será removido e uma nova cópia do PDF será exportada. Ocorrências em outras páginas, metadados e anexos não são removidos automaticamente. Revise a cópia antes de compartilhá-la; o livro original não será alterado.'**
  String get redactionWarning;

  /// No description provided for @redactAndExportCopy.
  ///
  /// In pt, this message translates to:
  /// **'Redigir e exportar cópia'**
  String get redactAndExportCopy;

  /// No description provided for @drawLineToCalibrate.
  ///
  /// In pt, this message translates to:
  /// **'Desenhe uma linha para calibrar a página.'**
  String get drawLineToCalibrate;

  /// No description provided for @calibratePageScale.
  ///
  /// In pt, this message translates to:
  /// **'Calibrar escala da página'**
  String get calibratePageScale;

  /// No description provided for @realDistance.
  ///
  /// In pt, this message translates to:
  /// **'Distância real'**
  String get realDistance;

  /// No description provided for @positiveDistanceRequired.
  ///
  /// In pt, this message translates to:
  /// **'Informe uma distância real positiva.'**
  String get positiveDistanceRequired;

  /// No description provided for @calibrationSaveError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível salvar a calibração: {error}'**
  String calibrationSaveError(Object error);

  /// No description provided for @openButton.
  ///
  /// In pt, this message translates to:
  /// **'Abrir'**
  String get openButton;

  /// No description provided for @deleteButton.
  ///
  /// In pt, this message translates to:
  /// **'Excluir'**
  String get deleteButton;

  /// No description provided for @openHyperlinkError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível abrir o hiperlink.'**
  String get openHyperlinkError;

  /// No description provided for @openHyperlinkErrorDetails.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível abrir o hiperlink: {error}'**
  String openHyperlinkErrorDetails(Object error);

  /// No description provided for @deleteStrokeError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível apagar o traço: {error}'**
  String deleteStrokeError(Object error);

  /// No description provided for @removeMarkupError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível remover a marcação: {error}'**
  String removeMarkupError(Object error);

  /// No description provided for @saveMarkupError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível salvar a marcação: {error}'**
  String saveMarkupError(Object error);

  /// No description provided for @markupProperties.
  ///
  /// In pt, this message translates to:
  /// **'Propriedades da marcação'**
  String get markupProperties;

  /// No description provided for @contentLabel.
  ///
  /// In pt, this message translates to:
  /// **'Conteúdo'**
  String get contentLabel;

  /// No description provided for @saveMarkupPropertiesError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível salvar as propriedades: {error}'**
  String saveMarkupPropertiesError(Object error);

  /// No description provided for @redactionExportCanceled.
  ///
  /// In pt, this message translates to:
  /// **'Exportação cancelada; o PDF original permanece intacto.'**
  String get redactionExportCanceled;

  /// No description provided for @redactedCopySaved.
  ///
  /// In pt, this message translates to:
  /// **'Cópia redigida salva. Elementos removidos ou modificados: {count}.'**
  String redactedCopySaved(Object count);

  /// No description provided for @selectRealPdfText.
  ///
  /// In pt, this message translates to:
  /// **'Selecione texto real na página do PDF primeiro.'**
  String get selectRealPdfText;

  /// No description provided for @applyMarkupError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível aplicar a marcação: {error}'**
  String applyMarkupError(Object error);

  /// No description provided for @noTextMarkupsThisPage.
  ///
  /// In pt, this message translates to:
  /// **'Não há marcações de texto nesta página.'**
  String get noTextMarkupsThisPage;

  /// No description provided for @clearMarkupsError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível limpar as marcações: {error}'**
  String clearMarkupsError(Object error);

  /// No description provided for @chooseHighlighterColor.
  ///
  /// In pt, this message translates to:
  /// **'Escolha a cor do marca-texto'**
  String get chooseHighlighterColor;

  /// No description provided for @saveHighlighterTitle.
  ///
  /// In pt, this message translates to:
  /// **'Salvar marca-texto'**
  String get saveHighlighterTitle;

  /// No description provided for @applyRedactionError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível aplicar a redação segura: {error}'**
  String applyRedactionError(Object error);

  /// No description provided for @audioNotesPageTitle.
  ///
  /// In pt, this message translates to:
  /// **'Notas de áudio · página {page}'**
  String audioNotesPageTitle(Object page);

  /// No description provided for @audioNotesDriveSync.
  ///
  /// In pt, this message translates to:
  /// **'Sincronizadas pelo Google Drive nos seus dispositivos.'**
  String get audioNotesDriveSync;

  /// No description provided for @noAudioNotesHere.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma nota de áudio nesta página.'**
  String get noAudioNotesHere;

  /// No description provided for @playButton.
  ///
  /// In pt, this message translates to:
  /// **'Reproduzir'**
  String get playButton;

  /// No description provided for @deleteAudioNoteTooltip.
  ///
  /// In pt, this message translates to:
  /// **'Excluir nota de áudio'**
  String get deleteAudioNoteTooltip;

  /// No description provided for @stopAndSaveAudio.
  ///
  /// In pt, this message translates to:
  /// **'Parar e salvar'**
  String get stopAndSaveAudio;

  /// No description provided for @recordAudioNote.
  ///
  /// In pt, this message translates to:
  /// **'Gravar nota'**
  String get recordAudioNote;

  /// No description provided for @cancelAudioRecording.
  ///
  /// In pt, this message translates to:
  /// **'Cancelar gravação'**
  String get cancelAudioRecording;

  /// No description provided for @microphonePermissionDenied.
  ///
  /// In pt, this message translates to:
  /// **'A permissão de microfone não foi concedida.'**
  String get microphonePermissionDenied;

  /// No description provided for @startAudioRecordingError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível iniciar a gravação: {error}'**
  String startAudioRecordingError(Object error);

  /// No description provided for @audioRecordingNoFile.
  ///
  /// In pt, this message translates to:
  /// **'A gravação não produziu um arquivo de áudio.'**
  String get audioRecordingNoFile;

  /// No description provided for @audioRecordingSizeLimit.
  ///
  /// In pt, this message translates to:
  /// **'A gravação está vazia ou excede o limite de 6 MB.'**
  String get audioRecordingSizeLimit;

  /// No description provided for @audioNoteName.
  ///
  /// In pt, this message translates to:
  /// **'Nota de áudio {count}'**
  String audioNoteName(Object count);

  /// No description provided for @audioNoteSaved.
  ///
  /// In pt, this message translates to:
  /// **'Nota de áudio salva.'**
  String get audioNoteSaved;

  /// No description provided for @saveAudioRecordingError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível salvar a gravação: {error}'**
  String saveAudioRecordingError(Object error);

  /// No description provided for @playAudioError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível reproduzir o áudio: {error}'**
  String playAudioError(Object error);

  /// No description provided for @deleteAudioNoteError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível excluir a nota de áudio: {error}'**
  String deleteAudioNoteError(Object error);

  /// No description provided for @snapshotPageNotReady.
  ///
  /// In pt, this message translates to:
  /// **'A página ainda não está pronta para captura.'**
  String get snapshotPageNotReady;

  /// No description provided for @snapshotImageGenerationError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível gerar a imagem da página.'**
  String get snapshotImageGenerationError;

  /// No description provided for @snapshotSaved.
  ///
  /// In pt, this message translates to:
  /// **'Captura da página salva.'**
  String get snapshotSaved;

  /// No description provided for @snapshotError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível capturar a página: {error}'**
  String snapshotError(Object error);

  /// No description provided for @renderHandwritingError.
  ///
  /// In pt, this message translates to:
  /// **'Falha ao renderizar a escrita.'**
  String get renderHandwritingError;

  /// No description provided for @renderInsertedTextError.
  ///
  /// In pt, this message translates to:
  /// **'Falha ao renderizar o texto inserido.'**
  String get renderInsertedTextError;

  /// No description provided for @renderMarkupError.
  ///
  /// In pt, this message translates to:
  /// **'Falha ao renderizar as marcações.'**
  String get renderMarkupError;

  /// No description provided for @renderHighlightError.
  ///
  /// In pt, this message translates to:
  /// **'Falha ao renderizar o destaque.'**
  String get renderHighlightError;

  /// No description provided for @openImageError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível abrir a imagem: {error}'**
  String openImageError(Object error);

  /// No description provided for @insertImagePageTitle.
  ///
  /// In pt, this message translates to:
  /// **'Inserir imagem · página {page}'**
  String insertImagePageTitle(Object page);

  /// No description provided for @imageCenteringHelp.
  ///
  /// In pt, this message translates to:
  /// **'A imagem será centralizada na página. Informe a largura em pontos; a proporção original será mantida.'**
  String get imageCenteringHelp;

  /// No description provided for @validImageWidth.
  ///
  /// In pt, this message translates to:
  /// **'Informe uma largura válida, menor ou igual à largura da página.'**
  String get validImageWidth;

  /// No description provided for @imageTooLarge.
  ///
  /// In pt, this message translates to:
  /// **'A imagem é maior que a página. Reduza a largura.'**
  String get imageTooLarge;

  /// No description provided for @insertImageError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível inserir a imagem: {error}'**
  String insertImageError(Object error);

  /// No description provided for @flashcardsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Flashcards · {book}'**
  String flashcardsTitle(Object book);

  /// No description provided for @firstFlashcardHint.
  ///
  /// In pt, this message translates to:
  /// **'No leitor, selecione um trecho e toque em “Criar flashcard”. O trecho será a resposta; escreva uma pergunta para a frente do cartão.'**
  String get firstFlashcardHint;

  /// No description provided for @flashcardLibraryTitle.
  ///
  /// In pt, this message translates to:
  /// **'Flashcards'**
  String get flashcardLibraryTitle;

  /// No description provided for @flashcardLibraryEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Ainda não há flashcards. No leitor, selecione um trecho e toque em “Criar flashcard”.'**
  String get flashcardLibraryEmpty;

  /// No description provided for @flashcardCreateButton.
  ///
  /// In pt, this message translates to:
  /// **'Criar flashcard'**
  String get flashcardCreateButton;

  /// No description provided for @flashcardCreationHint.
  ///
  /// In pt, this message translates to:
  /// **'A pergunta fica na frente do cartão e a resposta no verso. O trecho selecionado aparece como resposta.'**
  String get flashcardCreationHint;

  /// No description provided for @decksTitle.
  ///
  /// In pt, this message translates to:
  /// **'Decks'**
  String get decksTitle;

  /// No description provided for @createFlashcardDeck.
  ///
  /// In pt, this message translates to:
  /// **'Criar deck'**
  String get createFlashcardDeck;

  /// No description provided for @editFlashcardDeck.
  ///
  /// In pt, this message translates to:
  /// **'Editar deck'**
  String get editFlashcardDeck;

  /// No description provided for @deleteFlashcardDeck.
  ///
  /// In pt, this message translates to:
  /// **'Excluir deck'**
  String get deleteFlashcardDeck;

  /// No description provided for @deleteFlashcardDeckConfirmation.
  ///
  /// In pt, this message translates to:
  /// **'Excluir “{deck}” e seus {count} cartões?'**
  String deleteFlashcardDeckConfirmation(Object deck, Object count);

  /// No description provided for @deckName.
  ///
  /// In pt, this message translates to:
  /// **'Nome do deck'**
  String get deckName;

  /// No description provided for @deckDescription.
  ///
  /// In pt, this message translates to:
  /// **'Descrição'**
  String get deckDescription;

  /// No description provided for @createButton.
  ///
  /// In pt, this message translates to:
  /// **'Criar'**
  String get createButton;

  /// No description provided for @flashcardStudyOverview.
  ///
  /// In pt, this message translates to:
  /// **'Visão geral do estudo'**
  String get flashcardStudyOverview;

  /// No description provided for @dueCards.
  ///
  /// In pt, this message translates to:
  /// **'Vencidos'**
  String get dueCards;

  /// No description provided for @newCards.
  ///
  /// In pt, this message translates to:
  /// **'Novos'**
  String get newCards;

  /// No description provided for @totalCards.
  ///
  /// In pt, this message translates to:
  /// **'Cartões'**
  String get totalCards;

  /// No description provided for @reviewsToday.
  ///
  /// In pt, this message translates to:
  /// **'Revisões hoje'**
  String get reviewsToday;

  /// No description provided for @searchFlashcards.
  ///
  /// In pt, this message translates to:
  /// **'Buscar cartões, decks ou etiquetas'**
  String get searchFlashcards;

  /// No description provided for @deckCount.
  ///
  /// In pt, this message translates to:
  /// **'{count} decks'**
  String deckCount(Object count);

  /// No description provided for @deckCardCount.
  ///
  /// In pt, this message translates to:
  /// **'{count} cartões'**
  String deckCardCount(Object count);

  /// No description provided for @noFlashcardDecks.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum deck ainda. Crie um deck para começar.'**
  String get noFlashcardDecks;

  /// No description provided for @noMatchingFlashcards.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum cartão ou deck corresponde à busca.'**
  String get noMatchingFlashcards;

  /// No description provided for @noFlashcardsInDeck.
  ///
  /// In pt, this message translates to:
  /// **'Este deck ainda não tem cartões.'**
  String get noFlashcardsInDeck;

  /// No description provided for @reviewQueueCounts.
  ///
  /// In pt, this message translates to:
  /// **'{due} vencidos · {newCount} novos'**
  String reviewQueueCounts(Object due, Object newCount);

  /// No description provided for @flashcardReviewsCount.
  ///
  /// In pt, this message translates to:
  /// **'Revisões concluídas: {count}'**
  String flashcardReviewsCount(Object count);

  /// No description provided for @startReview.
  ///
  /// In pt, this message translates to:
  /// **'Estudar agora'**
  String get startReview;

  /// No description provided for @showAnswer.
  ///
  /// In pt, this message translates to:
  /// **'Mostrar resposta'**
  String get showAnswer;

  /// No description provided for @again.
  ///
  /// In pt, this message translates to:
  /// **'De novo'**
  String get again;

  /// No description provided for @hard.
  ///
  /// In pt, this message translates to:
  /// **'Difícil'**
  String get hard;

  /// No description provided for @good.
  ///
  /// In pt, this message translates to:
  /// **'Bom'**
  String get good;

  /// No description provided for @easy.
  ///
  /// In pt, this message translates to:
  /// **'Fácil'**
  String get easy;

  /// No description provided for @flashcardSessionComplete.
  ///
  /// In pt, this message translates to:
  /// **'Sessão concluída: {count} cartões revisados.'**
  String flashcardSessionComplete(Object count);

  /// No description provided for @noCardsToReview.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum cartão vencido ou novo para estudar agora.'**
  String get noCardsToReview;

  /// No description provided for @refreshReviewQueue.
  ///
  /// In pt, this message translates to:
  /// **'Atualizar fila'**
  String get refreshReviewQueue;

  /// No description provided for @cardReviewCount.
  ///
  /// In pt, this message translates to:
  /// **'{count} revisões'**
  String cardReviewCount(Object count);

  /// No description provided for @suspendedCard.
  ///
  /// In pt, this message translates to:
  /// **'Suspenso'**
  String get suspendedCard;

  /// No description provided for @suspendCard.
  ///
  /// In pt, this message translates to:
  /// **'Suspender cartão'**
  String get suspendCard;

  /// No description provided for @unsuspendCard.
  ///
  /// In pt, this message translates to:
  /// **'Reativar cartão'**
  String get unsuspendCard;

  /// No description provided for @deleteFlashcard.
  ///
  /// In pt, this message translates to:
  /// **'Excluir cartão'**
  String get deleteFlashcard;

  /// No description provided for @addFlashcard.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar cartão'**
  String get addFlashcard;

  /// No description provided for @editFlashcard.
  ///
  /// In pt, this message translates to:
  /// **'Editar cartão'**
  String get editFlashcard;

  /// No description provided for @cardTypeLabel.
  ///
  /// In pt, this message translates to:
  /// **'Tipo do cartão'**
  String get cardTypeLabel;

  /// No description provided for @basicCard.
  ///
  /// In pt, this message translates to:
  /// **'Básico'**
  String get basicCard;

  /// No description provided for @clozeCard.
  ///
  /// In pt, this message translates to:
  /// **'Omissão (cloze)'**
  String get clozeCard;

  /// No description provided for @clozeSyntaxHelp.
  ///
  /// In pt, this message translates to:
  /// **'Use c1::resposta entre chaves duplas para ocultar o trecho durante a revisão.'**
  String get clozeSyntaxHelp;

  /// No description provided for @tagsLabel.
  ///
  /// In pt, this message translates to:
  /// **'Etiquetas'**
  String get tagsLabel;

  /// No description provided for @tagsHint.
  ///
  /// In pt, this message translates to:
  /// **'Separe as etiquetas por vírgula'**
  String get tagsHint;

  /// No description provided for @attachImage.
  ///
  /// In pt, this message translates to:
  /// **'Anexar imagem'**
  String get attachImage;

  /// No description provided for @cardTemplates.
  ///
  /// In pt, this message translates to:
  /// **'Modelos de cartão'**
  String get cardTemplates;

  /// No description provided for @templateTokensHelp.
  ///
  /// In pt, this message translates to:
  /// **'Use os tokens Front, Back, FrontSide e Tags entre chaves duplas.'**
  String get templateTokensHelp;

  /// No description provided for @frontTemplate.
  ///
  /// In pt, this message translates to:
  /// **'Modelo da frente'**
  String get frontTemplate;

  /// No description provided for @backTemplate.
  ///
  /// In pt, this message translates to:
  /// **'Modelo do verso'**
  String get backTemplate;

  /// No description provided for @importAnkiText.
  ///
  /// In pt, this message translates to:
  /// **'Importar TSV/CSV do Anki'**
  String get importAnkiText;

  /// No description provided for @importAnkiPackage.
  ///
  /// In pt, this message translates to:
  /// **'Importar pacote Anki (.apkg)'**
  String get importAnkiPackage;

  /// No description provided for @importAnkiAllFiles.
  ///
  /// In pt, this message translates to:
  /// **'Importar Anki (todos os arquivos)'**
  String get importAnkiAllFiles;

  /// No description provided for @exportAnkiPackage.
  ///
  /// In pt, this message translates to:
  /// **'Exportar pacote Anki (.apkg)'**
  String get exportAnkiPackage;

  /// No description provided for @exportFlashcards.
  ///
  /// In pt, this message translates to:
  /// **'Exportar coleção'**
  String get exportFlashcards;

  /// No description provided for @importFlashcards.
  ///
  /// In pt, this message translates to:
  /// **'Importar coleção ReadCon'**
  String get importFlashcards;

  /// No description provided for @importedFlashcards.
  ///
  /// In pt, this message translates to:
  /// **'{count} cartões importados.'**
  String importedFlashcards(Object count);

  /// No description provided for @flashcardSaveError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível salvar os flashcards: {error}'**
  String flashcardSaveError(Object error);

  /// No description provided for @pdfZoomError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível ajustar o zoom do PDF: {error}'**
  String pdfZoomError(Object error);

  /// No description provided for @pdfNotReady.
  ///
  /// In pt, this message translates to:
  /// **'O PDF ainda está carregando. Tente novamente em instantes.'**
  String get pdfNotReady;

  /// No description provided for @answerLabel.
  ///
  /// In pt, this message translates to:
  /// **'Resposta'**
  String get answerLabel;

  /// No description provided for @tapToRevealAnswer.
  ///
  /// In pt, this message translates to:
  /// **'Toque no cartão para ver a resposta'**
  String get tapToRevealAnswer;

  /// No description provided for @deleteFlashcardTooltip.
  ///
  /// In pt, this message translates to:
  /// **'Excluir cartão'**
  String get deleteFlashcardTooltip;

  /// No description provided for @nextFlashcard.
  ///
  /// In pt, this message translates to:
  /// **'Próximo'**
  String get nextFlashcard;

  /// No description provided for @signInWithGoogle.
  ///
  /// In pt, this message translates to:
  /// **'Entrar com Google'**
  String get signInWithGoogle;

  /// No description provided for @googleSignInError.
  ///
  /// In pt, this message translates to:
  /// **'Falha na autenticação Google: {error}'**
  String googleSignInError(Object error);

  /// No description provided for @toolPen.
  ///
  /// In pt, this message translates to:
  /// **'Caneta'**
  String get toolPen;

  /// No description provided for @toolFreeHighlighter.
  ///
  /// In pt, this message translates to:
  /// **'Marca-texto livre'**
  String get toolFreeHighlighter;

  /// No description provided for @toolEraser.
  ///
  /// In pt, this message translates to:
  /// **'Borracha'**
  String get toolEraser;

  /// No description provided for @toolLassoSelection.
  ///
  /// In pt, this message translates to:
  /// **'Seleção retangular'**
  String get toolLassoSelection;

  /// No description provided for @toolSelectText.
  ///
  /// In pt, this message translates to:
  /// **'Selecionar texto'**
  String get toolSelectText;

  /// No description provided for @toolEraseSelection.
  ///
  /// In pt, this message translates to:
  /// **'Apagar seleção'**
  String get toolEraseSelection;

  /// No description provided for @toolSelectMarkup.
  ///
  /// In pt, this message translates to:
  /// **'Selecionar marcação'**
  String get toolSelectMarkup;

  /// No description provided for @toolMovePage.
  ///
  /// In pt, this message translates to:
  /// **'Mover página'**
  String get toolMovePage;

  /// No description provided for @toolLine.
  ///
  /// In pt, this message translates to:
  /// **'Linha'**
  String get toolLine;

  /// No description provided for @toolArrow.
  ///
  /// In pt, this message translates to:
  /// **'Seta'**
  String get toolArrow;

  /// No description provided for @toolPolyline.
  ///
  /// In pt, this message translates to:
  /// **'Polilinha'**
  String get toolPolyline;

  /// No description provided for @toolRectangle.
  ///
  /// In pt, this message translates to:
  /// **'Retângulo'**
  String get toolRectangle;

  /// No description provided for @toolEllipse.
  ///
  /// In pt, this message translates to:
  /// **'Elipse'**
  String get toolEllipse;

  /// No description provided for @toolPolygon.
  ///
  /// In pt, this message translates to:
  /// **'Triângulo'**
  String get toolPolygon;

  /// No description provided for @toolCloud.
  ///
  /// In pt, this message translates to:
  /// **'Nuvem'**
  String get toolCloud;

  /// No description provided for @toolLinearMeasure.
  ///
  /// In pt, this message translates to:
  /// **'Medida linear'**
  String get toolLinearMeasure;

  /// No description provided for @toolLaserPointer.
  ///
  /// In pt, this message translates to:
  /// **'Ponteiro laser'**
  String get toolLaserPointer;

  /// No description provided for @toolInsertText.
  ///
  /// In pt, this message translates to:
  /// **'Inserir texto'**
  String get toolInsertText;

  /// No description provided for @toolCallout.
  ///
  /// In pt, this message translates to:
  /// **'Balão de texto'**
  String get toolCallout;

  /// No description provided for @toolHighlightText.
  ///
  /// In pt, this message translates to:
  /// **'Realçar texto'**
  String get toolHighlightText;

  /// No description provided for @toolUnderlineText.
  ///
  /// In pt, this message translates to:
  /// **'Sublinhar texto'**
  String get toolUnderlineText;

  /// No description provided for @toolWavyUnderline.
  ///
  /// In pt, this message translates to:
  /// **'Sublinhado ondulado'**
  String get toolWavyUnderline;

  /// No description provided for @toolStrikethroughText.
  ///
  /// In pt, this message translates to:
  /// **'Tachar texto'**
  String get toolStrikethroughText;

  /// No description provided for @toolClearTextMarkups.
  ///
  /// In pt, this message translates to:
  /// **'Limpar marcações de texto da página'**
  String get toolClearTextMarkups;

  /// No description provided for @documentOpenFailure.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível abrir este documento'**
  String get documentOpenFailure;

  /// No description provided for @redactedSuffix.
  ///
  /// In pt, this message translates to:
  /// **'redigido'**
  String get redactedSuffix;

  /// No description provided for @toolNote.
  ///
  /// In pt, this message translates to:
  /// **'Nota'**
  String get toolNote;

  /// No description provided for @toolPin.
  ///
  /// In pt, this message translates to:
  /// **'Alfinete'**
  String get toolPin;

  /// No description provided for @toolMarkupLibrary.
  ///
  /// In pt, this message translates to:
  /// **'Biblioteca de marcações'**
  String get toolMarkupLibrary;

  /// No description provided for @toolInsertImage.
  ///
  /// In pt, this message translates to:
  /// **'Inserir imagem'**
  String get toolInsertImage;

  /// No description provided for @toolHyperlink.
  ///
  /// In pt, this message translates to:
  /// **'Hiperlink'**
  String get toolHyperlink;

  /// No description provided for @toolAudioNote.
  ///
  /// In pt, this message translates to:
  /// **'Nota de áudio'**
  String get toolAudioNote;

  /// No description provided for @toolCapturePage.
  ///
  /// In pt, this message translates to:
  /// **'Capturar página'**
  String get toolCapturePage;

  /// No description provided for @toolBookmark.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar/remover marcador'**
  String get toolBookmark;

  /// No description provided for @toolSignature.
  ///
  /// In pt, this message translates to:
  /// **'Assinatura'**
  String get toolSignature;

  /// No description provided for @toolStamp.
  ///
  /// In pt, this message translates to:
  /// **'Carimbo'**
  String get toolStamp;

  /// No description provided for @toolCalibrateMeasurement.
  ///
  /// In pt, this message translates to:
  /// **'Calibrar medida'**
  String get toolCalibrateMeasurement;

  /// No description provided for @toolMeasureLength.
  ///
  /// In pt, this message translates to:
  /// **'Medir comprimento'**
  String get toolMeasureLength;

  /// No description provided for @toolMeasurePerimeter.
  ///
  /// In pt, this message translates to:
  /// **'Medir perímetro'**
  String get toolMeasurePerimeter;

  /// No description provided for @toolMeasurePolyline.
  ///
  /// In pt, this message translates to:
  /// **'Medir polilinha'**
  String get toolMeasurePolyline;

  /// No description provided for @toolMeasureArea.
  ///
  /// In pt, this message translates to:
  /// **'Medir área'**
  String get toolMeasureArea;

  /// No description provided for @toolMeasureVolume.
  ///
  /// In pt, this message translates to:
  /// **'Medir volume'**
  String get toolMeasureVolume;

  /// No description provided for @toolMeasureRectangleArea.
  ///
  /// In pt, this message translates to:
  /// **'Medir área do retângulo'**
  String get toolMeasureRectangleArea;

  /// No description provided for @toolRedactSafely.
  ///
  /// In pt, this message translates to:
  /// **'Redigir com segurança'**
  String get toolRedactSafely;

  /// No description provided for @pronunciation.
  ///
  /// In pt, this message translates to:
  /// **'Pronúncia'**
  String get pronunciation;

  /// No description provided for @insertTextError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível inserir o texto: {error}'**
  String insertTextError(Object error);

  /// No description provided for @editInsertedTextError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível salvar as alterações no texto: {error}'**
  String editInsertedTextError(Object error);

  /// No description provided for @deleteMarkupError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível excluir a marcação: {error}'**
  String deleteMarkupError(Object error);

  /// No description provided for @deleteHandwritingError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível excluir a escrita: {error}'**
  String deleteHandwritingError(Object error);

  /// No description provided for @deleteInsertedTextError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível excluir o texto: {error}'**
  String deleteInsertedTextError(Object error);

  /// No description provided for @dictionaryResponseError.
  ///
  /// In pt, this message translates to:
  /// **'O dicionário respondeu com HTTP {status}.'**
  String dictionaryResponseError(Object status);

  /// No description provided for @notificationsPermissionHint.
  ///
  /// In pt, this message translates to:
  /// **'Permita notificações do ReadCon nas configurações do dispositivo.'**
  String get notificationsPermissionHint;

  /// No description provided for @reminderNotificationBody.
  ///
  /// In pt, this message translates to:
  /// **'Reserve alguns minutos para continuar sua leitura.'**
  String get reminderNotificationBody;

  /// No description provided for @reminderChannelName.
  ///
  /// In pt, this message translates to:
  /// **'Lembretes de leitura'**
  String get reminderChannelName;

  /// No description provided for @reminderChannelDescription.
  ///
  /// In pt, this message translates to:
  /// **'Lembrete diário da sua meta de leitura'**
  String get reminderChannelDescription;

  /// No description provided for @reminderSetConfirmation.
  ///
  /// In pt, this message translates to:
  /// **'Lembrete diário definido para {time}.'**
  String reminderSetConfirmation(Object time);

  /// No description provided for @reminderSetError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível definir o lembrete: {error}'**
  String reminderSetError(Object error);

  /// No description provided for @bookmarkRemoved.
  ///
  /// In pt, this message translates to:
  /// **'Marcador removido.'**
  String get bookmarkRemoved;

  /// No description provided for @redactPermanently.
  ///
  /// In pt, this message translates to:
  /// **'Redigir permanentemente'**
  String get redactPermanently;

  /// No description provided for @calibrate.
  ///
  /// In pt, this message translates to:
  /// **'Calibrar'**
  String get calibrate;

  /// No description provided for @positiveDepthRequired.
  ///
  /// In pt, this message translates to:
  /// **'Informe uma profundidade positiva.'**
  String get positiveDepthRequired;

  /// No description provided for @applySecureRedactionError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível aplicar a redação segura: {error}'**
  String applySecureRedactionError(Object error);

  /// No description provided for @saveMarkupPdfError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível gravar a marcação no PDF: {error}'**
  String saveMarkupPdfError(Object error);

  /// No description provided for @imageWidthPoints.
  ///
  /// In pt, this message translates to:
  /// **'Largura (pt)'**
  String get imageWidthPoints;

  /// No description provided for @imageInsertedSavedPdf.
  ///
  /// In pt, this message translates to:
  /// **'Imagem inserida e salva no PDF.'**
  String get imageInsertedSavedPdf;

  /// No description provided for @invalidArticleUrl.
  ///
  /// In pt, this message translates to:
  /// **'Informe uma URL HTTP ou HTTPS.'**
  String get invalidArticleUrl;

  /// No description provided for @createFlashcardFromSelection.
  ///
  /// In pt, this message translates to:
  /// **'Criar flashcard com o trecho'**
  String get createFlashcardFromSelection;

  /// No description provided for @zoomIn.
  ///
  /// In pt, this message translates to:
  /// **'Aumentar zoom'**
  String get zoomIn;

  /// No description provided for @zoomOut.
  ///
  /// In pt, this message translates to:
  /// **'Diminuir zoom'**
  String get zoomOut;

  /// No description provided for @normalSpeechSpeed.
  ///
  /// In pt, this message translates to:
  /// **'{percent}% da velocidade normal'**
  String normalSpeechSpeed(Object percent);

  /// No description provided for @volumeDepthTitle.
  ///
  /// In pt, this message translates to:
  /// **'Profundidade do volume'**
  String get volumeDepthTitle;

  /// No description provided for @optionalNoteLabel.
  ///
  /// In pt, this message translates to:
  /// **'Nota opcional'**
  String get optionalNoteLabel;

  /// No description provided for @httpStatusError.
  ///
  /// In pt, this message translates to:
  /// **'O servidor respondeu com HTTP {status}.'**
  String httpStatusError(Object status);

  /// No description provided for @minutesSuffix.
  ///
  /// In pt, this message translates to:
  /// **'minutos'**
  String get minutesSuffix;

  /// No description provided for @readingTimeRecorded.
  ///
  /// In pt, this message translates to:
  /// **'Tempo registrado: {minutes} minutos'**
  String readingTimeRecorded(Object minutes);

  /// No description provided for @highlightsCount.
  ///
  /// In pt, this message translates to:
  /// **'Marca-textos: {count}'**
  String highlightsCount(Object count);

  /// No description provided for @flashcardsCount.
  ///
  /// In pt, this message translates to:
  /// **'Flashcards: {count}'**
  String flashcardsCount(Object count);

  /// No description provided for @studyFlashcardsCount.
  ///
  /// In pt, this message translates to:
  /// **'Estudar flashcards ({count})'**
  String studyFlashcardsCount(Object count);

  /// No description provided for @minutesValue.
  ///
  /// In pt, this message translates to:
  /// **'{minutes} minutos'**
  String minutesValue(Object minutes);

  /// No description provided for @scaleSaved.
  ///
  /// In pt, this message translates to:
  /// **'Escala salva: {value} unidades.'**
  String scaleSaved(Object value);

  /// No description provided for @measurementDepthUnits.
  ///
  /// In pt, this message translates to:
  /// **'Profundidade (unidades)'**
  String get measurementDepthUnits;

  /// No description provided for @optionalAnswerLabel.
  ///
  /// In pt, this message translates to:
  /// **'Resposta (opcional)'**
  String get optionalAnswerLabel;

  /// No description provided for @repliesCount.
  ///
  /// In pt, this message translates to:
  /// **'{count} respostas'**
  String repliesCount(Object count);

  /// No description provided for @hyperlinkPrefix.
  ///
  /// In pt, this message translates to:
  /// **'Hiperlink: {url}'**
  String hyperlinkPrefix(Object url);

  /// No description provided for @selectedMarkup.
  ///
  /// In pt, this message translates to:
  /// **'Selecionado: {kind}'**
  String selectedMarkup(Object kind);

  /// No description provided for @authorLabel.
  ///
  /// In pt, this message translates to:
  /// **'Autor'**
  String get authorLabel;

  /// No description provided for @colorLabel.
  ///
  /// In pt, this message translates to:
  /// **'Cor'**
  String get colorLabel;

  /// No description provided for @selectColorTooltip.
  ///
  /// In pt, this message translates to:
  /// **'Selecionar cor'**
  String get selectColorTooltip;

  /// No description provided for @opacityLabel.
  ///
  /// In pt, this message translates to:
  /// **'Opacidade'**
  String get opacityLabel;

  /// No description provided for @newFlashcardTitle.
  ///
  /// In pt, this message translates to:
  /// **'Novo flashcard'**
  String get newFlashcardTitle;

  /// No description provided for @fileSizeLimit.
  ///
  /// In pt, this message translates to:
  /// **'{name}: limite local de 8 MB'**
  String fileSizeLimit(Object name);

  /// No description provided for @authorizeGoogleDrive.
  ///
  /// In pt, this message translates to:
  /// **'Autorizar Google Drive'**
  String get authorizeGoogleDrive;

  /// No description provided for @authorizeAccess.
  ///
  /// In pt, this message translates to:
  /// **'Autorizar acesso'**
  String get authorizeAccess;

  /// No description provided for @useGoogleDrive.
  ///
  /// In pt, this message translates to:
  /// **'Usar Google Drive'**
  String get useGoogleDrive;

  /// No description provided for @reminderDisabled.
  ///
  /// In pt, this message translates to:
  /// **'Lembrete desativado.'**
  String get reminderDisabled;

  /// No description provided for @readingReminderTitle.
  ///
  /// In pt, this message translates to:
  /// **'Hora de ler'**
  String get readingReminderTitle;

  /// No description provided for @disableTimer.
  ///
  /// In pt, this message translates to:
  /// **'Desativar temporizador'**
  String get disableTimer;

  /// No description provided for @timerDisabled.
  ///
  /// In pt, this message translates to:
  /// **'Temporizador desativado.'**
  String get timerDisabled;

  /// No description provided for @questionLabel.
  ///
  /// In pt, this message translates to:
  /// **'Pergunta'**
  String get questionLabel;

  /// No description provided for @calculateButton.
  ///
  /// In pt, this message translates to:
  /// **'Calcular'**
  String get calculateButton;

  /// No description provided for @decimalExample.
  ///
  /// In pt, this message translates to:
  /// **'Ex.: 2.5'**
  String get decimalExample;

  /// No description provided for @progressCounter.
  ///
  /// In pt, this message translates to:
  /// **'{current} de {total}'**
  String progressCounter(Object current, Object total);

  /// No description provided for @languageKorean.
  ///
  /// In pt, this message translates to:
  /// **'Coreano'**
  String get languageKorean;

  /// No description provided for @playReading.
  ///
  /// In pt, this message translates to:
  /// **'Iniciar leitura'**
  String get playReading;

  /// No description provided for @pauseReading.
  ///
  /// In pt, this message translates to:
  /// **'Pausar leitura'**
  String get pauseReading;

  /// No description provided for @resumeReading.
  ///
  /// In pt, this message translates to:
  /// **'Retomar leitura'**
  String get resumeReading;

  /// No description provided for @penFallback.
  ///
  /// In pt, this message translates to:
  /// **'Escrever também com toque e mouse'**
  String get penFallback;

  /// No description provided for @penDiagnostics.
  ///
  /// In pt, this message translates to:
  /// **'Diagnóstico da caneta'**
  String get penDiagnostics;

  /// No description provided for @penDiagnosticsHint.
  ///
  /// In pt, this message translates to:
  /// **'Aproxime a ponta, mova no ar e faça um traço curto no quadro. Repita em B apertando o botão antes de tocar e solte depois de levantar a ponta.'**
  String get penDiagnosticsHint;

  /// No description provided for @penBaseline.
  ///
  /// In pt, this message translates to:
  /// **'A · Sem botão'**
  String get penBaseline;

  /// No description provided for @penPressed.
  ///
  /// In pt, this message translates to:
  /// **'B · Com botão'**
  String get penPressed;

  /// No description provided for @penCopy.
  ///
  /// In pt, this message translates to:
  /// **'Copiar teste'**
  String get penCopy;

  /// No description provided for @penCopied.
  ///
  /// In pt, this message translates to:
  /// **'Teste copiado'**
  String get penCopied;

  /// No description provided for @penReset.
  ///
  /// In pt, this message translates to:
  /// **'Reiniciar teste'**
  String get penReset;

  /// No description provided for @penSignals.
  ///
  /// In pt, this message translates to:
  /// **'Sinais observados'**
  String get penSignals;

  /// No description provided for @penCompare.
  ///
  /// In pt, this message translates to:
  /// **'Teste as duas etapas para comparar.'**
  String get penCompare;

  /// No description provided for @penDifference.
  ///
  /// In pt, this message translates to:
  /// **'Sinais só em B'**
  String get penDifference;

  /// No description provided for @penNoDifference.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum sinal exclusivo de B até agora.'**
  String get penNoDifference;

  /// No description provided for @penManualCopy.
  ///
  /// In pt, this message translates to:
  /// **'Toque e segure para copiar o relatório.'**
  String get penManualCopy;

  /// No description provided for @stylusModeLabel.
  ///
  /// In pt, this message translates to:
  /// **'Modo Caneta'**
  String get stylusModeLabel;

  /// No description provided for @selectTextToHighlight.
  ///
  /// In pt, this message translates to:
  /// **'Selecione um trecho de texto para aplicar o marca-texto.'**
  String get selectTextToHighlight;

  /// No description provided for @saveHighlightError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível salvar o marca-texto: {error}'**
  String saveHighlightError(Object error);

  /// No description provided for @insertedTextKind.
  ///
  /// In pt, this message translates to:
  /// **'Texto inserido'**
  String get insertedTextKind;

  /// No description provided for @driveContactSupport.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível conectar ao Google Drive. Tente novamente. Se o problema continuar, envie um feedback pelo ReadCon.'**
  String get driveContactSupport;

  /// No description provided for @checkForUpdates.
  ///
  /// In pt, this message translates to:
  /// **'Verificar atualizações'**
  String get checkForUpdates;

  /// No description provided for @updateAvailable.
  ///
  /// In pt, this message translates to:
  /// **'Há uma atualização pronta. Use o botão Atualizar agora acima de Importar.'**
  String get updateAvailable;

  /// No description provided for @updateReady.
  ///
  /// In pt, this message translates to:
  /// **'Uma atualização do ReadCon está pronta.'**
  String get updateReady;

  /// No description provided for @updateNow.
  ///
  /// In pt, this message translates to:
  /// **'Atualizar agora'**
  String get updateNow;

  /// No description provided for @updateDownloading.
  ///
  /// In pt, this message translates to:
  /// **'Uma atualização foi encontrada e está sendo baixada. O aviso aparecerá quando estiver pronta.'**
  String get updateDownloading;

  /// No description provided for @alreadyUpToDate.
  ///
  /// In pt, this message translates to:
  /// **'O ReadCon já está atualizado.'**
  String get alreadyUpToDate;

  /// No description provided for @updateCheckFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível verificar atualizações agora. Tente novamente.'**
  String get updateCheckFailed;

  /// No description provided for @sendFeedback.
  ///
  /// In pt, this message translates to:
  /// **'Enviar feedback'**
  String get sendFeedback;

  /// No description provided for @feedbackTitle.
  ///
  /// In pt, this message translates to:
  /// **'Enviar feedback'**
  String get feedbackTitle;

  /// No description provided for @feedbackCategory.
  ///
  /// In pt, this message translates to:
  /// **'Tipo de mensagem'**
  String get feedbackCategory;

  /// No description provided for @feedbackBug.
  ///
  /// In pt, this message translates to:
  /// **'Relatar um problema'**
  String get feedbackBug;

  /// No description provided for @feedbackFeature.
  ///
  /// In pt, this message translates to:
  /// **'Sugerir uma funcionalidade'**
  String get feedbackFeature;

  /// No description provided for @feedbackOther.
  ///
  /// In pt, this message translates to:
  /// **'Outro assunto'**
  String get feedbackOther;

  /// No description provided for @feedbackDescription.
  ///
  /// In pt, this message translates to:
  /// **'Comentário'**
  String get feedbackDescription;

  /// No description provided for @feedbackDescriptionHint.
  ///
  /// In pt, this message translates to:
  /// **'Conte o que aconteceu ou o que gostaria de ver no ReadCon.'**
  String get feedbackDescriptionHint;

  /// No description provided for @feedbackAddScreenshot.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar captura de tela (opcional)'**
  String get feedbackAddScreenshot;

  /// No description provided for @feedbackRemoveScreenshot.
  ///
  /// In pt, this message translates to:
  /// **'Remover imagem'**
  String get feedbackRemoveScreenshot;

  /// No description provided for @feedbackPrivacyNotice.
  ///
  /// In pt, this message translates to:
  /// **'O relato, a imagem e informações técnicas do navegador/plataforma poderão ficar visíveis publicamente para acompanhamento do projeto. Não envie senhas, documentos ou informações pessoais.'**
  String get feedbackPrivacyNotice;

  /// No description provided for @feedbackSend.
  ///
  /// In pt, this message translates to:
  /// **'Enviar'**
  String get feedbackSend;

  /// No description provided for @feedbackSent.
  ///
  /// In pt, this message translates to:
  /// **'Feedback enviado. Obrigado por ajudar a melhorar o ReadCon!'**
  String get feedbackSent;

  /// No description provided for @feedbackUnavailable.
  ///
  /// In pt, this message translates to:
  /// **'O envio de feedback não está disponível no momento. Tente novamente mais tarde.'**
  String get feedbackUnavailable;

  /// No description provided for @feedbackSendFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível enviar o feedback. Verifique sua conexão e tente novamente.'**
  String get feedbackSendFailed;

  /// No description provided for @feedbackSendFailedDetails.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível enviar o feedback. Detalhe: {details}'**
  String feedbackSendFailedDetails(String details);

  /// No description provided for @feedbackDescriptionRequired.
  ///
  /// In pt, this message translates to:
  /// **'Escreva um comentário com pelo menos 10 caracteres.'**
  String get feedbackDescriptionRequired;

  /// No description provided for @feedbackScreenshotTooLarge.
  ///
  /// In pt, this message translates to:
  /// **'A imagem deve ter no máximo 7 MB.'**
  String get feedbackScreenshotTooLarge;

  /// No description provided for @feedbackScreenshotUnsupported.
  ///
  /// In pt, this message translates to:
  /// **'Use uma imagem PNG, JPG ou WebP.'**
  String get feedbackScreenshotUnsupported;

  /// No description provided for @oneDriveSync.
  ///
  /// In pt, this message translates to:
  /// **'Sincronizar OneDrive'**
  String get oneDriveSync;

  /// No description provided for @oneDriveClientMissing.
  ///
  /// In pt, this message translates to:
  /// **'A sincronização Web requer MICROSOFT_OAUTH_WEB_CLIENT_ID nas variáveis do repositório.'**
  String get oneDriveClientMissing;

  /// No description provided for @oneDriveLoginRequired.
  ///
  /// In pt, this message translates to:
  /// **'Entre com sua conta Microsoft para sincronizar o OneDrive.'**
  String get oneDriveLoginRequired;

  /// No description provided for @oneDriveAuthorizationExpired.
  ///
  /// In pt, this message translates to:
  /// **'A autorização do OneDrive precisa ser renovada. Toque em “Sincronizar OneDrive”.'**
  String get oneDriveAuthorizationExpired;

  /// No description provided for @oneDriveAlreadySynced.
  ///
  /// In pt, this message translates to:
  /// **'OneDrive e biblioteca já estão sincronizados.'**
  String get oneDriveAlreadySynced;

  /// No description provided for @oneDriveBackupIncompatible.
  ///
  /// In pt, this message translates to:
  /// **'A cópia do OneDrive não é compatível com esta versão do ReadCon.'**
  String get oneDriveBackupIncompatible;

  /// No description provided for @oneDriveLibraryDownloaded.
  ///
  /// In pt, this message translates to:
  /// **'Biblioteca baixada do OneDrive.'**
  String get oneDriveLibraryDownloaded;

  /// No description provided for @oneDriveLibraryUploaded.
  ///
  /// In pt, this message translates to:
  /// **'Biblioteca enviada ao OneDrive.'**
  String get oneDriveLibraryUploaded;

  /// No description provided for @oneDriveSyncError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível sincronizar com o OneDrive. Verifique sua conexão e autorização e tente novamente.'**
  String get oneDriveSyncError;

  /// No description provided for @oneDriveConcurrentChange.
  ///
  /// In pt, this message translates to:
  /// **'O arquivo no OneDrive foi alterado durante a sincronização. Tente novamente.'**
  String get oneDriveConcurrentChange;

  /// No description provided for @useOneDrive.
  ///
  /// In pt, this message translates to:
  /// **'Usar OneDrive'**
  String get useOneDrive;

  /// No description provided for @move.
  ///
  /// In pt, this message translates to:
  /// **'Mover'**
  String get move;

  /// No description provided for @moveTo.
  ///
  /// In pt, this message translates to:
  /// **'Mover para'**
  String get moveTo;

  /// No description provided for @movedTo.
  ///
  /// In pt, this message translates to:
  /// **'Movido para {path}'**
  String movedTo(Object path);

  /// No description provided for @undo.
  ///
  /// In pt, this message translates to:
  /// **'Desfazer'**
  String get undo;

  /// No description provided for @rootFolder.
  ///
  /// In pt, this message translates to:
  /// **'Raiz'**
  String get rootFolder;

  /// No description provided for @currentLocation.
  ///
  /// In pt, this message translates to:
  /// **'Local atual'**
  String get currentLocation;

  /// No description provided for @newFolder.
  ///
  /// In pt, this message translates to:
  /// **'Nova pasta'**
  String get newFolder;

  /// No description provided for @newSubfolder.
  ///
  /// In pt, this message translates to:
  /// **'Nova subpasta'**
  String get newSubfolder;

  /// No description provided for @renameFolder.
  ///
  /// In pt, this message translates to:
  /// **'Renomear pasta'**
  String get renameFolder;

  /// No description provided for @deleteFolder.
  ///
  /// In pt, this message translates to:
  /// **'Excluir pasta'**
  String get deleteFolder;

  /// No description provided for @folderImpact.
  ///
  /// In pt, this message translates to:
  /// **'A pasta será excluída. O destino dos itens será {path}.\nBaralhos · {decks}\nSubpastas · {folders}'**
  String folderImpact(Object decks, Object folders, Object path);

  /// No description provided for @folderRemoved.
  ///
  /// In pt, this message translates to:
  /// **'Pasta excluída'**
  String get folderRemoved;

  /// No description provided for @newDeck.
  ///
  /// In pt, this message translates to:
  /// **'Novo baralho'**
  String get newDeck;

  /// No description provided for @newCard.
  ///
  /// In pt, this message translates to:
  /// **'Novo cartão'**
  String get newCard;

  /// No description provided for @archiveDeck.
  ///
  /// In pt, this message translates to:
  /// **'Arquivar'**
  String get archiveDeck;

  /// No description provided for @archivedDecks.
  ///
  /// In pt, this message translates to:
  /// **'Arquivados'**
  String get archivedDecks;

  /// No description provided for @restoreDeck.
  ///
  /// In pt, this message translates to:
  /// **'Restaurar'**
  String get restoreDeck;

  /// No description provided for @reviewNow.
  ///
  /// In pt, this message translates to:
  /// **'Revisar agora'**
  String get reviewNow;

  /// No description provided for @reviewFolder.
  ///
  /// In pt, this message translates to:
  /// **'Revisar pasta'**
  String get reviewFolder;

  /// No description provided for @includesChildren.
  ///
  /// In pt, this message translates to:
  /// **'Inclui os baralhos ativos das subpastas.'**
  String get includesChildren;

  /// No description provided for @inboxHint.
  ///
  /// In pt, this message translates to:
  /// **'Aqui ficam os cartões criados sem escolher um baralho.'**
  String get inboxHint;

  /// No description provided for @transfer.
  ///
  /// In pt, this message translates to:
  /// **'Importar e exportar'**
  String get transfer;

  /// No description provided for @backupHint.
  ///
  /// In pt, this message translates to:
  /// **'Backup do ReadCon'**
  String get backupHint;

  /// No description provided for @studyHub.
  ///
  /// In pt, this message translates to:
  /// **'Revisão personalizada'**
  String get studyHub;

  /// No description provided for @deckStorage.
  ///
  /// In pt, this message translates to:
  /// **'Armazenamento'**
  String get deckStorage;

  /// No description provided for @studySetup.
  ///
  /// In pt, this message translates to:
  /// **'Configurar estudo'**
  String get studySetup;

  /// No description provided for @fieldsModels.
  ///
  /// In pt, this message translates to:
  /// **'Campos e modelos'**
  String get fieldsModels;

  /// No description provided for @noteFields.
  ///
  /// In pt, this message translates to:
  /// **'Campos'**
  String get noteFields;

  /// No description provided for @cardGrid.
  ///
  /// In pt, this message translates to:
  /// **'Grade'**
  String get cardGrid;

  /// No description provided for @shareCsv.
  ///
  /// In pt, this message translates to:
  /// **'Compartilhar CSV'**
  String get shareCsv;

  /// No description provided for @sortBy.
  ///
  /// In pt, this message translates to:
  /// **'Ordenar por'**
  String get sortBy;

  /// No description provided for @sortDue.
  ///
  /// In pt, this message translates to:
  /// **'Mais vencidos'**
  String get sortDue;

  /// No description provided for @sortRecent.
  ///
  /// In pt, this message translates to:
  /// **'Estudados recentemente'**
  String get sortRecent;

  /// No description provided for @sortCreated.
  ///
  /// In pt, this message translates to:
  /// **'Criação'**
  String get sortCreated;

  /// No description provided for @dueDate.
  ///
  /// In pt, this message translates to:
  /// **'Vencimento'**
  String get dueDate;

  /// No description provided for @cardSideA.
  ///
  /// In pt, this message translates to:
  /// **'Frente'**
  String get cardSideA;

  /// No description provided for @cardSideB.
  ///
  /// In pt, this message translates to:
  /// **'Verso'**
  String get cardSideB;

  /// No description provided for @gradeLabel.
  ///
  /// In pt, this message translates to:
  /// **'Nota'**
  String get gradeLabel;

  /// No description provided for @selectedItems.
  ///
  /// In pt, this message translates to:
  /// **'Selecionados · {count}'**
  String selectedItems(Object count);

  /// No description provided for @searchResults.
  ///
  /// In pt, this message translates to:
  /// **'Resultados · {count}'**
  String searchResults(Object count);

  /// No description provided for @addTags.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar tags'**
  String get addTags;

  /// No description provided for @removeTags.
  ///
  /// In pt, this message translates to:
  /// **'Remover tags'**
  String get removeTags;

  /// No description provided for @copyCards.
  ///
  /// In pt, this message translates to:
  /// **'Copiar'**
  String get copyCards;

  /// No description provided for @confirmAction.
  ///
  /// In pt, this message translates to:
  /// **'Confirmar'**
  String get confirmAction;

  /// No description provided for @deleteSelection.
  ///
  /// In pt, this message translates to:
  /// **'Excluir os cartões selecionados e o histórico deles?'**
  String get deleteSelection;

  /// No description provided for @commaTags.
  ///
  /// In pt, this message translates to:
  /// **'Tags separadas por vírgulas'**
  String get commaTags;

  /// No description provided for @gridSearch.
  ///
  /// In pt, this message translates to:
  /// **'Frente, verso, tags ou nota'**
  String get gridSearch;

  /// No description provided for @duplicateId.
  ///
  /// In pt, this message translates to:
  /// **'O destino já contém um cartão com o mesmo identificador.'**
  String get duplicateId;

  /// No description provided for @pinDeck.
  ///
  /// In pt, this message translates to:
  /// **'Fixar'**
  String get pinDeck;

  /// No description provided for @unpinDeck.
  ///
  /// In pt, this message translates to:
  /// **'Desafixar'**
  String get unpinDeck;

  /// No description provided for @deckType.
  ///
  /// In pt, this message translates to:
  /// **'Tipo de baralho'**
  String get deckType;

  /// No description provided for @frontLayout.
  ///
  /// In pt, this message translates to:
  /// **'Layout da frente'**
  String get frontLayout;

  /// No description provided for @backLayout.
  ///
  /// In pt, this message translates to:
  /// **'Layout do verso'**
  String get backLayout;

  /// No description provided for @kindBasic.
  ///
  /// In pt, this message translates to:
  /// **'Padrão'**
  String get kindBasic;

  /// No description provided for @kindLanguage.
  ///
  /// In pt, this message translates to:
  /// **'Idioma'**
  String get kindLanguage;

  /// No description provided for @kindCode.
  ///
  /// In pt, this message translates to:
  /// **'Código'**
  String get kindCode;

  /// No description provided for @kindCustom.
  ///
  /// In pt, this message translates to:
  /// **'Personalizado'**
  String get kindCustom;

  /// No description provided for @styleAuto.
  ///
  /// In pt, this message translates to:
  /// **'Usar tipo do baralho'**
  String get styleAuto;

  /// No description provided for @styleCenter.
  ///
  /// In pt, this message translates to:
  /// **'Centralizado'**
  String get styleCenter;

  /// No description provided for @styleLeft.
  ///
  /// In pt, this message translates to:
  /// **'À esquerda'**
  String get styleLeft;

  /// No description provided for @styleCode.
  ///
  /// In pt, this message translates to:
  /// **'Monoespaçado'**
  String get styleCode;

  /// No description provided for @styleLarge.
  ///
  /// In pt, this message translates to:
  /// **'Destaque'**
  String get styleLarge;

  /// No description provided for @swatchBlue.
  ///
  /// In pt, this message translates to:
  /// **'Azul'**
  String get swatchBlue;

  /// No description provided for @swatchBlack.
  ///
  /// In pt, this message translates to:
  /// **'Preto'**
  String get swatchBlack;

  /// No description provided for @swatchRed.
  ///
  /// In pt, this message translates to:
  /// **'Vermelho'**
  String get swatchRed;

  /// No description provided for @swatchGreen.
  ///
  /// In pt, this message translates to:
  /// **'Verde'**
  String get swatchGreen;

  /// No description provided for @swatchPurple.
  ///
  /// In pt, this message translates to:
  /// **'Roxo'**
  String get swatchPurple;

  /// No description provided for @swatchOrange.
  ///
  /// In pt, this message translates to:
  /// **'Laranja'**
  String get swatchOrange;

  /// No description provided for @swatchYellow.
  ///
  /// In pt, this message translates to:
  /// **'Amarelo'**
  String get swatchYellow;

  /// No description provided for @swatchTeal.
  ///
  /// In pt, this message translates to:
  /// **'Verde-azulado'**
  String get swatchTeal;

  /// No description provided for @swatchPink.
  ///
  /// In pt, this message translates to:
  /// **'Rosa'**
  String get swatchPink;

  /// No description provided for @swatchViolet.
  ///
  /// In pt, this message translates to:
  /// **'Violeta'**
  String get swatchViolet;

  /// No description provided for @swatchRust.
  ///
  /// In pt, this message translates to:
  /// **'Laranja escuro'**
  String get swatchRust;

  /// No description provided for @queueLabel.
  ///
  /// In pt, this message translates to:
  /// **'Fila'**
  String get queueLabel;

  /// No description provided for @scheduleLabel.
  ///
  /// In pt, this message translates to:
  /// **'Agendamento'**
  String get scheduleLabel;

  /// No description provided for @buttonsLabel.
  ///
  /// In pt, this message translates to:
  /// **'Botões e teclas'**
  String get buttonsLabel;

  /// No description provided for @resetOptions.
  ///
  /// In pt, this message translates to:
  /// **'Restaurar padrão'**
  String get resetOptions;

  /// No description provided for @defaultQueue.
  ///
  /// In pt, this message translates to:
  /// **'Vencidos e até 20 novos'**
  String get defaultQueue;

  /// No description provided for @sessionLimit.
  ///
  /// In pt, this message translates to:
  /// **'Limite por sessão'**
  String get sessionLimit;

  /// No description provided for @allEligible.
  ///
  /// In pt, this message translates to:
  /// **'Todos os vencidos e novos'**
  String get allEligible;

  /// No description provided for @quickReview.
  ///
  /// In pt, this message translates to:
  /// **'Somente vencidos'**
  String get quickReview;

  /// No description provided for @sortTitle.
  ///
  /// In pt, this message translates to:
  /// **'Título'**
  String get sortTitle;

  /// No description provided for @sortProgress.
  ///
  /// In pt, this message translates to:
  /// **'Progresso'**
  String get sortProgress;

  /// No description provided for @importOrder.
  ///
  /// In pt, this message translates to:
  /// **'Ordem de importação'**
  String get importOrder;

  /// No description provided for @allBooks.
  ///
  /// In pt, this message translates to:
  /// **'Todos'**
  String get allBooks;

  /// No description provided for @notStarted.
  ///
  /// In pt, this message translates to:
  /// **'Não iniciados'**
  String get notStarted;

  /// No description provided for @readingNow.
  ///
  /// In pt, this message translates to:
  /// **'Em leitura'**
  String get readingNow;

  /// No description provided for @finishedBooks.
  ///
  /// In pt, this message translates to:
  /// **'Concluídos'**
  String get finishedBooks;

  /// No description provided for @keyboardOptions.
  ///
  /// In pt, this message translates to:
  /// **'Atalhos de teclado'**
  String get keyboardOptions;

  /// No description provided for @showIntervals.
  ///
  /// In pt, this message translates to:
  /// **'Prever intervalos'**
  String get showIntervals;

  /// No description provided for @reverseRatings.
  ///
  /// In pt, this message translates to:
  /// **'Inverter ordem das notas'**
  String get reverseRatings;

  /// No description provided for @largeRatings.
  ///
  /// In pt, this message translates to:
  /// **'Botões grandes'**
  String get largeRatings;

  /// No description provided for @repeatErrors.
  ///
  /// In pt, this message translates to:
  /// **'Repetir erradas'**
  String get repeatErrors;

  /// No description provided for @timerLabel.
  ///
  /// In pt, this message translates to:
  /// **'Cronômetro'**
  String get timerLabel;

  /// No description provided for @goalSetting.
  ///
  /// In pt, this message translates to:
  /// **'Meta diária (0 desativa)'**
  String get goalSetting;

  /// No description provided for @fontSetting.
  ///
  /// In pt, this message translates to:
  /// **'Fonte (12–60)'**
  String get fontSetting;

  /// No description provided for @invalidSetting.
  ///
  /// In pt, this message translates to:
  /// **'Valor inválido'**
  String get invalidSetting;

  /// No description provided for @retentionLabel.
  ///
  /// In pt, this message translates to:
  /// **'Retenção desejada'**
  String get retentionLabel;

  /// No description provided for @lastSynced.
  ///
  /// In pt, this message translates to:
  /// **'Última sincronização'**
  String get lastSynced;

  /// No description provided for @bookCollection.
  ///
  /// In pt, this message translates to:
  /// **'Coleção'**
  String get bookCollection;

  /// No description provided for @noCollection.
  ///
  /// In pt, this message translates to:
  /// **'Sem coleção'**
  String get noCollection;

  /// No description provided for @allCollections.
  ///
  /// In pt, this message translates to:
  /// **'Todas as coleções'**
  String get allCollections;

  /// No description provided for @emptyBookSearch.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum livro encontrado.'**
  String get emptyBookSearch;

  /// No description provided for @pureBlack.
  ///
  /// In pt, this message translates to:
  /// **'Preto puro no tema escuro'**
  String get pureBlack;

  /// No description provided for @moveLinked.
  ///
  /// In pt, this message translates to:
  /// **'Para manter a edição conjunta, os cartões vinculados à mesma nota também serão movidos. Total de cartões — {count}.'**
  String moveLinked(Object count);

  /// No description provided for @deleteBatch.
  ///
  /// In pt, this message translates to:
  /// **'Excluir os {count} baralhos selecionados com todos os cartões e históricos?'**
  String deleteBatch(Object count);

  /// No description provided for @deleteBatchDone.
  ///
  /// In pt, this message translates to:
  /// **'Baralhos excluídos'**
  String get deleteBatchDone;

  /// No description provided for @newFolderHere.
  ///
  /// In pt, this message translates to:
  /// **'Nova pasta aqui'**
  String get newFolderHere;

  /// No description provided for @searchFolders.
  ///
  /// In pt, this message translates to:
  /// **'Buscar pasta'**
  String get searchFolders;

  /// No description provided for @searchDecks.
  ///
  /// In pt, this message translates to:
  /// **'Buscar deck'**
  String get searchDecks;

  /// No description provided for @moveHere.
  ///
  /// In pt, this message translates to:
  /// **'Mover para aqui'**
  String get moveHere;

  /// No description provided for @deckRemoved.
  ///
  /// In pt, this message translates to:
  /// **'Deck excluído'**
  String get deckRemoved;

  /// No description provided for @cardsRemoved.
  ///
  /// In pt, this message translates to:
  /// **'Cartões excluídos'**
  String get cardsRemoved;

  /// No description provided for @cardsCopied.
  ///
  /// In pt, this message translates to:
  /// **'Cartões copiados'**
  String get cardsCopied;

  /// No description provided for @selectItem.
  ///
  /// In pt, this message translates to:
  /// **'Selecionar'**
  String get selectItem;

  /// No description provided for @selectEvery.
  ///
  /// In pt, this message translates to:
  /// **'Selecionar todos'**
  String get selectEvery;

  /// No description provided for @clearSelected.
  ///
  /// In pt, this message translates to:
  /// **'Limpar seleção'**
  String get clearSelected;

  /// No description provided for @onlyDecks.
  ///
  /// In pt, this message translates to:
  /// **'Disponível apenas para decks'**
  String get onlyDecks;

  /// No description provided for @simpleCard.
  ///
  /// In pt, this message translates to:
  /// **'Cartão simples'**
  String get simpleCard;

  /// No description provided for @fieldCard.
  ///
  /// In pt, this message translates to:
  /// **'Cartão com campos'**
  String get fieldCard;

  /// No description provided for @newestFirst.
  ///
  /// In pt, this message translates to:
  /// **'Mais recentes primeiro'**
  String get newestFirst;

  /// No description provided for @previewLabel.
  ///
  /// In pt, this message translates to:
  /// **'Prévia'**
  String get previewLabel;

  /// No description provided for @captureFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível capturar a mídia. Verifique as permissões do navegador.'**
  String get captureFailed;

  /// No description provided for @inlineImage.
  ///
  /// In pt, this message translates to:
  /// **'Imagem no texto'**
  String get inlineImage;

  /// No description provided for @clearColor.
  ///
  /// In pt, this message translates to:
  /// **'Remover cor'**
  String get clearColor;

  /// No description provided for @studyPause.
  ///
  /// In pt, this message translates to:
  /// **'Pausar'**
  String get studyPause;

  /// No description provided for @studyPaused.
  ///
  /// In pt, this message translates to:
  /// **'Sessão pausada'**
  String get studyPaused;

  /// No description provided for @studyResume.
  ///
  /// In pt, this message translates to:
  /// **'Retomar'**
  String get studyResume;

  /// No description provided for @cardDetails.
  ///
  /// In pt, this message translates to:
  /// **'Informações do cartão'**
  String get cardDetails;

  /// No description provided for @hideAnswer.
  ///
  /// In pt, this message translates to:
  /// **'Ocultar resposta'**
  String get hideAnswer;

  /// No description provided for @perAnswer.
  ///
  /// In pt, this message translates to:
  /// **'por resposta'**
  String get perAnswer;

  /// No description provided for @rateApp.
  ///
  /// In pt, this message translates to:
  /// **'Avaliar o ReadCon no GitHub'**
  String get rateApp;

  /// No description provided for @dismissInvite.
  ///
  /// In pt, this message translates to:
  /// **'Dispensar'**
  String get dismissInvite;

  /// No description provided for @weekly.
  ///
  /// In pt, this message translates to:
  /// **'Últimos 7 dias'**
  String get weekly;

  /// No description provided for @reviewsMetric.
  ///
  /// In pt, this message translates to:
  /// **'Revisões'**
  String get reviewsMetric;

  /// No description provided for @minutesMetric.
  ///
  /// In pt, this message translates to:
  /// **'Minutos'**
  String get minutesMetric;

  /// No description provided for @retentionMetric.
  ///
  /// In pt, this message translates to:
  /// **'Retenção'**
  String get retentionMetric;

  /// No description provided for @streakMetric.
  ///
  /// In pt, this message translates to:
  /// **'Dias seguidos'**
  String get streakMetric;

  /// No description provided for @forecastTitle.
  ///
  /// In pt, this message translates to:
  /// **'Próximos 30 dias'**
  String get forecastTitle;

  /// No description provided for @forecastHelp.
  ///
  /// In pt, this message translates to:
  /// **'Hoje inclui atrasados. Cartões novos e suspensos ficam de fora.'**
  String get forecastHelp;

  /// No description provided for @awardsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Conquistas'**
  String get awardsTitle;

  /// No description provided for @weeklyHelp.
  ///
  /// In pt, this message translates to:
  /// **'A retenção exclui a primeira apresentação. O traço indica ausência de dados.'**
  String get weeklyHelp;

  /// No description provided for @stabilityLabel.
  ///
  /// In pt, this message translates to:
  /// **'Estabilidade (dias)'**
  String get stabilityLabel;

  /// No description provided for @difficultyLabel.
  ///
  /// In pt, this message translates to:
  /// **'Dificuldade'**
  String get difficultyLabel;

  /// No description provided for @recallLabel.
  ///
  /// In pt, this message translates to:
  /// **'Probabilidade de lembrar'**
  String get recallLabel;

  /// No description provided for @firstRatingHint.
  ///
  /// In pt, this message translates to:
  /// **'A primeira nota inicia as estimativas.'**
  String get firstRatingHint;

  /// No description provided for @freshLabel.
  ///
  /// In pt, this message translates to:
  /// **'Novo'**
  String get freshLabel;

  /// No description provided for @todayLabel.
  ///
  /// In pt, this message translates to:
  /// **'Hoje'**
  String get todayLabel;

  /// No description provided for @fieldTitle.
  ///
  /// In pt, this message translates to:
  /// **'Campo'**
  String get fieldTitle;

  /// No description provided for @fieldText.
  ///
  /// In pt, this message translates to:
  /// **'Texto'**
  String get fieldText;

  /// No description provided for @fieldTts.
  ///
  /// In pt, this message translates to:
  /// **'Leitura em voz alta'**
  String get fieldTts;

  /// No description provided for @fieldImage.
  ///
  /// In pt, this message translates to:
  /// **'Imagem'**
  String get fieldImage;

  /// No description provided for @fieldAudio.
  ///
  /// In pt, this message translates to:
  /// **'Áudio'**
  String get fieldAudio;

  /// No description provided for @fieldBlank.
  ///
  /// In pt, this message translates to:
  /// **'Lacuna'**
  String get fieldBlank;

  /// No description provided for @fieldChoice.
  ///
  /// In pt, this message translates to:
  /// **'Múltipla escolha'**
  String get fieldChoice;

  /// No description provided for @editModel.
  ///
  /// In pt, this message translates to:
  /// **'Editar modelo'**
  String get editModel;

  /// No description provided for @fillCard.
  ///
  /// In pt, this message translates to:
  /// **'Preencher cartão'**
  String get fillCard;

  /// No description provided for @optionalField.
  ///
  /// In pt, this message translates to:
  /// **'Opcional'**
  String get optionalField;

  /// No description provided for @fieldRequired.
  ///
  /// In pt, this message translates to:
  /// **'Preencha este campo'**
  String get fieldRequired;

  /// No description provided for @fieldNameError.
  ///
  /// In pt, this message translates to:
  /// **'Use um nome exclusivo sem @ nem chaves.'**
  String get fieldNameError;

  /// No description provided for @removeField.
  ///
  /// In pt, this message translates to:
  /// **'Remover campo'**
  String get removeField;

  /// No description provided for @changeField.
  ///
  /// In pt, this message translates to:
  /// **'Descartar o conteúdo deste campo?'**
  String get changeField;

  /// No description provided for @chooseMedia.
  ///
  /// In pt, this message translates to:
  /// **'Escolher arquivo'**
  String get chooseMedia;

  /// No description provided for @ttsHint.
  ///
  /// In pt, this message translates to:
  /// **'Lido ao revelar a resposta. Ajuste a voz em Configurar estudo.'**
  String get ttsHint;

  /// No description provided for @choiceHint.
  ///
  /// In pt, this message translates to:
  /// **'Resposta correta primeiro. Separe as opções com uma barra vertical.'**
  String get choiceHint;

  /// No description provided for @alsoReverse.
  ///
  /// In pt, this message translates to:
  /// **'Gerar também o inverso'**
  String get alsoReverse;

  /// No description provided for @reverseLocked.
  ///
  /// In pt, this message translates to:
  /// **'Disponível apenas na criação do cartão.'**
  String get reverseLocked;

  /// No description provided for @unknownField.
  ///
  /// In pt, this message translates to:
  /// **'Campo desconhecido no modelo'**
  String get unknownField;

  /// No description provided for @missingField.
  ///
  /// In pt, this message translates to:
  /// **'Confira os nomes e valores dos campos obrigatórios.'**
  String get missingField;

  /// No description provided for @missingMedia.
  ///
  /// In pt, this message translates to:
  /// **'Escolha a mídia do campo'**
  String get missingMedia;

  /// No description provided for @exerciseReverse.
  ///
  /// In pt, this message translates to:
  /// **'Desative o inverso para exercícios'**
  String get exerciseReverse;

  /// No description provided for @differentOptions.
  ///
  /// In pt, this message translates to:
  /// **'Separe opções distintas com uma barra vertical.'**
  String get differentOptions;

  /// No description provided for @markCaption.
  ///
  /// In pt, this message translates to:
  /// **'Escreva a legenda da marcação'**
  String get markCaption;

  /// No description provided for @fillTemplates.
  ///
  /// In pt, this message translates to:
  /// **'Preencha os dois modelos'**
  String get fillTemplates;

  /// No description provided for @clozeFront.
  ///
  /// In pt, this message translates to:
  /// **'Coloque o cloze na frente e desative o inverso'**
  String get clozeFront;

  /// No description provided for @termName.
  ///
  /// In pt, this message translates to:
  /// **'Termo'**
  String get termName;

  /// No description provided for @meaningName.
  ///
  /// In pt, this message translates to:
  /// **'Significado'**
  String get meaningName;

  /// No description provided for @exampleName.
  ///
  /// In pt, this message translates to:
  /// **'Exemplo'**
  String get exampleName;

  /// No description provided for @saveReviewName.
  ///
  /// In pt, this message translates to:
  /// **'Salvar revisão'**
  String get saveReviewName;

  /// No description provided for @reviewName.
  ///
  /// In pt, this message translates to:
  /// **'Nome da revisão'**
  String get reviewName;

  /// No description provided for @uniqueReview.
  ///
  /// In pt, this message translates to:
  /// **'Escolha um nome novo.'**
  String get uniqueReview;

  /// No description provided for @reviewDeleted.
  ///
  /// In pt, this message translates to:
  /// **'Revisão excluída'**
  String get reviewDeleted;

  /// No description provided for @coursePlans.
  ///
  /// In pt, this message translates to:
  /// **'Planos de estudo e cursos'**
  String get coursePlans;

  /// No description provided for @courseHint.
  ///
  /// In pt, this message translates to:
  /// **'Estude todos os cartões ativos da seção, mesmo antes do vencimento. Cada nota atualiza o agendamento.'**
  String get courseHint;

  /// No description provided for @createCourseLabel.
  ///
  /// In pt, this message translates to:
  /// **'Novo curso'**
  String get createCourseLabel;

  /// No description provided for @tagList.
  ///
  /// In pt, this message translates to:
  /// **'Qualquer tag (separe por vírgulas)'**
  String get tagList;

  /// No description provided for @studyAction.
  ///
  /// In pt, this message translates to:
  /// **'Revisar'**
  String get studyAction;

  /// No description provided for @courseDone.
  ///
  /// In pt, this message translates to:
  /// **'Concluído'**
  String get courseDone;

  /// No description provided for @courseSections.
  ///
  /// In pt, this message translates to:
  /// **'Seções concluídas'**
  String get courseSections;

  /// No description provided for @missingDeck.
  ///
  /// In pt, this message translates to:
  /// **'Deck ausente'**
  String get missingDeck;

  /// No description provided for @sectionEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Seção sem cartões disponíveis. Verifique o deck e a tag.'**
  String get sectionEmpty;

  /// No description provided for @catalogRemoved.
  ///
  /// In pt, this message translates to:
  /// **'Catálogo removido'**
  String get catalogRemoved;

  /// No description provided for @readingSample.
  ///
  /// In pt, this message translates to:
  /// **'Uma boa leitura começa com uma página confortável para os olhos.'**
  String get readingSample;

  /// No description provided for @slateSwatch.
  ///
  /// In pt, this message translates to:
  /// **'Cinza azulado'**
  String get slateSwatch;

  /// No description provided for @indigoSwatch.
  ///
  /// In pt, this message translates to:
  /// **'Índigo'**
  String get indigoSwatch;

  /// No description provided for @originalColor.
  ///
  /// In pt, this message translates to:
  /// **'Cor anterior'**
  String get originalColor;

  /// No description provided for @catalogSaveFailure.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível salvar os catálogos.'**
  String get catalogSaveFailure;

  /// No description provided for @importAnkiShort.
  ///
  /// In pt, this message translates to:
  /// **'Importar do Anki'**
  String get importAnkiShort;

  /// No description provided for @swipeLabel.
  ///
  /// In pt, this message translates to:
  /// **'Deslize'**
  String get swipeLabel;

  /// No description provided for @listenAgain.
  ///
  /// In pt, this message translates to:
  /// **'Ouvir novamente'**
  String get listenAgain;

  /// No description provided for @editorCode.
  ///
  /// In pt, this message translates to:
  /// **'Código'**
  String get editorCode;

  /// No description provided for @editorBold.
  ///
  /// In pt, this message translates to:
  /// **'Negrito'**
  String get editorBold;

  /// No description provided for @editorItalic.
  ///
  /// In pt, this message translates to:
  /// **'Itálico'**
  String get editorItalic;

  /// No description provided for @editorList.
  ///
  /// In pt, this message translates to:
  /// **'Lista'**
  String get editorList;

  /// No description provided for @editorNumbered.
  ///
  /// In pt, this message translates to:
  /// **'Lista numerada'**
  String get editorNumbered;

  /// No description provided for @editorCamera.
  ///
  /// In pt, this message translates to:
  /// **'Tirar foto'**
  String get editorCamera;

  /// No description provided for @editorMic.
  ///
  /// In pt, this message translates to:
  /// **'Gravar áudio'**
  String get editorMic;

  /// No description provided for @firstStudyTitle.
  ///
  /// In pt, this message translates to:
  /// **'Primeira revisão'**
  String get firstStudyTitle;

  /// No description provided for @firstStudyHelp.
  ///
  /// In pt, this message translates to:
  /// **'Toque para revelar a resposta. Use os botões para dar uma nota ou deslize na direção indicada na tela. Volte à mesma revisão para continuar de onde parou.'**
  String get firstStudyHelp;

  /// No description provided for @startSession.
  ///
  /// In pt, this message translates to:
  /// **'Começar'**
  String get startSession;

  /// No description provided for @customUnit.
  ///
  /// In pt, this message translates to:
  /// **'un.'**
  String get customUnit;

  /// No description provided for @pointsUnit.
  ///
  /// In pt, this message translates to:
  /// **'pt'**
  String get pointsUnit;

  /// No description provided for @unitName.
  ///
  /// In pt, this message translates to:
  /// **'Unidade'**
  String get unitName;

  /// No description provided for @scaleAll.
  ///
  /// In pt, this message translates to:
  /// **'Aplicar a todas as páginas'**
  String get scaleAll;

  /// No description provided for @clearScale.
  ///
  /// In pt, this message translates to:
  /// **'Remover calibração'**
  String get clearScale;

  /// No description provided for @pdfMeasureOnly.
  ///
  /// In pt, this message translates to:
  /// **'Medições disponíveis apenas em PDF'**
  String get pdfMeasureOnly;

  /// No description provided for @calibratedScale.
  ///
  /// In pt, this message translates to:
  /// **'Escala calibrada'**
  String get calibratedScale;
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
