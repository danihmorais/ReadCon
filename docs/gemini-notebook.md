# Gemini Notebook no ReadCon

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
