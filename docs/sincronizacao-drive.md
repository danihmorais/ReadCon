# Sincronização do Google Drive e do OneDrive

Abra a nuvem para ver o provedor e a etapa atual. Após 12 segundos o ReadCon também exibe um aviso. Durante o envio ou o download, o número indica quantos blocos foram transferidos nesta etapa. Arquivos já presentes na nuvem não entram na contagem. O primeiro backup pode levar mais tempo.

## Se a sincronização demorar

- **Verificando acesso** — conclua a autorização no navegador. Se a sessão expirar, selecione o provedor na nuvem e autorize novamente.
- **Aguardando outra sincronização** — as duas contas usam a mesma biblioteca. O segundo provedor aguarda o primeiro para evitar restaurações simultâneas.
- **Aguardando alterações locais** — aguarde o salvamento do caderno ou do livro. Volte à Biblioteca e tente novamente se aparecer um aviso de tempo esgotado.
- **Comparando versões** — se as duas cópias mudaram, confira as datas antes de escolher qual manter. A sincronização automática não escolhe por você.
- **Localizando arquivos**, **Enviando dados**, **Baixando dados** ou **Finalizando backup** — confira a conexão e o espaço disponível. Se persistir, informe a etapa, o provedor, o dispositivo e se usa o app-teste ou a versão de produção. Não envie códigos, tokens ou URLs de autorização.

Não limpe os dados do site para resolver uma falha. Exporte uma cópia local antes de substituir dados.

## Comportamento técnico

A abertura do banco de sessão e cada transação têm limites individuais de 10 segundos. Uma abertura tardia é fechada e uma transação travada é abortada. O carregamento dos SDKs e a inicialização do MSAL têm limites de 15 segundos por etapa. O pedido silencioso ao MSAL aguarda até 20 segundos. A espera pela estabilização de cada fila de gravações locais tem limite de 30 segundos. Os limites não interrompem gravações da biblioteca nem impõem duração máxima ao backup inteiro.

O Google Drive recebe metadados e JSON na mesma requisição para conteúdos de até 4.500.000 bytes. Acima disso, continua o envio retomável. Ambos os provedores recebem até duas páginas de anotações por vez. O envio do índice aguarda os blocos. A versão remota e a revisão sincronizada são gravadas em uma transação local. Falhas de autorização e tempo esgotado durante a leitura de blocos não disparam uma segunda consulta ao mesmo arquivo com a mesma credencial.

## Verificação

Execute `node --test test/drive_deadline.test.mjs test/drive_preview.test.mjs test/drive_session.test.cjs test/google_drive.test.mjs` e `flutter test test/drive_upload_test.dart test/drive_schedule_test.dart`. O fluxo em navegador usa `test/drive_worker.test.mjs` e `test/drive_reopen.test.cjs`.

Em uma conta de teste, envie um documento com várias páginas anotadas. Compare a segunda sincronização sem alterações com a primeira. Altere uma página, sincronize e restaure em outro perfil vazio. Confira páginas, áudios e anotações. Repita com cada provedor e simule perda de conexão durante o envio. Confirme que uma falha de bloco impede a publicação do índice e que uma nova tentativa reaproveita os blocos já enviados.
