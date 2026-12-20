// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appearanceSettings => 'Personalizar aparência';

  @override
  String get appTheme => 'Tema do aplicativo';

  @override
  String get followSystem => 'Seguir sistema';

  @override
  String get lightTheme => 'Claro';

  @override
  String get darkTheme => 'Escuro';

  @override
  String get interfaceLanguage => 'Idioma da interface';

  @override
  String get systemLanguage => 'Idioma do dispositivo';

  @override
  String get portuguese => 'Português';

  @override
  String get english => 'Inglês';

  @override
  String get readerAppearance => 'Aparência da leitura';

  @override
  String get readerPageFlow => 'Modo de navegação';

  @override
  String get readerPageFlowAutomatic => 'Automático';

  @override
  String get readerPageFlowVertical => 'Rolagem vertical contínua';

  @override
  String get readerPageFlowHorizontal => 'Passar páginas na horizontal';

  @override
  String get previousPage => 'Página anterior';

  @override
  String get nextPage => 'Próxima página';

  @override
  String get jumpToPage => 'Ir para a página';

  @override
  String get goToPage => 'Ir';

  @override
  String get pageNumber => 'Número da página';

  @override
  String pageNumberRangeError(int total) {
    return 'Digite um número entre 1 e $total.';
  }

  @override
  String readerPageIndicator(int current, int total) {
    return 'Página $current de $total';
  }

  @override
  String pdfTextSelectionError(Object error) {
    return 'Não foi possível ler o texto selecionado: $error';
  }

  @override
  String feedbackSendFailedStatus(int status) {
    return 'Não foi possível enviar o feedback (HTTP $status). Verifique o serviço e tente novamente.';
  }

  @override
  String get fontFamily => 'Fonte';

  @override
  String get systemFont => 'Padrão';

  @override
  String get serifFont => 'Serifada';

  @override
  String get sansSerifFont => 'Sem serifa';

  @override
  String get monospaceFont => 'Monoespaçada';

  @override
  String get fontSize => 'Tamanho do texto';

  @override
  String get rotation => 'Rotação';

  @override
  String get lineSpacing => 'Espaçamento entre linhas';

  @override
  String get pageBackground => 'Fundo da página';

  @override
  String get paperBackground => 'Papel claro';

  @override
  String get sepiaBackground => 'Sépia';

  @override
  String get mintBackground => 'Verde suave';

  @override
  String get blueBackground => 'Azul suave';

  @override
  String get nightBackground => 'Noturno';

  @override
  String get accentColor => 'Cor de destaque';

  @override
  String get favoriteTools => 'Atalhos da barra de ferramentas';

  @override
  String get markupTools => 'Ferramentas de marcação';

  @override
  String get markupStrokeWidth => 'Espessura do traço';

  @override
  String get stylusButtonTool => 'Ação do botão da caneta';

  @override
  String get clearAllMarkupsConfirmation =>
      'Isso apagará todas as marcações, desenhos, textos e imagens inseridos neste livro. Favoritos e notas de áudio serão preservados.';

  @override
  String get favoriteToolsHint => 'Arraste para reordenar ou remova um atalho.';

  @override
  String get addFavoriteTool => 'Adicionar atalho';

  @override
  String get removeFavoriteTool => 'Remover atalho';

  @override
  String get noFavoriteTools => 'Nenhum atalho selecionado.';

  @override
  String appearanceSaveError(Object error) {
    return 'Não foi possível salvar as preferências: $error';
  }

  @override
  String get searchInBook => 'Buscar no livro';

  @override
  String get wordOrPhrase => 'Palavra ou frase';

  @override
  String get search => 'Buscar';

  @override
  String get dictionaryLookup => 'Pesquisar termo no dicionário inglês';

  @override
  String get settings => 'Configurações';

  @override
  String get decreaseText => 'Diminuir texto';

  @override
  String get increaseText => 'Aumentar texto';

  @override
  String get inkAndSelection => 'Tinta e seleção';

  @override
  String get drawingAndShapes => 'Desenho e formas';

  @override
  String get textAndReview => 'Texto e revisão';

  @override
  String get externalSearch => 'Pesquisar com…';

  @override
  String get toolSearchWithGoogle => 'Pesquisar com o Google';

  @override
  String get toolSearchWithChatGpt => 'Pesquisar com o ChatGPT';

  @override
  String get insert => 'Inserir';

  @override
  String get measurementAndRedaction => 'Medição e tratamento';

  @override
  String get tools => 'Ferramentas';

  @override
  String get toolPickerTitle => 'Ferramentas de leitura e marcação';

  @override
  String get toolPickerHint => 'Toque em uma ferramenta para ativá-la.';

  @override
  String get browserPopupBlockedHint =>
      'Se a janela não abrir automaticamente, toque em Abrir para tentar novamente.';

  @override
  String get cancel => 'Cancelar';

  @override
  String get close => 'Fechar';

  @override
  String get lookupTerm => 'Pesquisar termo';

  @override
  String get englishTerm => 'Termo em inglês';

  @override
  String get termHint => 'Ex.: procurement';

  @override
  String get pdfLoading => 'O PDF ainda está sendo carregado.';

  @override
  String get bookHasNoText =>
      'Este arquivo não possui texto extraível. Em quadrinhos, use primeiro o OCR da página.';

  @override
  String get noSearchMatches => 'Nenhuma ocorrência encontrada.';

  @override
  String get markedTools => 'Marcações e textos salvos';

  @override
  String get readingTools => 'Ferramentas de leitura e marcação';

  @override
  String get searchAnnotations => 'Pesquisar todas as marcações e notas';

  @override
  String get statistics => 'Estatísticas';

  @override
  String get backupSyncUpdates => 'Cópias e sincronização';

  @override
  String get pwaInstall => 'Instalar ReadCon';

  @override
  String get pwaIntro =>
      'Abra sua biblioteca pela tela inicial e leia seus livros salvos mesmo sem internet.';

  @override
  String get pwaChromeIos =>
      'No Chrome, toque em Compartilhar à direita da barra de endereço.';

  @override
  String get pwaIos => 'Toque no botão Compartilhar do navegador.';

  @override
  String get pwaAdd => 'Role o menu e escolha Adicionar à Tela de Início.';

  @override
  String get pwaConfirm =>
      'Se aparecer a opção Abrir como App da Web, ative-a. Toque em Adicionar.';

  @override
  String get pwaIosFallback =>
      'Se a opção não aparecer, abra esta página no Safari e use Compartilhar.';

  @override
  String get pwaAndroid =>
      'Abra o menu do navegador e escolha Instalar aplicativo ou Adicionar à tela inicial.';

  @override
  String get pwaDesktop =>
      'Procure o ícone de instalação na barra de endereço ou a opção de instalar no menu do navegador. Se ela não aparecer, tente o Chrome ou o Edge.';

  @override
  String get pwaMac => 'No Safari, use Arquivo → Adicionar ao Dock.';

  @override
  String get pwaDownload => 'Baixando atualização…';

  @override
  String get pwaActivating => 'Aplicando atualização…';

  @override
  String get pwaTitle => 'Atualização do ReadCon';

  @override
  String get pwaRetry => 'Tentar novamente';

  @override
  String get pwaLater => 'Agora não';

  @override
  String get pwaFiles => 'arquivos';

  @override
  String get pwaInstalled => 'O ReadCon já está instalado.';

  @override
  String get checkingUpdates => 'Verificando atualizações…';

  @override
  String get checkUpdates => 'Verificar atualizações';

  @override
  String get exportCopy => 'Exportar cópia';

  @override
  String get restoreCopy => 'Restaurar cópia';

  @override
  String get driveDisconnect => 'Desconectar Google Drive neste dispositivo';

  @override
  String get oneDriveInterval => 'Intervalo do OneDrive';

  @override
  String get oneDriveDisconnect => 'Desconectar OneDrive neste dispositivo';

  @override
  String get oneDriveWorking => 'Sincronizando com o OneDrive';

  @override
  String get driveInterval => 'Intervalo do Google Drive';

  @override
  String get driveManualOnly => 'Somente manual';

  @override
  String get driveWorking => 'Sincronizando com o Google Drive';

  @override
  String get drivePending =>
      'Sincronização pendente. Toque para tentar de novo.';

  @override
  String get syncGoogleDrive => 'Sincronizar Google Drive';

  @override
  String get setDailyReminder => 'Definir lembrete diário';

  @override
  String get disableDailyReminder => 'Desativar lembrete';

  @override
  String get dailyGoal => 'Meta diária';

  @override
  String get library => 'Biblioteca';

  @override
  String get discover => 'Descobrir';

  @override
  String get import => 'Importar';

  @override
  String get nextChapterStarts => 'Seu próximo capítulo começa aqui.';

  @override
  String minutesAndGoal(Object minutes, Object goal) {
    return '$minutes min lidos hoje · Meta: $goal min';
  }

  @override
  String get searchLibrary => 'Buscar na biblioteca';

  @override
  String get myLibrary => 'Minha biblioteca';

  @override
  String bookCount(Object count) {
    return '$count livros';
  }

  @override
  String readProgress(Object extension, Object percent) {
    return '$extension · $percent% lido';
  }

  @override
  String get emptyShelf => 'Sua estante está esperando';

  @override
  String get supportedFormats =>
      'Importe EPUB, PDF, CBZ, TXT, Markdown ou HTML para começar.';

  @override
  String get chooseFiles => 'Escolher arquivos';

  @override
  String get annotationTools => 'Ferramentas de anotação';

  @override
  String get highlight => 'Grifar';

  @override
  String get write => 'Escrever';

  @override
  String get finishWriting => 'Concluir escrita';

  @override
  String get insertText => 'Inserir texto';

  @override
  String get cancelText => 'Cancelar texto';

  @override
  String get stopReading => 'Parar leitura';

  @override
  String get readSelectionOrPage => 'Ler seleção ou página';

  @override
  String get comicOcr => 'OCR da página do quadrinho';

  @override
  String get insertImagePdf => 'Inserir imagem no PDF';

  @override
  String get savedMarkups => 'Marcações e textos salvos';

  @override
  String get saveButton => 'Salvar';

  @override
  String get addButton => 'Adicionar';

  @override
  String get restoreButton => 'Restaurar';

  @override
  String get bookNoteKind => 'Nota do livro';

  @override
  String get highlighterNoteKind => 'Marca-texto';

  @override
  String get markupNoteKind => 'Nota da marcação';

  @override
  String get webReaderTitle => 'Leitor web';

  @override
  String get webReaderDescription =>
      'Salve artigos e capítulos como HTML para ler offline.';

  @override
  String get saveArticleByUrl => 'Salvar artigo por URL';

  @override
  String get opdsCatalogs => 'Catálogos OPDS';

  @override
  String get addCatalog => 'Adicionar catálogo';

  @override
  String get saveArticleTitle => 'Salvar artigo';

  @override
  String get articleSavedOffline => 'Artigo salvo para leitura offline.';

  @override
  String articleSaveError(Object error) {
    return 'Não foi possível salvar o artigo: $error';
  }

  @override
  String get addOpdsCatalogTitle => 'Adicionar catálogo OPDS';

  @override
  String get bookSingular => 'Livro';

  @override
  String booksCount(Object count) {
    return 'Livros · $count';
  }

  @override
  String catalogOpenError(Object error) {
    return 'Falha ao abrir o catálogo: $error';
  }

  @override
  String get bookSizeLimit => 'O livro excede o limite local de 8 MB.';

  @override
  String downloadBookError(Object error) {
    return 'Não foi possível baixar o livro: $error';
  }

  @override
  String get incompatibleBackupFile => 'Arquivo de cópia incompatível.';

  @override
  String get restoreLibraryTitle => 'Restaurar biblioteca?';

  @override
  String restoreLibraryDescription(Object count) {
    return 'A cópia contém $count livros, marcações e notas de áudio incluídas. Ela substituirá a biblioteca atual.';
  }

  @override
  String restoreError(Object error) {
    return 'Não foi possível restaurar: $error';
  }

  @override
  String get dailyReadingGoalTitle => 'Meta diária de leitura';

  @override
  String get readingStatisticsTitle => 'Estatísticas de leitura';

  @override
  String currentStreakSingle(Object count) {
    return 'Sequência atual: $count dia';
  }

  @override
  String currentStreakPlural(Object count) {
    return 'Sequência atual: $count dias';
  }

  @override
  String readingDaysCount(Object count) {
    return 'Dias com leitura: $count';
  }

  @override
  String libraryBooksCount(Object count) {
    return 'Livros na biblioteca: $count';
  }

  @override
  String get readingTimeExplanation =>
      'O tempo é contado enquanto um livro está aberto.';

  @override
  String get searchMarkupsTitle => 'Pesquisar marcações e notas';

  @override
  String get searchAllBooksHint => 'Digite para pesquisar em todos os livros.';

  @override
  String get noMarkupResults => 'Nenhuma marcação ou nota encontrada.';

  @override
  String get driveSettingsChanged =>
      'A configuração interna do Google Drive mudou. Reinicie o ReadCon.';

  @override
  String get driveWebClientMissing =>
      'A sincronização Web requer GOOGLE_OAUTH_WEB_CLIENT_ID nas variáveis do repositório.';

  @override
  String get authWindowClosed =>
      'A tela do ReadCon foi fechada durante a autenticação.';

  @override
  String get driveTapToAuthorize =>
      'Toque em “Sincronizar Google Drive” e selecione sua conta Google.';

  @override
  String get driveAuthorizationExpired =>
      'A autorização do Google Drive precisa ser renovada. Toque em “Sincronizar Google Drive”.';

  @override
  String get driveAuthorizationCanceled =>
      'A autorização do Google Drive foi cancelada.';

  @override
  String get driveBackupPermission =>
      'Permita que o ReadCon acesse somente a pasta privada de backups do aplicativo.';

  @override
  String driveAuthorizationError(Object error) {
    return 'Não foi possível autorizar o Drive: $error';
  }

  @override
  String driveUploadInitError(Object error) {
    return 'Não foi possível iniciar o envio ao Google Drive: $error';
  }

  @override
  String get driveTransferUrlMissing =>
      'O Google Drive não retornou o endereço da transferência.';

  @override
  String get syncConflictTitle => 'Duas versões foram alteradas';

  @override
  String get syncConflictDescription =>
      'Qual versão da biblioteca você quer manter?';

  @override
  String get syncLocalVersion => 'Neste dispositivo';

  @override
  String get syncUnknownTime => 'Data e hora indisponíveis';

  @override
  String get syncReplaceLocal =>
      'A versão da nuvem substituirá a biblioteca neste dispositivo. Essa ação é irreversível.';

  @override
  String get syncReplaceCloud =>
      'A biblioteca deste dispositivo substituirá a versão na nuvem. Essa ação é irreversível.';

  @override
  String get syncConfirm => 'Confirmar substituição';

  @override
  String get useLocalLibrary => 'Usar biblioteca local';

  @override
  String get driveAlreadySynced =>
      'Google Drive e biblioteca já estão sincronizados.';

  @override
  String get invalidDriveBackupId =>
      'O arquivo de backup do Google Drive não possui um identificador válido.';

  @override
  String driveDownloadError(Object error) {
    return 'Falha ao baixar a cópia do Google Drive: $error';
  }

  @override
  String get driveBackupIncompatible =>
      'A cópia do Google Drive não é compatível com esta versão do ReadCon.';

  @override
  String get driveLibraryDownloaded => 'Biblioteca baixada do Google Drive.';

  @override
  String get driveLibraryUploaded => 'Biblioteca enviada ao Google Drive.';

  @override
  String driveSyncError(Object error) {
    return 'Não foi possível sincronizar com o Google Drive: $error';
  }

  @override
  String get removeFromLibraryTitle => 'Remover da biblioteca';

  @override
  String get bookAnnotationsTitle => 'Anotações e destaques';

  @override
  String get bookNotesTitle => 'Notas do livro';

  @override
  String get noteInputHint => 'Guarde uma citação, destaque ou nota…';

  @override
  String get conversionNoText =>
      'O arquivo não contém texto que possa ser convertido.';

  @override
  String conversionError(Object name, Object error) {
    return 'Não foi possível converter $name: $error';
  }

  @override
  String get stylusModeEnabled =>
      'Modo Caneta ativado. Escreva com a caneta e navegue com o dedo.';

  @override
  String get stylusModeDisabled => 'Modo Caneta desativado.';

  @override
  String get textInsertionTapHint =>
      'Toque no local da página em que deseja inserir o texto.';

  @override
  String get textInsertionDisabled => 'Inserção de texto desativada.';

  @override
  String undoStrokeError(Object error) {
    return 'Não foi possível desfazer o traço: $error';
  }

  @override
  String saveHandwritingError(Object error) {
    return 'Não foi possível salvar a escrita: $error';
  }

  @override
  String saveBookmarkError(Object error) {
    return 'Não foi possível salvar o marcador: $error';
  }

  @override
  String bookmarkAdded(Object page) {
    return 'Marcador adicionado à página $page.';
  }

  @override
  String get imageOnlyPdf =>
      'A inserção de imagem está disponível em páginas PDF.';

  @override
  String get freehandWriting => 'Escrever à mão livre';

  @override
  String get undoLastStroke => 'Desfazer último traço';

  @override
  String get readAloud => 'Ler em voz alta';

  @override
  String get voiceSpeed => 'Velocidade da voz';

  @override
  String get readingTimer => 'Temporizador de leitura';

  @override
  String get bookAnnotation => 'Anotação do livro';

  @override
  String get insertTextPageTitle => 'Inserir texto na página';

  @override
  String get insertTextHint => 'Digite o texto que deseja inserir';

  @override
  String get editInsertedTextTitle => 'Editar texto';

  @override
  String get flashcardAdded => 'Flashcard adicionado ao livro.';

  @override
  String get dictionarySearchPrompt =>
      'Pesquise uma palavra ou expressão curta.';

  @override
  String get dictionaryEnglishInputInvalid =>
      'Informe um termo em inglês usando letras, espaços ou hífen.';

  @override
  String get dictionaryNoDefinitionFound =>
      'Nenhuma definição foi encontrada no dicionário inglês. Verifique a grafia ou tente pesquisar uma palavra isolada.';

  @override
  String get dictionaryNoDefinitionForTerm =>
      'Nenhuma definição disponível para este termo.';

  @override
  String dictionaryTitle(Object query) {
    return 'Dicionário inglês · $query';
  }

  @override
  String get dictionarySource => 'Fonte: Free Dictionary API';

  @override
  String dictionaryLookupError(Object error) {
    return 'Não foi possível consultar o dicionário. Verifique a conexão com a internet. ($error)';
  }

  @override
  String get pageTextLanguage => 'Idioma do texto da página';

  @override
  String get languageLatin => 'Latino (português e inglês)';

  @override
  String get languageChinese => 'Chinês';

  @override
  String get languageJapanese => 'Japonês';

  @override
  String get languageDevanagari => 'Devanágari';

  @override
  String get recognizedTextTitle => 'Texto reconhecido';

  @override
  String get noTextRecognized => 'Nenhum texto reconhecido nesta página.';

  @override
  String ocrPageError(Object error) {
    return 'Não consegui reconhecer esta página: $error';
  }

  @override
  String get noSavedAnnotations =>
      'Ainda não há marcações, escrita ou marcadores salvos.';

  @override
  String get deleteSavedMarkupTooltip => 'Excluir marcação salva';

  @override
  String markupPageLabel(Object page) {
    return 'Marcação · página $page';
  }

  @override
  String audioNotePageLabel(Object page) {
    return 'Nota de áudio · página $page';
  }

  @override
  String bookmarkPageLabel(Object page) {
    return 'Marcador · página $page';
  }

  @override
  String handwritingPageLabel(Object page) {
    return 'Página $page';
  }

  @override
  String insertedTextPageLabel(Object page) {
    return 'Texto inserido · página $page';
  }

  @override
  String get deleteHandwritingTooltip => 'Excluir escrita salva';

  @override
  String get deleteInsertedTextTooltip => 'Excluir texto salvo';

  @override
  String get playAudioNoteTooltip => 'Reproduzir nota de áudio';

  @override
  String get ocrForReadAloudHint =>
      'Execute o OCR da página para disponibilizar o texto para leitura em voz alta.';

  @override
  String get noReadableTextFound =>
      'Não foi encontrado texto legível nesta página ou documento.';

  @override
  String startReadAloudError(Object error) {
    return 'Não foi possível iniciar a leitura em voz alta: $error';
  }

  @override
  String get readAloudSpeedTitle => 'Velocidade da leitura em voz alta';

  @override
  String get stopVoiceAfter => 'Parar a voz após';

  @override
  String voiceStopsInMinutes(Object minutes) {
    return 'A voz vai parar em $minutes minutos.';
  }

  @override
  String occurrenceCounter(Object current, Object count) {
    return '$current de $count ocorrências';
  }

  @override
  String get previousOccurrence => 'Ocorrência anterior';

  @override
  String get nextOccurrence => 'Próxima ocorrência';

  @override
  String get closeSearchTooltip => 'Fechar pesquisa';

  @override
  String get hyperlinkAddress => 'Endereço do hiperlink';

  @override
  String get enterContent => 'Digite o conteúdo';

  @override
  String get invalidHttpAddress => 'Informe um endereço HTTP ou HTTPS válido.';

  @override
  String get redactionPdfOnly =>
      'A redação segura está disponível somente em PDFs.';

  @override
  String get redactionRegionTooSmall => 'Desenhe uma região de redação maior.';

  @override
  String get redactionWarning =>
      'O conteúdo da região desta página será removido e uma nova cópia do PDF será exportada. Ocorrências em outras páginas, metadados e anexos não são removidos automaticamente. Revise a cópia antes de compartilhá-la; o livro original não será alterado.';

  @override
  String get redactAndExportCopy => 'Redigir e exportar cópia';

  @override
  String get drawLineToCalibrate => 'Desenhe uma linha para calibrar a página.';

  @override
  String get calibratePageScale => 'Calibrar escala da página';

  @override
  String get realDistance => 'Distância real';

  @override
  String get positiveDistanceRequired => 'Informe uma distância real positiva.';

  @override
  String calibrationSaveError(Object error) {
    return 'Não foi possível salvar a calibração: $error';
  }

  @override
  String get openButton => 'Abrir';

  @override
  String get deleteButton => 'Excluir';

  @override
  String get openHyperlinkError => 'Não foi possível abrir o hiperlink.';

  @override
  String openHyperlinkErrorDetails(Object error) {
    return 'Não foi possível abrir o hiperlink: $error';
  }

  @override
  String deleteStrokeError(Object error) {
    return 'Não foi possível apagar o traço: $error';
  }

  @override
  String removeMarkupError(Object error) {
    return 'Não foi possível remover a marcação: $error';
  }

  @override
  String saveMarkupError(Object error) {
    return 'Não foi possível salvar a marcação: $error';
  }

  @override
  String get markupProperties => 'Propriedades da marcação';

  @override
  String get contentLabel => 'Conteúdo';

  @override
  String saveMarkupPropertiesError(Object error) {
    return 'Não foi possível salvar as propriedades: $error';
  }

  @override
  String get redactionExportCanceled =>
      'Exportação cancelada; o PDF original permanece intacto.';

  @override
  String redactedCopySaved(Object count) {
    return 'Cópia redigida salva. Elementos removidos ou modificados: $count.';
  }

  @override
  String get selectRealPdfText =>
      'Selecione texto real na página do PDF primeiro.';

  @override
  String applyMarkupError(Object error) {
    return 'Não foi possível aplicar a marcação: $error';
  }

  @override
  String get noTextMarkupsThisPage => 'Não há marcações de texto nesta página.';

  @override
  String clearMarkupsError(Object error) {
    return 'Não foi possível limpar as marcações: $error';
  }

  @override
  String get chooseHighlighterColor => 'Escolha a cor do marca-texto';

  @override
  String get saveHighlighterTitle => 'Salvar marca-texto';

  @override
  String applyRedactionError(Object error) {
    return 'Não foi possível aplicar a redação segura: $error';
  }

  @override
  String audioNotesPageTitle(Object page) {
    return 'Notas de áudio · página $page';
  }

  @override
  String get audioNotesDriveSync =>
      'Sincronizadas pelo Google Drive nos seus dispositivos.';

  @override
  String get noAudioNotesHere => 'Nenhuma nota de áudio nesta página.';

  @override
  String get playButton => 'Reproduzir';

  @override
  String get deleteAudioNoteTooltip => 'Excluir nota de áudio';

  @override
  String get stopAndSaveAudio => 'Parar e salvar';

  @override
  String get recordAudioNote => 'Gravar nota';

  @override
  String get cancelAudioRecording => 'Cancelar gravação';

  @override
  String get microphonePermissionDenied =>
      'A permissão de microfone não foi concedida.';

  @override
  String startAudioRecordingError(Object error) {
    return 'Não foi possível iniciar a gravação: $error';
  }

  @override
  String get audioRecordingNoFile =>
      'A gravação não produziu um arquivo de áudio.';

  @override
  String get audioRecordingSizeLimit =>
      'A gravação está vazia ou excede o limite de 6 MB.';

  @override
  String audioNoteName(Object count) {
    return 'Nota de áudio $count';
  }

  @override
  String get audioNoteSaved => 'Nota de áudio salva.';

  @override
  String saveAudioRecordingError(Object error) {
    return 'Não foi possível salvar a gravação: $error';
  }

  @override
  String playAudioError(Object error) {
    return 'Não foi possível reproduzir o áudio: $error';
  }

  @override
  String deleteAudioNoteError(Object error) {
    return 'Não foi possível excluir a nota de áudio: $error';
  }

  @override
  String get snapshotPageNotReady =>
      'A página ainda não está pronta para captura.';

  @override
  String get snapshotImageGenerationError =>
      'Não foi possível gerar a imagem da página.';

  @override
  String get snapshotSaved => 'Captura da página salva.';

  @override
  String snapshotError(Object error) {
    return 'Não foi possível capturar a página: $error';
  }

  @override
  String get renderHandwritingError => 'Falha ao renderizar a escrita.';

  @override
  String get renderInsertedTextError => 'Falha ao renderizar o texto inserido.';

  @override
  String get renderMarkupError => 'Falha ao renderizar as marcações.';

  @override
  String get renderHighlightError => 'Falha ao renderizar o destaque.';

  @override
  String openImageError(Object error) {
    return 'Não foi possível abrir a imagem: $error';
  }

  @override
  String insertImagePageTitle(Object page) {
    return 'Inserir imagem · página $page';
  }

  @override
  String get imageCenteringHelp =>
      'A imagem será centralizada na página. Informe a largura em pontos; a proporção original será mantida.';

  @override
  String get validImageWidth =>
      'Informe uma largura válida, menor ou igual à largura da página.';

  @override
  String get imageTooLarge =>
      'A imagem é maior que a página. Reduza a largura.';

  @override
  String insertImageError(Object error) {
    return 'Não foi possível inserir a imagem: $error';
  }

  @override
  String flashcardsTitle(Object book) {
    return 'Flashcards · $book';
  }

  @override
  String get firstFlashcardHint =>
      'No leitor, selecione um trecho e toque em “Criar flashcard”. O trecho será a resposta; escreva uma pergunta para a frente do cartão.';

  @override
  String get flashcardLibraryTitle => 'Flashcards';

  @override
  String get flashcardLibraryEmpty =>
      'Ainda não há flashcards. No leitor, selecione um trecho e toque em “Criar flashcard”.';

  @override
  String get flashcardCreateButton => 'Criar flashcard';

  @override
  String get flashcardCreationHint =>
      'A pergunta fica na frente do cartão e a resposta no verso. O trecho selecionado aparece como resposta.';

  @override
  String get decksTitle => 'Decks';

  @override
  String get createFlashcardDeck => 'Criar deck';

  @override
  String get editFlashcardDeck => 'Editar deck';

  @override
  String get deleteFlashcardDeck => 'Excluir deck';

  @override
  String deleteFlashcardDeckConfirmation(Object deck, Object count) {
    return 'Excluir “$deck” e seus $count cartões?';
  }

  @override
  String get deckName => 'Nome do deck';

  @override
  String get deckDescription => 'Descrição';

  @override
  String get createButton => 'Criar';

  @override
  String get flashcardStudyOverview => 'Visão geral do estudo';

  @override
  String get dueCards => 'Vencidos';

  @override
  String get newCards => 'Novos';

  @override
  String get totalCards => 'Cartões';

  @override
  String get reviewsToday => 'Revisões hoje';

  @override
  String get searchFlashcards => 'Buscar cartões, decks ou etiquetas';

  @override
  String deckCount(Object count) {
    return '$count decks';
  }

  @override
  String deckCardCount(Object count) {
    return '$count cartões';
  }

  @override
  String get noFlashcardDecks =>
      'Nenhum deck ainda. Crie um deck para começar.';

  @override
  String get noMatchingFlashcards =>
      'Nenhum cartão ou deck corresponde à busca.';

  @override
  String get noFlashcardsInDeck => 'Este deck ainda não tem cartões.';

  @override
  String reviewQueueCounts(Object due, Object newCount) {
    return '$due vencidos · $newCount novos';
  }

  @override
  String flashcardReviewsCount(Object count) {
    return 'Revisões concluídas: $count';
  }

  @override
  String get startReview => 'Estudar agora';

  @override
  String get showAnswer => 'Mostrar resposta';

  @override
  String get again => 'De novo';

  @override
  String get hard => 'Difícil';

  @override
  String get good => 'Bom';

  @override
  String get easy => 'Fácil';

  @override
  String flashcardSessionComplete(Object count) {
    return 'Sessão concluída: $count cartões revisados.';
  }

  @override
  String get noCardsToReview =>
      'Nenhum cartão vencido ou novo para estudar agora.';

  @override
  String get refreshReviewQueue => 'Atualizar fila';

  @override
  String cardReviewCount(Object count) {
    return '$count revisões';
  }

  @override
  String get suspendedCard => 'Suspenso';

  @override
  String get suspendCard => 'Suspender cartão';

  @override
  String get unsuspendCard => 'Reativar cartão';

  @override
  String get deleteFlashcard => 'Excluir cartão';

  @override
  String get addFlashcard => 'Adicionar cartão';

  @override
  String get editFlashcard => 'Editar cartão';

  @override
  String get cardTypeLabel => 'Tipo do cartão';

  @override
  String get basicCard => 'Básico';

  @override
  String get clozeCard => 'Omissão (cloze)';

  @override
  String get clozeSyntaxHelp =>
      'Use c1::resposta entre chaves duplas para ocultar o trecho durante a revisão.';

  @override
  String get tagsLabel => 'Etiquetas';

  @override
  String get tagsHint => 'Separe as etiquetas por vírgula';

  @override
  String get attachImage => 'Anexar imagem';

  @override
  String get cardTemplates => 'Modelos de cartão';

  @override
  String get templateTokensHelp =>
      'Use os tokens Front, Back, FrontSide e Tags entre chaves duplas.';

  @override
  String get frontTemplate => 'Modelo da frente';

  @override
  String get backTemplate => 'Modelo do verso';

  @override
  String get importAnkiText => 'Importar TSV/CSV do Anki';

  @override
  String get importAnkiPackage => 'Importar pacote Anki (.apkg)';

  @override
  String get importAnkiAllFiles => 'Importar Anki (todos os arquivos)';

  @override
  String get exportAnkiPackage => 'Exportar pacote Anki (.apkg)';

  @override
  String get exportFlashcards => 'Exportar coleção';

  @override
  String get importFlashcards => 'Importar coleção ReadCon';

  @override
  String importedFlashcards(Object count) {
    return '$count cartões importados.';
  }

  @override
  String flashcardSaveError(Object error) {
    return 'Não foi possível salvar os flashcards: $error';
  }

  @override
  String pdfZoomError(Object error) {
    return 'Não foi possível ajustar o zoom do PDF: $error';
  }

  @override
  String get pdfNotReady =>
      'O PDF ainda está carregando. Tente novamente em instantes.';

  @override
  String get answerLabel => 'Resposta';

  @override
  String get tapToRevealAnswer => 'Toque no cartão para ver a resposta';

  @override
  String get deleteFlashcardTooltip => 'Excluir cartão';

  @override
  String get nextFlashcard => 'Próximo';

  @override
  String get signInWithGoogle => 'Entrar com Google';

  @override
  String googleSignInError(Object error) {
    return 'Falha na autenticação Google: $error';
  }

  @override
  String get toolPen => 'Caneta';

  @override
  String get toolFreeHighlighter => 'Marca-texto livre';

  @override
  String get toolEraser => 'Borracha';

  @override
  String get toolLassoSelection => 'Seleção retangular';

  @override
  String get toolSelectText => 'Selecionar texto';

  @override
  String get toolEraseSelection => 'Apagar seleção';

  @override
  String get toolSelectMarkup => 'Selecionar marcação';

  @override
  String get toolMovePage => 'Mover página';

  @override
  String get toolLine => 'Linha';

  @override
  String get toolArrow => 'Seta';

  @override
  String get toolPolyline => 'Polilinha';

  @override
  String get toolRectangle => 'Retângulo';

  @override
  String get toolEllipse => 'Elipse';

  @override
  String get toolPolygon => 'Triângulo';

  @override
  String get toolCloud => 'Nuvem';

  @override
  String get toolLinearMeasure => 'Medida linear';

  @override
  String get toolLaserPointer => 'Ponteiro laser';

  @override
  String get toolInsertText => 'Inserir texto';

  @override
  String get toolCallout => 'Balão de texto';

  @override
  String get toolHighlightText => 'Realçar texto';

  @override
  String get toolUnderlineText => 'Sublinhar texto';

  @override
  String get toolWavyUnderline => 'Sublinhado ondulado';

  @override
  String get toolStrikethroughText => 'Tachar texto';

  @override
  String get toolClearTextMarkups => 'Limpar marcações de texto da página';

  @override
  String get documentOpenFailure => 'Não foi possível abrir este documento';

  @override
  String get redactedSuffix => 'redigido';

  @override
  String get toolNote => 'Nota';

  @override
  String get toolPin => 'Alfinete';

  @override
  String get toolMarkupLibrary => 'Biblioteca de marcações';

  @override
  String get toolInsertImage => 'Inserir imagem';

  @override
  String get toolHyperlink => 'Hiperlink';

  @override
  String get toolAudioNote => 'Nota de áudio';

  @override
  String get toolCapturePage => 'Capturar página';

  @override
  String get toolBookmark => 'Adicionar/remover marcador';

  @override
  String get toolSignature => 'Assinatura';

  @override
  String get toolStamp => 'Carimbo';

  @override
  String get toolCalibrateMeasurement => 'Calibrar medida';

  @override
  String get toolMeasureLength => 'Medir comprimento';

  @override
  String get toolMeasurePerimeter => 'Medir perímetro';

  @override
  String get toolMeasurePolyline => 'Medir polilinha';

  @override
  String get toolMeasureArea => 'Medir área';

  @override
  String get toolMeasureVolume => 'Medir volume';

  @override
  String get toolMeasureRectangleArea => 'Medir área do retângulo';

  @override
  String get toolRedactSafely => 'Redigir com segurança';

  @override
  String get pronunciation => 'Pronúncia';

  @override
  String insertTextError(Object error) {
    return 'Não foi possível inserir o texto: $error';
  }

  @override
  String editInsertedTextError(Object error) {
    return 'Não foi possível salvar as alterações no texto: $error';
  }

  @override
  String deleteMarkupError(Object error) {
    return 'Não foi possível excluir a marcação: $error';
  }

  @override
  String deleteHandwritingError(Object error) {
    return 'Não foi possível excluir a escrita: $error';
  }

  @override
  String deleteInsertedTextError(Object error) {
    return 'Não foi possível excluir o texto: $error';
  }

  @override
  String dictionaryResponseError(Object status) {
    return 'O dicionário respondeu com HTTP $status.';
  }

  @override
  String get notificationsPermissionHint =>
      'Permita notificações do ReadCon nas configurações do dispositivo.';

  @override
  String get reminderNotificationBody =>
      'Reserve alguns minutos para continuar sua leitura.';

  @override
  String get reminderChannelName => 'Lembretes de leitura';

  @override
  String get reminderChannelDescription =>
      'Lembrete diário da sua meta de leitura';

  @override
  String reminderSetConfirmation(Object time) {
    return 'Lembrete diário definido para $time.';
  }

  @override
  String reminderSetError(Object error) {
    return 'Não foi possível definir o lembrete: $error';
  }

  @override
  String get bookmarkRemoved => 'Marcador removido.';

  @override
  String get redactPermanently => 'Redigir permanentemente';

  @override
  String get calibrate => 'Calibrar';

  @override
  String get positiveDepthRequired => 'Informe uma profundidade positiva.';

  @override
  String applySecureRedactionError(Object error) {
    return 'Não foi possível aplicar a redação segura: $error';
  }

  @override
  String saveMarkupPdfError(Object error) {
    return 'Não foi possível gravar a marcação no PDF: $error';
  }

  @override
  String get imageWidthPoints => 'Largura (pt)';

  @override
  String get imageInsertedSavedPdf => 'Imagem inserida e salva no PDF.';

  @override
  String get invalidArticleUrl => 'Informe uma URL HTTP ou HTTPS.';

  @override
  String get createFlashcardFromSelection => 'Criar flashcard com o trecho';

  @override
  String get zoomIn => 'Aumentar zoom';

  @override
  String get zoomOut => 'Diminuir zoom';

  @override
  String normalSpeechSpeed(Object percent) {
    return '$percent% da velocidade normal';
  }

  @override
  String get volumeDepthTitle => 'Profundidade do volume';

  @override
  String get optionalNoteLabel => 'Nota opcional';

  @override
  String httpStatusError(Object status) {
    return 'O servidor respondeu com HTTP $status.';
  }

  @override
  String get minutesSuffix => 'minutos';

  @override
  String readingTimeRecorded(Object minutes) {
    return 'Tempo registrado: $minutes minutos';
  }

  @override
  String highlightsCount(Object count) {
    return 'Marca-textos: $count';
  }

  @override
  String flashcardsCount(Object count) {
    return 'Flashcards: $count';
  }

  @override
  String studyFlashcardsCount(Object count) {
    return 'Estudar flashcards ($count)';
  }

  @override
  String minutesValue(Object minutes) {
    return '$minutes minutos';
  }

  @override
  String scaleSaved(Object value) {
    return 'Escala salva: $value unidades.';
  }

  @override
  String get measurementDepthUnits => 'Profundidade (unidades)';

  @override
  String get optionalAnswerLabel => 'Resposta (opcional)';

  @override
  String repliesCount(Object count) {
    return '$count respostas';
  }

  @override
  String hyperlinkPrefix(Object url) {
    return 'Hiperlink: $url';
  }

  @override
  String selectedMarkup(Object kind) {
    return 'Selecionado: $kind';
  }

  @override
  String get authorLabel => 'Autor';

  @override
  String get colorLabel => 'Cor';

  @override
  String get selectColorTooltip => 'Selecionar cor';

  @override
  String get opacityLabel => 'Opacidade';

  @override
  String get newFlashcardTitle => 'Novo flashcard';

  @override
  String fileSizeLimit(Object name) {
    return '$name: limite local de 8 MB';
  }

  @override
  String get authorizeGoogleDrive => 'Autorizar Google Drive';

  @override
  String get authorizeAccess => 'Autorizar acesso';

  @override
  String get useGoogleDrive => 'Usar Google Drive';

  @override
  String get reminderDisabled => 'Lembrete desativado.';

  @override
  String get readingReminderTitle => 'Hora de ler';

  @override
  String get disableTimer => 'Desativar temporizador';

  @override
  String get timerDisabled => 'Temporizador desativado.';

  @override
  String get questionLabel => 'Pergunta';

  @override
  String get calculateButton => 'Calcular';

  @override
  String get decimalExample => 'Ex.: 2.5';

  @override
  String progressCounter(Object current, Object total) {
    return '$current de $total';
  }

  @override
  String get languageKorean => 'Coreano';

  @override
  String get playReading => 'Iniciar leitura';

  @override
  String get pauseReading => 'Pausar leitura';

  @override
  String get resumeReading => 'Retomar leitura';

  @override
  String get penFallback => 'Escrever também com toque e mouse';

  @override
  String get penDiagnostics => 'Diagnóstico da caneta';

  @override
  String get penDiagnosticsHint =>
      'Aproxime a ponta, mova no ar e faça um traço curto no quadro. Repita em B apertando o botão antes de tocar e solte depois de levantar a ponta.';

  @override
  String get penBaseline => 'A · Sem botão';

  @override
  String get penPressed => 'B · Com botão';

  @override
  String get penCopy => 'Copiar teste';

  @override
  String get penCopied => 'Teste copiado';

  @override
  String get penReset => 'Reiniciar teste';

  @override
  String get penSignals => 'Sinais observados';

  @override
  String get penCompare => 'Teste as duas etapas para comparar.';

  @override
  String get penDifference => 'Sinais só em B';

  @override
  String get penNoDifference => 'Nenhum sinal exclusivo de B até agora.';

  @override
  String get penManualCopy => 'Toque e segure para copiar o relatório.';

  @override
  String get stylusModeLabel => 'Modo Caneta';

  @override
  String get selectTextToHighlight =>
      'Selecione um trecho de texto para aplicar o marca-texto.';

  @override
  String saveHighlightError(Object error) {
    return 'Não foi possível salvar o marca-texto: $error';
  }

  @override
  String get insertedTextKind => 'Texto inserido';

  @override
  String get driveContactSupport =>
      'Não foi possível conectar ao Google Drive. Tente novamente. Se o problema continuar, envie um feedback pelo ReadCon.';

  @override
  String get checkForUpdates => 'Verificar atualizações';

  @override
  String get updateAvailable =>
      'Há uma atualização pronta. Use o botão Atualizar agora acima de Importar.';

  @override
  String get updateReady => 'Uma atualização do ReadCon está pronta.';

  @override
  String get updateNow => 'Atualizar agora';

  @override
  String get updateDownloading =>
      'Uma atualização foi encontrada e está sendo baixada. O aviso aparecerá quando estiver pronta.';

  @override
  String get alreadyUpToDate => 'O ReadCon já está atualizado.';

  @override
  String get updateCheckFailed =>
      'Não foi possível verificar atualizações agora. Tente novamente.';

  @override
  String get sendFeedback => 'Enviar feedback';

  @override
  String get feedbackTitle => 'Enviar feedback';

  @override
  String get feedbackCategory => 'Tipo de mensagem';

  @override
  String get feedbackBug => 'Relatar um problema';

  @override
  String get feedbackFeature => 'Sugerir uma funcionalidade';

  @override
  String get feedbackOther => 'Outro assunto';

  @override
  String get feedbackDescription => 'Comentário';

  @override
  String get feedbackDescriptionHint =>
      'Conte o que aconteceu ou o que gostaria de ver no ReadCon.';

  @override
  String get feedbackAddScreenshot => 'Adicionar captura de tela (opcional)';

  @override
  String get feedbackRemoveScreenshot => 'Remover imagem';

  @override
  String get feedbackPrivacyNotice =>
      'O relato, a imagem e informações técnicas do navegador/plataforma poderão ficar visíveis publicamente para acompanhamento do projeto. Não envie senhas, documentos ou informações pessoais.';

  @override
  String get feedbackSend => 'Enviar';

  @override
  String get feedbackSent =>
      'Feedback enviado. Obrigado por ajudar a melhorar o ReadCon!';

  @override
  String get feedbackUnavailable =>
      'O envio de feedback não está disponível no momento. Tente novamente mais tarde.';

  @override
  String get feedbackSendFailed =>
      'Não foi possível enviar o feedback. Verifique sua conexão e tente novamente.';

  @override
  String feedbackSendFailedDetails(String details) {
    return 'Não foi possível enviar o feedback. Detalhe: $details';
  }

  @override
  String get feedbackDescriptionRequired =>
      'Escreva um comentário com pelo menos 10 caracteres.';

  @override
  String get feedbackScreenshotTooLarge => 'A imagem deve ter no máximo 7 MB.';

  @override
  String get feedbackScreenshotUnsupported =>
      'Use uma imagem PNG, JPG ou WebP.';

  @override
  String get oneDriveSync => 'Sincronizar OneDrive';

  @override
  String get oneDriveClientMissing =>
      'A sincronização Web requer MICROSOFT_OAUTH_WEB_CLIENT_ID nas variáveis do repositório.';

  @override
  String get oneDriveLoginRequired =>
      'Entre com sua conta Microsoft para sincronizar o OneDrive.';

  @override
  String get oneDriveAuthorizationExpired =>
      'A autorização do OneDrive precisa ser renovada. Toque em “Sincronizar OneDrive”.';

  @override
  String get oneDriveAlreadySynced =>
      'OneDrive e biblioteca já estão sincronizados.';

  @override
  String get oneDriveBackupIncompatible =>
      'A cópia do OneDrive não é compatível com esta versão do ReadCon.';

  @override
  String get oneDriveLibraryDownloaded => 'Biblioteca baixada do OneDrive.';

  @override
  String get oneDriveLibraryUploaded => 'Biblioteca enviada ao OneDrive.';

  @override
  String get oneDriveSyncError =>
      'Não foi possível sincronizar com o OneDrive. Verifique sua conexão e autorização e tente novamente.';

  @override
  String get oneDriveConcurrentChange =>
      'O arquivo no OneDrive foi alterado durante a sincronização. Tente novamente.';

  @override
  String get useOneDrive => 'Usar OneDrive';

  @override
  String get move => 'Mover';

  @override
  String get moveTo => 'Mover para';

  @override
  String movedTo(Object path) {
    return 'Movido para $path';
  }

  @override
  String get undo => 'Desfazer';

  @override
  String get rootFolder => 'Raiz';

  @override
  String get currentLocation => 'Local atual';

  @override
  String get newFolder => 'Nova pasta';

  @override
  String get newSubfolder => 'Nova subpasta';

  @override
  String get renameFolder => 'Renomear pasta';

  @override
  String get deleteFolder => 'Excluir pasta';

  @override
  String folderImpact(Object decks, Object folders, Object path) {
    return 'A pasta será excluída. O destino dos itens será $path.\nBaralhos · $decks\nSubpastas · $folders';
  }

  @override
  String get folderRemoved => 'Pasta excluída';

  @override
  String get newDeck => 'Novo baralho';

  @override
  String get newCard => 'Novo cartão';

  @override
  String get archiveDeck => 'Arquivar';

  @override
  String get archivedDecks => 'Arquivados';

  @override
  String get restoreDeck => 'Restaurar';

  @override
  String get reviewNow => 'Revisar agora';

  @override
  String get reviewFolder => 'Revisar pasta';

  @override
  String get includesChildren => 'Inclui os baralhos ativos das subpastas.';

  @override
  String get inboxHint =>
      'Aqui ficam os cartões criados sem escolher um baralho.';

  @override
  String get transfer => 'Importar e exportar';

  @override
  String get backupHint => 'Backup do ReadCon';

  @override
  String get studyHub => 'Revisão personalizada';

  @override
  String get deckStorage => 'Armazenamento';

  @override
  String get studySetup => 'Configurar estudo';

  @override
  String get fieldsModels => 'Campos e modelos';

  @override
  String get noteFields => 'Campos';

  @override
  String get cardGrid => 'Grade';

  @override
  String get shareCsv => 'Compartilhar CSV';

  @override
  String get sortBy => 'Ordenar por';

  @override
  String get sortDue => 'Mais vencidos';

  @override
  String get sortRecent => 'Estudados recentemente';

  @override
  String get sortCreated => 'Criação';

  @override
  String get dueDate => 'Vencimento';

  @override
  String get cardSideA => 'Frente';

  @override
  String get cardSideB => 'Verso';

  @override
  String get gradeLabel => 'Nota';

  @override
  String selectedItems(Object count) {
    return 'Selecionados · $count';
  }

  @override
  String searchResults(Object count) {
    return 'Resultados · $count';
  }

  @override
  String get addTags => 'Adicionar tags';

  @override
  String get removeTags => 'Remover tags';

  @override
  String get copyCards => 'Copiar';

  @override
  String get confirmAction => 'Confirmar';

  @override
  String get deleteSelection =>
      'Excluir os cartões selecionados e o histórico deles?';

  @override
  String get commaTags => 'Tags separadas por vírgulas';

  @override
  String get gridSearch => 'Frente, verso, tags ou nota';

  @override
  String get duplicateId =>
      'O destino já contém um cartão com o mesmo identificador.';

  @override
  String get pinDeck => 'Fixar';

  @override
  String get unpinDeck => 'Desafixar';

  @override
  String get deckType => 'Tipo de baralho';

  @override
  String get frontLayout => 'Layout da frente';

  @override
  String get backLayout => 'Layout do verso';

  @override
  String get kindBasic => 'Padrão';

  @override
  String get kindLanguage => 'Idioma';

  @override
  String get kindCode => 'Código';

  @override
  String get kindCustom => 'Personalizado';

  @override
  String get styleAuto => 'Usar tipo do baralho';

  @override
  String get styleCenter => 'Centralizado';

  @override
  String get styleLeft => 'À esquerda';

  @override
  String get styleCode => 'Monoespaçado';

  @override
  String get styleLarge => 'Destaque';

  @override
  String get swatchBlue => 'Azul';

  @override
  String get swatchBlack => 'Preto';

  @override
  String get swatchRed => 'Vermelho';

  @override
  String get swatchGreen => 'Verde';

  @override
  String get swatchPurple => 'Roxo';

  @override
  String get swatchOrange => 'Laranja';

  @override
  String get swatchYellow => 'Amarelo';

  @override
  String get swatchTeal => 'Verde-azulado';

  @override
  String get swatchPink => 'Rosa';

  @override
  String get swatchViolet => 'Violeta';

  @override
  String get swatchRust => 'Laranja escuro';

  @override
  String get queueLabel => 'Fila';

  @override
  String get scheduleLabel => 'Agendamento';

  @override
  String get buttonsLabel => 'Botões e teclas';

  @override
  String get resetOptions => 'Restaurar padrão';

  @override
  String get defaultQueue => 'Vencidos e até 20 novos';

  @override
  String get sessionLimit => 'Limite por sessão';

  @override
  String get allEligible => 'Todos os vencidos e novos';

  @override
  String get quickReview => 'Somente vencidos';

  @override
  String get sortTitle => 'Título';

  @override
  String get sortProgress => 'Progresso';

  @override
  String get importOrder => 'Ordem de importação';

  @override
  String get allBooks => 'Todos';

  @override
  String get notStarted => 'Não iniciados';

  @override
  String get readingNow => 'Em leitura';

  @override
  String get finishedBooks => 'Concluídos';

  @override
  String get keyboardOptions => 'Atalhos de teclado';

  @override
  String get showIntervals => 'Prever intervalos';

  @override
  String get reverseRatings => 'Inverter ordem das notas';

  @override
  String get largeRatings => 'Botões grandes';

  @override
  String get repeatErrors => 'Repetir erradas';

  @override
  String get timerLabel => 'Cronômetro';

  @override
  String get goalSetting => 'Meta diária (0 desativa)';

  @override
  String get fontSetting => 'Fonte (12–60)';

  @override
  String get invalidSetting => 'Valor inválido';

  @override
  String get retentionLabel => 'Retenção desejada';

  @override
  String get lastSynced => 'Última sincronização';

  @override
  String get bookCollection => 'Coleção';

  @override
  String get noCollection => 'Sem coleção';

  @override
  String get allCollections => 'Todas as coleções';

  @override
  String get emptyBookSearch => 'Nenhum livro encontrado.';

  @override
  String get pureBlack => 'Preto puro no tema escuro';

  @override
  String moveLinked(Object count) {
    return 'Para manter a edição conjunta, os cartões vinculados à mesma nota também serão movidos. Total de cartões — $count.';
  }

  @override
  String deleteBatch(Object count) {
    return 'Excluir os $count baralhos selecionados com todos os cartões e históricos?';
  }

  @override
  String get deleteBatchDone => 'Baralhos excluídos';

  @override
  String get newFolderHere => 'Nova pasta aqui';

  @override
  String get searchFolders => 'Buscar pasta';

  @override
  String get searchDecks => 'Buscar deck';

  @override
  String get moveHere => 'Mover para aqui';

  @override
  String get deckRemoved => 'Deck excluído';

  @override
  String get cardsRemoved => 'Cartões excluídos';

  @override
  String get cardsCopied => 'Cartões copiados';

  @override
  String get selectItem => 'Selecionar';

  @override
  String get selectEvery => 'Selecionar todos';

  @override
  String get clearSelected => 'Limpar seleção';

  @override
  String get onlyDecks => 'Disponível apenas para decks';

  @override
  String get simpleCard => 'Cartão simples';

  @override
  String get fieldCard => 'Cartão com campos';

  @override
  String get newestFirst => 'Mais recentes primeiro';

  @override
  String get previewLabel => 'Prévia';

  @override
  String get captureFailed =>
      'Não foi possível capturar a mídia. Verifique as permissões do navegador.';

  @override
  String get inlineImage => 'Imagem no texto';

  @override
  String get clearColor => 'Remover cor';

  @override
  String get studyPause => 'Pausar';

  @override
  String get studyPaused => 'Sessão pausada';

  @override
  String get studyResume => 'Retomar';

  @override
  String get cardDetails => 'Informações do cartão';

  @override
  String get hideAnswer => 'Ocultar resposta';

  @override
  String get perAnswer => 'por resposta';

  @override
  String get rateApp => 'Avaliar o ReadCon no GitHub';

  @override
  String get dismissInvite => 'Dispensar';

  @override
  String get weekly => 'Últimos 7 dias';

  @override
  String get reviewsMetric => 'Revisões';

  @override
  String get minutesMetric => 'Minutos';

  @override
  String get retentionMetric => 'Retenção';

  @override
  String get streakMetric => 'Dias seguidos';

  @override
  String get forecastTitle => 'Próximos 30 dias';

  @override
  String get forecastHelp =>
      'Hoje inclui atrasados. Cartões novos e suspensos ficam de fora.';

  @override
  String get awardsTitle => 'Conquistas';

  @override
  String get weeklyHelp =>
      'A retenção exclui a primeira apresentação. O traço indica ausência de dados.';

  @override
  String get stabilityLabel => 'Estabilidade (dias)';

  @override
  String get difficultyLabel => 'Dificuldade';

  @override
  String get recallLabel => 'Probabilidade de lembrar';

  @override
  String get firstRatingHint => 'A primeira nota inicia as estimativas.';

  @override
  String get freshLabel => 'Novo';

  @override
  String get todayLabel => 'Hoje';

  @override
  String get fieldTitle => 'Campo';

  @override
  String get fieldText => 'Texto';

  @override
  String get fieldTts => 'Leitura em voz alta';

  @override
  String get fieldImage => 'Imagem';

  @override
  String get fieldAudio => 'Áudio';

  @override
  String get fieldBlank => 'Lacuna';

  @override
  String get fieldChoice => 'Múltipla escolha';

  @override
  String get editModel => 'Editar modelo';

  @override
  String get fillCard => 'Preencher cartão';

  @override
  String get optionalField => 'Opcional';

  @override
  String get fieldRequired => 'Preencha este campo';

  @override
  String get fieldNameError => 'Use um nome exclusivo sem @ nem chaves.';

  @override
  String get removeField => 'Remover campo';

  @override
  String get changeField => 'Descartar o conteúdo deste campo?';

  @override
  String get chooseMedia => 'Escolher arquivo';

  @override
  String get ttsHint =>
      'Lido ao revelar a resposta. Ajuste a voz em Configurar estudo.';

  @override
  String get choiceHint =>
      'Resposta correta primeiro. Separe as opções com uma barra vertical.';

  @override
  String get alsoReverse => 'Gerar também o inverso';

  @override
  String get reverseLocked => 'Disponível apenas na criação do cartão.';

  @override
  String get unknownField => 'Campo desconhecido no modelo';

  @override
  String get missingField =>
      'Confira os nomes e valores dos campos obrigatórios.';

  @override
  String get missingMedia => 'Escolha a mídia do campo';

  @override
  String get exerciseReverse => 'Desative o inverso para exercícios';

  @override
  String get differentOptions =>
      'Separe opções distintas com uma barra vertical.';

  @override
  String get markCaption => 'Escreva a legenda da marcação';

  @override
  String get fillTemplates => 'Preencha os dois modelos';

  @override
  String get clozeFront => 'Coloque o cloze na frente e desative o inverso';

  @override
  String get termName => 'Termo';

  @override
  String get meaningName => 'Significado';

  @override
  String get exampleName => 'Exemplo';

  @override
  String get saveReviewName => 'Salvar revisão';

  @override
  String get reviewName => 'Nome da revisão';

  @override
  String get uniqueReview => 'Escolha um nome novo.';

  @override
  String get reviewDeleted => 'Revisão excluída';

  @override
  String get coursePlans => 'Planos de estudo e cursos';

  @override
  String get courseHint =>
      'Estude todos os cartões ativos da seção, mesmo antes do vencimento. Cada nota atualiza o agendamento.';

  @override
  String get createCourseLabel => 'Novo curso';

  @override
  String get tagList => 'Qualquer tag (separe por vírgulas)';

  @override
  String get studyAction => 'Revisar';

  @override
  String get courseDone => 'Concluído';

  @override
  String get courseSections => 'Seções concluídas';

  @override
  String get missingDeck => 'Deck ausente';

  @override
  String get sectionEmpty =>
      'Seção sem cartões disponíveis. Verifique o deck e a tag.';

  @override
  String get catalogRemoved => 'Catálogo removido';

  @override
  String get readingSample =>
      'Uma boa leitura começa com uma página confortável para os olhos.';

  @override
  String get slateSwatch => 'Cinza azulado';

  @override
  String get indigoSwatch => 'Índigo';

  @override
  String get originalColor => 'Cor anterior';

  @override
  String get catalogSaveFailure => 'Não foi possível salvar os catálogos.';

  @override
  String get importAnkiShort => 'Importar do Anki';

  @override
  String get swipeLabel => 'Deslize';

  @override
  String get listenAgain => 'Ouvir novamente';

  @override
  String get editorCode => 'Código';

  @override
  String get editorBold => 'Negrito';

  @override
  String get editorItalic => 'Itálico';

  @override
  String get editorList => 'Lista';

  @override
  String get editorNumbered => 'Lista numerada';

  @override
  String get editorCamera => 'Tirar foto';

  @override
  String get editorMic => 'Gravar áudio';

  @override
  String get firstStudyTitle => 'Primeira revisão';

  @override
  String get firstStudyHelp =>
      'Toque para revelar a resposta. Use os botões para dar uma nota ou deslize na direção indicada na tela. Volte à mesma revisão para continuar de onde parou.';

  @override
  String get startSession => 'Começar';

  @override
  String get customUnit => 'un.';

  @override
  String get pointsUnit => 'pt';

  @override
  String get unitName => 'Unidade';

  @override
  String get scaleAll => 'Aplicar a todas as páginas';

  @override
  String get clearScale => 'Remover calibração';

  @override
  String get pdfMeasureOnly => 'Medições disponíveis apenas em PDF';

  @override
  String get calibratedScale => 'Escala calibrada';
}
