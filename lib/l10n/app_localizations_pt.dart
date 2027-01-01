// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appearanceSettings => 'Personalização de leitura';

  @override
  String get appLock => 'Bloqueio do aplicativo';

  @override
  String get appLockHint => 'Senha e desbloqueio pelo dispositivo';

  @override
  String get bridgeLockTitle => 'Bloqueio do aplicativo';

  @override
  String get bridgeLockInfo => 'A senha será solicitada ao abrir o ReadCon e ao voltar ao app. O bloqueio vale apenas neste navegador e não criptografa os arquivos. Guarde sua senha. Não há recuperação por e-mail.';

  @override
  String get bridgeLockPassword => 'Senha';

  @override
  String get bridgeLockCurrent => 'Senha atual';

  @override
  String get bridgeLockNew => 'Nova senha (mínimo de 8 caracteres)';

  @override
  String get bridgeLockConfirm => 'Confirme a nova senha';

  @override
  String get bridgeLockMismatch => 'Use pelo menos 8 caracteres e confirme a mesma senha.';

  @override
  String get bridgeLockWrong => 'Senha incorreta. Tente novamente.';

  @override
  String get bridgeLockError => 'Não foi possível acessar o bloqueio. Verifique o armazenamento do navegador.';

  @override
  String get bridgeLockDevice => 'Usar biometria ou código do dispositivo';

  @override
  String get bridgeLockDeviceError => 'Verificação cancelada ou incompatível. A senha continua disponível.';

  @override
  String get bridgeLockChange => 'Alterar senha';

  @override
  String get bridgeLockCreate => 'Criar senha';

  @override
  String get bridgeLockRemove => 'Remover bloqueio';

  @override
  String get bridgeLockUnlock => 'Desbloquear';

  @override
  String get bridgeLockNow => 'Bloquear agora';

  @override
  String get bridgeLockEnable => 'Ativar biometria ou código do dispositivo';

  @override
  String get bridgeLockDisable => 'Desativar desbloqueio pelo dispositivo';

  @override
  String get bridgeLockUnsupported => 'Desbloqueio pelo dispositivo indisponível neste navegador.';

  @override
  String get bridgeLockManage => 'Informe a senha atual para alterar ou remover a proteção.';

  @override
  String get bridgeLockWait => 'Aguarde alguns segundos para tentar novamente.';

  @override
  String get appTheme => 'Tema do aplicativo';


  @override
  String get analyticsPrivacySettings => 'Privacidade e métricas';

  @override
  String get analyticsPrivacyBasicStatus => 'Medição básica sem cookies ativa';

  @override
  String get analyticsPrivacyFullStatus => 'Métricas completas autorizadas';

  @override
  String get analyticsPrivacyOffStatus => 'Medição desativada';

  @override
  String get analyticsConsentTitle => 'Como o ReadCon mede o uso';

  @override
  String get analyticsConsentDescription =>
      'A medição básica começa automaticamente e envia ao Google Analytics sinais de acesso sem cookies nem identificadores analíticos persistentes para entender o volume de utilização. Esses sinais podem incluir endereço IP, navegador e resolução da tela; registram acessos, mas não distinguem com precisão pessoas únicas. A versão do ReadCon é incluída nas duas modalidades. Ao permitir métricas completas, cookies analíticos também poderão reconhecer visitas recorrentes. Não enviamos nomes de livros, textos lidos, anotações, flashcards, cadernos ou pesquisas internas. Você pode alterar ou desativar a medição a qualquer momento em Tema do aplicativo → Privacidade e métricas.';

  @override
  String get analyticsConsentFull => 'Permitir métricas completas';

  @override
  String get analyticsConsentBasic => 'Manter apenas métricas básicas';

  @override
  String get analyticsConsentOff => 'Desativar todas as métricas';

  @override
  String get analyticsConsentClose => 'Fechar';

  @override
  String get analyticsPrivacyPolicy => 'Ler política de privacidade';

  @override
  String get analyticsConsentSaved => 'Preferência de métricas salva.';

  @override
  String get analyticsConsentSaveFailed =>
      'Não foi possível salvar a preferência neste navegador.';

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
  String get readerAppearance => 'Personalização de leitura';

  @override
  String get readingMode => 'Modo leitura';

  @override
  String get readerTwoPages => 'Duas páginas lado a lado';

  @override
  String get readerTwoPagesHint => 'Nos celulares, o leitor fica na horizontal. Nos tablets, acompanha a rotação da tela.';

  @override
  String readerSpread(int first, int last, int total) => 'Páginas $first–$last de $total';

  @override
  String shortSeconds(int value) => '$value s';

  @override
  String shortMinutes(int value) => '$value min';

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
  String get readerContents => 'Sumário';

  @override
  String get readerReturn => 'Voltar à posição anterior';

  @override
  String get readerChapter => 'Título do capítulo';

  @override
  String get readerAdd => 'Criar capítulo aqui';

  @override
  String get readerChange => 'Editar capítulo';

  @override
  String get readerHere => 'Usar a posição atual';

  @override
  String get readerEmpty => 'Nenhum capítulo encontrado';

  @override
  String get readerComfort => 'Conforto de leitura';

  @override
  String get readerSides => 'Margens laterais';

  @override
  String get readerTrim => 'Recorte lateral do PDF';

  @override
  String get readerTrimHint => 'Amplia a área central sem alterar o arquivo. Use uma página por vez.';

  @override
  String get readerJustified => 'Justificar texto';

  @override
  String get readerHyphens => 'Hifenização em português';

  @override
  String get readerScroll => 'Rolagem automática';

  @override
  String get readerStopScroll => 'Parar rolagem automática';

  @override
  String get readerSpeed => 'Segundos por tela';

  @override
  String get readerEta => 'Tempo restante estimado';

  @override
  String get readerBookTime => 'Livro';

  @override
  String get readerSectionTime => 'Capítulo';

  @override
  String get readerEstimateHint => 'Estimativa inicial de 220 palavras por minuto ou 1 minuto por página. O ritmo se ajusta durante a leitura.';

  @override
  String get readerSaveFailure => 'Não foi possível salvar as alterações de leitura.';

  @override
  String get readerPtTerm => 'Termo em português';

  @override
  String get readerWiki => 'Consultar no Wikcionário';

  @override
  String get readerWikiSource => 'Wikcionário · CC BY-SA';

  @override
  String get readerSpreadsHint => 'Para recortar, desative Duas páginas.';

  @override
  String get readerScrollHint => 'Toque no conteúdo para parar. Em modo paginado, o avanço ocorre por tela.';

  @override
  String get dictionaryLookup => 'Pesquisar termo no dicionário';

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
  String get bridgeGateTitle => 'Seus estudos em um só lugar.';

  @override
  String get bridgeGateIntro =>
      'Para usar o ReadCon, instale o aplicativo no seu dispositivo.';

  @override
  String get bridgeGateFree => 'Gratuito';

  @override
  String get bridgeGateOffline => 'Funciona offline';

  @override
  String get bridgeGateStore => 'Sem loja de aplicativos';

  @override
  String get bridgeGateUpdates => 'Atualizações automáticas';

  @override
  String get bridgeGateOpen =>
      'Já instalou? Abra o ReadCon pelo ícone do aplicativo.';

  @override
  String get bridgeGateAndroid =>
      'Se não encontrar essa opção, abra esta página no Chrome atualizado.';

  @override
  String get bridgeGateBackup => 'Já usou o ReadCon neste navegador?';

  @override
  String get bridgeGateExport => 'Fazer backup dos dados deste navegador';

  @override
  String get bridgeGateFailure => 'Não foi possível carregar o ReadCon.';

  @override
  String get gateTransfer =>
      'Antes de instalar, salve uma cópia. No iPhone e no iPad, os dados do navegador podem ficar separados dos dados do app. Se a biblioteca instalada estiver vazia, restaure a cópia no ReadCon.';

  @override
  String get gateReturn => 'Voltar à instalação';

  @override
  String get archiveClosed =>
      'O arquivo já foi fechado. Abra o livro novamente.';

  @override
  String get bridgeInvalidPdfPage =>
      'O tamanho ou a rotação da página do PDF é inválido.';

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
  String get pwaInstalling => 'Confirme a instalação no navegador…';

  @override
  String get pwaPending => 'Aguardando confirmação do navegador…';

  @override
  String get pwaAdded => 'Já instalei';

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
  String get driveConnecting => 'Verificando acesso';

  @override
  String get driveComparing => 'Comparando versões';

  @override
  String get driveSaving => 'Aguardando alterações locais';

  @override
  String get driveListing => 'Localizando arquivos';

  @override
  String get driveSending => 'Enviando dados';

  @override
  String get driveReceiving => 'Baixando dados';

  @override
  String get driveFinishing => 'Finalizando backup';

  @override
  String get driveQueued => 'Aguardando outra sincronização';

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
  String saveHandwritingError(Object error) {
    return 'Não foi possível salvar a escrita: $error';
  }

  @override
  String saveBookmarkError(Object error) {
    return 'Não foi possível salvar o marcador: $error';
  }
  @override
  String saveBookFavoriteError(Object error) {
    return 'Não foi possível atualizar os favoritos: $error';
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
  String get readerVoiceHint =>
      'Para adicionar vozes, baixe-as nos ajustes de fala ou acessibilidade do dispositivo e atualize a lista. O navegador pode limitar as vozes disponíveis.';

  @override
  String get voiceSpeed => 'Voz e velocidade';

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
  String get readAloudSpeedTitle => 'Leitura em voz alta';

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
      'A cópia removerá o conteúdo das áreas marcadas. Revise o resultado antes de compartilhar. Outras ocorrências, comentários, metadados e anexos podem permanecer. O original será preservado.';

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
  String get decksTitle => 'Baralhos';

  @override
  String get createFlashcardDeck => 'Criar baralho';

  @override
  String get editFlashcardDeck => 'Editar baralho';

  @override
  String get deleteFlashcardDeck => 'Excluir baralho';

  @override
  String deleteFlashcardDeckConfirmation(Object deck, Object count) {
    return 'Excluir “$deck” e seus $count cartões?';
  }

  @override
  String get deckName => 'Nome do baralho';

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
  String get searchFlashcards => 'Buscar cartões, baralhos ou etiquetas';

  @override
  String deckCount(Object count) {
    return '$count baralhos';
  }

  @override
  String deckCardCount(Object count) {
    return '$count cartões';
  }

  @override
  String get noFlashcardDecks =>
      'Nenhum baralho ainda. Crie um baralho para começar.';

  @override
  String get noMatchingFlashcards =>
      'Nenhum cartão ou baralho corresponde à busca.';

  @override
  String get noFlashcardsInDeck => 'Este baralho ainda não tem cartões.';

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
  String get gradeAgain => 'Errei';

  @override
  String get advancedTemplateEditor => 'Editar estrutura avançada';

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
  String mediaPlayError(Object error) {
    return 'Não foi possível reproduzir o áudio: $error';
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
  String get volumeBaseArea => 'Área da base';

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
  String get recentDestinations => 'Destinos recentes';

  @override
  String get discardChangesTitle => 'Descartar alterações?';

  @override
  String get discardChangesMessage =>
      'As alterações ainda não salvas serão perdidas.';

  @override
  String get discardChanges => 'Descartar';

  @override
  String movedTo(Object path) {
    return 'Movido para $path';
  }

  @override
  String get editablePdf => 'Exportar PDF editável completo';

  @override
  String get redoEdit => 'Refazer';

  @override
  String get addRedaction => 'Marcar outra área';

  @override
  String get finishVertices => 'Concluir medição';

  @override
  String get customHex => 'Cor personalizada (#RRGGBB)';

  @override
  String get tapVertices => 'Toque nos vértices ou desenhe à mão livre';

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
  String selectedHidden(Object count) {
    return '$count ocultos pelo filtro';
  }

  @override
  String masteredPercent(Object percent) {
    return 'Dominados · $percent%';
  }

  @override
  String get localBackupSection => 'Cópia local';

  @override
  String get folderSelectionActionWarning =>
      'Pastas selecionadas: arquivar e excluir em lote só se aplicam a decks.';

  @override
  String get reviewMistakes => 'Revisar os erros';

  @override
  String get importingAnkiPackage =>
      'Importando e organizando os decks do Anki…';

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
  String get maxIntervalDays => 'Intervalo máximo em dias (1 a 36500)';

  @override
  String get scheduleLabel => 'Agendamento';

  @override
  String get buttonsLabel => 'Botões e teclas';

  @override
  String get resetOptions => 'Restaurar padrão';

  @override
  String get defaultQueue => 'Vencidos e até 20 novos por dia';

  @override
  String get sessionLimit => 'Limite por sessão';

  @override
  String get allEligible => 'Todos os vencidos e novos';

  @override
  String get quickReview => 'Somente vencidos';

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
  String get sortTitle => 'Título';

  @override
  String get sortProgress => 'Progresso';

  @override
  String get sortLastOpened => 'Último aberto';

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
  String get searchDecks => 'Buscar baralho';

  @override
  String get moveHere => 'Mover para aqui';

  @override
  String get deckRemoved => 'Baralho excluído';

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
  String get onlyDecks => 'Disponível apenas para baralhos';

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
  String get missingDeck => 'Baralho ausente';

  @override
  String get sectionEmpty =>
      'Seção sem cartões disponíveis. Verifique o baralho e a etiqueta.';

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
  String get editorInlineCode => 'Código em linha';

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

  @override
  String awardsProgress(Object earned, Object total) {
    return '$earned de $total';
  }

  @override
  String closePane(Object name) {
    return 'Fechar $name';
  }

  @override
  String get deviceSettingsSummary => 'Lembretes de estudo, vibração e atalhos';

  @override
  String exportFailureDetails(Object error) {
    return 'Falha ao exportar. $error';
  }

  @override
  String get fixedBookLayoutHint =>
      'O layout deste livro fica fixo enquanto houver desenhos.';

  @override
  String folderDeleteConfirmation(Object path, Object destination) {
    return 'Excluir “$path”? Documentos e subpastas serão movidos para “$destination”. Nenhum arquivo será apagado.';
  }

  @override
  String get folderDestinationConflict =>
      'Já existe uma pasta com esse nome no destino. Renomeie antes de mover.';

  @override
  String get freehandMarkerHint =>
      'Sem texto selecionável. Use o marcador livre.';

  @override
  String importValidRowsPrompt(Object value1) {
    return 'Linhas $value1. Importar apenas os cartões válidos?';
  }

  @override
  String invalidClozeCount(Object value1) {
    return 'Cartões sem lacuna válida: $value1';
  }

  @override
  String get libraryExportBlocked =>
      'A exportação foi bloqueada porque a biblioteca não foi carregada integralmente.';

  @override
  String get libraryLoadBlocked =>
      'Não foi possível carregar toda a biblioteca. As gravações foram bloqueadas para evitar perda de dados.';

  @override
  String get librarySaveBlocked =>
      'A gravação foi bloqueada para proteger os dados que não puderam ser carregados.';

  @override
  String get librarySyncBlocked =>
      'A sincronização foi bloqueada porque a biblioteca não foi carregada integralmente.';

  @override
  String get linkedSectionsWarning =>
      '\nSeções de cursos vinculadas a este baralho ficarão indisponíveis e poderão ser puladas.';

  @override
  String get localVoiceUnavailable =>
      'Voz local indisponível. Instale uma voz no dispositivo ou escolha outro idioma.';

  @override
  String get notebookDeleteWarning =>
      'Todo o conteúdo será excluído deste dispositivo.';

  @override
  String get enableNotifications => 'Ativar notificações';

  @override
  String get notificationsAllowed => 'Permissão para notificações concedida.';

  @override
  String get notificationSubscriptionFailed => 'Permissão concedida, mas não foi possível registrar os avisos. Confira a conexão e reabra o app.';

  @override
  String get notificationPermissionHint =>
      'Permita notificações nas configurações do navegador.';

  @override
  String get ocrBeforeSearch => 'Use o OCR nas páginas que deseja pesquisar.';

  @override
  String get ocrSearchTitle => 'Pesquisar nas páginas com OCR desta sessão';

  @override
  String get pdfLayerResolutionReduced =>
      'Página grande. A resolução das camadas de imagem foi reduzida para economizar memória.';

  @override
  String get popupLinksHint =>
      'Para links de anotações e catálogos. Se a janela for bloqueada, o navegador abre o link normalmente.';

  @override
  String get positiveIntegerRequired =>
      'Informe um número inteiro maior que zero.';

  @override
  String get readerTouchDisabled =>
      'Toque bloqueado. Use as setas para mudar de página.';

  @override
  String reminderAt(Object start) {
    return 'Às $start';
  }

  @override
  String get reminderBulletinBody =>
      'Em Neste dispositivo, abra Lembretes de estudo. Escolha os dias, o intervalo e se quer receber avisos só quando houver revisões ou a meta estiver pendente.';

  @override
  String get reminderBulletinTitle => 'Lembretes mesmo com o app fechado';

  @override
  String get reminderCancelPending =>
      'Desativado aqui. O cancelamento será repetido ao reconectar.';

  @override
  String reminderEnd(Object value1) {
    return 'Fim · $value1';
  }

  @override
  String get reminderEndError =>
      'Escolha um fim que permita ao menos duas notificações no mesmo dia.';

  @override
  String get reminderFilterHint =>
      'Você será avisado se pelo menos uma condição estiver pendente.';

  @override
  String reminderInterval(Object start, Object end, Object interval) {
    return '$start – $end · a cada $interval min';
  }

  @override
  String get reminderIntervalError => 'Use um intervalo de 15 a 720 minutos.';

  @override
  String get reminderIosHint => 'No iPhone, abra o app pela Tela de Início.';

  @override
  String get reminderNoFilters =>
      'Sem filtros, você recebe um lembrete em cada horário.';

  @override
  String reminderPaused(
    Object day,
    Object month,
    Object time,
    Object frequency,
  ) {
    return 'Pausado até $day/$month às $time\n$frequency';
  }

  @override
  String get reminderSaveFailed =>
      'Não foi possível salvar. Confira sua conexão e tente de novo.';

  @override
  String get reminderSetupHint =>
      'Escolha a frequência e os dias, mesmo com o app fechado.';

  @override
  String get reminderTimeZoneHint =>
      'Mesmo com o app fechado, no horário local deste aparelho.';

  @override
  String resumeReviewPrompt(Object pending, Object current) {
    return 'Retomar $pending cartões pendentes ou iniciar uma nova fila com os filtros atuais ($current)?';
  }

  @override
  String get returnToStartHint =>
      'Volte à tela inicial do painel que deseja fechar.';

  @override
  String get reviewVibrationHint =>
      'Uma vibração curta ao avaliar sua resposta, se o aparelho permitir.';

  @override
  String get selectPassageHint => 'Selecione para grifar com nota ou pesquisar';

  @override
  String get skipSectionPrompt =>
      'A seção está indisponível. Deseja pulá-la e avançar no curso?';

  @override
  String get splitBulletinBody =>
      'No tablet ou computador, use a tela dividida para escrever um resumo enquanto consulta o PDF.';

  @override
  String get splitBulletinTitle => 'Apostila e caderno lado a lado';

  @override
  String get studyShortcutHint =>
      'Digite um caractere por ação. Deixe vazio para usar espaço.';

  @override
  String studyStatsSummary(Object progress, Object goal, Object streak) {
    return '$progress$goal cartões hoje · $streak dias seguidos';
  }

  @override
  String get ui100000Reviews => '100 mil revisões';

  @override
  String get ui10000Reviews => '10 mil revisões';

  @override
  String get ui30DaysInARow => '30 dias seguidos';

  @override
  String get ui365DaysInARow => '365 dias seguidos';

  @override
  String get ui7DaysInARow => '7 dias seguidos';

  @override
  String get automaticConflict => 'Abra a nuvem e sincronize para escolher qual versão manter.';

  @override
  String get feedbackAttachmentFailed => 'Feedback enviado, mas a captura de tela não foi anexada.';

  @override
  String get uiAbout => 'Sobre';

  @override
  String get uiAboutTheEditor => 'Sobre o ReadCon';

  @override
  String get buildTesting => 'Testes';

  @override
  String get buildProduction => 'Produção';

  @override
  String get buildLocal => 'Versão local';

  @override
  String uiActivityInDays(Object year, Object days) {
    return 'Atividade em $year · $days dias';
  }

  @override
  String get uiAddNote => 'Adicionar nota';

  @override
  String get uiAddSection => 'Adicionar seção';

  @override
  String get uiAdvanced => 'Avançado';

  @override
  String get uiAgenda => 'Pauta';

  @override
  String get uiAllowMicrophoneAccess => 'Permita o acesso ao microfone';

  @override
  String uiAnswer(Object value1) {
    return 'Resposta: $value1';
  }

  @override
  String get uiApply => 'Aplicar';

  @override
  String get uiAutomatic => 'Automática';

  @override
  String get uiAutomaticLocalVoice => 'Automático (voz local)';

  @override
  String get uiBackUpYourNewAnnotations =>
      'Salve uma cópia das novas anotações';

  @override
  String get uiBlockDeleted => 'Bloco excluído';

  @override
  String get uiBookUnavailable => 'Livro indisponível';

  @override
  String get uiBookmarks => 'Favoritos';

  @override
  String get uiBulletinBoard => 'Quadro de avisos';

  @override
  String get uiCaptureAPageRegion => 'Capture uma região da página';

  @override
  String uiCardAddedTo(Object name) {
    return 'Cartão criado em $name';
  }

  @override
  String get uiCardEditor => 'Editor de cartões';

  @override
  String get uiCharacter => 'caractere';

  @override
  String get uiPaperA4 => 'A4 · 210 × 297 mm';

  @override
  String get uiPaperA5 => 'A5 · 148 × 210 mm';

  @override
  String get uiPaperLetter => 'Carta · 216 × 279 mm';

  @override
  String get uiCharacters => 'caracteres';

  @override
  String get uiChooseAPage => 'Escolher página';

  @override
  String get uiChooseAUniqueKey => 'Escolha uma tecla única';

  @override
  String get uiChooseAnImageFile => 'Escolha um arquivo de imagem';

  @override
  String get uiChooseAtLeastOneDay => 'Escolha pelo menos um dia.';

  @override
  String get uiChooseDeck => 'Escolher baralho';

  @override
  String get uiChoosePosition => 'Escolher posição';

  @override
  String get uiCoral => 'Coral';

  @override
  String get uiCornellNotes => 'Método Cornell';

  @override
  String get uiCorrect => '✓ Correto';

  @override
  String get uiCouldNotCompleteTheAction => 'Não foi possível concluir a ação';

  @override
  String uiCouldNotImport(Object file, Object error) {
    return 'Não foi possível importar $file: $error';
  }

  @override
  String get uiCouldNotOpenGitHub => 'Não foi possível abrir o GitHub.';

  @override
  String get uiCouldNotReadAloudCheckTheLocal =>
      'Não foi possível falar. Confira a voz local em Configurar estudo.';

  @override
  String uiCouldNotReadPage(Object value1) {
    return 'Falha ao ler a página $value1';
  }

  @override
  String uiCouldNotRemoveBook(Object error) {
    return 'Falha ao remover livro: $error';
  }

  @override
  String get uiCouldNotSaveTryAgain => 'Falha ao salvar. Tente novamente.';

  @override
  String get uiCourseName => 'Nome do curso';

  @override
  String get uiCreateCourse => 'Criar curso';

  @override
  String get uiCustomize => 'Personalizar';

  @override
  String get uiDarkerColorsIndicateMoreReviews =>
      'Quanto mais escuro, mais revisões.';

  @override
  String get uiDecisions => 'Decisões';

  @override
  String get uiDeleteBlock => 'Excluir bloco';

  @override
  String get uiDeleteNotebook => 'Excluir caderno';

  @override
  String get uiDeletePage => 'Excluir página';

  @override
  String uiDeletePrompt(Object value1) {
    return 'Excluir “$value1”?';
  }

  @override
  String get uiDeleteSection => 'Excluir seção';

  @override
  String get uiDisableTouch => 'Desativar toque';

  @override
  String get uiDiscard => 'Descartar';

  @override
  String get uiDiscardRecording => 'Descartar gravação';

  @override
  String get uiDiscardRecordingPrompt => 'Descartar a gravação?';

  @override
  String get uiDone => 'Concluir';

  @override
  String get uiDownloadRequested => 'Download solicitado';

  @override
  String get uiDragAcrossItemsToErase => 'Arraste sobre os itens para apagar';

  @override
  String get uiDragOnThePageToDraw => 'Arraste sobre a página para desenhar';

  @override
  String get uiDragToMeasure => 'Arraste para medir';

  @override
  String get uiDragToNavigate => 'Arraste para navegar';

  @override
  String get uiDrawATranslucentStroke => 'Desenhe um traço translúcido';

  @override
  String get uiDuplicate => 'Duplicar';

  @override
  String get uiDuplicatePage => 'Duplicar página';

  @override
  String get uiEditSchedule => 'Editar horários';

  @override
  String get uiEditorFailedRetry => 'Falha ao abrir o editor. Tentar novamente';

  @override
  String get uiEmptyFolder => 'Pasta vazia';

  @override
  String get uiEnable => 'Ativar';

  @override
  String get uiEnterAName => 'Informe o nome';

  @override
  String get uiEnterATopic => 'Informe o tópico';

  @override
  String get uiEraserSize => 'Tamanho da borracha';

  @override
  String uiErrorImporting(Object name, Object error) {
    return 'Erro ao importar $name: $error';
  }

  @override
  String uiErrorSavingSession(Object value1) {
    return 'Erro ao salvar sessão: $value1';
  }

  @override
  String get uiEveryDay => 'Todos os dias';

  @override
  String get uiExportCancelled => 'Exportação cancelada';

  @override
  String get uiExportFailed => 'Falha ao exportar';

  @override
  String get uiExportMarkdown => 'Exportar Markdown';

  @override
  String get uiExportNotebook => 'Exportar caderno';

  @override
  String get uiExportNotebooks => 'Exportar cadernos';

  @override
  String get uiExportPageAsMarkdown => 'Exportar página em Markdown';

  @override
  String get uiExportRawData => 'Exportar dados brutos';

  @override
  String get uiExportValidCardsOnly => 'Exportar somente os válidos';

  @override
  String get addToFavorites => 'Adicionar aos favoritos';

  @override
  String get removeFromFavorites => 'Remover dos favoritos';

  @override
  String get uiFavorite => 'Favorito';

  @override
  String uiField(Object name) {
    return 'Campo · $name';
  }

  @override
  String get uiFieldUnavailable => 'Campo indisponível';

  @override
  String get uiFileExported => 'Arquivo exportado';

  @override
  String get uiFindAndExportAnnotations => 'Busque e exporte anotações';

  @override
  String get uiFlashcardsAreDueForReview => 'Há flashcards para revisar';

  @override
  String get uiFolderAlreadyExists => 'Esta pasta já existe';

  @override
  String get uiFolderName => 'Nome da pasta';

  @override
  String get uiFolders => 'Pastas';

  @override
  String get drawingLayoutHint =>
      'Fonte e layout fixos para manter os desenhos alinhados ao texto.';

  @override
  String get uiFor1Hour => 'Por 1 hora';

  @override
  String get uiFor24Hours => 'Por 24 horas';

  @override
  String get uiFor7Days => 'Por 7 dias';

  @override
  String uiFreeSpaceOnPrompt(Object provider) {
    return 'Liberar espaço no $provider?';
  }

  @override
  String get uiFri => 'Sex';

  @override
  String get uiFromTheBeginning => 'Do início do livro';

  @override
  String get uiFromTheSelection => 'A partir da seleção';

  @override
  String get uiGoBackAndFix => 'Voltar para corrigir';

  @override
  String get uiHandwriting => 'Escrita à mão';

  @override
  String get uiHeading => 'Título';

  @override
  String get uiHide => 'Ocultar';

  @override
  String get uiHighlightAPassageWithoutANote =>
      'Realce o trecho sem adicionar nota';

  @override
  String get uiImportCouldNotBeSavedRetry =>
      'Falha ao salvar a importação. Tente novamente.';

  @override
  String get uiImportNotebooks => 'Importar cadernos';

  @override
  String get uiImportValidCards => 'Importar válidos';

  @override
  String get uiInbox => 'Caixa de entrada';

  @override
  String get uiIntervalInMinutes => 'Intervalo em minutos';

  @override
  String get uiInvalidName => 'Nome inválido';

  @override
  String uiInvalidRows(Object value1) {
    return 'Linhas inválidas: $value1';
  }

  @override
  String get uiItemDeleted => 'Item excluído';

  @override
  String itemsKeptLocked(Object count) => 'Itens bloqueados preservados: $count';

  @override
  String uiItemsDeleted(Object count) {
    return 'Itens excluídos: $count';
  }

  @override
  String get uiKeepOnPage => 'Manter na página';

  @override
  String get uiKeepRecording => 'Continuar gravando';

  @override
  String get uiKeyIdeas => 'Ideias principais';

  @override
  String get uiLastBackup => 'Último backup';

  @override
  String get uiLetter => 'Carta';

  @override
  String get uiLilac => 'Lilás';

  @override
  String get uiLinkBook => 'Vincular livro';

  @override
  String get uiLinkPage => 'Vincular página';

  @override
  String get uiLocalStorageUnavailable => 'Armazenamento local indisponível.';

  @override
  String get uiLocalVoice => 'Voz local';

  @override
  String get uiLock => 'Bloquear';

  @override
  String get uiMarkerWidth => 'Largura do marcador';

  @override
  String get uiMeeting => 'Reunião';

  @override
  String get uiMon => 'Seg';

  @override
  String get uiMoveDown => 'Descer';

  @override
  String get uiMoveToFolder => 'Mover para pasta';

  @override
  String get uiMoveToSection => 'Mover para seção';

  @override
  String get uiMoveUp => 'Subir';

  @override
  String get uiName => 'Nome';

  @override
  String get uiNewNotebook => 'Novo caderno';

  @override
  String get uiNewPage => 'Nova página';

  @override
  String get uiNewPageSize => 'Tamanho das novas páginas';

  @override
  String get uiNewSection => 'Nova seção';

  @override
  String get uiNextMonth => 'Próximo mês';

  @override
  String get uiNextSteps => 'Próximos passos';

  @override
  String get uiNoActiveCardsInThisSection => 'Sem cartões ativos nessa seção';

  @override
  String get uiNoBackupRecorded => 'Sem backup registrado';

  @override
  String get uiNoHighlightsOrNotesInThisBook =>
      'Este livro ainda não tem destaques ou notas.';

  @override
  String get uiNoItemsAvailable => 'Nenhum item disponível';

  @override
  String get uiNoResultsOnRecognizedPages =>
      'Nenhum resultado nas páginas reconhecidas.';

  @override
  String get uiNotebook => 'Caderno';

  @override
  String get uiNotebooks => 'Cadernos';

  @override
  String get uiNotebooksImportedAsCopies => 'Cadernos importados como cópias';

  @override
  String get uiNotes => 'Anotações';

  @override
  String get uiOff => 'Desativada';

  @override
  String get uiOnceADay => 'Uma vez ao dia';

  @override
  String get uiOnlyOnThisDevice => 'Somente neste aparelho';

  @override
  String get uiOnlyTheSelectedText => 'Só o trecho selecionado';

  @override
  String get uiOpenFailedRetry => 'Falha ao abrir. Tentar novamente';

  @override
  String get uiOpenLinksInASeparateWindow => 'Links em janela separada';

  @override
  String get uiOptionalTag => 'Tag opcional';

  @override
  String get uiPDFOnly => 'Somente PDF';

  @override
  String get uiPage => 'Página';

  @override
  String get uiPageFromBookHighlights => 'Página de destaques do livro';

  @override
  String get uiPageFromTemplate => 'Página com modelo';

  @override
  String uiPageNumber(Object value1) {
    return 'Página $value1';
  }

  @override
  String get uiParentFolder => 'Pasta anterior';

  @override
  String get uiPending => 'Pendente';

  @override
  String get uiPreviousMonth => 'Mês anterior';

  @override
  String get uiProgressNotSaved => 'Progresso não salvo';

  @override
  String get uiQuestions => 'Perguntas';

  @override
  String get uiQuotes => 'Citações';

  @override
  String get uiReadAloudOnReveal => 'Leitura ao revelar';

  @override
  String get uiReader => 'Leitor';

  @override
  String get uiReading => 'Leitura';

  @override
  String get uiReadingGoalHasNotBeenMet => 'Falta cumprir a meta de leitura';

  @override
  String get uiRecordOrListenOnThisPage => 'Grave ou ouça nesta página';

  @override
  String get uiRecordingAudioUpTo90S => 'Gravando áudio · até 90 s';

  @override
  String get uiRefreshVoices => 'Atualizar vozes';

  @override
  String get uiRemoveContentInACopy => 'Remova conteúdo em uma cópia';

  @override
  String get uiRename => 'Renomear';

  @override
  String uiRepairedStrokes(Object repaired) {
    return 'Traços reparados: $repaired';
  }

  @override
  String get uiResizePanes => 'Ajustar divisória';

  @override
  String get uiRestoreThisVersionPrompt => 'Restaurar esta versão?';

  @override
  String get uiResumeOnSave => 'Retomar ao salvar';

  @override
  String get uiRetry => 'Tentar novamente';

  @override
  String get uiReview => 'Revisão';

  @override
  String get uiReviewCalendar => 'Calendário de revisões';

  @override
  String get uiReviewFlashcardsInReadCon => 'Revisar flashcards no ReadCon';

  @override
  String get uiReviewInProgress => 'Revisão em andamento';

  @override
  String uiReviews(Object date, Object count) {
    return '$date · $count revisões';
  }

  @override
  String get uiSat => 'Sáb';

  @override
  String get uiSaveFailedRetry => 'Falha ao salvar. Tentar novamente';

  @override
  String get uiSaveOrDiscardTheRecordingPrompt =>
      'Salvar ou descartar a gravação?';

  @override
  String get saveAudioBeforeLeaving => 'Salve o áudio e aguarde a conclusão.';

  @override
  String get uiSaveVersion => 'Salvar versão';

  @override
  String get uiSavingLocally => 'Salvando no aparelho';

  @override
  String get uiSearchForTheSelection => 'Pesquise o trecho selecionado';

  @override
  String get uiSearchNamesAndContent => 'Buscar por nome ou conteúdo';

  @override
  String uiSearchingPDFFound(Object count) {
    return 'Pesquisando PDF · $count encontrados';
  }

  @override
  String get uiSection => 'Seção';

  @override
  String get lassoSelectionHint =>
      'Arraste um retângulo para selecionar traços, marcações, imagens e textos inseridos.';

  @override
  String get uiSelectAPassage => 'Selecione um trecho de texto';

  @override
  String get uiSelectAll => 'Selecionar tudo';

  @override
  String get uiSelectThePassageAgain => 'Selecione novamente o trecho.';

  @override
  String get uiSetAReferenceDistance => 'Defina uma distância de referência';

  @override
  String get uiShortcutsAndPenButton => 'Atalhos e botão da caneta';

  @override
  String get uiShow => 'Mostrar';

  @override
  String get uiShowNotebookInNavigation => 'Mostrar Notebook no menu';

  @override
  String get uiSidebar => 'Barra lateral';

  @override
  String get uiSkipPage => 'Pular página';

  @override
  String get uiSkipSection => 'Pular seção';

  @override
  String get unreadableBooksWarning =>
      'Alguns livros não puderam ser lidos. Os registros originais foram preservados. A exportação e a sincronização estão bloqueadas até a recuperação dos livros.';

  @override
  String get uiSource => 'Referência';

  @override
  String get uiSourceCode => 'Código-fonte';

  @override
  String get uiSpace => 'Espaço';

  @override
  String uiSpeed(Object value1) {
    return 'Velocidade · $value1%';
  }

  @override
  String get uiSplit => 'Dividir';

  @override
  String get uiSplitScreen => 'Dividir tela';

  @override
  String get uiStart => 'Início';

  @override
  String get uiStartReading => 'Começar a leitura';

  @override
  String get uiStrokes => 'traços';

  @override
  String get uiStudyReminders => 'Lembretes de estudo';

  @override
  String get uiSummary => 'Resumo';

  @override
  String get uiSun => 'Dom';

  @override
  String get uiSwapPanes => 'Trocar posições';

  @override
  String get uiSyncConfigured => 'Sincronização configurada';

  @override
  String get uiSyncStatusUnknown => 'Sincronização desconhecida';

  @override
  String get uiTTSFields => 'Campos do tipo TTS';

  @override
  String get uiTapAWordToStartReading =>
      'Toque na palavra para começar a leitura';

  @override
  String get uiTapDirectlyOnAWord =>
      'Toque diretamente em uma palavra do texto.';

  @override
  String get uiTapTheImageAndEnterACaption =>
      'Toque na imagem e escreva a legenda';

  @override
  String get uiTapToEditDuplicateOrDelete =>
      'Toque para editar, duplicar ou apagar';

  @override
  String get uiTapToInsertAndDragToMove =>
      'Toque para inserir e arraste para mover';

  @override
  String get uiTask => 'Tarefa';

  @override
  String get uiTeal => 'Turquesa';

  @override
  String get uiThemeColorsAndLanguage => 'Tema, cores e idioma';

  @override
  String get uiThirdPartyLicenses => 'Licenças de terceiros';

  @override
  String get uiThu => 'Qui';

  @override
  String get uiTime => 'Horário';

  @override
  String get uiTimeToStudy => 'Hora de estudar';

  @override
  String get uiToggleThePageBookmark => 'Marque ou desmarque a página';

  @override
  String uiTopic(Object value1) {
    return 'Tópico $value1';
  }

  @override
  String get uiTouchEnabled => 'Toque ativado.';

  @override
  String get uiTraceTheOutline => 'Trace o contorno da figura';

  @override
  String get uiTue => 'Ter';

  @override
  String get uiUnableToOpenLink => 'Não foi possível abrir o link';

  @override
  String uiUnavailable(Object value1) {
    return '$value1 indisponível';
  }

  @override
  String get uiUnlock => 'Desbloquear';

  @override
  String uiUnreadableItemsPreserved(Object invalid) {
    return 'Itens ilegíveis preservados: $invalid';
  }

  @override
  String uiUpToRemindersPerSelectedDay(Object value1) {
    return 'Até $value1 lembretes por dia escolhido.';
  }

  @override
  String get uiUseCurrentFilters => 'Usar filtros atuais';

  @override
  String get uiVersionHistory => 'Histórico de versões';

  @override
  String get uiVersionSaved => 'Versão salva';

  @override
  String get uiVibrateWhenReviewingFlashcards => 'Vibrar ao revisar flashcards';

  @override
  String get uiViewAnnouncements => 'Ver avisos';

  @override
  String get uiWed => 'Qua';

  @override
  String get uiWhatToRead => 'O que ler';

  @override
  String get uiWhenToNotify => 'Quando avisar';

  @override
  String get unreadableRecordsPreserved =>
      'Alguns registros não puderam ser lidos e foram preservados sem alterações.';

  @override
  String get unreadableRecordsWarning =>
      'Alguns registros não puderam ser lidos e foram preservados sem alterações. Exporte uma cópia de segurança antes de tentar recuperá-los.';

  @override
  String unusedBackupFilesWarning(Object count) {
    return 'O backup atual não usa $count arquivos de documentos ou áudio identificados há pelo menos 7 dias. A exclusão pode ser permanente. Se outro aparelho estiver sincronizando, cancele.';
  }

  @override
  String ankiArchiveInvalid(Object value1) {
    return 'O pacote Anki não é um arquivo ZIP válido: $value1';
  }

  @override
  String get ankiDatabaseMissing =>
      'O SQLite não gerou o banco de dados da coleção Anki.';

  @override
  String ankiMissingFile(Object value1) {
    return 'O arquivo $value1 não está no pacote Anki.';
  }

  @override
  String ankiVersionUnsupported(Object value1) {
    return 'Versão do pacote Anki incompatível: $value1';
  }

  @override
  String get ankiWal =>
      'O pacote contém um arquivo WAL separado. Exporte o baralho novamente pelo Anki.';

  @override
  String backupUploadFailure(Object value1) {
    return 'Falha no envio do backup (HTTP $value1).';
  }

  @override
  String get badAudioReference => 'Referência de áudio inválida';

  @override
  String get badReviewState => 'Estado de revisão inválido';

  @override
  String get bookWriteUnavailable =>
      'O livro não está disponível para gravação.';

  @override
  String get browserCameraRequired => 'Requer câmera no navegador';

  @override
  String get changedBackup =>
      'O backup mudou durante o envio. Sincronize novamente.';

  @override
  String get chooseCardFormat => 'Escolha APKG ou CSV.';

  @override
  String get closedLibrary => 'Biblioteca fechada.';

  @override
  String get corruptAudio => 'Áudio corrompido';

  @override
  String get corruptBlock => 'Bloco de documento corrompido.';

  @override
  String get documentLimit => 'O arquivo excede o limite de tamanho permitido.';

  @override
  String get documentReadFailure =>
      'Não foi possível ler o documento completo.';

  @override
  String get documentSyncChange => 'O documento mudou durante a sincronização.';

  @override
  String get driveFileDownloadFailed =>
      'Falha ao baixar arquivo do Google Drive';

  @override
  String get driveFileMissing => 'Arquivo ausente no Google Drive';

  @override
  String get duplicatePageId => 'Identificador de página duplicado';

  @override
  String get emptyAnkiPackage => 'O pacote Anki está vazio.';

  @override
  String get emptyBackup => 'Backup vazio.';

  @override
  String get emptyDocument => 'Documento vazio.';

  @override
  String get emptyExtract => 'Nenhum texto encontrado.';

  @override
  String failedWrite(Object value1) {
    return 'Falha ao gravar $value1';
  }

  @override
  String get fileOver8Mb => 'Arquivo maior que 8 MB.';

  @override
  String incompleteAnkiModel(Object value1, Object value2) {
    return 'Modelo Anki incompleto: $value1, cartão $value2';
  }

  @override
  String get incompleteDocument => 'Documento incompleto.';

  @override
  String get incompleteStorage =>
      'O armazenamento do documento está incompleto.';

  @override
  String invalidAnkiDatabase(Object value1) {
    return 'Banco de dados da coleção Anki inválido: $value1';
  }

  @override
  String get invalidAnkiMedia => 'Mapa de mídia do Anki inválido.';

  @override
  String get invalidAppearance => 'Preferências de aparência inválidas.';

  @override
  String get invalidBlockId => 'Identificador de bloco inválido.';

  @override
  String get invalidBook => 'Registro de livro inválido.';

  @override
  String get invalidCardPackage =>
      'Formato de pacote de flashcards incompatível.';

  @override
  String invalidClozeDetail(Object value1, Object value2) {
    return 'Cloze inválido em $value1: $value2';
  }

  @override
  String get invalidDeckRecord => 'Registro de baralho inválido.';

  @override
  String get invalidDocumentBlock =>
      'O bloco do documento está ausente ou é inválido.';

  @override
  String get invalidDocumentReference => 'Referência de documento inválida.';

  @override
  String get invalidJsonCatalog => 'Catálogo OPDS em JSON inválido.';

  @override
  String get invalidOneDriveAppFolder =>
      'Pasta do aplicativo inválida no OneDrive';

  @override
  String get invalidOneDriveResponse => 'Resposta inválida do OneDrive.';

  @override
  String get invalidOneDriveUrl => 'Endereço de download do OneDrive inválido';

  @override
  String get invalidPagination => 'Paginação inválida';

  @override
  String get invalidProtobufEncoding =>
      'Codificação de campo protobuf incompatível.';

  @override
  String get invalidProtobufField => 'Campo protobuf inválido.';

  @override
  String get invalidProtobufLength => 'Tamanho protobuf inválido.';

  @override
  String get invalidProtobufValue => 'Inteiro variável protobuf inválido.';

  @override
  String get invalidReadRange =>
      'A posição e o tamanho da leitura devem ser positivos.';

  @override
  String get invalidUploadAck => 'Confirmação de backup inválida.';

  @override
  String get closeSplitSync =>
      'Feche a tela dividida para baixar a biblioteca da nuvem.';

  @override
  String get libraryBusy =>
      'A biblioteca está em uso ou foi alterada. Repita a sincronização na biblioteca.';

  @override
  String get libraryWriteUnavailable =>
      'Biblioteca indisponível para gravação.';

  @override
  String get localContentsChanged => 'Conteúdo local alterado.';

  @override
  String get missingAnkiMetadata => 'Metadados da coleção Anki ausentes.';

  @override
  String get missingAttachment => 'Anexo ausente';

  @override
  String get missingAudio => 'Áudio ausente';

  @override
  String get missingEditorData => 'Dados do editor ausentes';

  @override
  String get missingLibraryDocument =>
      'O documento não foi encontrado na biblioteca.';

  @override
  String get missingNotebookVersion => 'Versão do caderno ausente';

  @override
  String get missingPdfMatch => 'Nenhum texto correspondente no PDF';

  @override
  String get missingRecording => 'O arquivo da gravação não foi encontrado.';

  @override
  String get missingStudyMigration => 'Migração de estudo ausente';

  @override
  String get missingUploadAck => 'O servidor não confirmou o avanço do envio.';

  @override
  String get missingVersionDate => 'Data da versão ausente';

  @override
  String get noAnkiCards => 'O pacote Anki não contém cartões.';

  @override
  String get noAnkiText => 'Nenhum cartão de texto Anki válido encontrado.';

  @override
  String get noCardsFound => 'Nenhum cartão encontrado.';

  @override
  String get noPackageDecks => 'O pacote não contém baralhos.';

  @override
  String get notOpds => 'O documento JSON não é um catálogo OPDS.';

  @override
  String get notebookReadConflict => 'Cadernos alterados durante a leitura.';

  @override
  String get notebookRetry => 'Os cadernos foram alterados. Tente novamente.';

  @override
  String get ocrWebOnly =>
      'O OCR de quadrinhos está disponível apenas no ReadCon Web.';

  @override
  String get oneDriveAppFolderMissing =>
      'Pasta do aplicativo indisponível no OneDrive';

  @override
  String get oneDriveBadCopy => 'A cópia do OneDrive é inválida.';

  @override
  String get oneDriveDownloadFailure => 'Falha no download do OneDrive';

  @override
  String get oneDriveFileDownloadFailed =>
      'Falha ao baixar arquivo do OneDrive';

  @override
  String get oneDriveFileMissing => 'Arquivo ausente no OneDrive';

  @override
  String get pendingPdf => 'PDF pendente';

  @override
  String recordingReadError(Object value1) {
    return 'Não foi possível ler o áudio gravado (HTTP $value1).';
  }

  @override
  String get redactionUnconfirmed =>
      'O mecanismo de PDF não confirmou todas as áreas de ocultação.';

  @override
  String get reopenToEdit =>
      'Cadernos alterados em outra aba. Reabra antes de editar.';

  @override
  String get reopenToRead =>
      'Cadernos alterados em outra aba. Reabra antes de ler.';

  @override
  String get saveNotebooksFirst =>
      'Salve as alterações pendentes em Cadernos e tente novamente.';

  @override
  String get savedReviewCardMismatch =>
      'Cartão incompatível com a revisão salva.';

  @override
  String get savedReviewDeckMismatch =>
      'Baralho incompatível com a revisão salva.';

  @override
  String get syncOneDriveWeb =>
      'A sincronização com OneDrive está disponível na versão Web.';

  @override
  String systemSpeechError(Object value1) {
    return 'Falha na síntese de voz do sistema: $value1';
  }

  @override
  String get unavailableLibrary => 'Biblioteca indisponível.';

  @override
  String get unbalancedAnkiTemplate =>
      'Modelo Anki com delimitadores incompatíveis';

  @override
  String get unclosedAnkiCondition => 'Condição sem fechamento no modelo Anki';

  @override
  String get unclosedQuote => 'Campo sem aspas de fechamento.';

  @override
  String get unsupportedFormat => 'Formato incompatível.';

  @override
  String get unsupportedStudySchema => 'Formato de estudo incompatível';

  @override
  String get generalDeckName => 'Geral';

  @override
  String get untitledDeck => 'Baralho';

  @override
  String get preparingSearch => 'Preparando a pesquisa…';

  @override
  String get studyByRating => 'Estudar por nota';

  @override
  String get noHistory => 'Sem histórico';

  @override
  String get notebookStatisticsTitle => 'Estatísticas dos cadernos';

  @override
  String get notebookStatsSections => 'Seções';

  @override
  String get notebookStatsPages => 'Páginas';

  @override
  String get notebookStatsWords => 'Palavras';

  @override
  String get notebookStatsContent => 'Conteúdo';

  @override
  String get notebookStatsCharacters => 'Caracteres';

  @override
  String get notebookStatsFavorites => 'Favoritos';

  @override
  String get notebookStatsBookPages => 'Páginas vinculadas a livros';

  @override
  String get notebookStatsLinks => 'Links entre páginas';

  @override
  String get notebookStatsVersions => 'Versões salvas';

  @override
  String get notebookStatsByNotebook => 'Por caderno';

  @override
  String get notebookStatsEmpty =>
      'Crie cadernos e páginas para ver estatísticas aqui.';

  @override
  String notebookStatsBreakdown(
    Object sections,
    Object pages,
    Object words,
    Object favorites,
  ) {
    return 'Seções: $sections · Páginas: $pages · Palavras: $words · Favoritos: $favorites';
  }

  @override
  String get errorUnexpected => 'Ocorreu um erro inesperado. Tente novamente.';

  @override
  String get errorNetwork => 'Falha de conexão. Verifique sua internet.';

  @override
  String get errorTimeout => 'A operação demorou demais. Tente novamente.';

  @override
  String get errorInvalidFile => 'Arquivo ou dados inválidos ou corrompidos.';

  @override
  String get supportReadCon => "Apoiar o ReadCon";

  @override
  String get supportDescription => "Se o ReadCon ajuda nos seus estudos, considere apoiar o desenvolvimento do projeto.";

  @override
  String get supportPixLabel => "Chave Pix";

  @override
  String get supportContactAction => "Copiar chave Pix";

  @override
  String get supportPixCopied => "Chave Pix copiada.";

  @override
  String get supportPixCopyFailed => "Não foi possível copiar a chave Pix.";

  @override
  String get supportContactFailed => "Não foi possível abrir o aplicativo de e-mail.";

  @override
  String get supportEmailSubject => "Apoio ao ReadCon";

  @override
  String get geminiNotebookPwa => "Gemini Notebook · PWA";

  @override
  String get notebookReadConNotebooks => "ReadCon · Cadernos";

  @override
  String get notebookPreparingPage => "Preparando página";

  @override
  String get notebookWriteHere => "Escreva aqui…";

  @override
  String get notebookCouldNotAttachFile => "Falha ao anexar arquivo";

  @override
  String get notebookDropOnlyImagesOnThePage => "Solte apenas imagens na página";

  @override
  String get notebookSelectTextFirst => "Selecione uma palavra ou trecho.";

  @override
  String get notebookEraserScope => 'A borracha apaga traços, formas e notas. O botão da caneta apaga só traços em contato com a tela.';

  @override
  String get notebookSavingAudio => "Salvando áudio…";

  @override
  String get notebookCouldNotAttachAudio => "Falha ao anexar áudio";

  @override
  String get notebookSaveAudio => "■ Salvar áudio";

  @override
  String get notebookMicrophoneUnavailable => "Microfone indisponível";

  @override
  String get notebookStrokeSettings => "Ajustes do traço";

  @override
  String get notebookCloseStrokeSettings => "Fechar ajustes do traço";

  @override
  String get notebookCustomColor => "Cor personalizada";

  @override
  String get notebookWidth => "Espessura";

  @override
  String get notebookRedo => "Refazer";

  @override
  String get notebookWritingMode => "Modo de escrita";

  @override
  String get notebookPan => "Mover";

  @override
  String get notebookLasso => "Laço";

  @override
  String get notebookConnector => "Conector";

  @override
  String get notebookDiamond => "Losango";

  @override
  String get notebookMindMap => "Mapa mental";

  @override
  String get notebookYellowNote => "Nota amarela";

  @override
  String get notebookBlueNote => "Nota azul";

  @override
  String get notebookGreenNote => "Nota verde";

  @override
  String get notebookPurpleNote => "Nota roxa";

  @override
  String get notebookStroke => "Traço";

  @override
  String get notebookQuote => "Citação";

  @override
  String get notebookTable => "Tabela";

  @override
  String get notebookKanban => "Kanban";

  @override
  String get notebookAttachment => "Anexo";

  @override
  String get notebookUnderline => "Sublinhar";

  @override
  String get notebookStrike => "Tachar";

  @override
  String get notebookHighlight => "Realçar";

  @override
  String get notebookPaper => "Papel";

  @override
  String get notebookPlain => "Liso";

  @override
  String get notebookRuled => "Pautado";

  @override
  String get notebookGrid => "Quadriculado";

  @override
  String get notebookFullWidth => "Tela inteira";

  @override
  String get notebookPageWidth => "Largura da página";

  @override
  String get notebookStartAudioRecording => "Iniciar gravação de áudio?";

  @override
  String get notebookPrintPDF => "Imprimir / PDF";

  @override
  String get notebookBranch => "Ramo";

  @override
  String get notebookMoveToPreviousColumn => "Mover para a coluna anterior";

  @override
  String get notebookMoveToNextColumn => "Mover para a próxima coluna";

  @override
  String get notebookResizeBlock => "Redimensionar bloco";

  @override
  String get notebookIdea => "Ideia";

  @override
  String get notebookUntitled => "Sem título";

  @override
  String get notebookTableView => "Tabela";

  @override
  String get notebookKanbanView => "Kanban";

  @override
  String get notebookNewRecord => "Novo registro";

  @override
  String get notebookNewGroup => "Novo grupo";

  @override
  String get notebookGroup => "Grupo";

  @override
  String get notebookUngroups => "Sem grupo";

  @override
  String get notebookProperties => "Propriedades";

  @override
  String get notebookFilter => "Filtrar";

  @override
  String get notebookSort => "Ordenar";

  @override
  String get notebookLayout => "Disposição";

  @override
  String get notebookMoveLeft => "Mover para a esquerda";

  @override
  String get notebookMoveRight => "Mover para a direita";

  @override
  String get notebookAddFilter => "Adicionar filtro";

  @override
  String get notebookAddSort => "Adicionar ordenação";

  @override
  String get notebookGroupBy => "Agrupar por";

  @override
  String get notebookRemoveGrouping => "Remover agrupamento";

  @override
  String get notebookAddFilterGroup => "Adicionar grupo de filtros";

  @override
  String get notebookNewSort => "Nova ordenação";

  @override
  String get notebookNewFilter => "Novo filtro";

  @override
  String get notebookAddProperty => "Adicionar propriedade";

  @override
  String get notebookHeadings => "Títulos";

  @override
  String get notebookStyle => "Estilo";

  @override
  String get notebookContentMedia => "Conteúdo e mídia";

  @override
  String get notebookDocumentGroupFrame => "Grupos e quadros";

  @override
  String get notebookDate => "Data";

  @override
  String get notebookDatabase => "Dados";

  @override
  String get notebookActions => "Ações";

  @override
  String get notebookOtherHeadings => "Outros títulos";

  @override
  String get notebookInlineEquation => "Equação no texto";

  @override
  String get notebookNewDoc => "Novo documento";

  @override
  String get notebookLinkedDoc => "Documento vinculado";

  @override
  String get notebookEquation => "Equação";

  @override
  String get notebookTomorrow => "Amanhã";

  @override
  String get notebookYesterday => "Ontem";

  @override
  String get notebookNow => "Agora";

  @override
  String get notebookTodo => "Tarefa";

  @override
  String get notebookMoveUp => "Mover para cima";

  @override
  String get notebookMoveDown => "Mover para baixo";

  @override
  String get notebookBulletedList => "Lista com marcadores";

  @override
  String get notebookNumberedList => "Lista numerada";

  @override
  String get notebookToDoList => "Lista de tarefas";

  @override
  String get notebookCodeBlock => "Bloco de código";

  @override
  String get notebookDivider => "Divisória";

  @override
  String get notebookStartTypingWithPlainText => "Escreva um texto simples.";

  @override
  String get notebookCreateABulletedList => "Crie uma lista com marcadores.";

  @override
  String get notebookCreateANumberedList => "Crie uma lista numerada.";

  @override
  String get notebookAddTasksToAToDoList => "Adicione tarefas à lista.";

  @override
  String get notebookCodeSnippetWithFormatting => "Código com formatação.";

  @override
  String get notebookAddABlockquoteForEmphasis => "Destaque uma citação.";

  @override
  String get notebookVisuallySeparateContent => "Separe as seções.";

  @override
  String get notebookCreateAEquationBlock => "Insira uma equação.";

  @override
  String get notebookStartANewDocument => "Crie outro documento.";

  @override
  String get notebookLinkToAnotherDocument => "Crie um vínculo com outro documento.";

  @override
  String get notebookInsertAnImage => "Insira uma imagem.";

  @override
  String get notebookAddABookmarkForReference => "Salve um link de referência.";

  @override
  String get notebookAttachAFileToDocument => "Anexe um arquivo.";

  @override
  String get notebookEmbedAYouTubeVideo => "Insira um vídeo do YouTube.";

  @override
  String get notebookLinkToAGitHubRepository => "Vincule um repositório do GitHub.";

  @override
  String get notebookEmbedAFigmaDocument => "Insira um arquivo do Figma.";

  @override
  String get notebookDisplayItemsInATableFormat => "Organize os itens em uma tabela.";

  @override
  String get notebookVisualizeDataInADashboard => "Organize dados em colunas.";

  @override
  String get notebookShiftThisLineUp => "Mova esta linha para cima.";

  @override
  String get notebookShiftThisLineDown => "Mova esta linha para baixo.";

  @override
  String get notebookCopyThisLineToClipboard => "Copie esta linha.";

  @override
  String get notebookCreateADuplicateOfThisLine => "Duplique esta linha.";

  @override
  String get notebookRemoveThisLinePermanently => "Exclua esta linha.";

  @override
  String get notebookHeading1 => "Título 1";

  @override
  String get notebookHeadingsInTheLargestFont => "Título de nível 1.";

  @override
  String get notebookHeading2 => "Título 2";

  @override
  String get notebookHeadingsInThe2ndFontSize => "Título de nível 2.";

  @override
  String get notebookHeading3 => "Título 3";

  @override
  String get notebookHeadingsInThe3rdFontSize => "Título de nível 3.";

  @override
  String get notebookHeading4 => "Título 4";

  @override
  String get notebookHeadingsInThe4thFontSize => "Título de nível 4.";

  @override
  String get notebookHeading5 => "Título 5";

  @override
  String get notebookHeadingsInThe5thFontSize => "Título de nível 5.";

  @override
  String get notebookHeading6 => "Título 6";

  @override
  String get notebookHeadingsInThe6thFontSize => "Título de nível 6.";

  @override
  String get notebookStatus => "Situação";

  @override
  String get notebookTODO => "A fazer";

  @override
  String get notebookInProgress => "Em andamento";

  @override
  String get notebookDone => "Concluída";

  @override
  String get notebookMore => "a mais";

  @override
  String get bridgeClose => "Fechar";

  @override
  String get defaultDeck => "Padrão";

  @override
  String get positionSaveFailed => "Não foi possível salvar a posição de leitura.";

  @override
  String get bridgeContinueWithOneDrive => "Continuar com OneDrive";

  @override
  String get bridgeContinueWithGoogleDrive => "Continuar com Google Drive";

  @override
  String get bridgeConnectToOneDrive => "Conectar ao OneDrive";

  @override
  String get bridgeConnectToGoogleDrive => "Conectar ao Google Drive";

  @override
  String get bridgeIfYouAreAlreadySignedIn => "Se você já entrou na sua conta no Chrome, pode usar essa sessão. Depois, volte ao ReadCon.";

  @override
  String get bridgeContinueInChrome => "Continuar no Chrome";

  @override
  String get bridgeFinishSigningInToChromeReturn => "Conclua o login no Chrome. Se o retorno não for automático, volte ao ReadCon. Se o Chrome não abrir, continue na janela atual.";

  @override
  String get bridgeContinueInThisWindow => "Continuar na janela atual";

  @override
  String get bridgeReturnToReadConYouCanClose => "Volte ao ReadCon. Você pode fechar esta janela.";

  @override
  String get bridgeCompletingAuthorization => "Concluindo autorização…";

  @override
  String get bridgeReturnToReadConToContinueIf => "Volte ao ReadCon para continuar. Se esta guia permanecer aberta, feche-a e toque no ícone do app.";

  @override
  String get bridgeAuthorizationFailedReturnToReadConAnd => "Falha na autorização. Volte ao ReadCon e tente novamente.";

  @override
  String get bridgeTheOCREngineHasNotLoaded => "O mecanismo OCR ainda não foi carregado.";

  @override
  String get bridgeNoOCRModelIsConfiguredFor => "O idioma selecionado não possui modelo OCR configurado.";

  @override
  String get bridgeCheckGoogleLoginConfigurationAndConnectivity => "Login Google indisponível. Confira a configuração e a conexão.";

  @override
  String get bridgePleaseGrantNotebookAccess => "Autorize o acesso ao Notebook.";

  @override
  String get bridgeAllowPopUpsAndRetry => "Permita pop-ups e tente novamente.";

  @override
  String get bridgeSignInCancelled => "Login cancelado.";

  @override
  String get bridgeAccountMismatchUseSwitchAccount => "Conta diferente da vinculada. Use Trocar conta.";

  @override
  String get bridgeCouldNotSaveAccountLink => "Não foi possível salvar o vínculo.";

  @override
  String get bridgeCheckSourceContentFormatAndLimits => "Confira o conteúdo, o formato e os limites da fonte.";

  @override
  String get bridgeSessionExpiredReconnect => "Sessão expirada. Conecte novamente.";

  @override
  String get bridgeCheckAPIEnablementPermissionsAndPersonal => "Acesso negado. Verifique a API, as permissões e se a conta é pessoal.";

  @override
  String get bridgeItemUnavailableSignInOnThe => "Item indisponível. No primeiro uso, entre no site do Gemini Notebook.";

  @override
  String get bridgeRateLimitReachedTryLater => "Limite atingido. Tente mais tarde.";

  @override
  String get bridgeLimitOf200MiBPerFile => "O limite é 200 MiB por arquivo ou 1 MB por texto.";

  @override
  String get bridgeReconnect => "Reconectar";

  @override
  String get bridgeUnableToFinishCheckYourConnection => "Não foi possível concluir. Verifique sua conexão e tente novamente.";

  @override
  String get bridgeOpenInGoogle => "Abrir no Google ↗";

  @override
  String get bridgeStudyThisSource => "Estudar esta fonte";

  @override
  String get bridgeStudyInReadCon => "Estudar no ReadCon";

  @override
  String get bridgeNotebookName => "Nome do notebook";

  @override
  String get bridgeFile => "Arquivo";

  @override
  String get bridgeSourceType => "Tipo de fonte";

  @override
  String get bridgeOptionalTitle => "Título opcional";

  @override
  String get bridgeSourceWillBeSentToGemini => "A fonte será enviada ao Gemini Notebook de ";

  @override
  String get bridgeConnectGoogleAccount => "Conectar conta Google";

  @override
  String get bridgeSwitchAccount => "Trocar conta";

  @override
  String get bridgeUnlink => "Desvincular";

  @override
  String get bridgePracticeQuestionsExploreMindMapsListen => "Resolva questões, explore mapas mentais, ouça áudios e leia quadrinhos com seus materiais.";

  @override
  String get bridgeUseAPersonalGoogleAccountIt => "Use uma conta Google pessoal. Ela pode ser diferente da conta que sincroniza o ReadCon.";

  @override
  String get bridgeReadConSyncsTheAccountIDAuthorize => "O ReadCon sincroniza o identificador da conta. Autorize o acesso em cada aparelho.";

  @override
  String get bridgeChatStudioSharingAndDeletionAre => "Chat, Estúdio, compartilhamento e exclusão ficam no Google.";

  @override
  String get bridgeBack => "← Voltar";

  @override
  String get bridgeAllNotebooks => "Todos os notebooks";

  @override
  String get bridgeMyNotebooks => "Meus notebooks";

  @override
  String get bridgeSharedWithMe => "Compartilhados comigo";

  @override
  String get bridgeOwnership => "Propriedade";

  @override
  String get bridgeRefresh => "Atualizar";

  @override
  String get bridgeAddSource => "Adicionar fonte";

  @override
  String get bridgeNewNotebook => "Novo notebook";

  @override
  String get bridgeSearchSources => "Buscar fontes";

  @override
  String get bridgeSearchNotebooks => "Buscar notebooks";

  @override
  String get bridgeReady => "Pronta";

  @override
  String get bridgeProcessing => "Processando";

  @override
  String get bridgeFailed => "Falhou";

  @override
  String get bridgeDeleting => "Excluindo";

  @override
  String get bridgeViewOriginal => "Ver original ↗";

  @override
  String get bridgeNoResults => "Nenhum resultado.";

  @override
  String get bridgeAddYourFirstSource => "Adicione a primeira fonte.";

  @override
  String get bridgeNoNotebooksHere => "Nenhum notebook aqui.";

  @override
  String get bridgeRefreshToCheckTheSource => "Use Atualizar para consultar a fonte.";

  @override
  String get bridgePasteTextOrOpenFile => "Colar texto ou abrir arquivo";

  @override
  String get bridgePasteYourStudyMaterialHere => "Cole aqui o conteúdo que quer estudar…";

  @override
  String get bridgeSelectMaterialOrPasteSomeStudy => "Escolha um material do ReadCon ou cole um trecho de estudo.";

  @override
  String get bridgeIncludeAFullSentenceToMake => "Inclua pelo menos uma frase completa para gerar uma questão.";

  @override
  String get bridgeCorrect => "Acertos";

  @override
  String get bridgeTryAgain => "Tentar de novo";

  @override
  String get bridgeCompleteTheSentence => "Complete o trecho";

  @override
  String get bridgeCorrectResponse => "Resposta correta!";

  @override
  String get bridgeCorrectAnswer => "Resposta correta: ";

  @override
  String get bridgeSeeScore => "Ver resultado";

  @override
  String get bridgeNext => "Próxima";

  @override
  String get bridgeYourAnswer => "Sua resposta";

  @override
  String get bridgeCheck => "Conferir";

  @override
  String get bridgeOther => "Outros";

  @override
  String get bridgeUnsupportedAudioFormat => "Formato de áudio incompatível.";

  @override
  String get bridgeVoiceUnavailableOpenAnAudioFile => "Voz indisponível. Abra um áudio do aparelho.";

  @override
  String get bridgeResume => "Continuar";

  @override
  String get bridgeUnableToPlayVoice => "Não foi possível reproduzir a voz.";

  @override
  String get bridgeStop => "Parar";

  @override
  String get bridgePrevious => "Anterior";

  @override
  String get bridgeReadMore => "Ler mais";

  @override
  String get bridgeUseUpTo1MBOf => "Use um texto de até 1 MB, áudio ou imagens. Para PDFs, escolha os realces do leitor.";

  @override
  String get bridgeCouldNotOpenFile => "Falha ao abrir o arquivo.";

  @override
  String get bridgeBackToNotebook => "Voltar ao Notebook";

  @override
  String get bridgeUseNotesAndHighlightsPasteText => "Use anotações e realces, cole um texto ou abra arquivos. As atividades são feitas neste aparelho.";

  @override
  String get bridgeMyMaterial => "Meu material";

  @override
  String get bridgeTextAudioOrComicImages => "Texto, áudio ou imagens dos quadrinhos";

  @override
  String get bridgePracticeQuestions => "Resolver questões";

  @override
  String get bridgeListen => "Ouvir áudio";

  @override
  String get bridgeComics => "Quadrinhos";

  @override
  String get bridgeLoadingReadCon => "Carregando ReadCon…";

  @override
  String get bridgeWaitingForLibraryAccessCloseReadCon => "Aguardando acesso à biblioteca. Se o ReadCon estiver aberto em outra aba, feche-a para continuar aqui.";

  @override
  String get bridgeCouldNotOpenTheLibrarySafely => "Não foi possível abrir a biblioteca com segurança. Recarregue a página.";

  @override
  String get bridgeReadConIsOpenInAnotherTab => "ReadCon já está aberto em outra aba. Para evitar conflitos, edite a biblioteca em apenas uma delas.";

  @override
  String get bridgeTimeToReviewYourCards => "Hora de revisar seus cartões.";

  @override
  String get bridgeCouldNotOpenTheFileTry => "Não foi possível abrir o arquivo. Tente importar pelo menu de cartões.";

  @override
  String get bridgeMicrosoftConfig => "MICROSOFT_OAUTH_WEB_CLIENT_ID não está configurado.";

  @override
  String get bridgeMicrosoftLoad => "Não foi possível carregar a biblioteca de autenticação da Microsoft.";

  @override
  String get bridgePdfRenderer => "O recorte ou a rotação do PDF exige o renderizador original.";

  @override
  String get bridgeMissingManifest => "O manifesto de cache do Flutter está indisponível.";

  @override
  String get bridgeMissingAsset => "Arquivo do ReadCon ausente: ";

  @override
  String get bridgeInstalled => "Instalação confirmada";

  @override
  String get bridgeOpenInstalled => "Abra o ReadCon pelo ícone na tela inicial ou na lista de aplicativos. Ele pode levar alguns segundos para aparecer.";

  @override
  String get bridgeCloseNow => "Fechar agora";

  @override
  String get bridgeCloseManually => "Você pode fechar esta guia manualmente. A biblioteca já está liberada para o app.";

  @override
  String get bridgeCountdown => "Vamos tentar fechar esta guia em %s s.";

  @override
  String get pwaName => "ReadCon — Estudos para concursos";

  @override
  String get pwaDescription => "Leia PDFs, faça anotações e revise com flashcards para concursos públicos.";

  @override
  String get cardPlaceholder => "texto";

  @override
  String get unitExamples => "Ex.: cm, m, mm";

  @override
  String get filePickerUnavailable => "O seletor de arquivos está indisponível.";

  @override
  String get invalidVersion => "Versão inválida. Use o formato X.Y.Z.";

  @override
  String get emptySearchQuery => "Selecione um texto para pesquisar.";

  @override
  String get unsupportedSearchTool => "Esta ferramenta não permite pesquisas externas.";

  @override
  String shortHours(int value) => "$value h";

  @override
  String shortDays(int value) => "$value d";

  @override
  String secondsPerAnswer(String value) => "$value s por resposta";

  @override
  String audioStorageSize(String value) => "Áudio · $value MiB";

  @override
  String bridgeAssetFailure(String path) => "Falha ao carregar $path.";

  @override
  String get bridgeCameraPreview => "Prévia da câmera";

  @override
  String get bridgePreviewTitle => "ReadCon Teste";

  @override
  String get bridgePreviewWarning => "Esta versão usa a mesma biblioteca do ReadCon. Alterações e exclusões valem nas duas versões.";

  @override
  String get bridgePreviewPassword => "Senha de teste";

  @override
  String get bridgePreviewEnter => "Entrar";

  @override
  String get bridgePreviewPasswordFormat => "Use de 12 a 128 caracteres ASCII visíveis, sem espaços.";

  @override
  String get bridgePreviewChecking => "Verificando…";

  @override
  String get bridgePreviewWrongPassword => "Senha incorreta. Tente novamente.";

  @override
  String get bridgePreviewMismatch => "Versões diferentes. Recarregue a página após a publicação.";

  @override
  String get bridgePreviewLoadError => "Falha ao carregar. Recarregue a página.";

  @override
  String get bridgePreviewOffline => "Não foi possível abrir a versão de teste. Confira a conexão e tente de novo.";

  @override
  String get studyAlertBoth => "Há flashcards para revisar e sua meta de leitura ainda está pendente.";

  @override
  String get studyAlertCards => "Você tem flashcards para revisar.";

  @override
  String get studyAlertGoal => "Que tal ler um pouco para completar sua meta de hoje?";

  @override
  String get studyAlertGeneral => "Hora de estudar. Retome seus estudos no ReadCon.";
}
