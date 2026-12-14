# ReadCon

Aplicativo Flutter Android independente. O APK release fica em `build/app/outputs/flutter-apk/app-release.apk`.

## Recursos

- Biblioteca local, busca de títulos, progresso, meta diária, sequência de dias de leitura e estatísticas.
- Importação e leitura de TXT, Markdown, HTML, EPUB, PDF e CBZ. Converte MOBI, AZW/AZW3, FB2, DOCX, ODT e RTF em EPUB refluível.
- Marca-texto em texto selecionável de livros e EPUB, com quatro cores, notas, persistência, lista de marcações e remoção.
- No PDF, a seleção usa os limites reais dos fragmentos de texto. O ReadCon grava o destaque como conteúdo de imagem no próprio PDF, mantendo a posição quando o arquivo é aberto em outros leitores.
- Inserção de imagens PNG e JPEG em páginas de PDF, com proporção preservada.
- Pesquisa global de marcações, trechos grifados e notas em todos os livros da biblioteca.
- Sincronização com Google Drive: cópia automática após alterações e sincronização manual, com detecção de conflito entre versões local e remota.
- Opção “S Pen grifa; toque vira página”: ao ativá-la no menu do leitor, arrastar a S Pen desenha traços amarelos salvos no livro; toques do dedo nas laterais anterior/próxima viram a página e arrastar com o dedo não rola. Funciona em texto, EPUB, PDF e CBZ.
- Notas por livro, flashcards criados a partir de trechos e revisão interativa.
- Leitura em voz alta do sistema, velocidade ajustável e temporizador de parada.
- Tradução de trechos selecionados entre os idiomas compatíveis com o ML Kit, processada no dispositivo após o download inicial dos modelos; leitura em voz alta do trecho selecionado, do texto/EPUB ou da página atual do PDF, com velocidade ajustável e temporizador; dicionário inglês online com definições e exemplos; pesquisa de todas as ocorrências com navegação e realce em texto, EPUB e PDF; OCR das páginas CBZ, tema escuro/sépia.
- Salvar artigos/capítulos por URL para leitura offline e catálogos OPDS com download de aquisições.
- Exportar/restaurar biblioteca, incluindo arquivos, marca-textos, imagens inseridas, traços de caneta, notas, flashcards, progresso e estatísticas.
- Lembrete diário configurável por notificação local do Android.
- Verificação automática de atualizações no GitHub a cada 24 horas, verificação manual, aviso com notas da versão e abertura do download do APK publicado em Releases.


## Atualizações pelo GitHub

O aplicativo consulta a Release estável mais recente do repositório. A verificação automática ocorre, no máximo, uma vez a cada 24 horas; também é possível abrir o menu **Cópias, sincronização e atualizações** e escolher **Verificar atualizações**. Quando existe uma versão mais nova, o ReadCon mostra a versão instalada, a versão disponível e as notas. Se a Release tiver um único APK anexado, o botão **Baixar APK** abre o download direto; caso contrário, abre a página da Release.

### Preparar a assinatura dos APKs

O Android só aceita uma atualização sobre uma instalação existente quando o APK novo é assinado com a mesma chave da instalação atual. O workflow de Release usa uma chave persistente guardada nos Secrets do GitHub. Para manter as instalações feitas com o APK de desenvolvimento local, use o mesmo arquivo `.android/debug.keystore` da máquina que gerou o APK instalado.

No PowerShell, gere o conteúdo Base64 da chave:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$env:USERPROFILE\.android\debug.keystore"))
```

No repositório, abra **Settings → Secrets and variables → Actions** e cadastre:

| Secret | Valor |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | Resultado Base64 do comando acima |
| `ANDROID_KEYSTORE_PASSWORD` | `android` para a chave debug padrão |
| `ANDROID_KEY_ALIAS` | `androiddebugkey` para a chave debug padrão |
| `ANDROID_KEY_PASSWORD` | `android` para a chave debug padrão |

Mantenha a chave privada em local seguro; não a adicione ao Git. Caso a instalação atual tenha sido assinada com outra chave, use essa chave em vez da debug padrão. Se a assinatura não corresponder, será necessário desinstalar a versão anterior antes de instalar a primeira versão assinada com a nova chave.

### Publicar uma versão

Depois de configurar os Secrets, publique uma tag SemVer estável no formato `vMAJOR.MINOR.PATCH`. Exemplo:

```sh
git tag v1.0.1
git push origin v1.0.1
```

O workflow executa os testes, gera o APK com o número de versão e código de versão derivados da tag e publica automaticamente uma GitHub Release com o arquivo `app-release.apk` e notas geradas pelo GitHub. O código de versão é crescente para que o Android reconheça o APK como atualização. O aplicativo consulta essa Release e direciona o usuário ao arquivo publicado.


## Configurar o Google Drive

A sincronização usa a pasta privada `appDataFolder` do Google Drive e o escopo `drive.appdata`. Os arquivos ficam ocultos na interface comum do Drive e são acessíveis ao ReadCon nos dispositivos que usam o mesmo projeto OAuth.

1. Crie ou selecione um projeto no Google Cloud Console.
2. Ative a Google Drive API.
3. Configure a tela de consentimento OAuth e adicione a conta Google usada no teste, caso o aplicativo esteja em modo de teste.
4. Crie um cliente OAuth Android com o pacote `app.readcon.reader` e a impressão digital SHA-1 do certificado usado para compilar e instalar o aplicativo.
5. Crie também um cliente OAuth do tipo Aplicativo da Web no mesmo projeto.
6. O ID do cliente OAuth do tipo Aplicativo da Web do projeto já vem configurado no código do ReadCon; não é necessário digitá-lo no aplicativo.
7. No ReadCon, escolha “Sincronizar Google Drive” no menu de cópias e sincronização e autorize o acesso solicitado.

Para compilações assinadas com outro certificado, cadastre também a respectiva impressão digital SHA-1 no cliente Android. A API Drive e as credenciais OAuth precisam pertencer ao mesmo projeto Google Cloud.

## Limites

- O marca-texto no PDF depende de texto selecionável. PDFs digitalizados sem camada de texto não permitem selecionar e grifar palavras.
- As imagens adicionadas diretamente ao PDF aceitam PNG e JPEG e são posicionadas no centro da página atual.
- A pasta privada do aplicativo é separada dos arquivos comuns do Drive; o backup não aparece na listagem normal de arquivos do usuário.
- O tamanho do backup depende do volume de livros e imagens armazenados na biblioteca.

## Compilar

Requer Flutter, Java e Android SDK configurados no ambiente. Execute:

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```
