# ReadCon

Aplicativo Flutter Android independente. O APK release fica em `build/app/outputs/flutter-apk/app-release.apk`.

## Recursos implementados

- Biblioteca local, busca de títulos, progresso e meta diária, sequência de dias de leitura e estatísticas.
- Importação e leitura de TXT, Markdown, HTML, EPUB, PDF e CBZ. Converte MOBI, AZW/AZW3, FB2, DOCX, ODT e RTF em EPUB refluível. Arquivos de entrada limitados a 8 MB.
- Seleção e marca-texto de trechos em livros de texto e EPUB, quatro cores, nota opcional, persistência, lista de grifos e remoção.
- Opção “S Pen grifa; toque vira página”: ao ativá-la no menu do leitor, arrastar a S Pen desenha traços amarelos salvos no livro; toques do dedo nas laterais anterior/próxima viram a página e arrastar com o dedo não rola. Funciona em texto, EPUB, PDF e CBZ. “Desfazer último traço da caneta” remove o grifo mais recente da página atual.
- Notas por livro, flashcards criados a partir de trechos e revisão interativa.
- Leitura em voz alta do sistema, velocidade ajustável e temporizador de parada.
- Tradução local inglês → português (baixa os modelos no primeiro uso), OCR das páginas CBZ com seleção de script, tema escuro/sépia e busca no texto.
- Salvar artigos/capítulos por URL para leitura offline; catálogos OPDS com download de aquisições.
- Exportar/restaurar biblioteca, incluindo arquivos, marca-textos, traços de caneta, notas, flashcards, progresso e estatísticas.
- Lembrete diário configurável por notificação local do Android.

## Limites conhecidos

Os traços da caneta são sobrepostos à área visível e associados à página atual; mudar bastante o zoom/orientação pode deslocá-los em PDF. Sincronização automática com Google Drive e widget Android não estão incluídos. A cópia JSON pode ser salva em um provedor de arquivos como Drive quando o seletor Android o oferecer, mas isso não é sincronização automática. Tradução de IA conectada, escolha geral de idioma de tradução, busca por conteúdo em toda a biblioteca e navegação por capítulos também não estão implementados.

## Compilar

Requer Flutter, Java e Android SDK configurados no ambiente. Para compilar, execute `flutter pub get` e `flutter build apk --release`.

