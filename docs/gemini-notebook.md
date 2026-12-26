# Gemini Notebook no ReadCon

> **Em breve.** Esta documentação descreve a integração em desenvolvimento. A opção está oculta na versão atual do ReadCon.

## Estudar no ReadCon

Escolha **Estudar no ReadCon** mesmo sem conectar uma conta. Use realces da biblioteca, páginas de Cadernos, texto colado ou arquivos do aparelho. Ao enviar uma fonte de texto pelo ReadCon, use **Estudar esta fonte** durante a mesma sessão.

- **Resolver questões** cria exercícios de completar trechos e corrige as respostas com base no texto original.
- **Mapa mental** organiza os trechos por palavras recorrentes. Toque em cada ramo para expandir.
- **Ouvir áudio** lê o texto com a voz do navegador ou reproduz um arquivo de áudio.
- **Quadrinhos** mostra o texto em balões ou abre uma sequência de imagens na ordem dos nomes dos arquivos.

Essas atividades usam o material escolhido no aparelho. A [API do Gemini Notebook](https://developers.google.com/notebook/docs/roadmap) ainda não fornece o conteúdo de notebooks remotos nem os materiais do Estúdio. Abra o notebook no Google para usar esses recursos. Nenhum material local é adicionado automaticamente a uma conta Google.

## Configuração antes de publicar

1. No projeto Google Cloud do cliente web usado em `GOOGLE_OAUTH_WEB_CLIENT_ID`, [ative a Gemini Notebook API](https://console.cloud.google.com/apis/library/notebook.googleapis.com).
2. Em [Google Auth Platform → Acesso a dados](https://console.cloud.google.com/auth/scopes), adicione `https://www.googleapis.com/auth/notebook` e confira os escopos de identidade OpenID e e-mail. Confira a origem JavaScript da PWA, os usuários de teste e a eventual exigência de verificação do Google antes de liberar ao público.
3. Entre em [Gemini Notebook](https://notebook.google.com/) uma vez com uma conta Google pessoal. A prévia da API não aceita contas Workspace.
4. No ReadCon, abra Notebook e conecte a conta. Para trocar ou desvincular, toque no e-mail. Em Aparência, desative “Mostrar Notebook no menu” para ocultar o atalho.

## Dados e sincronização

O vínculo é único por biblioteca. O identificador Google (sub) e a preferência de visibilidade acompanham as configurações no backup local e na sincronização do Google Drive ou OneDrive. Se os dois serviços sincronizam a mesma biblioteca, ambos recebem o mesmo vínculo. Ocultar a aba preserva o vínculo. Desvincular remove o identificador na próxima sincronização e não exclui notebooks nem revoga o acesso ao Drive.

O Google mantém os notebooks. O ReadCon consulta a API diretamente e só envia as fontes escolhidas. A autorização do Notebook fica em memória e precisa ser renovada após recarregar a PWA, expirar ou mudar de dispositivo. Se o navegador bloquear a janela de autorização, permita pop-ups para a PWA.

## Validação

Teste com duas contas pessoais diferentes, sincronize, restaure em outro aparelho e reconecte. Confira o e-mail antes de enviar uma fonte. Valide criação, renomeação, paginação e envio de PDF, texto, Markdown e URL. Use “Abrir no Google” para chat, Estúdio, compartilhamento e exclusão. Teste em iOS e Android com a PWA instalada.

[Autorização](https://developers.google.com/notebook/docs/authentication) · [Fontes](https://developers.google.com/notebook/docs/sources) · [Recursos planejados](https://developers.google.com/notebook/docs/roadmap)
