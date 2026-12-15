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
  String get translateSelection => 'Traduzir seleção';

  @override
  String get translateWord => 'Traduzir palavra ou trecho';

  @override
  String get sourceLanguage => 'Idioma original';

  @override
  String get targetLanguage => 'Traduzir para';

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
  String get cancel => 'Cancelar';

  @override
  String get close => 'Fechar';

  @override
  String get translate => 'Traduzir';

  @override
  String get lookupTerm => 'Pesquisar termo';

  @override
  String get englishTerm => 'Termo em inglês';

  @override
  String get termHint => 'Ex.: procurement';

  @override
  String get selectionRequired => 'Selecione um trecho para traduzir.';

  @override
  String get chooseDifferentLanguages => 'Escolha idiomas diferentes.';

  @override
  String get preparingTranslation => 'Preparando a tradução no dispositivo…';

  @override
  String translationError(Object error) {
    return 'Não foi possível traduzir o trecho: $error';
  }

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
  String get onDeviceTranslationHint =>
      'Os modelos português-inglês são baixados sob demanda do GitHub; a tradução permanece no dispositivo. Outros idiomas móveis usam modelos locais.';

  @override
  String get windowsTranslationUnavailable =>
      'A tradução offline no Windows funciona atualmente apenas entre português e inglês. Nenhum texto é enviado a um serviço externo.';

  @override
  String translatedFromTo(Object source, Object target) {
    return 'Tradução · $source → $target';
  }

  @override
  String get searchAnnotations => 'Pesquisar todas as marcações e notas';

  @override
  String get statistics => 'Estatísticas';

  @override
  String get backupSyncUpdates => 'Cópias, sincronização e atualizações';

  @override
  String get checkingUpdates => 'Verificando atualizações…';

  @override
  String get checkUpdates => 'Verificar atualizações';

  @override
  String get exportCopy => 'Exportar cópia';

  @override
  String get restoreCopy => 'Restaurar cópia';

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
}
