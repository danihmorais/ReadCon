# Avisos do ReadCon pelo Firebase Cloud Messaging

A PWA envia a inscrição para o Worker `readcon-push`. O envio é manual e exige permissão para executar o workflow na main. A inscrição e o cancelamento independem da conta usada para sincronizar livros.

## Primeira publicação

1. Confira no [GitHub](https://github.com/danihmorais/ReadCon/settings/variables/actions) as variáveis `CLOUDFLARE_ACCOUNT_ID`, `READCON_PUSH_D1_ID` (UUID do D1 `readcon-push`) e `READCON_PUSH_CONFIG` conforme o [README](../../README.md#ativação-do-firebase-cloud-messaging). O segredo `CLOUDFLARE_API_TOKEN` precisa editar Workers Scripts e D1 nesta conta. Os dois valores de autenticação do Cloudflare podem ser os mesmos do fluxo do Drive.
2. Com os arquivos na main, acesse [Actions](https://github.com/danihmorais/ReadCon/actions/workflows/push-worker.yml) → **ReadCon Push — Publicar Worker** → **Run workflow** na main. O fluxo verifica o endpoint, testa o Worker, cria as tabelas se necessário e publica. Repita quando mudar o código do Worker. Confira se o endereço publicado é `https://readcon-push.daniel-assis-morais.workers.dev`.
3. No projeto do Firebase, confira a [API HTTP v1](https://console.cloud.google.com/apis/library/fcm.googleapis.com). Em [Contas de serviço](https://console.cloud.google.com/iam-admin/serviceaccounts), crie uma conta dedicada, com o papel **Firebase Cloud Messaging API Admin** (`roles/firebasecloudmessaging.admin`) ou papel personalizado com `cloudmessaging.messages.create`. Na conta, acesse **Chaves → Adicionar chave → Criar nova chave → JSON**.
4. No Cloudflare, abra **Workers & Pages → readcon-push → Settings → Variables and Secrets → Add**. Escolha **Secret**, nome `FCM_SERVICE_ACCOUNT`, cole o conteúdo completo do JSON e publique. Não inclua essa chave na PWA, no repositório ou no formulário de envio. Proteja a cópia local e revogue chaves antigas ao substituí-las.
5. Aguarde a publicação da PWA com a configuração pública, abra a versão atualizada e ative **Neste dispositivo → Receber notificações do ReadCon**. Se a configuração mudou após o build, execute **ReadCon PWA — Deploy** na main. No iPhone, abra pela Tela de Início.

## Enviar um aviso

1. Abra [ReadCon Push — Enviar aviso](https://github.com/danihmorais/ReadCon/actions/workflows/push-send.yml) na main. Digite uma mensagem pública de até 240 caracteres. O texto pode aparecer nos logs públicos do GitHub e na tela bloqueada dos inscritos.
2. Use **Validar sem enviar**. O FCM verifica a requisição com a inscrição de avisos renovada mais recentemente, sem exibir a notificação. Em caso de recusa, confira o código HTTP e o diagnóstico do FCM no log. Os códigos são filtrados para não expor identificadores. Sem inscritos o teste avisa que é preciso cadastrar um aparelho.
3. Para entrega real, inicie uma nova execução, selecione **Todos os inscritos** e digite `ENVIAR`. Não existe envio individual neste formulário. Para testar a entrega com um único aparelho, use um ambiente separado ou confira antes se só há um inscrito.
4. Confira os totais por lote. `accepted` significa aceitação pelo FCM, sem garantia de visualização. `invalid` conta instalações descadastradas. `failed` conta falhas de envio. Em caso de interrupção, confira os lotes já processados. A repetição da mesma execução é bloqueada após o primeiro lote. Uma nova execução pode repetir avisos já aceitos.

## Funcionamento

- `POST /inscricoes` recebe o FID, a escolha do usuário e uma chave aleatória gerada no aparelho. CORS permite a origem do ReadCon. Há limite de 30 solicitações por IP por minuto em cada localidade. O D1 guarda apenas o hash da chave, o FID, um ID sequencial e a hora da última renovação. A chave protege alterações posteriores, sem comprovar a propriedade do FID no primeiro cadastro.
- `POST /enviar` verifica o token OIDC assinado pelo GitHub para o repositório, workflow, evento manual, audiência e branch previstos. O Worker usa OAuth com a conta de serviço e o escopo de mensagens. Cada lote contém até 20 inscrições, com quatro solicitações simultâneas. Inscrições posteriores ao início ficam para o próximo aviso. O registro do cursor por execução expira em 30 dias.
- O FCM recebe somente dados de aviso, com validade de 24 horas. A PWA verifica a adesão local antes de exibir a mensagem. O toque abre o ReadCon. O conteúdo do quadro offline é versionado separadamente.
- A limpeza diária remove inscrições sem renovação por 90 dias. O envio real remove IDs que o FCM confirmar como `UNREGISTERED`. Falhas de rede, HTTP 429 ou 5xx interrompem a operação sem reenvio automático.
- Para testar localmente, execute `npm ci --ignore-scripts` e `node --test worker.test.mjs` nesta pasta com Node 24. Os testes usam SQLite em memória, chaves temporárias e respostas simuladas.

## Atualização para lembretes individuais

Depois do merge, execute novamente **ReadCon Push — Publicar Worker** na main. Use o mesmo D1 e os mesmos segredos. O fluxo adiciona a tabela `study_schedules` e o índice de vencimentos sem alterar as inscrições antigas. Verifique em Triggers a execução a cada minuto. Antes da atualização do Worker, a nova rota não estará disponível. Não é preciso rodar o fluxo de envio de avisos gerais para acionar os lembretes.

A PWA envia as preferências por instalação para `POST /preferencias`. Uma inscrição somente de estudo é excluída dos envios gerais. O agendador usa o fuso IANA informado pelo aparelho, calcula o próximo horário e reserva cada ocorrência com uma atualização condicional no D1 antes do envio. A limpeza das 04h43 UTC permanece no mesmo agendador. Alterações de plano invalidam mensagens antigas no service worker. O cancelamento offline desativa a exibição local e é repetido ao reconectar ou abrir o app.

Cada execução processa até 20 planos vencidos em grupos de quatro. Ocorrências com dez minutos de atraso ou fora da janela de repetição são descartadas. O horário final é inclusivo. O cron usa o estado mais recente recebido do aparelho e não acessa a biblioteca. O envio é de melhor esforço. Se o FCM falhar após a reserva, a ocorrência não é repetida. Em caso de picos acima da capacidade, monitore o atraso no D1 e dimensione os lotes conforme os limites da conta.

Teste com `node --test worker.test.mjs study.test.mjs`. Para validar a entrega no aparelho, ative só o plano de estudo com um horário futuro e sem filtros. Feche a PWA e confira o alerta. Depois teste a pausa e o cancelamento separadamente.
