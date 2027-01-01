# Seleção, caneta e anotações do leitor

## Uso

- Em PDF e nos textos selecionáveis da Biblioteca, Copiar e Selecionar tudo ficam na barra de ações. A cópia de PDF respeita a permissão do documento. No Modo leitura com as barras ocultas, uma seleção iniciada nos últimos 120 pontos lógicos da tela leva as ações para o alto.
- Com a caneta ativa, amplie com dois dedos e mova os dois na mesma direção. O leitor limita a translação às bordas da página e o zoom entre 1 e 5 vezes.
- Desfazer e Refazer ficam na barra de ferramentas. Use Ctrl+Z, Ctrl+Y ou Ctrl+Shift+Z. No iPad e no Mac também é possível usar Command. O histórico mantém até 50 edições por sessão do livro, incluindo traços, formas, destaques, imagens e textos. Uma edição após desfazer descarta a opção de refazer as ações seguintes. Áudio e marcadores de página continuam usando o aviso temporário.
- Em Propriedades, ajuste a espessura ou informe uma cor no formato #RRGGBB. O controle afeta os traços. Preenchimentos de destaque não têm contorno.
- Para medir área ou perímetro, toque em pelo menos três vértices da mesma página. Para comprimento de várias linhas, use dois ou mais. Remova o último ponto, cancele ou escolha Concluir medição. Arrastar desde o primeiro contato mantém a medição à mão livre. Para salvar o resultado, escolha a ação de manter na página.
- Para tarjar, desenhe um retângulo e escolha Marcar outra área. Repita nas páginas necessárias e confirme a exportação uma vez. O diálogo mostra o número de cada página e a quantidade de áreas. Cancelar ou mudar de ferramenta descarta a marcação pendente. O leitor processa as regiões de cada página em conjunto e só oferece o arquivo ao terminar todas as páginas.

## Exportação no PWA

Em Marcações e textos salvos, **Exportar PDF editável completo** gera uma cópia a partir do original e inclui as marcações visíveis de todas as páginas, independentemente do filtro da lista. O texto de uma nota de destaque vai no campo Contents. Respostas são vinculadas à anotação original por IRT.

Desenhos a tinta, linhas, retângulos, elipses, polígonos, polilinhas, texto livre e marcações de texto compatíveis usam os tipos nativos do PDF. Imagens e formas complexas usam anotações Stamp com aparência própria. O leitor externo pode mover ou apagar o carimbo, mas a edição dos elementos internos continua no ReadCon. A espessura da tinta nativa é uniforme. A disponibilidade de edição e resposta varia conforme o leitor de destino.

**Para ocultar informações, use a exportação da ferramenta de tarja.** A exportação editável contém o conteúdo original. As tarjas pendentes são apenas uma prévia. A exportação com tarjas usa outra rotina e preserva o livro de origem. Confira o texto extraído, anexos, comentários, metadados e demais páginas antes de compartilhar.

## Verificação

Execute flutter test e, com pdf-lib instalado, node test/reader_editable_pdf.cjs e node test/reader_pdf_geometry.cjs. Os testes cobrem restauração de destaques de várias páginas, objetos protegidos, histórico, deslocamento, seleção com barras ocultas e visíveis, duas regiões de remoção e coordenadas com recorte nas quatro rotações.

Para homologar em dispositivo, repita em retrato e paisagem, no PWA instalado e em /app-teste/.

1. Selecione palavras na primeira e na última linha. Arraste as alças, copie e confira o texto colado. Repita com duas páginas.
2. Amplie com dois dedos e desloque a página horizontalmente e verticalmente. Levante um dedo, retome o gesto e verifique se não houve desenho acidental.
3. Desenhe, edite espessura e cor, apague, desfaça e refaça. Reabra o livro e verifique o resultado persistido.
4. Meça um triângulo por toques, corrija um vértice e compare o resultado com as dimensões conhecidas.
5. Tarje cinco trechos em duas páginas e confira a única cópia. Em outro documento, exporte um destaque com nota e uma forma, abra em outro editor de PDF e teste a edição e a remoção.
