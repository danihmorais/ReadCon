# Cadernos no ReadCon

No PWA, abra Cadernos, crie um caderno e uma seção. O menu da seção oferece modelos de página e extração dos destaques e notas de um livro. A estrela fixa um item no topo da lista. A busca percorre as subseções e o texto das páginas.

Na página, selecione um trecho para formatar. Use a barra horizontal, o menu Inserir ou digite `/` em uma linha vazia. Na mesma barra, o menu Ferramentas abre a área de desenho da página e oferece seleção, laço, caneta, borracha, notas coloridas, formas, conectores e mapa mental. O atalho da S Pen usa a preferência de borracha do leitor e pode apagar traços no ar. O movimento é simulado no teste em Chromium. O suporte ao botão depende dos eventos emitidos pelo dispositivo.

O menu da página permite criar flashcards, vincular livros e páginas, mover, duplicar e restaurar versões. As referências de volta aparecem na página vinculada. Há até dez versões por página. Uma edição cria uma versão anterior no primeiro evento de alteração e, com edição contínua, a cada cinco minutos. É possível salvar um ponto de restauração manualmente.

## Arquivos e sincronização

A exportação de Cadernos é um arquivo JSON do ReadCon com a árvore, documentos binários em base64, anexos e histórico. A importação adiciona cópias e remapeia os links internos. Esse arquivo não é um arquivo proprietário do OneNote ou do AFFiNE. O formato APKG dos baralhos continua separado.

O backup completo do ReadCon inclui Cadernos e remapeia os livros restaurados. A sincronização usa os fluxos de Google Drive e OneDrive existentes, com escolha de direção em caso de conflito e envio em partes para backups grandes. O ReadCon não impõe um limite de tamanho total para sincronizar documentos e cadernos. Volte à Biblioteca antes de aplicar uma cópia remota. O editor local não mantém uma sessão nos servidores do AFFiNE. O histórico e os anexos ocupam armazenamento do navegador. Exporte uma cópia antes de limpar dados do PWA.

## Compilação e licenças

Execute na raiz antes de compilar o PWA com Flutter.

```sh
(cd tool/notebook && npm ci --ignore-scripts --no-audit --no-fund && node build.mjs)
```

A interface de navegação, o armazenamento e as integrações são do ReadCon. O editor é carregado de um documento local isolado para separar os estilos e eventos de teclado do Flutter. O build usa o editor de página e quadro do [BlockSuite](https://github.com/toeverything/blocksuite/tree/df177511c94f1df7f63a06ed1d855a4185a34597), mantido pela TOEVERYTHING. A versão empacotada 0.19.5 declara MPL-2.0, assim como o arquivo de licença de @toeverything/theme. Os ícones @blocksuite/icons são MIT. A licença própria do ReadCon não substitui as licenças dos componentes de terceiros. Consulte também a [licença por diretório do AFFiNE](https://github.com/toeverything/AFFiNE/blob/canary/LICENSE).

Distribua junto ao editor os arquivos gerados em web/notebook-assets. Os links em Aparência de leitura, Neste dispositivo, Sobre o editor fornecem notices.txt e sources.tar.gz com os avisos, o texto da MPL, os fontes TypeScript e os mapas com fontes do tema. O arquivo de lock registra versões, integridade e origens. O build não modifica os arquivos de terceiros nem incorpora o servidor, componentes nativos ou serviços de IA do AFFiNE.

Para testar o editor gerado, use Playwright com CHROMIUM_PATH apontando para o executável do Chrome e rode `node --test test/notebook_editor.test.cjs`. Execute `flutter test test/notebooks_test.dart` para os fluxos do ReadCon.
