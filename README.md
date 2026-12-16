# ReadCon

ReadCon é uma biblioteca e um leitor digital distribuído como Progressive Web App (PWA). O aplicativo é compilado com Flutter Web e publicado no GitHub Pages.

**Aplicativo:** https://danihmorais.github.io/ReadCon/app/  
**Site do projeto:** https://danihmorais.github.io/ReadCon/

## Instalação

- **Android e desktop:** abra o aplicativo no Chrome ou Edge e use a opção de instalar oferecida pelo navegador.
- **iPhone e iPad:** abra o endereço no Safari, toque em Compartilhar e escolha **Adicionar à Tela de Início**. A instalação na Tela de Início abre o ReadCon em janela própria, sem a interface do Safari.
- O PWA usa modo fullscreen quando o navegador oferece suporte e modo standalone como alternativa.

Não é necessário criar uma conta para utilizar a biblioteca. O Google Drive é uma integração opcional.

## Recursos

- Biblioteca local com pesquisa, progresso, metas, sequência de leitura e estatísticas.
- Importação e leitura de TXT, Markdown, HTML, EPUB, PDF e CBZ; conversão de MOBI, AZW/AZW3, FB2, DOCX, ODT e RTF para EPUB refluível.
- Marca-texto, notas, favoritos, flashcards, escrita à mão, textos inseridos, ferramentas de PDF e leitura em voz alta.
- Captura de artigos e capítulos por URL e catálogos OPDS, sujeitos às políticas CORS dos sites de origem.
- OCR local no navegador para páginas CBZ, usando Tesseract.js/WebAssembly e modelos de idioma sob demanda.
- Exportação e restauração da biblioteca.
- Sincronização opcional com Google Drive. O OAuth Web exige um cliente OAuth do tipo **Aplicativo da Web**: cadastre seu ID em `GOOGLE_OAUTH_WEB_CLIENT_ID` nas Repository Variables e inclua `https://danihmorais.github.io` nas origens JavaScript autorizadas. Não use o ID do cliente Android ou Desktop.

## Armazenamento e privacidade

A biblioteca do PWA é armazenada localmente no IndexedDB do navegador. Livros, marcações, notas, progresso e preferências não exigem login e não são enviados automaticamente a um servidor.

O ReadCon solicita persistência de armazenamento quando o navegador oferece essa API. Isso reduz o risco de remoção automática por pressão de espaço, mas não protege contra exclusão dos dados do site, limpeza do navegador, redefinição do dispositivo ou falha de armazenamento. **Exporte backups regularmente**, especialmente antes de trocar de aparelho ou navegador.

No iPhone e iPad, recomendamos instalar o ReadCon na Tela de Início em vez de utilizá-lo apenas em uma aba do Safari. O Safari aplica políticas de expiração de dados a conteúdo Web comum; aplicativos Web instalados na Tela de Início têm um contexto de armazenamento separado.

Os arquivos dos livros e as imagens processadas pelo OCR permanecem no dispositivo. O OCR não envia páginas para serviços externos. Ao baixar um modelo de idioma, o navegador obtém o arquivo do repositório de modelos configurado no aplicativo.

## Atualizações

As atualizações são publicadas automaticamente pelo GitHub Pages. O Service Worker prepara os novos arquivos em segundo plano e apresenta um aviso quando a atualização está pronta. O usuário pode atualizar imediatamente ou continuar utilizando a versão aberta até reiniciar o aplicativo.

As atualizações do aplicativo não limpam o IndexedDB nem a biblioteca. Migrações futuras do formato dos dados devem preservar os registros existentes.

## Feedbacks e solicitações

O aplicativo oferece um formulário interno para relatar problemas, sugerir funcionalidades e anexar capturas de tela. O envio cria automaticamente uma issue no repositório, sem abrir o GitHub para a pessoa que enviou. O formulário avisa que os relatos e anexos podem ficar públicos; não devem ser enviados dados pessoais, documentos ou senhas.

Como o ReadCon é publicado como PWA estático no GitHub Pages, o token de acesso ao repositório **não pode** ficar no código Flutter nem em uma variável compilada no aplicativo. O envio usa um Cloudflare Worker como intermediário, com o token guardado como secret e imagens armazenadas em um bucket R2.

### Configuração do endpoint

1. Instale o Wrangler e autentique a conta Cloudflare: `npx wrangler login`.
2. Crie o bucket de anexos: `npx wrangler r2 bucket create readcon-feedback`.
3. Crie um token fine-grained do GitHub limitado ao repositório `danihmorais/ReadCon`, com permissão **Issues: Read and write**. O token não precisa de permissão de Contents.
4. Na pasta `cloudflare/feedback-worker`, configure o segredo: `npx wrangler secret put GITHUB_TOKEN`.
5. Publique o Worker: `npx wrangler deploy`.
6. Copie a URL publicada e cadastre-a como Repository Variable `READCON_FEEDBACK_ENDPOINT`, acrescentando `/feedback` ao final. Exemplo: `https://readcon-feedback.<conta>.workers.dev/feedback`.
7. Execute o workflow **ReadCon PWA — Deploy** para publicar a versão que contém o formulário.

O Worker limita envios por endereço de origem, aceita imagens PNG/JPG/WebP de até 5 MB, cria a issue e guarda o anexo no R2. O token fica somente no Cloudflare. Os anexos são servidos por URLs não enumeráveis e referenciados no corpo da issue; como o repositório é público, trate tanto o relato quanto a captura de tela como conteúdo público.

## Desenvolvimento

Requisitos: Flutter stable, Node.js 22 e npm.

```sh
flutter pub get
flutter gen-l10n
npm install
flutter pub run pdf_manipulator:setup web
mkdir -p web/tesseract
cp node_modules/tesseract.js/dist/tesseract.min.js web/tesseract/
cp node_modules/tesseract.js/dist/worker.min.js web/tesseract/
cp -R node_modules/tesseract.js-core/. web/tesseract/
flutter analyze
flutter test
flutter build web --release --base-href /ReadCon/app/ --web-content-hash
```

O deploy é realizado pelo workflow **ReadCon PWA — Deploy**, que publica a aplicação em `docs/app` e preserva o site institucional.

## Limitações conhecidas da plataforma Web

- OCR é processado no navegador. A primeira utilização de cada idioma exige baixar seu modelo; depois, o cache local permite reutilizá-lo.
- Lembretes locais agendados não são suportados de forma equivalente por navegadores. O recurso de lembrete diário nativo não é disponibilizado no PWA.
- A importação por arquivo funciona pelo seletor do navegador; os sites externos precisam permitir requisições CORS para captura de URLs e catálogos.
- A síntese de voz utiliza as vozes disponibilizadas pelo navegador e pelo sistema operacional.
- O armazenamento local é isolado por origem e navegador. A sincronização entre dispositivos depende de backup ou de integração opcional com Google Drive.

## Licença

Consulte o arquivo de licença e os termos de uso dos componentes de terceiros antes de redistribuir versões modificadas.
