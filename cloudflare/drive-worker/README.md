# Renovação do Google Drive no ReadCon

A PWA continua no GitHub Pages. O Worker recebe o código de autorização, troca-o no Google e guarda no D1 o refresh token cifrado com AES-256-GCM. A PWA guarda o identificador aleatório da sessão no IndexedDB, cifrado com uma chave não exportável. O D1 guarda apenas o hash desse identificador. O Worker devolve tokens de acesso curtos. Os arquivos seguem diretamente entre a PWA e o Drive.

A renovação ocorre sob demanda durante uma sincronização. Não há processo enviando arquivos com o aplicativo fechado. Uma tarefa diária remove sessões após 90 dias sem renovação. A revogação pelo Google exige novo consentimento. Se o projeto OAuth externo estiver em modo de teste, o Google normalmente limita a autorização offline do Drive a sete dias.

## Ativar

1. No Google Cloud, abra o cliente OAuth **Aplicativo da Web** usado em `GOOGLE_OAUTH_WEB_CLIENT_ID`. Mantenha a origem JavaScript `https://danihmorais.github.io` e adicione a URI de redirecionamento exata `https://danihmorais.github.io/ReadCon/app/drive-callback.html`. Mantenha a API Drive ativada e o escopo `https://www.googleapis.com/auth/drive.appdata`. Guarde o segredo do cliente fora do repositório.
2. Na pasta `cloudflare/drive-worker`, execute `npx wrangler@4 login` e `npx wrangler@4 d1 create readcon-drive`. Preencha `database_id` em `wrangler.toml` com o UUID retornado e `GOOGLE_CLIENT_ID` com o ID público do mesmo cliente. Mantenha apenas uma entrada D1 com o binding `DB`.
3. Crie as tabelas e publique com os comandos abaixo. No primeiro prompt de segredo, cole o segredo do cliente OAuth. A última linha gera uma chave privada de 32 bytes em um terminal com OpenSSL. Execute essa linha apenas na instalação inicial. Substituir a chave invalida as sessões existentes.

```sh
npx wrangler@4 d1 execute readcon-drive --remote --file=schema.sql
npx wrangler@4 deploy
npx wrangler@4 secret put GOOGLE_CLIENT_SECRET
openssl rand -base64 32 | npx wrangler@4 secret put SESSION_KEY
```

4. Em `web/drive-config.js`, substitua a string vazia pela origem HTTPS publicada, por exemplo `window.readConDriveWorker = 'https://readcon-drive.sua-conta.workers.dev';`. Use a URL sem barra final. Nunca coloque segredos nesse arquivo. Publique a PWA pelo fluxo normal **ReadCon PWA — Deploy**.
5. Confirme que a página de retorno e o script estão disponíveis em `/ReadCon/app/`. Em **Sincronizar Google Drive**, conclua o consentimento. Para testar imediatamente com um token antigo ainda válido, desconecte o dispositivo antes de sincronizar. Use uma biblioteca de teste. Reabra a PWA depois de uma hora e verifique o check sem outra janela de autorização.

## Operação

- O perfil do navegador e a origem da PWA são a fronteira de confiança. Projetos diferentes em `danihmorais.github.io` compartilham a mesma origem. Para isolar aplicativos não confiáveis use uma origem dedicada, ajustando `APP_URL`, o cliente Google e a publicação juntos.
- Desconectar requer acesso ao Worker. A operação exclui a sessão do D1 e a cópia local. Para revogar o acesso do projeto inteiro use as [conexões da Conta Google](https://myaccount.google.com/connections).
- Se a PWA perder o armazenamento local, uma conexão nova será necessária. Se o D1 ou o Google ficar temporariamente indisponível, a sessão permanece para nova tentativa. Não registre códigos, tokens ou corpos das solicitações.
- Para desativar a integração, desconecte os dispositivos, volte a deixar a URL vazia e publique a PWA. A autorização direta do Google continua disponível sem o Worker.

## Verificação local

Na raiz, com Node 24, Playwright e Chromium instalados, execute `node --test test/drive*.cjs test/drive_worker.test.mjs`. Use `CHROMIUM_PATH` para indicar outro executável. O teste usa SQLite em memória e simula o Google. Na pasta do Worker use `npx wrangler@4 deploy --dry-run` para verificar o pacote.
