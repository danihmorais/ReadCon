# Navegação e conforto no leitor

Use o menu de três pontos do leitor. Os ajustes de leitura são salvos por livro. Para consultar uma palavra, selecione o texto e abra o dicionário na barra de seleção.

## Sumário

O leitor carrega o índice interno do PDF e os destinos do EPUB 3 (nav) e EPUB 2 (NCX). No EPUB sem índice, usa os títulos do conteúdo ou o nome do arquivo do capítulo. Um índice apenas impresso ou digitalizado em PDF não produz capítulos automaticamente.

Pesquise pelo título, expanda os grupos e toque em um capítulo. A opção **Voltar à posição anterior** retorna à página ou ao trecho de origem. Use **+** para criar um capítulo na posição atual. O lápis permite renomear, reposicionar ou excluir capítulos manuais. O índice original fica intacto. Os destinos manuais usam páginas em PDF e CBZ e posições no texto em livros com fonte ajustável.

## Conforto de leitura

- Em texto, ajuste margens laterais, justificação e hifenização. Esta usa regras aproximadas de separação em português e hífens opcionais. O mecanismo de renderização determina a quebra. O texto utilizado pela busca, marcações e voz permanece original. Livros com desenhos mantêm a diagramação para evitar desalinhamentos.
- Em PDF de uma página por vez, o recorte amplia o centro da página, de 0 a 25% por lateral. É um ajuste manual de visualização. O arquivo original e as coordenadas das anotações permanecem intactos.
- **Tempo restante estimado** considera o livro e, quando houver sumário, o trecho até a próxima entrada. O cálculo inicial usa 1.320 caracteres ou uma página por minuto. Após um minuto com avanço, considera o ritmo da sessão. Saltos de páginas podem afetar a estimativa.
- **Rolagem automática** permite escolher entre 5 e 120 segundos por tela. O movimento é contínuo em textos verticais de uma coluna e PDF vertical de uma página. Nos demais modos avança uma tela por vez. Um toque ou a saída do aplicativo interrompe a leitura automática.
- O dicionário permite escolher português ou inglês. A consulta exige conexão e envia o termo confirmado ao Wikcionário ou à Free Dictionary API. As definições em português são trechos do Wikcionário com link para o verbete e seus autores, sob [CC BY-SA](https://creativecommons.org/licenses/by-sa/4.0/).

## Verificação

Execute `flutter test test/reader_navigation_test.dart test/reader_archive_test.dart test/widget_test.dart`. No PWA, teste um PDF com índice e outro digitalizado, EPUB 2 e 3, rotação, duas páginas e modo leitura. Verifique retorno, seleção de palavras acentuadas, leitura em voz alta, interrupção ao tocar, restauração após fechar o livro e alinhamento de traços após aplicar e zerar o recorte.
