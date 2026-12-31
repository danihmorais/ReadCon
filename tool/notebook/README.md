# Cadernos no ReadCon

No PWA, abra Cadernos, crie um caderno e uma seção. O menu da seção oferece modelos de página e extração dos destaques e notas de um livro. A estrela fixa um item no topo da lista. A busca percorre as subseções e o texto das páginas.

No menu de três pontos da seção, escolha **Tamanho das novas páginas**. Automático, A4, A5 e Carta valem para as próximas páginas dessa seção, inclusive as criadas com modelos ou destaques. Mover ou duplicar uma página preserva o formato original.

Na barra da página, abra **Largura da página** (o botão mostra o valor atual) para trocar o formato só daquela página. A4, A5 e Carta usam orientação retrato. A linha horizontal marca o limite de cada folha. O conteúdo continua abaixo dela e o navegador faz a paginação em **Imprimir / PDF**. Confira a prévia e selecione o mesmo tamanho de papel na impressora. Desenhos existentes não são redimensionados ao trocar para uma folha menor.

Arraste uma ou mais imagens do dispositivo e solte sobre um parágrafo para inseri-las logo depois dele ou em uma área vazia para anexá-las ao final. Em telas de toque, também é possível usar **Inserir → Imagem**.

Na página, selecione um trecho para formatar. Use a barra horizontal, o menu Inserir ou digite `/` em uma linha vazia. Na mesma barra, o menu Ferramentas permite desenhar diretamente no papel com seleção, laço, caneta, borracha, notas coloridas, formas, conectores e mapa mental. O atalho da S Pen usa a preferência de borracha do leitor e apaga apenas traços de caneta em contato com a tela. Os dois segundos de proteção suprimem o menu de contexto. A borracha da barra também apaga figuras e notas. O movimento é simulado no teste em Chromium. O suporte ao botão depende dos eventos emitidos pelo dispositivo.

Com o **Laço**, contorne a região desejada. Um gesto em linha reta ou com menos de quatro pixels de desvio perpendicular não seleciona objetos. Para conferir, atravesse dois traços em linha reta e verifique se a ação de excluir permanece oculta. Em seguida, contorne os dois traços e mova a seleção.

Quando o navegador informa o estado do botão lateral, soltá-lo encerra a borracha mesmo com a ponta ainda na tela. Em dispositivos que sinalizam o atalho apenas durante a aproximação, o gesto continua até levantar a ponta. Ao sair da folha, a borracha percorre o trecho até a borda visível. Ao voltar, começa outro trecho sem ligar os pontos através do papel.

O menu da página permite criar flashcards, vincular livros e páginas, mover, duplicar e restaurar versões. As referências de volta aparecem na página vinculada. Há até dez versões por página. Uma edição cria uma versão anterior no primeiro evento de alteração e, com edição contínua, a cada cinco minutos. É possível salvar um ponto de restauração manualmente.

## Arquivos e sincronização

A exportação de Cadernos é um arquivo JSON do ReadCon com a árvore, documentos binários em base64, anexos e histórico. A importação adiciona cópias e remapeia os links internos. Esse arquivo não é um arquivo proprietário do OneNote ou do AFFiNE. O formato APKG dos baralhos continua separado.

O backup completo do ReadCon inclui Cadernos e remapeia os livros restaurados. A sincronização usa os fluxos de Google Drive e OneDrive existentes, com escolha de direção em caso de conflito e envio em partes para backups grandes. O ReadCon não impõe um limite de tamanho total para sincronizar documentos e cadernos. Volte à Biblioteca antes de aplicar uma cópia remota. O editor local não mantém uma sessão nos servidores do AFFiNE. O histórico e os anexos ocupam armazenamento do navegador. Exporte uma cópia antes de limpar dados do PWA.

## Compilação e licenças

Execute na raiz antes de compilar o PWA com Flutter.

```sh
(cd tool/notebook && npm ci --ignore-scripts --no-audit --no-fund && node build.mjs)
```

A interface de navegação, o armazenamento e as integrações são do ReadCon. O editor é carregado de um documento local isolado para separar os estilos e eventos de teclado do Flutter. O build usa o editor de página do [BlockSuite](https://github.com/toeverything/blocksuite/tree/df177511c94f1df7f63a06ed1d855a4185a34597), mantido pela TOEVERYTHING. A versão empacotada 0.19.5 declara MPL-2.0, assim como o arquivo de licença de @toeverything/theme. Os ícones @blocksuite/icons são MIT. A licença própria do ReadCon não substitui as licenças dos componentes de terceiros. Consulte também a [licença por diretório do AFFiNE](https://github.com/toeverything/AFFiNE/blob/canary/LICENSE).

Distribua junto ao editor os arquivos gerados em web/notebook-assets. Os links em Sobre o editor na barra da Biblioteca fornecem notices.txt e sources.tar.gz com os avisos, o texto da MPL, os fontes TypeScript e os mapas com fontes do tema. O arquivo de lock registra versões, integridade e origens. O build não modifica os arquivos de terceiros nem incorpora o servidor, componentes nativos ou serviços de IA do AFFiNE.

Para testar o editor gerado, use Playwright com CHROMIUM_PATH apontando para o executável do Chrome e rode `node --test test/notebook_editor.test.cjs`. Execute `flutter test test/notebooks_test.dart` para os fluxos do ReadCon.

## Tradução do editor

Edite as mensagens em `lib/l10n/app_pt.arb` e `lib/l10n/app_en.arb`. Use `t('chave')` no editor ou no módulo de desenho. Em `labels.mjs`, os nomes à esquerda identificam textos originais do BlockSuite. À direita ficam as chaves do catálogo. O build verifica os dois idiomas e incorpora as mensagens ao editor para uso offline. Para atualizar os arquivos Dart, execute `python3 tool/localize.py` na raiz. Depois execute `node build.mjs` em `tool/notebook` com as dependências instaladas.
