# ReadCon Teste

1. Em Settings → Secrets and variables → Actions, cadastre o secret READCON_TEST_PASSWORD. Use uma senha aleatória exclusiva com 16 a 128 caracteres ASCII visíveis, sem espaços. O workflow reutiliza a variável CLOUDFLARE_ACCOUNT_ID e o secret CLOUDFLARE_API_TOKEN com acesso de edição de Workers.
2. Após o merge, abra Actions → ReadCon CI — PWA → Run workflow na main e marque app_teste. A execução com essa opção pula a publicação do Pages. Repita esse processo para atualizar a versão privada ou trocar a senha.
3. Abra a URL do Worker readcon-app-teste exibida no log, em /app-teste/. Use o usuário readcon e a senha cadastrada. Prefira uma janela privada e feche todas as janelas privadas ao terminar, pois o navegador pode memorizar a autenticação HTTP.

O Worker verifica todos os arquivos antes da entrega. Sem senha a publicação falha. Use somente HTTPS. A versão de teste exige conexão, tem armazenamento local separado e não registra o service worker offline nem envia inscrições ao Firebase de produção. É possível testar a permissão do navegador. A entrega remota de avisos exige uma configuração própria. Integrações OAuth podem precisar de autorização para a nova origem. Use dados e contas de teste.

## Integrações futuras do PWA

Apenas a compilação normal aceita as variáveis públicas READCON_GA4_ID (G-…) e READCON_ADSENSE_CLIENT (ca-pub- seguido de 16 dígitos). Deixe ambas vazias por enquanto. A ponte só funciona em https://danihmorais.github.io/ReadCon/app/. Nenhum serviço inicia com a simples inclusão dos IDs.

Antes de ativar, implementar a interface de consentimento e revogação, revisar a política de privacidade e a configuração de medição aprimorada. Após autorização individual, a interface poderá chamar window.readconGoogle?.enable({analytics:true}) ou window.readconGoogle?.enable({ads:true}). A chamada é cumulativa. A ponte não implementa revogação. A visualização automática inicial do GA4 está desativada. Definir eventos sem conteúdo pessoal e validar os espaços publicitários antes de qualquer veiculação. Não testar cliques em anúncios reais.
