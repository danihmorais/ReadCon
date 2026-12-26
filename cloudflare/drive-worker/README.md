# Renovação do Google Drive e OneDrive no ReadCon

A PWA continua no GitHub Pages. O Worker recebe o código de autorização, troca-o no Google e guarda no D1 o refresh token cifrado com AES-256-GCM. A PWA guarda o identificador aleatório da sessão no IndexedDB, cifrado com uma chave não exportável. O D1 guarda apenas o hash desse identificador. O Worker devolve tokens de acesso curtos. Os arquivos seguem diretamente entre a PWA e o Drive.

A renovação ocorre sob demanda durante uma sincronização. Não há processo enviando arquivos com o aplicativo fechado. Uma tarefa diária remove sessões após 90 dias sem renovação. A revogação pelo Google exige novo consentimento. Se o projeto OAuth externo estiver em modo de teste, o Google normalmente limita a autorização offline do Drive a sete dias.

## Ativar

1. No Google Cloud, abra o cliente OAuth **Aplicativo da Web** usado em `GOOGLE_OAUTH_WEB_CLIENT_ID`. Mantenha a origem JavaScript `https://danihmorais.github.io` e cadastre as duas URIs de redirecionamento exatas, `https://danihmorais.github.io/ReadCon/app/drive-callback.html` e `https://danihmorais.github.io/ReadCon/app-teste/drive-callback.html`. Mantenha a API Drive ativada e o escopo `https://www.googleapis.com/auth/drive.appdata`. Guarde o segredo do cliente fora do repositório.
2. Crie o D1 `readcon-drive` no painel da Cloudflare. No GitHub, em **Settings → Secrets and variables → Actions → Variables**, configure `READCON_DRIVE_D1_ID` com o UUID do D1, `CLOUDFLARE_ACCOUNT_ID` com o ID da conta e `GOOGLE_OAUTH_WEB_CLIENT_ID` com o ID público do cliente. Em **Secrets**, configure `CLOUDFLARE_API_TOKEN` com um token restrito à conta para editar Workers Scripts e D1. O workflow gera o arquivo do Wrangler durante a execução.
3. Após o merge, execute **Actions → ReadCon Drive Worker → Run workflow** na main. O fluxo cria as tabelas e publica o Worker. No painel do Worker, em **Settings → Variables and Secrets**, adicione dois segredos do tipo Secret, `GOOGLE_CLIENT_SECRET` e `SESSION_KEY`. Use o segredo do cliente OAuth e uma chave gerada localmente com `openssl rand -base64 32`, respectivamente. Salve e publique. Mantenha a chave nas próximas publicações para preservar as sessões.
4. Em `web/drive-config.js`, substitua a string vazia pela origem HTTPS publicada, por exemplo `window.readConDriveWorker = 'https://readcon-drive.sua-conta.workers.dev';`. Use a URL sem barra final. Nunca coloque segredos nesse arquivo. Publique a PWA pelo fluxo normal **ReadCon PWA — Deploy**.
5. Confirme que a página de retorno e o script estão disponíveis em `/ReadCon/app/`. Em **Sincronizar Google Drive**, conclua o consentimento. Para testar imediatamente com um token antigo ainda válido, desconecte o dispositivo antes de sincronizar. Use uma biblioteca de teste. Reabra a PWA depois de uma hora e verifique o check sem outra janela de autorização.

## Retorno da autorização no app-teste

Mantenha `APP_URL` em produção. O Worker aceita o caminho de retorno do provedor em `app/` ou `app-teste/` e usa a mesma URI na troca do código. Clientes antigos sem esse campo continuam usando produção. Para OneDrive, cadastre também `https://danihmorais.github.io/ReadCon/app-teste/onedrive-callback.html` como URI Web no Entra.

Após o merge, execute **ReadCon Drive Worker** na main e aguarde também a publicação do Pages e do Worker do app-teste. Reabra o app-teste e inicie uma nova autorização. Se voltar à tela de entrada do teste, digite a senha na mesma aba para concluir. O retorno pendente expira em dez minutos e o código do provedor pode expirar antes.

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

Publique o Worker com a rota POST `/popup` antes de disponibilizar o PWA atualizado. A rota atende o Gemini Notebook e a alternativa do Drive quando o IndexedDB está indisponível. Ela confere a origem e o cabeçalho de proteção contra CSRF, usa a origem de `APP_URL` na troca do código e entrega o token de acesso temporário, a validade e um identificador aleatório de sessão. O Worker não guarda a credencial de renovação do popup. A sessão expira em até uma hora. O navegador verifica o parâmetro `state` antes do envio. A conexão persistente do Drive continua em `/exchange` com PKCE.

Confira no cliente Web a origem JavaScript `https://danihmorais.github.io`, os retornos exatos `https://danihmorais.github.io/ReadCon/app/drive-callback.html` e `https://danihmorais.github.io/ReadCon/app-teste/drive-callback.html` e os escopos efetivamente usados. Teste o consentimento e a reconexão de cada integração separadamente. Se o aviso “Usar fluxos seguros” permanecer, confira os clientes destacados na verificação do projeto. Atestado e propriedade de clientes nativos são configurações separadas.

## Proteção entre contas do Google

O receptor HTTPS é `https://readcon-drive.daniel-assis-morais.workers.dev/risc`. A rota recebe JWTs de evento assinados pelo Google, verifica a assinatura RS256 com as chaves descobertas no Google, o emissor e o cliente OAuth Web. A resposta 202 confirma o processamento no D1. A rota não recebe códigos de autorização. Preserve as URIs de redirecionamento OAuth existentes.

O Worker aceita somente o destinatário configurado em `GOOGLE_CLIENT_ID`. Compare-o com `GOOGLE_OAUTH_WEB_CLIENT_ID` no build. Se o painel indicar outro cliente, identifique a aplicação antes de alterar permissões. O diagnóstico de “Usar fluxos seguros” é separado do registro RISC.

### Publicação e ativação

1. Após o merge, execute **Actions → ReadCon Drive Worker → Run workflow** na main. O workflow aplica o esquema aditivo e publica o receptor. Confira também a publicação da PWA. Preserve a chave de sessão e os segredos existentes.
2. No projeto do cliente OAuth da PWA, em **Google Auth Platform → Acesso a dados**, confirme `openid`, `.../auth/userinfo.email` e `.../auth/drive.appdata`. Verifique as exigências de publicação exibidas pelo Google. Leia os [termos da API RISC](https://console.cloud.google.com/apis/library/risc.googleapis.com) e habilite a API se concordar. Ative também a IAM Service Account Credentials API.
   Em **Google Auth Platform → Branding → Domínios autorizados**, confirme que o domínio do receptor está coberto. Se o Google não aceitar o endereço workers.dev, vincule ao mesmo Worker um domínio personalizado que você controla e verifique o domínio no Google. Nesse caso passe a URL completa como segundo argumento, por exemplo `python3 register_risc.py ID_DO_PROJETO https://sync.exemplo.com/risc`. Se o Firebase Authentication já gerencia o RISC, não substitua o fluxo existente.
3. Em **IAM e administrador → Contas de serviço**, crie a conta com ID `readcon-risc` e função de projeto `roles/riscconfigs.admin`. Nas permissões **dessa conta de serviço**, conceda ao seu usuário `roles/iam.serviceAccountTokenCreator`. Aguarde a propagação do IAM. A conta deve pertencer ao mesmo projeto do cliente OAuth.
4. No Cloud Shell, revise o script e consulte o fluxo antes de fazer alterações. Use o ID real do projeto. A opção `--check` consulta o receptor, o método de entrega, os seis eventos e o estado do fluxo com permissões de leitura. Para um fluxo correto, use `--verify` para solicitar um evento de teste sem reconfigurá-lo.

```bash
curl -fsSLo register_risc.py https://raw.githubusercontent.com/danihmorais/ReadCon/main/cloudflare/drive-worker/register_risc.py
python3 register_risc.py ID_DO_PROJETO --check
python3 register_risc.py ID_DO_PROJETO --verify
```

   Somente para criar ou atualizar o fluxo, execute `python3 register_risc.py ID_DO_PROJETO` sem opção. Esse modo registra os seis eventos, ativa o fluxo e solicita uma verificação. O script preserva outro receptor ou eventos extras. Não envie uma chave JSON à Cloudflare.

5. Execute o SELECT impresso pelo script em **Cloudflare → D1 → readcon-drive → Console**. Uma linha confirma a entrega assinada do teste. Se estiver vazio, aguarde alguns segundos e repita a consulta. Se persistir, confira os códigos HTTP do Worker e o ID do cliente OAuth. Não registre o conteúdo das requisições. A permissão de criar tokens pode ser retirada do usuário depois da verificação.
6. Um recibo confirma a entrega. Para validar o encerramento das sessões, teste com duas contas pessoais em ambiente de teste. Após uma revogação da primeira conta, confira se a próxima sincronização exige reconexão, se a segunda continua ativa e se os arquivos locais permanecem disponíveis. A cobertura do Google para contas Workspace é limitada. Mantenha o tratamento de credenciais rejeitadas.

### Sessões anteriores

Sessões Google sem vínculo com uma conta exigem nova autorização explícita. A PWA solicita `openid` e `email`. O Worker exige o identificador `sub` obtido diretamente do Google e permissão de e-mail ou perfil. Uma falha transitória ao consultar o serviço não autoriza a reutilização de um token em cache.

### Comportamento

A revogação de um token encerra a concessão correspondente. A revogação de sessões ou tokens da conta, a desativação e a exigência de mudança de credenciais encerram as sessões Google afetadas. A nova autorização é explícita. O D1 exclui os índices junto com a sessão. Recibos de teste e de deduplicação contêm resumos e horário e são removidos na limpeza diária após sete dias.

A PWA confere a sessão gerenciada antes de reutilizar um token de acesso do Google Drive. A exclusão impede a renovação no Worker. O Worker não consegue cancelar transferências já iniciadas ou invalidar diretamente um token de curta duração já emitido pelo Google. O Drive sem IndexedDB e o Notebook verificam a sessão temporária antes de reutilizar o acesso. A recusa elimina o acesso em cache. As sessões Microsoft e os arquivos da biblioteca permanecem intactos.

Referências oficiais em [Proteção entre contas](https://developers.google.com/identity/protocols/risc) e [credenciais temporárias do IAM](https://cloud.google.com/iam/docs/reference/credentials/rest/v1/projects.serviceAccounts/generateAccessToken).
