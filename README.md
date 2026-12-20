# ReadCon

O **Con** de ReadCon vem de **concursos**. O aplicativo reúne apostilas, cadernos e flashcards para quem estuda para provas. Com o Gemini Notebook, você pode criar questões inéditas a partir do seu próprio material e conferir o gabarito na fonte.

[**Abrir o ReadCon**](https://danihmorais.github.io/ReadCon/app/) · [Conhecer o aplicativo](https://danihmorais.github.io/ReadCon/) · [Relatar um problema](https://github.com/danihmorais/ReadCon/issues)

## Crie questões com o Gemini Notebook

1. Abra a aba **Notebook** no ReadCon e conecte uma conta Google pessoal. Ela pode ser diferente da conta do Drive.
2. Escolha **Novo notebook** ou abra um existente. Em **Adicionar fonte**, envie ao Google o PDF, texto, Markdown ou link que deseja estudar.
3. Quando a fonte estiver pronta, escolha **Abrir no Google**. No chat do Gemini Notebook, experimente o pedido abaixo.

> Crie cinco questões inéditas de certo ou errado para concurso usando apenas as fontes selecionadas. Apresente uma por vez e aguarde minha resposta. Depois, explique o gabarito e cite o trecho que o fundamenta. Ao final, liste os assuntos que preciso revisar.

Confira cada justificativa no material original. Para treinar múltipla escolha, peça cinco alternativas com uma única resposta correta. O ReadCon gerencia notebooks e fontes. A geração das questões acontece no Google. Consulte o [guia da integração](docs/gemini-notebook.md).

## Leia e anote lado a lado

1. Na **Biblioteca**, escolha **Importar** e selecione um arquivo do dispositivo.
2. Abra o livro e selecione um trecho para realçar ou anotar. Para ouvir o texto, escolha uma das vozes disponíveis no navegador.
3. No computador ou tablet, escolha **Dividir tela** no menu lateral ou **Dividir** na barra inferior. Com o livro aberto, use o botão de divisão do leitor.
4. Escolha **Cadernos** para escrever enquanto lê ou **Flashcards** para revisar. Arraste a divisória para ajustar o espaço. Dois cliques ou toques na divisória devolvem metade da tela a cada painel.

Também é possível combinar Cadernos e Flashcards. Use **Trocar posições** para inverter os painéis ou **Ampliar** para ficar com um deles. Se a opção de dividir estiver oculta no computador, aumente a janela. A divisão fica indisponível em Descobrir e no Gemini Notebook.

## O que você pode trazer para a biblioteca

| Material | Como usar |
| --- | --- |
| PDF, EPUB, CBZ, TXT, Markdown e HTML | Abra no leitor. Em quadrinhos CBZ, use o reconhecimento de texto local. |
| MOBI, AZW, AZW3, FB2, DOCX, ODT e RTF | Importe para converter em EPUB com texto ajustável. |
| Artigos e capítulos da web | Adicione por URL ou explore catálogos OPDS. Alguns sites bloqueiam a importação. |
| Baralhos | Crie cartões com imagens, áudio e fórmulas. Programe as revisões com SM-2 ou FSRS. |

## Instalação e dados

Abra o [aplicativo](https://danihmorais.github.io/ReadCon/app/) no navegador. No computador e no Android, procure a opção de instalar no Chrome ou Edge. No iPhone ou iPad, abra no Safari e escolha **Compartilhar → Adicionar à Tela de Início**. A distribuição é exclusivamente pela web.

Depois do primeiro carregamento completo, você pode ler arquivos locais offline. A sincronização, o Gemini Notebook e o primeiro download de modelos de OCR precisam de conexão.

**Exporte uma cópia antes de limpar os dados do site ou trocar de navegador.** A biblioteca funciona sem conta e fica no armazenamento local do navegador. No menu da nuvem, você pode restaurar uma cópia ou ativar a sincronização opcional com Google Drive ou OneDrive.

[Guia de estudo, sincronização e backup](docs/guia.md) · [Privacidade](https://danihmorais.github.io/ReadCon/politica-de-privacidade.html) · [Termos](https://danihmorais.github.io/ReadCon/termos-de-servico.html)

## Desenvolvimento local

Use Flutter stable com Dart 3.14.3 ou superior compatível, Node.js 22, npm, Python 3 com Pillow e Chrome. Na raiz do repositório, prepare os recursos web em um terminal Bash.

```sh
flutter pub get
flutter gen-l10n
(cd tool/notebook && npm ci --ignore-scripts && node build.mjs)
npm install
mkdir -p web/msal web/tesseract
cp node_modules/@azure/msal-browser/lib/msal-browser.min.js web/msal/
cp node_modules/tesseract.js/dist/{tesseract,worker}.min.js web/tesseract/
cp -R node_modules/tesseract.js-core/. web/tesseract/
flutter pub run pdf_manipulator:setup web
python3 tool/generate_pwa_icons.py
flutter run -d chrome
```

Para validar as mudanças, execute os comandos abaixo. O [workflow de CI](.github/workflows/ci.yml) inclui os testes adicionais com navegador e a compilação de produção.

```sh
flutter analyze --no-pub --no-fatal-infos
flutter test
npm install --no-save --ignore-scripts playwright@1.56.1
CHROMIUM_PATH="$(command -v google-chrome)" node --test test/*.test.mjs
```

O [site](docs/index.html) é estático. Use `python3 -m http.server 8000 --directory docs` para visualizá-lo. O [workflow de publicação](.github/workflows/website.yml) compila a PWA com a base `/ReadCon/app/` e reúne o site e o aplicativo no GitHub Pages. A pasta `docs/app/` é gerada durante a publicação.

[Arquitetura](docs/ARQUITETURA.md) · [Renovação de acesso à nuvem](cloudflare/drive-worker/README.md) · [Configuração de feedback](docs/guia.md#configuração-do-endpoint)

## Licença

O código e os materiais originais seguem a [Licença de Uso Não Comercial do ReadCon](LICENSE).
