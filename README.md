# ReadCon

O ReadCon reúne **biblioteca, leitor, cadernos e flashcards em um só aplicativo para concursos**. Organize as apostilas por disciplina, leia e anote em tela dividida e programe suas revisões sem precisar alternar entre aplicativos. O “Con” do nome vem de concursos.

[**Abrir o ReadCon**](https://danihmorais.github.io/ReadCon/app/) · [Conhecer o aplicativo](https://danihmorais.github.io/ReadCon/) · [Relatar um problema](https://danihmorais.github.io/ReadCon/relatar.html)

Abra **Sobre o ReadCon** pelo ícone de informações para consultar o ambiente e a versão em uso, mesmo offline. A linha mostra **Testes** em `/app-teste/` e **Produção** em `/app/`, com a numeração de cada publicação. Compilações sem versão informada exibem **Versão local**.

## Leitura, revisão e sincronização

- Em preferências de leitura, ative **Duas páginas lado a lado** para ler PDF, CBZ ou texto em pares. O leitor acompanha a rotação do tablet. No celular, solicita a orientação horizontal e gira a área de leitura se o navegador impedir o bloqueio. Textos com desenhos presos à rolagem vertical mantêm a disposição original para preservar as anotações.
- No menu de três pontos do leitor, ative **Modo leitura** para ampliar a área do documento. As barras somem dois segundos após o último toque. Toque na página para vê-las novamente. Desative a opção no mesmo menu ou feche o livro para encerrar o modo.
- A leitura de HTML e EPUB mantém os parágrafos e preserva a posição dos realces existentes. O leitor usa a posição no texto para reabrir páginas após mudanças de fonte ou de tela. Para livros antigos sem essa posição, usa o progresso salvo.
- Ao criar uma frente com `{{c1::A}}` e `{{c2::B}}`, o ReadCon cria dois cartões. Repetir o mesmo número oculta os trechos juntos. Fórmulas entre `\(` e `\)` ficam na linha do texto.
- A reimportação de um APKG usa o GUID da nota e o número do cartão para atualizar conteúdo, mídias e etiquetas, mantendo o histórico e o agendamento locais. Importações anteriores que não guardaram o GUID precisam de uma primeira importação com a nova versão para estabelecer o vínculo.
- Se as duas cópias mudarem, a sincronização automática avisa que é preciso abrir a nuvem e escolher a versão. Se uma captura falhar ao enviar feedback, a mensagem informa que o texto foi recebido.

## Recursos para estudar

- **Biblioteca e leitor** — cada pasta e cada livro têm seu próprio cartão. Organize coleções, destaque trechos e ouça o texto em voz alta.
- **Cadernos** — digite ou escreva à mão enquanto consulta a apostila.
- **Flashcards** — revise com repetição espaçada e acompanhe seu progresso.
- **Sincronização** — use Google Drive ou OneDrive para continuar em outro dispositivo ou mantenha a biblioteca local sem conta.

## Notebooks — em breve

A integração com o Gemini Notebook está temporariamente oculta no menu e nas configurações. A API do Google já permite organizar notebooks e adicionar fontes, mas ainda é preciso abrir o site do Google para usar o chat e gerar questões inéditas com base nas apostilas. O Google também bloqueia a exibição do site dentro da PWA.

Mantivemos o código e a [documentação da integração](docs/gemini-notebook.md) para retomar o desenvolvimento quando a API permitir esse fluxo dentro do ReadCon. Os **Cadernos** continuam disponíveis para anotações.

## Leia e anote lado a lado

1. Na **Biblioteca**, escolha **Importar** e selecione um arquivo do dispositivo.
2. Abra o livro e selecione um trecho para realçar ou anotar. Para ouvir o texto, escolha uma das vozes disponíveis no navegador.
3. No computador ou tablet, escolha **Dividir tela** no menu lateral ou **Dividir** na barra inferior. Com o livro aberto, use o botão de divisão do leitor.
4. Escolha **Cadernos** para escrever enquanto lê ou **Flashcards** para revisar. Arraste a divisória para ajustar o espaço. Dois cliques ou toques na divisória devolvem metade da tela a cada painel.

Também é possível combinar Cadernos e Flashcards. Use **Trocar posições** para inverter os painéis ou **Fechar** para encerrar o painel indicado. Se a opção de dividir estiver oculta no computador, aumente a janela. A divisão fica indisponível em Descobrir.

## O que você pode trazer para a biblioteca

| Material | Como usar |
| --- | --- |
| PDF, EPUB, CBZ, TXT, Markdown e HTML | Abra no leitor. Em quadrinhos CBZ, use o reconhecimento de texto local. |
| MOBI, AZW, AZW3, FB2, DOCX, ODT e RTF | Importe para converter em EPUB com texto ajustável. |
| Artigos e capítulos da web | Adicione por URL ou explore catálogos OPDS. Alguns sites bloqueiam a importação. |
| Baralhos | Crie cartões com imagens, áudio e fórmulas. Programe as revisões com SM-2 ou FSRS. |

## Instalação e dados

Abra o [aplicativo](https://danihmorais.github.io/ReadCon/app/) no navegador. No computador e no Android, procure a opção de instalar no Chrome ou Edge. No iPhone ou iPad, abra no Safari e escolha **Compartilhar → Adicionar à Tela de Início**. A distribuição é exclusivamente pela web.

Depois do primeiro carregamento completo, você pode ler arquivos locais offline. A sincronização e o primeiro download de modelos de OCR precisam de conexão.

**Exporte uma cópia antes de limpar os dados do site ou trocar de navegador.** A biblioteca funciona sem conta e fica no armazenamento local do navegador. No menu da nuvem, você pode restaurar uma cópia ou ativar a sincronização opcional com Google Drive ou OneDrive.

[Guia de estudo, sincronização e backup](docs/guia.md) · [Privacidade](https://danihmorais.github.io/ReadCon/politica-de-privacidade.html) · [Termos](https://danihmorais.github.io/ReadCon/termos-de-servico.html)

### WebAssembly e JavaScript

Ao abrir o ReadCon, o Flutter verifica se o navegador oferece os recursos necessários para executar o app em WebAssembly. A configuração permite Blink, WebKit (incluindo iPhone e iPad) e Gecko (Firefox). Se o navegador não atender aos requisitos ou usar um motor desconhecido, o Flutter seleciona a versão JavaScript. A escolha é automática.

## Desenvolvimento local

Use Flutter stable com Dart 3.14.3 ou superior compatível, Node.js 22, npm, Python 3 com Pillow e Chrome. Na raiz do repositório, prepare os recursos web em um terminal Bash.

```sh
flutter pub get
python3 tool/localize.py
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

Edite as traduções em `lib/l10n/app_pt.arb` e `lib/l10n/app_en.arb`. Execute `python3 tool/localize.py` e versione também os três arquivos Dart atualizados. O Flutter gera os arquivos em `build/l10n`. O script copia o resultado para `lib/l10n`, removendo somente os comentários automáticos sem descrição. Descrições personalizadas e diretivas são preservadas.

Para validar as mudanças, execute os comandos abaixo. O [workflow de CI](.github/workflows/ci.yml) inclui os testes adicionais com navegador e a compilação de produção.

```sh
flutter analyze --no-pub --no-fatal-infos
flutter test
npm install --no-save --ignore-scripts playwright@1.56.1
CHROMIUM_PATH="$(command -v google-chrome)" node --test test/*.test.mjs
```

O [site](docs/index.html) é estático. Use `python3 -m http.server 8000 --directory docs` para visualizá-lo. O [workflow de CI e publicação](.github/workflows/ci.yml) valida a PWA e compila o site. O **website** e a PWA de **teste** (`/app-teste/`) são atualizados automaticamente após alterações aprovadas na `main`; a versão de teste avança em um patch independente, registrada em `test_version.txt`. A PWA de **produção** (`/app/`) permanece na última versão publicada e só é substituída manualmente: em **Actions → ReadCon CI — PWA → Run workflow**, marque **Publicar manualmente uma nova versão da PWA de produção**. Só esse disparo incrementa a versão oficial em `pubspec.yaml` e cria o release correspondente. Para testar a versão otimizada, instale o Pillow com `python -m pip install Pillow`, execute `python tool/build_site.py` e sirva a pasta `build/site/`. A publicação adiciona a PWA em `build/site/app/`.

[Arquitetura](docs/ARQUITETURA.md) · [Renovação de acesso à nuvem](cloudflare/drive-worker/README.md) · [Configuração de feedback](docs/guia.md#configuração-do-endpoint)

## Licença

O código e os materiais originais seguem a [Licença de Uso Não Comercial do ReadCon](LICENSE).

## Quadro de avisos e notificações

O quadro funciona offline na barra superior da Biblioteca. Para publicar uma novidade, insira um registro no início de `_bulletins` em `lib/device_settings.dart` com ID único e estável. A atualização do app distribui a lista. O alerta interno aparece uma vez por dispositivo para o primeiro ID. Os [lembretes de estudo](docs/guia.md) são opcionais por dispositivo. A PWA pode receber alertas pelo FCM mesmo fechada, em horários escolhidos pelo usuário e com filtros de meta diária e revisão de cartões. Ao atualizar de uma instalação anterior, execute de novo **ReadCon Push — Publicar Worker** na main para criar a tabela e ativar o agendador.

### Ativação do Firebase Cloud Messaging

Sem a variável pública `READCON_PUSH_CONFIG`, a compilação omite o SDK de mensagens e a opção remota fica indisponível. Nenhuma credencial de servidor deve ir para o cliente.

1. Cadastre o app Web no Firebase e gere a chave pública Web Push em Cloud Messaging. Consulte o [guia de configuração do FCM](https://firebase.google.com/docs/cloud-messaging/web/get-started).
2. Configure o [Worker de inscrições e envio](cloudflare/push-worker/README.md). Crie o banco D1 `readcon-push` e salve o UUID na variável `READCON_PUSH_D1_ID`. Use o endereço abaixo na configuração pública.
3. Em Settings → Secrets and variables → Actions → Variables, defina `READCON_PUSH_CONFIG` com os valores públicos do app e do serviço.

```json
{
  "apiKey": "chave-web",
  "appId": "id-do-app",
  "projectId": "id-do-projeto",
  "messagingSenderId": "id-do-remetente",
  "vapidKey": "chave-publica-web-push",
  "endpoint": "https://readcon-push.daniel-assis-morais.workers.dev/inscricoes"
}
```

4. Na main, execute **ReadCon Push — Publicar Worker**, configure o segredo do Firebase no Cloudflare e abra a PWA atualizada. Abra **Quadro de avisos** e permita as notificações no navegador. Em **ReadCon Push — Enviar aviso**, valide o envio antes de selecionar todos os inscritos. O push abre o app e não altera a lista do quadro.

## Indexação do site

Após publicar, envie [sitemap.xml](https://danihmorais.github.io/ReadCon/sitemap.xml) ao Search Console e ao Bing Webmaster Tools. O controle de rastreadores por robots.txt é feito na raiz de danihmorais.github.io, fora deste projeto.

## Desempenho e compatibilidade dos dados

Na PWA, a primeira abertura separa as anotações antigas por página em uma transação. A Biblioteca lê os cabeçalhos e recupera os traços, realces, textos e imagens ao abrir o livro, pesquisar ou exportar. O leitor salva as alterações locais sem esperar a geração do PDF anotado. Ao sair, exportar ou compartilhar, o aplicativo pode reconstruir o arquivo a partir do original. A tinta pronta usa um cache de até oito páginas.

As mudanças de posição ficam salvas localmente e, sozinhas, aguardam pelo menos cinco minutos para sincronizar automaticamente. Outras edições seguem o intervalo configurado. O modo manual permanece manual. O agendamento automático aguarda a pausa nos gestos e nas avaliações.

Os backups do Google Drive e OneDrive usam o formato 5, com blocos verificados por SHA-256 para baralhos, cadernos e anotações. O ReadCon continua lendo os formatos anteriores e o arquivo portátil permanece no formato 2. Atualize o aplicativo em todos os dispositivos antes de sincronizar e feche abas antigas antes da migração.

Para avaliar desempenho em modo profile, compare a abertura a frio e a segunda abertura do mesmo acervo, o tempo de quadro durante rolagem e uso da borracha e o volume enviado na segunda sincronização após alterar uma página. Confira a ordem dos traços e as revisões após restaurar em outro perfil.
