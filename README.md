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
