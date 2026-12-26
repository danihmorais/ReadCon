# ReadCon Teste

Acesse [a versão de teste](https://danihmorais.github.io/ReadCon/app-teste/) no mesmo perfil do navegador usado para [produção](https://danihmorais.github.io/ReadCon/app/). Feche a outra versão antes de editar. O bloqueio de edição é compartilhado.

**É a mesma biblioteca.** Livros, cartões, cadernos, preferências e credenciais armazenadas na origem podem ser usados pelas duas versões. Alterações e exclusões também podem ser sincronizadas com a nuvem. Outros perfis, janelas privadas e alguns aplicativos instalados podem usar armazenamento separado.

## Publicação

1. Em Settings → Secrets and variables → Actions, cadastre o secret READCON_TEST_PASSWORD com 12 a 128 caracteres ASCII visíveis, sem espaços. Use uma senha aleatória exclusiva. Reutilize a variável CLOUDFLARE_ACCOUNT_ID e o secret CLOUDFLARE_API_TOKEN com permissão de edição de Workers.
2. Quando o CI publicar a main, acompanhe os jobs deploy e Publicar Worker do app-teste. Após a compilação e os testes, os dois rodam em paralelo. Uma falha no deploy da Cloudflare não bloqueia o deploy do Pages.
3. Abra /ReadCon/app-teste/ e digite a senha. O usuário readcon é preenchido pelo código de entrada. É necessário estar online e autenticar novamente ao recarregar.
4. Para trocar a senha, altere o secret e execute Actions → ReadCon CI — PWA → Run workflow na main marcando app_teste. Essa opção atualiza apenas o Worker. Sem marcar a opção, a execução manual publica os dois.

## Limites da proteção

O Pages hospeda a tela de entrada e os arquivos comuns do Flutter. O Worker readcon-app-teste valida a senha e entrega o script de inicialização específico do teste. A página verifica o SHA-256 esperado antes de executá-lo. Se os deploys estiverem em versões diferentes, aguarde ambos e recarregue a página. A aplicação não grava a senha em IndexedDB ou localStorage.

A senha restringe a entrada de teste. A biblioteca continua acessível na produção, e o código-fonte do repositório é público. A versão de teste não instala o service worker offline nem inicializa o cliente de push de produção. As permissões do navegador são comuns à origem.

## Integrações futuras do PWA

Apenas a compilação normal aceita as variáveis públicas READCON_GA4_ID (G-…) e READCON_ADSENSE_CLIENT (ca-pub- seguido de 16 dígitos). Deixe ambas vazias por enquanto. A ponte só funciona em https://danihmorais.github.io/ReadCon/app/. Nenhum serviço inicia com a simples inclusão dos IDs.

Antes de ativar, implementar a interface de consentimento e revogação, revisar a política de privacidade e a configuração de medição aprimorada. Após autorização individual, a interface poderá chamar window.readconGoogle?.enable({analytics:true}) ou window.readconGoogle?.enable({ads:true}). A chamada é cumulativa. A ponte não implementa revogação. A visualização automática inicial do GA4 está desativada. Definir eventos sem conteúdo pessoal e validar os espaços publicitários antes de qualquer veiculação. Não testar cliques em anúncios reais.
