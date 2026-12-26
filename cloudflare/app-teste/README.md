# ReadCon Teste

Acesse [a versão de teste](https://danihmorais.github.io/ReadCon/app-teste/) no mesmo perfil do navegador usado para [produção](https://danihmorais.github.io/ReadCon/app/). Feche a outra versão antes de editar. O bloqueio de edição é compartilhado.

**É a mesma biblioteca.** Livros, cartões, cadernos, preferências e credenciais armazenadas na origem podem ser usados pelas duas versões. Alterações e exclusões também podem ser sincronizadas com a nuvem. Outros perfis, janelas privadas e alguns aplicativos instalados podem usar armazenamento separado.

## Publicação

1. Em Settings → Secrets and variables → Actions, cadastre o secret READCON_TEST_PASSWORD com 12 a 128 caracteres ASCII visíveis, sem espaços. Use uma senha aleatória exclusiva. Reutilize a variável CLOUDFLARE_ACCOUNT_ID e o secret CLOUDFLARE_API_TOKEN com permissão de edição de Workers.
2. Quando o CI publicar a main, acompanhe os jobs deploy e Publicar Worker do app-teste. Após a compilação e os testes, os dois rodam em paralelo. Uma falha no deploy da Cloudflare não bloqueia o deploy do Pages.
3. Abra /ReadCon/app-teste/ e digite a senha. O usuário readcon é preenchido pelo código de entrada. É necessário estar online e autenticar novamente ao recarregar.
4. Para trocar a senha, altere o secret e execute Actions → ReadCon CI — PWA → Run workflow na main marcando app_teste. Essa opção atualiza apenas o Worker. Sem marcar a opção, a execução manual publica os dois.

## Limites da proteção

O Pages hospeda a tela de entrada e uma cópia independente dos arquivos Flutter da versão de teste, em `/app-teste/`. Assim, o teste recebe a compilação mais recente sem alterar os arquivos da PWA de produção em `/app/`. O Worker readcon-app-teste valida a senha e entrega o script de inicialização específico do teste. A página verifica o SHA-256 esperado antes de executá-lo. Se os deploys estiverem em versões diferentes, aguarde ambos e recarregue a página. A aplicação não grava a senha em IndexedDB ou localStorage.

A senha restringe a entrada de teste. A biblioteca continua acessível na produção, e o código-fonte do repositório é público. A versão de teste não instala o service worker offline nem inicializa o cliente de push de produção. As permissões do navegador são comuns à origem.

## Métricas de uso do PWA

Apenas a compilação normal aceita a variável pública READCON_GA4_ID (G-…). A ponte só funciona em https://danihmorais.github.io/ReadCon/app/. O ReadCon não tem suporte a anúncios.

A medição básica começa por padrão com o Consent Mode avançado: envia sinais sem cookies ou identificadores persistentes, mantendo analytics_storage como denied. Esses sinais podem incluir endereço IP, agente do navegador e resolução da tela; permitem contar acessos, mas não identificar com precisão usuários únicos. A dimensão readcon_version é incluída também nessa modalidade.

Ao permitir métricas completas em Tema do aplicativo → Privacidade e métricas, o GA4 passa a usar armazenamento analítico para reconhecer visitas recorrentes. A escolha pode ser alterada a qualquer momento; a revogação nega novamente analytics_storage e remove os cookies _ga locais. Nenhum dado sobre livros, textos, marcações, flashcards, cadernos ou pesquisas internas é enviado.

Para visualizar a versão do ReadCon nos relatórios, crie em Administrador → Exibição de dados → Definições personalizadas uma dimensão personalizada com nome Versão do ReadCon, escopo Evento e parâmetro readcon_version. A versão do navegador e a versão do sistema operacional já são dimensões padrão.

No fluxo de dados da Web, mantenha a Medição otimizada desativada para não registrar rolagens, cliques externos, downloads ou buscas. A medição básica não fornece uma contagem exata de usuários únicos; a modelagem do GA4 depende dos requisitos mínimos da propriedade.
