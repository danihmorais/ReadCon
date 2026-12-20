# ReadCon

ReadCon é uma biblioteca e um leitor digital distribuído como Progressive Web App (PWA). O aplicativo é compilado com Flutter Web e publicado no GitHub Pages.

**Aplicativo:** https://danihmorais.github.io/ReadCon/app/  
**Site do projeto:** https://danihmorais.github.io/ReadCon/

## Instalação

- **Android e desktop:** abra o aplicativo no Chrome ou Edge e use a opção de instalar oferecida pelo navegador.
- **iPhone e iPad:** abra o endereço no Safari, toque em Compartilhar e escolha **Adicionar à Tela de Início**. A instalação na Tela de Início abre o ReadCon em janela própria, sem a interface do Safari.
- O PWA usa modo fullscreen quando o navegador oferece suporte e modo standalone como alternativa.

O ReadCon é distribuído exclusivamente como PWA. Não há APK, executável de desktop ou projeto de aplicativo nativo; todos os dispositivos utilizam a versão Web instalada pelo navegador.

Não é necessário criar uma conta para utilizar a biblioteca. A sincronização com Google Drive e OneDrive é opcional.

## Recursos

- Biblioteca local com pesquisa, progresso, metas, sequência de leitura e estatísticas.
- Importação e leitura de TXT, Markdown, HTML, EPUB, PDF e CBZ; conversão de MOBI, AZW/AZW3, FB2, DOCX, ODT e RTF para EPUB refluível.
- Marca-texto, notas, favoritos, flashcards, escrita à mão, textos inseridos, ferramentas de PDF e leitura em voz alta.
- Captura de artigos e capítulos por URL e catálogos OPDS, sujeitos às políticas CORS dos sites de origem.
- OCR local no navegador para páginas CBZ, usando Tesseract.js/WebAssembly e modelos de idioma sob demanda.
- Exportação e restauração da biblioteca.
- Sincronização opcional com Google Drive e OneDrive. O OneDrive usa a pasta exclusiva do aplicativo e permite renovar o acesso pelo Worker.


Na **Biblioteca**, abra o menu do livro e escolha **Coleção**. É possível usar uma coleção existente, digitar um nome novo ou retirar o livro da coleção. Combine esse filtro com a busca e o estado de leitura. A ordenação por título ou progresso mantém a ordem original dos dados salvos.

### Flashcards e compatibilidade

A [arquitetura de estudo](docs/ARQUITETURA.md) descreve como o leitor, os baralhos e a fila de revisão se comunicam. A partir da versão 2 dos dados de estudo, cada nova resposta registra o tempo até a nota e o agendamento anterior e posterior. O histórico acompanha o cartão no backup JSON e pode crescer além de 200 revisões. O aplicativo não reconstrói medições ausentes em revisões antigas.

Backups com `schema: 2` sem `schemaVersion` continuam aceitos. A migração preserva a frente, o verso e os baralhos na raiz. SM-2 permanece o padrão. Cada baralho pode adotar FSRS sem alterar os vencimentos atuais.

### Organizar e estudar cartões

- Use o menu do baralho para selecionar, mover, fixar ou arquivar. Segure o título para selecionar vários itens ou segure o ícone para arrastar até uma pasta visível. No seletor, expanda uma pasta pela seta, pesquise pelo caminho ou use o ícone de nova pasta. Selecione o destino, confira o caminho e toque em **Mover para aqui**. Nomes repetidos recebem um número. Ao excluir uma pasta, confira o destino dos filhos e use **Desfazer** se precisar. O Inbox recebe cartões sem destino.
- Em **Configurar estudo**, defina limite, tags, cronômetro, repetição de erros, meta do dia, fonte e fundo. Com o limite por sessão desligado, o baralho mantém a fila de vencidos e até vinte novos. A repetição acrescenta as erradas ao fim da fila. A meta conta cartões distintos por dia.
- Em **Grade**, toque no cartão para editar. Use as caixas de seleção para mover, copiar, excluir ou alterar tags. No celular, use a seta de ordenação. **Mover** mantém histórico, agendamento e mídia. As cópias começam sem revisões. Use **Desfazer** para recuperar cartões e baralhos recém-excluídos com seu histórico.
- O editor usa HTML com barra de formatação e prévia. Selecione texto para aplicar negrito, itálico, listas ou cor. Insira imagens, código e TeX. A PWA carrega KaTeX e highlight.js locais preparados por `npm install`. A captura de voz e foto exige HTTPS ou localhost e permissão do navegador. A gravação de voz usa Opus quando disponível.
- Em **Novo cartão**, escolha **Cartão simples** ou **Cartão com campos**. O exemplo é opcional no modelo inicial. Em **Editar modelo**, escolha texto, imagem, áudio, cloze, lacuna ou múltipla escolha. Toque no nome de um campo abaixo da frente ou do verso para inserir a referência no cursor. Separe as alternativas com `|` e coloque a correta primeiro. A revisão embaralha as opções. Toque na imagem para marcar um ponto e digite a legenda. A edição de uma nota atualiza seus cartões vinculados. Em **Modelos de cartão**, configure tipo e aparência de cada lado.
- **Armazenamento** mostra o tamanho em bytes da representação JSON por baralho. O cache da PWA é compartilhado. Limpar esse cache pode exigir conexão na próxima abertura. A operação preserva os dados no IndexedDB.

### Revisão espaçada e planos de estudo

- Em **Configurar estudo**, escolha FSRS e a retenção desejada (70% a 99%, padrão de 90%). Na migração, a estabilidade inicial usa o intervalo anterior em dias e a dificuldade usa o fator de facilidade. O botão de informações mostra essas estimativas, a probabilidade de lembrar e o vencimento.
- Toque para revelar. Por padrão, deslize para a esquerda para repetir ou para a direita para marcar uma boa resposta. **Inverter ordem das notas** também inverte esses gestos. Para voltar à pergunta, use **Ocultar resposta**. Use **Desfazer** na barra superior para reverter a última nota, inclusive no resumo. Espaço revela e 1 a 4 atribuem notas. Personalize as teclas, a ordem, a altura e os intervalos dos botões nas opções do baralho.
- Pause ou saia e reabra a mesma revisão no mesmo navegador para retomar a fila. A sessão local guarda o lado do cartão, os exercícios e o tempo ativo. O cronômetro é salvo a cada cinco segundos e a cada interação. O resumo mostra tempo e notas.
- Em **Revisão personalizada**, selecione pastas, baralhos e tags. O botão **Revisar** no rodapé mostra a quantidade de cartões disponíveis. Ative **Somente vencidos** para limitar a fila aos vencidos mais antigos. Desative para incluir também os novos. Salve um filtro pelo nome para reutilizar os critérios com o agendamento atualizado.
- Em **Estatísticas**, confira sete dias de atividade, calendário mensal, mapa anual, conquistas por baralho e previsão de 30 dias. A sequência conta dias locais consecutivos com revisão, independentemente da leitura. Tentativas repetidas contam no histórico. A retenção mede a porcentagem de respostas diferentes de repetir, excluindo primeiras apresentações identificáveis. Durações ausentes não somam tempo. O percentual diário usa a meta atual de cada baralho.
- Em **Planos de estudo e cursos**, crie seções por baralho e tag opcional. A última nota salva libera a próxima seção. Revisitar seções altera o agendamento dos cartões. Cursos e filtros são acessados nessa tela e acompanham o backup JSON.

Para validar a fase 2, rode `flutter test test/srs_test.dart` e `bash tool/test_cards_web.sh`. A suíte simula uma semana entre dezembro e janeiro e compara o histórico, o calendário e os vencimentos. A fila interrompida fica no dispositivo. Conteúdos de idiomas e serviços de tradução ficam fora desta fase.

### Leitura de cartões em voz alta

Em **Cartão com campos → Editar modelo**, escolha **Leitura em voz alta** e digite a pronúncia ou frase. Ao revelar a resposta por toque, gesto ou teclado, o ReadCon lê os campos desse tipo em ordem. Os cartões existentes continuam silenciosos até você configurar a leitura.

Em **Configurar estudo → Leitura ao revelar**, escolha os campos TTS, a frente, o verso, um campo pelo nome ou a opção desativada. Selecione o idioma para ver as vozes locais e ajuste a velocidade de 50% a 150%. Salve o baralho. A revisão combinada usa as opções de cada baralho. **Ouvir novamente** repete a leitura. Ocultar a resposta, pausar ou avaliar interrompe a fala.

A síntese usa `flutter_tts` e apenas vozes que o navegador identifica como locais. A lista pode variar por aparelho. Se uma voz faltar, instale o pacote de fala do idioma no sistema e use **Atualizar vozes**. A revisão continua disponível sem áudio. O backup JSON guarda o texto e as preferências. O aplicativo não grava a fala em cache nem envia o texto a uma API de tradução.

Para conferir o modo offline, abra a PWA com uma voz local instalada, desconecte a rede e revele um cartão. Confira a pronúncia e a repetição. A suíte `test/card_speech_test.dart` testa o fluxo e, no Chrome, usa vozes simuladas com o plugin Web. A saída de som depende do sistema e do navegador.

### Intercâmbio e limites

Em **Flashcards → Importar e exportar** (duas setas), use **Importar pacote Anki (.apkg)** ou **Exportar pacote Anki (.apkg)**. A exportação gera `readcon.apkg`. Se o iPhone desabilitar o arquivo, tente **Importar e exportar → Importar Anki (todos os arquivos)**. Também é possível duplicar o APKG no app Arquivos e mudar só a extensão da cópia para `.zip`, sem compactar ou extrair. O ReadCon valida o conteúdo do pacote. As opções de backup JSON ficam no mesmo menu, em **Backup do ReadCon**.

O backup JSON preserva os campos e o histórico. O APKG transfere o conteúdo renderizado, as mídias compatíveis e o caminho com `::`. Use JSON para preservar os vínculos de modelos, exercícios interativos e configurações do ReadCon. O renderizador suporta um subconjunto de HTML e não executa scripts dos cartões. O tamanho informado exclui a sobrecarga interna do navegador.

Para validar, importe um APKG em um perfil de teste, mova o baralho para uma subpasta, aplique negrito e imagem, exporte e reimporte. Compare a frente, o verso, as tags e a mídia. A suíte `test/phase_one_test.dart` verifica os dados dos itens 1.1 a 1.11.

### Recursos da PWA por navegador

Em **Aparência → Neste dispositivo**, configure o lembrete diário, a vibração e a abertura de links. Personalize o editor de cartões em qualquer largura. A partir de 1024 pixels lógicos, também é possível ocultar atalhos da barra lateral. Os três destinos de navegação continuam acessíveis. As escolhas ficam no armazenamento local do navegador, fora do backup sincronizado.

| Recurso | Chrome e Edge no desktop | Chrome no Android | Safari no iPhone e iPad | Firefox no desktop |
| --- | --- | --- | --- | --- |
| Lembrete com app aberto | Notificação com permissão ou aviso na tela | Notificação via service worker com permissão ou aviso na tela | Conte com o aviso na tela. Notificações dependem de instalação e permissão | Notificação com permissão ou aviso na tela |
| Vibração ao avaliar | Depende do hardware e da API | Pulso de 25 ms se permitido | Sem vibração | Sem vibração quando a API estiver ausente |
| Compartilhar CSV | Folha do sistema se aceitar CSV, senão download | Folha do sistema se aceitar CSV, senão download | Folha do sistema se aceitar CSV, senão download | Download quando o compartilhamento de arquivos não estiver disponível |
| Abrir APKG ou CSV pelo sistema | PWA instalada com associação autorizada e suporte a file handlers | Importação manual | Importação manual | Importação manual |
| Janela separada | Opcional | Pode abrir uma aba | Pode abrir uma aba | Opcional |
| Aviso de outra aba | Sim | Sim | Sim, no mesmo armazenamento | Sim |
| Barras personalizadas | Editor e barra lateral a partir de 1024 px | Editor | Editor | Editor e barra lateral a partir de 1024 px |
| Convite para avaliar | Sim | Sim | Sim | Sim |

- **Lembretes.** A PWA verifica o horário local a cada 15 segundos enquanto o navegador executa a página. Há tolerância de até 15 minutos ao retornar. O aviso ocorre no máximo uma vez por dia. Ao tocar na notificação, o service worker tenta focar ou abrir o app. Sem autorização, o aviso aparece na página visível.
- **Arquivos.** Abra um baralho e use **Compartilhar CSV** para enviar frente, verso e tags. Use APKG para mídias ou backup JSON para preservar o histórico. Abrir um CSV pelo sistema cria um baralho com o nome do arquivo. Selecione o destino, confira o caminho e toque em **Mover para aqui**. Nomes repetidos recebem um número. A associação depende da instalação e da escolha do usuário no sistema operacional.
- **Links.** A abertura padrão continua pelo `url_launcher`. A opção de janela separada atende links HTTP e HTTPS em anotações e catálogos. Se bloqueada, volta ao comportamento padrão. Os logins continuam nas interfaces oficiais do Google e da Microsoft.
- **Abas.** Com Web Locks, a primeira aba mantém o acesso exclusivo à biblioteca. A próxima aguarda a liberação e carrega os dados atualizados. Em navegadores sem Web Locks há apenas um aviso por BroadcastChannel ou evento de armazenamento. Neles, edite em uma única aba.
- **Avaliação.** Após dez respostas salvas neste navegador, o próximo resumo oferece uma vez o link do repositório. É possível dispensá-lo sem sair da sessão.

#### Fora de escopo

Não há alarme garantido com a PWA fechada ou suspensa. O [Periodic Background Sync](https://developer.chrome.com/docs/capabilities/periodic-background-sync) depende da política do navegador. [Push](https://developer.mozilla.org/en-US/docs/Web/API/Push_API) exigiria infraestrutura de envio. No [iOS e iPadOS](https://webkit.org/blog/13878/web-push-for-web-apps-on-ios-and-ipados/), instalar na tela inicial não garante agendamento em segundo plano. A PWA não solicita assinaturas push.

A matriz descreve os caminhos previstos conforme as APIs disponíveis. Para testar, agende o minuto seguinte com o app aberto, abra uma segunda aba e confira o aviso. Depois compartilhe um baralho e abra o arquivo com a PWA instalada. Consulte as referências de [notificações](https://developer.mozilla.org/en-US/docs/Web/API/Notifications_API), [vibração](https://developer.mozilla.org/en-US/docs/Web/API/Navigator/vibrate), [compartilhamento](https://developer.mozilla.org/en-US/docs/Web/API/Navigator/share), [arquivos](https://developer.chrome.com/docs/capabilities/web-apis/file-handling) e [comunicação entre abas](https://developer.mozilla.org/en-US/docs/Web/API/BroadcastChannel).

### Sincronização com Google Drive

Use **Sincronizar Google Drive** para conectar a conta ou sincronizar na hora. Em **Intervalo do Google Drive**, escolha 6 ou 30 segundos, 1, 5, 15, 30 ou 60 minutos, ou **Somente manual**. A escolha vale para este dispositivo. O padrão é 1 minuto a partir da primeira alteração. Novas edições entram no mesmo envio sem reiniciar a contagem. Com sincronização automática, o app também verifica a nuvem 6 segundos após abrir a biblioteca. A PWA precisa estar em execução.

Com a [renovação via Cloudflare](cloudflare/drive-worker/README.md) ativada, autorize o acesso uma vez em **Sincronizar Google Drive** quando a sessão anterior vencer. O ReadCon pede outro token ao servidor quando necessário, inclusive após reiniciar. Em **Intervalo do Google Drive**, use **Desconectar Google Drive neste dispositivo** para excluir a sessão de renovação. Isso não apaga o backup nem revoga as outras sessões.

Ao fechar e reabrir a PWA no mesmo perfil e endereço, o ReadCon reutiliza a autorização do Drive até um minuto antes do vencimento. O token fica cifrado no IndexedDB com uma chave não exportável do navegador. Scripts executados na mesma origem ainda podem usar essa chave. Em dispositivos compartilhados, use um perfil separado. Se o armazenamento persistente estiver indisponível, a autorização pode durar apenas até fechar a janela.

O círculo indica atividade e o check verde confirma a sincronização. Se aparecer uma nuvem riscada na biblioteca, toque nela para renovar a autorização e sincronizar as alterações locais. O Google pode pedir confirmação. A sincronização automática fica pausada até a reconexão. Se aparecer o ícone de erro, toque nele para tentar novamente ou resolver um conflito entre versões.

### Configurar a sincronização com OneDrive

O ReadCon salva `ReadCon-backup.json` na pasta de aplicativo do OneDrive, localizada com `/me/drive/special/approot`. A versão nova não lê, migra nem apaga a cópia antiga de `/ReadCon`. Para iniciar o novo backup, abra **Sincronizar OneDrive** no aparelho com a biblioteca desejada. Em **Intervalo do OneDrive**, escolha a frequência, o modo manual ou a desconexão do dispositivo. As opções são independentes das do Google Drive.

1. No [Microsoft Entra](https://entra.microsoft.com/), abra o registro usado em `MICROSOFT_OAUTH_WEB_CLIENT_ID`. Para atender contas pessoais e corporativas, selecione contas de qualquer diretório organizacional e contas pessoais da Microsoft.
2. Em **Autenticação**, mantenha a plataforma **SPA** com `https://danihmorais.github.io/ReadCon/app/` para o fluxo direto. Adicione a plataforma **Web** com `https://danihmorais.github.io/ReadCon/app/onedrive-callback.html` para o Worker.
3. Em **Permissões de API**, use a permissão delegada do Microsoft Graph `Files.ReadWrite.AppFolder` (prévia). Remova `Files.ReadWrite` do registro dedicado ao ReadCon e revogue o consentimento amplo anterior nas contas que já o concederam. O novo fluxo solicita também `offline_access`. Políticas da organização podem exigir aprovação.
4. Confira o ID público do aplicativo em **GitHub → Settings → Secrets and variables → Actions → Variables → MICROSOFT_OAUTH_WEB_CLIENT_ID**. Após o merge, publique o Worker seguindo o [guia de ativação do OneDrive](cloudflare/drive-worker/README.md#onedrive). Sem a configuração Microsoft no Worker, o navegador usa MSAL e pode pedir nova autorização ao reabrir.
5. Aguarde a publicação da PWA. Se mudar o ID público, execute também **ReadCon PWA — Deploy**. Em caso de conflito, escolha a versão desejada na sincronização manual.

As notas de áudio ficam em arquivos separados no IndexedDB. A primeira gravação após a atualização migra as notas antigas. A exportação manual em JSON inclui os áudios. O Google Drive e o OneDrive usam arquivos de áudio separados e verificam a integridade antes de restaurar a biblioteca. Atualize os outros dispositivos antes de sincronizar uma biblioteca com áudios. Versões anteriores não leem o novo formato de nuvem. Excluir uma nota não apaga o arquivo de áudio remoto, que pode ser compartilhado por outros registros.

A biblioteca mostra a data da última exportação iniciada ou do envio confirmado à nuvem e lembra de fazer uma cópia após 20 novas anotações. O navegador não confirma a conclusão do download local.

No leitor, as medidas usam as dimensões do PDF. Em textos refluíveis, o primeiro desenho fixa o layout de referência para manter os traços alinhados. Remova os desenhos para voltar a ajustar a fonte. Os novos favoritos em textos guardam a posição do caractere. A lista de marcações permite pesquisar, filtrar, copiar em Markdown e selecionar várias linhas por toque longo.

O ReadCon envia backups grandes em partes de até 5 MiB, sem impor um tamanho máximo ao conjunto de livros e cadernos. A sincronização depende do espaço e dos limites do provedor e da memória disponível no navegador, que prepara o backup completo antes de enviá-lo.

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

Como o ReadCon é publicado como PWA estático no GitHub Pages, as credenciais do GitHub ficam exclusivamente no Cloudflare Worker. O Worker usa um GitHub App instalado somente no repositório `danihmorais/ReadCon`, com **Metadata: Read-only** e **Issues: Read and write**. Não é necessária permissão de Contents nem armazenamento externo de imagens.

### Configuração do endpoint

1. Instale o Wrangler e autentique a conta Cloudflare: `npx wrangler login`.
2. Na pasta `cloudflare/feedback-worker`, configure o App ID: `npx wrangler secret put GITHUB_APP_ID`.
3. Configure a chave privada baixada nas configurações do GitHub App: `npx wrangler secret put GITHUB_APP_PRIVATE_KEY`. Cole o conteúdo integral do arquivo PEM quando solicitado. Nunca coloque esse arquivo no repositório.
4. Publique o Worker: `npx wrangler deploy`.
5. Copie a URL publicada e cadastre-a como Repository Variable `READCON_FEEDBACK_ENDPOINT`, acrescentando `/feedback` ao final. Exemplo: `https://readcon-feedback.<conta>.workers.dev/feedback`.
6. Execute o workflow **ReadCon PWA — Deploy** para publicar a versão que contém o formulário.

O Worker valida PNG/JPG/WebP de até 7 MB, limita envios por endereço de origem, cria uma issue e, quando há imagem, cria um artefato HTML incorporado à issue. O artefato contém a imagem e pode ser visualizado pela seção Artifacts da issue. O token de instalação é gerado temporariamente pelo Worker; a chave privada nunca é enviada ao navegador.

## Desenvolvimento

Requisitos: Flutter stable, Node.js 22 e npm.

```sh
flutter pub get
flutter gen-l10n
npm install
mkdir -p web/msal
cp node_modules/@azure/msal-browser/lib/msal-browser.min.js web/msal/
flutter pub run pdf_manipulator:setup web
mkdir -p web/tesseract
cp node_modules/tesseract.js/dist/tesseract.min.js web/tesseract/
cp node_modules/tesseract.js/dist/worker.min.js web/tesseract/
cp -R node_modules/tesseract.js-core/. web/tesseract/
flutter analyze
flutter test
bash tool/test_cards_web.sh
node --test test/card_cache.test.mjs test/platform.test.mjs
flutter build web --release --base-href /ReadCon/app/ --web-content-hash
```

O deploy é realizado pelo workflow **ReadCon PWA — Deploy**, que publica a aplicação em `docs/app` e preserva o site institucional.

## Como testar a S Pen na PWA

No **Modo Caneta**, aproxime a ponta da tela, mantenha o botão lateral pressionado e mova a caneta no ar, sem encostar. O anel laranja acompanha a ação escolhida em **Ação do botão da caneta** (borracha por padrão). Solte o botão para concluir. A seleção e o realce de texto mantêm seus gestos próprios.

Na escrita livre do Modo Caneta, a pressão e a inclinação modulam a espessura. O cursor de proximidade aparece ao receber eventos `hover`. Valores constantes de pressão, inclinação ou botões podem indicar que o navegador não diferencia esses sinais.

## Limitações conhecidas da plataforma Web

- OCR é processado no navegador. A primeira utilização de cada idioma exige baixar seu modelo; depois, o cache local permite reutilizá-lo.
- O lembrete diário depende da PWA aberta. A suspensão da página pode atrasar ou impedir o aviso.
- O seletor de arquivos continua disponível sem associação à PWA. A captura de URLs e catálogos depende das permissões CORS dos sites externos.
- A síntese de voz utiliza as vozes disponibilizadas pelo navegador e pelo sistema operacional.
- O botão lateral da S Pen depende dos eventos Pointer Events fornecidos pelo navegador. O ReadCon reconhece os estados padronizados de botões de caneta quando são expostos pelo navegador. Algumas versões de Chrome/Android WebView em dispositivos Samsung descartam esse estado antes de entregá-lo à PWA; nesses casos, o aplicativo não consegue recuperar a informação nem acessar o evento nativo do Android. O ReadCon também testa o sinal indireto de movimento com pressão zero e botão primário antes do contato. A detecção depende do aparelho e do navegador.
- O armazenamento local é isolado por origem e navegador. A sincronização entre dispositivos depende de backup ou das integrações opcionais com Google Drive e OneDrive.

## Licença

O código e os materiais originais do ReadCon estão sujeitos à **Licença de Uso Não Comercial do ReadCon**, disponível no arquivo [LICENSE](LICENSE).

É permitido utilizar, estudar, modificar, aperfeiçoar e redistribuir o projeto gratuitamente para fins não comerciais, desde que sejam respeitadas as condições da licença. **Qualquer uso comercial exige autorização prévia, expressa e por escrito do titular**, inclusive o uso interno em empresas ou atividades profissionais, mesmo que o aplicativo seja oferecido gratuitamente.

O ReadCon possui código-fonte público, mas esta licença contém restrições de uso comercial e, portanto, **não é uma licença de código aberto aprovada pela OSI**. Componentes de terceiros continuam sujeitos às respectivas licenças.
