# Renovação do Google Drive e OneDrive no ReadCon

A PWA continua no GitHub Pages. O Worker recebe o código de autorização, troca-o no Google e guarda no D1 o refresh token cifrado com AES-256-GCM. A PWA guarda o identificador aleatório da sessão no IndexedDB, cifrado com uma chave não exportável. O D1 guarda apenas o hash desse identificador. O Worker devolve tokens de acesso curtos. Os arquivos seguem diretamente entre a PWA e o Drive.

A renovação ocorre sob demanda durante uma sincronização. Não há processo enviando arquivos com o aplicativo fechado. Uma tarefa diária remove sessões após 90 dias sem renovação. A revogação pelo Google exige novo consentimento. Se o projeto OAuth externo estiver em modo de teste, o Google normalmente limita a autorização offline do Drive a sete dias.

## Ativar

1. No Google Cloud, abra o cliente OAuth **Aplicativo da Web** usado em `GOOGLE_OAUTH_WEB_CLIENT_ID`. Mantenha a origem JavaScript `https://danihmorais.github.io` e adicione a URI de redirecionamento exata `https://danihmorais.github.io/ReadCon/app/drive-callback.html`. Mantenha a API Drive ativada e o escopo `https://www.googleapis.com/auth/drive.appdata`. Guarde o segredo do cliente fora do repositório.
2. Crie o D1 `readcon-drive` no painel da Cloudflare. No GitHub, em **Settings → Secrets and variables → Actions → Variables**, configure `READCON_DRIVE_D1_ID` com o UUID do D1, `CLOUDFLARE_ACCOUNT_ID` com o ID da conta e `GOOGLE_OAUTH_WEB_CLIENT_ID` com o ID público do cliente. Em **Secrets**, configure `CLOUDFLARE_API_TOKEN` com um token restrito à conta para editar Workers Scripts e D1. O workflow gera o arquivo do Wrangler durante a execução.
3. Após o merge, execute **Actions → ReadCon Drive Worker → Run workflow** na main. O fluxo cria as tabelas e publica o Worker. No painel do Worker, em **Settings → Variables and Secrets**, adicione dois segredos do tipo Secret, `GOOGLE_CLIENT_SECRET` e `SESSION_KEY`. Use o segredo do cliente OAuth e uma chave gerada localmente com `openssl rand -base64 32`, respectivamente. Salve e publique. Mantenha a chave nas próximas publicações para preservar as sessões.
4. Em `web/drive-config.js`, substitua a string vazia pela origem HTTPS publicada, por exemplo `window.readConDriveWorker = 'https://readcon-drive.sua-conta.workers.dev';`. Use a URL sem barra final. Nunca coloque segredos nesse arquivo. Publique a PWA pelo fluxo normal **ReadCon PWA — Deploy**.
5. Confirme que a página de retorno e o script estão disponíveis em `/ReadCon/app/`. Em **Sincronizar Google Drive**, conclua o consentimento. Para testar imediatamente com um token antigo ainda válido, desconecte o dispositivo antes de sincronizar. Use uma biblioteca de teste. Reabra a PWA depois de uma hora e verifique o check sem outra janela de autorização.

## Operação

- O perfil do navegador e a origem da PWA são a fronteira de confiança. Projetos diferentes em `danihmorais.github.io` compartilham a mesma origem. Para isolar aplicativos não confiáveis use uma origem dedicada, ajustando `APP_URL`, o cliente Google e a publicação juntos.
- Desconectar requer acesso ao Worker. A operação exclui a sessão do D1 e a cópia local. Para revogar o acesso do projeto inteiro use as [conexões da Conta Google](https://myaccount.google.com/connections).
- Se a PWA perder o armazenamento local, uma conexão nova será necessária. Se o D1 ou o Google ficar temporariamente indisponível, a sessão permanece para nova tentativa. Não registre códigos, tokens ou corpos das solicitações.
- Para desativar a integração, desconecte os dispositivos, volte a deixar a URL vazia e publique a PWA. A autorização direta do Google continua disponível sem o Worker.

## Verificação local

Na raiz, com Node 24, Playwright e Chromium instalados, execute `node --test test/drive*.cjs test/drive_worker.test.mjs`. Use `CHROMIUM_PATH` para indicar outro executável. O teste usa SQLite em memória e simula o Google. Na pasta do Worker use `npx wrangler@4 deploy --dry-run` para verificar o pacote.

## OneDrive

1. Conclua o [registro no Entra](../../README.md#configurar-a-sincronização-com-onedrive), incluindo o retorno da plataforma Web, a permissão delegada da pasta de aplicativo e a variável pública `MICROSOFT_OAUTH_WEB_CLIENT_ID`.
2. Após o merge, execute **Actions → ReadCon Drive Worker → Run workflow** na main. O fluxo reutiliza o Worker, a base D1 e a chave existentes. Mantenha os segredos do Google e a `SESSION_KEY`.
3. Em **Certificados e segredos** do registro Microsoft, crie um segredo de cliente. Copie o **valor** exibido uma única vez. Em **Cloudflare → Workers & Pages → readcon-drive → Settings → Variables and Secrets**, adicione o tipo **Secret** com nome `MICROSOFT_CLIENT_SECRET`, cole o valor e publique. Anote o vencimento para trocar esse segredo antes da expiração. Não inclua o valor no GitHub ou na PWA.
4. Toque em **Sincronizar OneDrive** e autorize a pasta do aplicativo. Confirme que um backup de teste aparece nela. Feche e reabra a PWA após o token vencer e teste novamente. Desconectar remove a sessão do dispositivo e do D1 sem apagar arquivos nem desconectar o Google.

As rotas `/microsoft/` separam os identificadores de sessão dos identificadores do Google. O Worker atualiza a credencial cifrada a cada rotação da Microsoft. O prazo de inatividade local de 90 dias não impede revogação ou exigência de login pelo provedor antes disso.

## Avaliações do site

Após o merge, execute **Actions → ReadCon Drive Worker → Run workflow** na main. O fluxo aplica o schema idempotente ao D1 já configurado e publica a rota `/ratings` com o limitador `RATING_LIMIT`. Não são necessários novos segredos. Confira também a publicação do site pelo workflow do GitHub Pages. Se mudar o endereço do Worker, atualize `docs/site.js` e a política de conexão em `tool/build_site.py`.

O site consulta a média e a contagem ao abrir e após cada alteração. Sem notas ou sem resposta inicial, o site omite `aggregateRating`. Para validar sem enviar votos à produção, rode `node --test test/ratings.test.mjs` e, após gerar o site, `node --test test/site.test.cjs` com Playwright e Chromium.

O identificador aleatório local permite atualizar ou excluir uma única nota por perfil de navegador. O D1 armazena o hash e a nota em tabela separada das sessões. A limpeza do armazenamento ou o uso de outro navegador permite um novo voto. O limite de dez envios por minuto por IP é aproximado e pode afetar redes compartilhadas. Não há verificação de identidade.

## Publicação da autorização por código

Publique o Worker com a rota POST `/popup` antes de disponibilizar o PWA atualizado. A rota atende o Gemini Notebook e a alternativa do Drive quando o IndexedDB está indisponível. Ela confere a origem e o cabeçalho de proteção contra CSRF, usa a origem de `APP_URL` na troca do código e entrega apenas o token de acesso temporário e sua validade. O navegador verifica o parâmetro `state` antes do envio. A conexão persistente do Drive continua em `/exchange` com PKCE.

Confira no cliente Web a origem JavaScript `https://danihmorais.github.io`, a URL de retorno do Drive e os escopos efetivamente usados. Teste o consentimento e a reconexão de cada integração separadamente. Se o aviso “Usar fluxos seguros” permanecer, confira os clientes destacados na verificação do projeto. Atestado e propriedade de clientes nativos são configurações separadas.

## Proteção entre contas do Google

O aviso no Google Auth Platform refere-se ao [Cross-Account Protection (RISC)](https://developers.google.com/identity/protocols/risc). Hoje o Worker descarta a sessão quando o Google rejeita a renovação. O projeto ainda não recebe avisos proativos de revogação. As rotas de retorno do OAuth e `/handoff` são exclusivas do fluxo de autorização.

Para ativar a proteção em uma implantação futura, será preciso fazer o seguinte.

1. Associar as sessões do Google a identificadores verificáveis de conta ou de token compatíveis com os eventos escolhidos. O hash atual identifica uma sessão local. Ele não identifica a conta Google.
2. Criar um receptor HTTPS no Worker para validar assinatura, emissor, audiência e evento antes de invalidar somente as sessões afetadas. Tratar entregas repetidas de forma idempotente e preservar as sessões da Microsoft.
3. Registrar o receptor no projeto Google Cloud do cliente OAuth, selecionar os eventos tratados, enviar uma verificação e conferir o estado do fluxo. Manter as credenciais administrativas fora da PWA.
